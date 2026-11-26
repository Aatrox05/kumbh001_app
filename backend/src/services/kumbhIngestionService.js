const crypto = require('crypto');
const db = require('../config/database');
const PushNotificationService = require('./pushNotificationService');
const Logger = require('../utils/logger');

// Domain whitelist for Kumbh ingestion
const APPROVED_DOMAINS = [
  'nashikkumbhmela.org',
  'nashik.gov.in',
  'cdn.s3waas.gov.in',
  'divcomnashik.maharashtra.gov.in',
  'kumbh.gov.in',
  'maharashtra.gov.in',
  'mahapolice.gov.in'
];

// Loopback and private IP defense (SSRF Protection)
// Matches standard IPv4 private, loopback, link-local (cloud metadata), IPv6 localhost/link-local/mapped
const PRIVATE_IP_REGEX = /^(127\.|10\.|172\.(1[6-9]|2[0-9]|3[0-1])\.|192\.168\.|169\.254\.|0\.|localhost|\[?::1\]?|\[?fe80:|\[?fc[0-9a-f]{2}:|\[?fd[0-9a-f]{2}:|\[?::ffff:(127\.|10\.|172\.|192\.168\.|169\.254\.|0\.))/i;

// Numeric and alternate IP notation detector (e.g. 2130706433, 0x7f000001, 017700000001)
const NUMERIC_IP_REGEX = /^(\d+|0x[0-9a-f]+|0[0-7]+)$/i;

// Source Classifications
const SOURCE_TYPES = {
  OFFICIAL_GOVERNMENT: 'OFFICIAL_GOVERNMENT',
  INDEPENDENT_PUBLISHER: 'INDEPENDENT_PUBLISHER',
  VERIFIED_SUPPORTING: 'VERIFIED_SUPPORTING'
};

// Registered Ingestion Sources
const SOURCES = [
  {
    id: 'nashikkumbhmela_rss',
    name: 'Nashik Kumbh Mela Portal',
    url: 'https://nashikkumbhmela.org/feed/',
    type: SOURCE_TYPES.INDEPENDENT_PUBLISHER,
    format: 'RSS',
    attribution: 'nashikkumbhmela.org (Independent Informational Publisher)',
    pollIntervalMinutes: 30,
    enabled: true
  },
  {
    id: 'nashik_gov_notices',
    name: 'District Collectorate Nashik',
    url: 'https://nashik.gov.in/notice_category/announcements/',
    type: SOURCE_TYPES.OFFICIAL_GOVERNMENT,
    format: 'S3WAAS_TABLE',
    attribution: 'District Collectorate Nashik (Official Government Portal)',
    pollIntervalMinutes: 30,
    enabled: true
  },
  {
    id: 'divcom_nashik',
    name: 'Divisional Commissioner Nashik',
    url: 'https://divcomnashik.maharashtra.gov.in/',
    type: SOURCE_TYPES.OFFICIAL_GOVERNMENT,
    format: 'OFFICIAL_PORTAL',
    attribution: 'Divisional Commissioner Nashik (Government of Maharashtra)',
    pollIntervalMinutes: 60,
    enabled: true
  }
];

class KumbhIngestionService {
  /**
   * Validate URL against SSRF, HTTPS requirement, port restrictions, and approved domain whitelist
   */
  static validateUrl(urlStr) {
    try {
      const parsed = new URL(urlStr);
      // 1. Protocol must be HTTPS
      if (parsed.protocol !== 'https:') {
        return { valid: false, error: 'Protocol must be HTTPS' };
      }
      // 2. Port check: allow only default 443 or omitted
      if (parsed.port && parsed.port !== '443') {
        return { valid: false, error: `Invalid port '${parsed.port}': only standard HTTPS (443) allowed` };
      }
      // 3. Reject raw numeric, hex, or octal IP notations
      if (NUMERIC_IP_REGEX.test(parsed.hostname)) {
        return { valid: false, error: 'SSRF check failed: numeric/hex host representation blocked' };
      }
      // 4. Private, loopback, link-local, cloud metadata check
      if (PRIVATE_IP_REGEX.test(parsed.hostname)) {
        return { valid: false, error: 'SSRF check failed: private/loopback host blocked' };
      }
      // 5. Approved authority whitelist check
      const isApproved = APPROVED_DOMAINS.some(domain =>
        parsed.hostname === domain || parsed.hostname.endsWith('.' + domain)
      );
      if (!isApproved) {
        return { valid: false, error: `Domain '${parsed.hostname}' is not in approved authority whitelist` };
      }
      return { valid: true, parsed };
    } catch (e) {
      return { valid: false, error: 'Invalid URL: ' + e.message };
    }
  }

  /**
   * Safely fetch with bounded response size and redirect destination validation
   */
  static async safeFetch(urlStr, maxRedirects = 3) {
    let currentUrl = urlStr;
    let redirectsFollowed = 0;

    while (redirectsFollowed <= maxRedirects) {
      const validation = this.validateUrl(currentUrl);
      if (!validation.valid) {
        throw new Error(`SSRF validation failed for '${currentUrl}': ${validation.error}`);
      }

      const controller = new AbortController();
      const timeoutId = setTimeout(() => controller.abort(), 12000); // 12s timeout

      let response;
      try {
        response = await fetch(currentUrl, {
          signal: controller.signal,
          redirect: 'manual', // Prevent automatic following to untrusted locations
          headers: {
            'User-Agent': 'SimhasthaNashikGuide-IngestionBot/1.0 (+https://kumbh.gov.in)',
            'Accept': 'text/html,application/xhtml+xml,application/xml,text/xml;q=0.9,*/*;q=0.8'
          }
        });
      } finally {
        clearTimeout(timeoutId);
      }

      // Handle HTTP redirects (301, 302, 303, 307, 308)
      if ([301, 302, 303, 307, 308].includes(response.status)) {
        const locationHeader = response.headers.get('location');
        if (!locationHeader) {
          throw new Error(`Redirect response (${response.status}) missing Location header`);
        }
        // Resolve relative redirects safely
        const nextUrl = new URL(locationHeader, currentUrl).toString();
        redirectsFollowed++;
        if (redirectsFollowed > maxRedirects) {
          throw new Error(`Exceeded maximum allowed redirects (${maxRedirects})`);
        }
        Logger.info(`[Ingestion] Validated redirect ${redirectsFollowed} to '${nextUrl}'`);
        currentUrl = nextUrl;
        continue;
      }

      if (!response.ok) {
        throw new Error(`HTTP ${response.status} ${response.statusText}`);
      }

      // Bounded response size check (max 5MB)
      const contentLength = parseInt(response.headers.get('content-length') || '0', 10);
      if (contentLength > 5 * 1024 * 1024) {
        throw new Error(`Response size (${contentLength} bytes) exceeds maximum permitted limit (5MB)`);
      }

      const text = await response.text();
      if (text.length > 5 * 1024 * 1024) {
        throw new Error(`Response body text length exceeds maximum permitted limit (5MB)`);
      }

      return { text, finalUrl: currentUrl };
    }
  }

  /**
   * Strip unsafe HTML tags and decode HTML entities
   */
  static sanitizeText(raw) {
    if (!raw) return '';
    let cleaned = raw
      .replace(/<!\[CDATA\[([\s\S]*?)\]\]>/gi, '$1')
      .replace(/<script\b[^<]*(?:(?!<\/script>)<[^<]*)*<\/script>/gi, '')
      .replace(/<style\b[^<]*(?:(?!<\/style>)<[^<]*)*<\/style>/gi, '')
      .replace(/<iframe\b[^<]*(?:(?!<\/iframe>)<[^<]*)*<\/iframe>/gi, '')
      .replace(/<[^>]+>/g, ' ')
      .replace(/&amp;/g, '&')
      .replace(/&lt;/g, '<')
      .replace(/&gt;/g, '>')
      .replace(/&quot;/g, '"')
      .replace(/&#8217;/g, "'")
      .replace(/&#8216;/g, "'")
      .replace(/&#8211;/g, '-')
      .replace(/&#8230;/g, '...')
      .replace(/&nbsp;/g, ' ')
      .replace(/\s+/g, ' ')
      .trim();
    return cleaned;
  }

  /**
   * Compute stable SHA-256 content hash
   */
  static computeContentHash(title, content) {
    return crypto
      .createHash('sha256')
      .update(`${title.trim()}|${content.trim()}`)
      .digest('hex');
  }

  /**
   * Intelligently classify announcement category based on keywords
   */
  static categorizeContent(title, content, defaultCategory = 'GENERAL') {
    const text = `${title} ${content}`.toLowerCase();
    if (/\b(emergency|disaster|ndrf|stampede|danger|urgent|red alert|evacuat)/i.test(text)) {
      return 'EMERGENCY';
    }
    if (/\b(safety|police|helpline|advisory|guideline|security|crowd control|precautions)/i.test(text)) {
      return 'SAFETY';
    }
    if (/\b(traffic|route|diversion|parking|road closure|bus|railway|transport|vehicles|bridge|ring road)/i.test(text)) {
      return 'TRAFFIC';
    }
    if (/\b(shahi snan|snan|parvani|holy bath|akhada|muhurat|puja|aarti|darshan|temple|ramkund)/i.test(text)) {
      return 'EVENTS';
    }
    if (/\b(ramjhula|ghat|bridge|statue|infrastructure|project|development|construction|smart city)/i.test(text)) {
      return 'INFRASTRUCTURE';
    }
    return defaultCategory;
  }

  /**
   * Assign priority based on content and source authority
   */
  static determinePriority(sourceType, category, text) {
    if (category === 'EMERGENCY') {
      return 'CRITICAL';
    }
    if (sourceType === SOURCE_TYPES.OFFICIAL_GOVERNMENT && (category === 'SAFETY' || category === 'TRAFFIC')) {
      return 'IMPORTANT';
    }
    if (/\b(urgent|critical|immediate|warning)\b/i.test(text)) {
      return 'IMPORTANT';
    }
    return 'NORMAL';
  }

  /**
   * Parse RSS 2.0 XML
   */
  static parseRssXml(xmlText, sourceConfig) {
    const items = [];
    const itemRegex = /<item>([\s\S]*?)<\/item>/gi;
    let match;

    while ((match = itemRegex.exec(xmlText)) !== null) {
      const itemContent = match[1];

      const titleMatch = itemContent.match(/<title>([\s\S]*?)<\/title>/i);
      const linkMatch = itemContent.match(/<link>([\s\S]*?)<\/link>/i);
      const pubDateMatch = itemContent.match(/<pubDate>([\s\S]*?)<\/pubDate>/i);
      const descMatch = itemContent.match(/<description>([\s\S]*?)<\/description>/i);
      const contentEncodedMatch = itemContent.match(/<content:encoded>([\s\S]*?)<\/content:encoded>/i);
      const categoryMatch = itemContent.match(/<category>([\s\S]*?)<\/category>/i);

      const rawTitle = titleMatch ? titleMatch[1] : '';
      const rawLink = linkMatch ? linkMatch[1] : '';
      const rawPubDate = pubDateMatch ? pubDateMatch[1] : '';
      const rawDesc = descMatch ? descMatch[1] : '';
      const rawFull = contentEncodedMatch ? contentEncodedMatch[1] : '';

      const title = this.sanitizeText(rawTitle);
      let content = this.sanitizeText(rawDesc);
      if (!content || content.length < 20) {
        content = this.sanitizeText(rawFull);
      }

      if (!title) continue;

      let publishedAt = new Date().toISOString();
      if (rawPubDate) {
        const parsedDate = new Date(rawPubDate);
        if (!isNaN(parsedDate.getTime())) {
          publishedAt = parsedDate.toISOString();
        }
      }

      const category = this.categorizeContent(title, content, 'GENERAL');
      const priority = this.determinePriority(sourceConfig.type, category, `${title} ${content}`);

      items.push({
        title,
        content: content.slice(0, 1500), // Bounded excerpt
        source_name: sourceConfig.attribution,
        source_url: rawLink.trim(),
        source_type: sourceConfig.type,
        document_url: null,
        category,
        priority,
        published_at: publishedAt
      });
    }

    return items;
  }

  /**
   * Parse Official S3WaaS announcements table (e.g. nashik.gov.in)
   */
  static parseS3WaaSTable(htmlText, sourceConfig) {
    const items = [];
    const trRegex = /<tr[^>]*>([\s\S]*?)<\/tr>/gi;
    let trMatch;

    while ((trMatch = trRegex.exec(htmlText)) !== null) {
      const row = trMatch[1];
      // Skip table header
      if (/<th\b/i.test(row)) continue;

      const tdMatches = [...row.matchAll(/<td[^>]*>([\s\S]*?)<\/td>/gi)];
      if (tdMatches.length >= 3) {
        const rawTitle = tdMatches[0][1];
        const rawDesc = tdMatches[1][1];
        const rawStartDate = tdMatches[2][1];
        const rawEndDate = tdMatches.length > 3 ? tdMatches[3][1] : '';
        const rawFileCell = tdMatches.length > 4 ? tdMatches[4][1] : '';

        const title = this.sanitizeText(rawTitle);
        let content = this.sanitizeText(rawDesc);
        if (!content || content === title) {
          content = `Official announcement published by ${sourceConfig.name}.`;
        }

        if (!title) continue;

        // Extract PDF link if available
        let documentUrl = null;
        const pdfLinkMatch = rawFileCell.match(/href=["'](https?:\/\/[^"']+\.pdf[^"']*)["']/i);
        if (pdfLinkMatch) {
          documentUrl = pdfLinkMatch[1];
        }

        // Parse date DD/MM/YYYY
        let publishedAt = new Date().toISOString();
        const dateMatch = this.sanitizeText(rawStartDate).match(/(\d{1,2})\/(\d{1,2})\/(\d{4})/);
        if (dateMatch) {
          const day = parseInt(dateMatch[1], 10);
          const month = parseInt(dateMatch[2], 10) - 1;
          const year = parseInt(dateMatch[3], 10);
          const d = new Date(Date.UTC(year, month, day, 4, 30));
          if (!isNaN(d.getTime())) {
            publishedAt = d.toISOString();
          }
        }

        const category = this.categorizeContent(title, content, 'GENERAL');
        const priority = this.determinePriority(sourceConfig.type, category, `${title} ${content}`);

        items.push({
          title,
          content: content.slice(0, 1500),
          source_name: sourceConfig.attribution,
          source_url: sourceConfig.url,
          source_type: sourceConfig.type,
          document_url: documentUrl,
          category,
          priority,
          published_at: publishedAt
        });
      }
    }

    return items;
  }

  /**
   * Fetch and ingest a single source configuration
   */
  static async ingestSource(sourceConfig) {
    const sourceId = sourceConfig.id;
    const urlValidation = this.validateUrl(sourceConfig.url);
    if (!urlValidation.valid) {
      Logger.error(`[Ingestion] Source URL rejected: ${urlValidation.error}`, { sourceId });
      await this.recordStatus(sourceConfig, 'ERROR', 0, urlValidation.error);
      return { success: false, error: urlValidation.error };
    }

    try {
      Logger.info(`[Ingestion] Fetching source '${sourceConfig.name}' from ${sourceConfig.url}`);
      
      const { text: bodyText } = await this.safeFetch(sourceConfig.url);
      let parsedItems = [];

      if (sourceConfig.format === 'RSS') {
        parsedItems = this.parseRssXml(bodyText, sourceConfig);
      } else if (sourceConfig.format === 'S3WAAS_TABLE') {
        parsedItems = this.parseS3WaaSTable(bodyText, sourceConfig);
      } else {
        // Fallback for general portal: try extracting notices or headings
        parsedItems = this.parseS3WaaSTable(bodyText, sourceConfig);
      }

      Logger.info(`[Ingestion] Parsed ${parsedItems.length} items from ${sourceConfig.name}`);

      let newCount = 0;
      let updatedCount = 0;

      for (const item of parsedItems) {
        const contentHash = this.computeContentHash(item.title, item.content);
        
        // Find existing record by source_url or exact title
        let existing = null;
        if (item.source_url) {
          existing = await db.get(
            "SELECT * FROM announcements WHERE source_url = ?",
            [item.source_url]
          );
        }
        if (!existing) {
          existing = await db.get(
            "SELECT * FROM announcements WHERE title = ? AND source_name = ?",
            [item.title, item.source_name]
          );
        }

        if (existing) {
          // Check if content hash changed
          if (existing.content_hash !== contentHash) {
            const nextVersion = (existing.version || 1) + 1;
            await db.run(
              `UPDATE announcements 
               SET title = ?, content = ?, priority = ?, category = ?, 
                   document_url = ?, content_hash = ?, version = ?, status = 'PUBLISHED'
               WHERE id = ?`,
              [
                item.title,
                item.content,
                item.priority,
                item.category,
                item.document_url || existing.document_url,
                contentHash,
                nextVersion,
                existing.id
              ]
            );

            const updatedRow = await db.get("SELECT * FROM announcements WHERE id = ?", [existing.id]);
            await db.logChange('announcement', existing.id, 'UPDATED', updatedRow);
            updatedCount++;
          }
          // If hash matches, skip (no-op)
        } else {
          // Insert new record
          const result = await db.run(
            `INSERT INTO announcements (
              title, content, priority, category, target_group, published_at, 
              source_name, source_url, source_type, document_url, content_hash, version, status
            ) VALUES (?, ?, ?, ?, 'ALL', ?, ?, ?, ?, ?, ?, 1, 'PUBLISHED')`,
            [
              item.title,
              item.content,
              item.priority,
              item.category,
              item.published_at,
              item.source_name,
              item.source_url,
              item.source_type,
              item.document_url,
              contentHash
            ]
          );

          const newRow = await db.get("SELECT * FROM announcements WHERE id = ?", [result.id]);
          await db.logChange('announcement', result.id, 'CREATED', newRow);
          newCount++;

          // Dispatch notification if high priority
          if (item.priority === 'CRITICAL' || item.priority === 'IMPORTANT') {
            await PushNotificationService.sendCriticalAlert(newRow);
          }
        }
      }

      await this.recordStatus(sourceConfig, 'SUCCESS', parsedItems.length, null);
      Logger.info(`[Ingestion] Completed '${sourceConfig.name}': ${newCount} created, ${updatedCount} updated.`);

      return {
        success: true,
        sourceId: sourceConfig.id,
        itemsParsed: parsedItems.length,
        created: newCount,
        updated: updatedCount
      };
    } catch (err) {
      Logger.error(`[Ingestion] Error ingesting source '${sourceConfig.name}': ${err.message}`, { sourceId });
      await this.recordStatus(sourceConfig, 'ERROR', 0, err.message);
      return { success: false, error: err.message };
    }
  }

  /**
   * Run ingestion across all enabled sources
   */
  static async ingestAllSources() {
    Logger.info('[Ingestion] Starting ingestion run for all sources...');
    const results = [];
    for (const source of SOURCES) {
      if (source.enabled) {
        const result = await this.ingestSource(source);
        results.push({ sourceId: source.id, ...result });
      }
    }
    return results;
  }

  /**
   * Record ingestion status diagnostic in database
   */
  static async recordStatus(sourceConfig, status, itemsCount, errorMessage) {
    try {
      const now = new Date().toISOString();
      const existing = await db.get("SELECT source_id FROM ingestion_status WHERE source_id = ?", [sourceConfig.id]);

      if (existing) {
        if (status === 'SUCCESS') {
          await db.run(
            `UPDATE ingestion_status 
             SET last_attempted_at = ?, last_successful_at = ?, status = ?, items_ingested = ?, last_error = NULL 
             WHERE source_id = ?`,
            [now, now, status, itemsCount, sourceConfig.id]
          );
        } else {
          await db.run(
            `UPDATE ingestion_status 
             SET last_attempted_at = ?, status = ?, last_error = ? 
             WHERE source_id = ?`,
            [now, status, errorMessage, sourceConfig.id]
          );
        }
      } else {
        await db.run(
          `INSERT INTO ingestion_status (
            source_id, source_name, source_url, source_type, last_attempted_at, 
            last_successful_at, status, items_ingested, last_error
          ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)`,
          [
            sourceConfig.id,
            sourceConfig.name,
            sourceConfig.url,
            sourceConfig.type,
            now,
            status === 'SUCCESS' ? now : null,
            status,
            itemsCount,
            errorMessage
          ]
        );
      }
    } catch (e) {
      Logger.error('[Ingestion] Failed to record status diagnostic:', { error: e.message });
    }
  }

  /**
   * Get all registered sources and their diagnostic statuses
   */
  static async getDiagnosticStatus() {
    try {
      const statuses = await db.query("SELECT * FROM ingestion_status ORDER BY source_name ASC");
      return {
        success: true,
        sources: SOURCES,
        status_records: statuses
      };
    } catch (e) {
      return { success: false, error: e.message };
    }
  }
}

module.exports = KumbhIngestionService;
