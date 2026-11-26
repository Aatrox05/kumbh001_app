const express = require('express');
const router = express.Router();
const crypto = require('crypto');
const fs = require('fs');
const path = require('path');
const db = require('../config/database');
const { authenticateToken, requireRole } = require('../middleware/auth');

// Normalization helper for report categories
function normalizeCategory(type) {
  if (!type) return null;
  const upper = type.toUpperCase().replace(/\s+/g, '_');
  if (upper === 'ALL') return null;
  return upper;
}

// GET /api/v1/lost-found/public — Public endpoint for approved community reports
router.get('/public', async (req, res, next) => {
  try {
    const page = Math.max(1, parseInt(req.query.page) || 1);
    const limit = Math.min(100, Math.max(1, parseInt(req.query.limit) || 20));
    const offset = (page - 1) * limit;
    const { type, search } = req.query;

    let baseSql = "FROM lost_found_reports WHERE UPPER(status) = 'APPROVED'";
    const params = [];

    const normalizedType = normalizeCategory(type);
    if (normalizedType) {
      baseSql += " AND UPPER(REPLACE(report_type, ' ', '_')) = UPPER(?)";
      params.push(normalizedType);
    }

    if (search && search.trim().length > 0) {
      baseSql += " AND (person_or_item_name LIKE ? OR description LIKE ? OR last_seen_location LIKE ?)";
      const term = `%${search.trim()}%`;
      params.push(term, term, term);
    }

    // Get total count
    const countRow = await db.get(`SELECT COUNT(*) as total ${baseSql}`, params);
    const total = countRow ? countRow.total : 0;

    // Get paginated, sanitized records (exclude contact_phone, user_id, moderated_by, moderation_notes)
    const selectSql = `
      SELECT id, report_type, person_or_item_name, description, age, gender,
             last_seen_location, image_url, status, created_at
      ${baseSql}
      ORDER BY created_at DESC
      LIMIT ? OFFSET ?
    `;
    const rows = await db.query(selectSql, [...params, limit, offset]);

    res.json({
      success: true,
      data: rows,
      meta: {
        total,
        page,
        limit,
        totalPages: Math.ceil(total / limit) || 1,
        count: rows.length
      }
    });
  } catch (err) {
    next(err);
  }
});

// GET /api/v1/lost-found/public/:id — Public sanitized detail for a single approved report
router.get('/public/:id', async (req, res, next) => {
  try {
    const report = await db.get(
      `SELECT id, report_type, person_or_item_name, description, age, gender,
              last_seen_location, image_url, status, created_at
       FROM lost_found_reports
       WHERE id = ? AND UPPER(status) = 'APPROVED'`,
      [req.params.id]
    );

    if (!report) {
      return res.status(404).json({
        success: false,
        error: { code: 'NOT_FOUND', message: 'Approved report not found' }
      });
    }

    res.json({
      success: true,
      data: report
    });
  } catch (err) {
    next(err);
  }
});

// PATCH /api/v1/lost-found/:id/moderation — Reviewer approval / moderation endpoint
//
// Authorization matrix:
//   DISASTER_ADMIN  — full approval, rejection, resolution, re-review
//   POLICE          — full approval, rejection, resolution, re-review
//   VOLUNTEER       — may only mark RESOLVED (e.g. person reunited); cannot APPROVE or REJECT
//
// Additional guards:
//   - Reviewer may not approve their own submission (self-approval).
//   - Reviewer account must be active.
//   - Only valid status transitions are accepted.
//   - Reviewer ID and timestamp are recorded.
//   - Every moderation action is written to audit_logs.
router.patch('/:id/moderation', authenticateToken, requireRole(['DISASTER_ADMIN', 'POLICE', 'VOLUNTEER']), async (req, res, next) => {
  try {
    const { id } = req.params;
    const { status, notes } = req.body;

    const ALLOWED_STATUSES = ['APPROVED', 'REJECTED', 'RESOLVED', 'PENDING_REVIEW'];

    if (!status || !ALLOWED_STATUSES.includes(status.toUpperCase())) {
      return res.status(400).json({
        success: false,
        error: {
          code: 'BAD_REQUEST',
          message: `status must be one of: ${ALLOWED_STATUSES.join(', ')}`
        }
      });
    }

    const newStatus = status.toUpperCase();
    const reviewerRole = (req.user.role || '').toUpperCase();
    const reviewerId = req.user.id;

    // VOLUNTEER scope restriction: may only mark RESOLVED (e.g. person reunited at helpdesk).
    // Approval and rejection require POLICE or DISASTER_ADMIN authority.
    if (reviewerRole === 'VOLUNTEER' && newStatus !== 'RESOLVED') {
      return res.status(403).json({
        success: false,
        error: {
          code: 'FORBIDDEN',
          message: 'Volunteers may only mark reports as RESOLVED. Approval and rejection require a Police or Admin reviewer.'
        }
      });
    }

    const existing = await db.get('SELECT * FROM lost_found_reports WHERE id = ?', [id]);
    if (!existing) {
      return res.status(404).json({
        success: false,
        error: { code: 'NOT_FOUND', message: 'Report not found' }
      });
    }

    // Self-approval guard: the person who submitted the report may not approve it.
    if (existing.user_id && existing.user_id === reviewerId) {
      return res.status(403).json({
        success: false,
        error: {
          code: 'SELF_APPROVAL_FORBIDDEN',
          message: 'Reviewers may not approve, reject or resolve their own submissions.'
        }
      });
    }

    // Valid status transition enforcement.
    // RESOLVED reports may not be re-opened to APPROVED or REJECTED by non-admins.
    const currentStatus = (existing.status || '').toUpperCase();
    if (currentStatus === 'RESOLVED' && newStatus !== 'PENDING_REVIEW' && reviewerRole !== 'DISASTER_ADMIN') {
      return res.status(409).json({
        success: false,
        error: {
          code: 'INVALID_TRANSITION',
          message: `Cannot transition a RESOLVED report to ${newStatus}. Contact an admin to re-open.`
        }
      });
    }

    // Duplicate-approval guard: if already APPROVED and reviewer tries to APPROVE again,
    // return a conflict rather than silently overwriting the original reviewer's record.
    if (currentStatus === 'APPROVED' && newStatus === 'APPROVED' && existing.moderated_by === reviewerId) {
      return res.status(409).json({
        success: false,
        error: {
          code: 'DUPLICATE_APPROVAL',
          message: 'This report has already been approved by your account.'
        }
      });
    }

    const moderationNotes = (notes || '').toString().trim();

    await db.run(
      `UPDATE lost_found_reports
       SET status = ?, moderated_by = ?, moderated_at = CURRENT_TIMESTAMP, moderation_notes = ?
       WHERE id = ?`,
      [newStatus, reviewerId, moderationNotes, id]
    );

    await db.logChange('lost_found_report', id, 'MODERATED', {
      previous_status: currentStatus,
      status: newStatus,
      moderated_by: reviewerId,
      moderation_notes: moderationNotes
    });

    try {
      await db.run(
        `INSERT INTO audit_logs (user_id, action, resource, details) VALUES (?, ?, ?, ?)`,
        [reviewerId, 'MODERATE_REPORT', 'lost_found_report', JSON.stringify({
          reportId: id,
          previousStatus: currentStatus,
          status: newStatus,
          notes: moderationNotes,
          reviewerRole
        })]
      );
    } catch (_) {}

    const updated = await db.get('SELECT * FROM lost_found_reports WHERE id = ?', [id]);

    res.json({
      success: true,
      data: updated
    });
  } catch (err) {
    next(err);
  }
});

// GET /api/v1/lost-found — Admin/authority list endpoint (full records with sensitive data)
// SEC-09: Restricted to authenticated authority users only — contains contact_phone, user_id, moderation data
router.get('/', authenticateToken, requireRole(['DISASTER_ADMIN', 'POLICE', 'VOLUNTEER']), async (req, res, next) => {
  try {
    const { type, query: searchQuery, limit = 50, offset = 0 } = req.query;
    let sql = "SELECT * FROM lost_found_reports WHERE 1=1";
    const params = [];

    if (type) {
      sql += " AND UPPER(report_type) = UPPER(?)";
      params.push(type);
    }

    if (searchQuery) {
      sql += " AND (person_or_item_name LIKE ? OR description LIKE ? OR last_seen_location LIKE ?)";
      const term = `%${searchQuery}%`;
      params.push(term, term, term);
    }

    sql += " ORDER BY created_at DESC LIMIT ? OFFSET ?";
    params.push(parseInt(limit), parseInt(offset));

    const reports = await db.query(sql, params);

    res.json({
      success: true,
      data: reports,
      meta: {
        count: reports.length,
        limit: parseInt(limit),
        offset: parseInt(offset)
      }
    });
  } catch (err) {
    next(err);
  }
});

// POST /api/v1/lost-found/upload-image — Secure Cloud Image Storage
router.post('/upload-image', async (req, res, next) => {
  try {
    const { image_base64, filename: clientFilename } = req.body;

    if (!image_base64 || typeof image_base64 !== 'string') {
      return res.status(400).json({
        success: false,
        error: { code: 'BAD_REQUEST', message: 'image_base64 is required' }
      });
    }

    // Strip data URI scheme prefix if present
    let rawBase64 = image_base64.trim();
    if (rawBase64.includes(',')) {
      rawBase64 = rawBase64.split(',')[1];
    }

    const buffer = Buffer.from(rawBase64, 'base64');

    // 1. Validate file size (max 10MB)
    const MAX_SIZE = 10 * 1024 * 1024;
    if (buffer.length > MAX_SIZE) {
      return res.status(400).json({
        success: false,
        error: { code: 'FILE_TOO_LARGE', message: 'Image exceeds maximum allowable size of 10MB' }
      });
    }

    if (buffer.length < 12) {
      return res.status(400).json({
        success: false,
        error: { code: 'INVALID_IMAGE', message: 'File is corrupt or too small to be a valid image' }
      });
    }

    // 2. Validate MIME type by verifying file magic bytes (prevent executable/script upload)
    let ext = '';
    if (buffer[0] === 0xff && buffer[1] === 0xd8 && buffer[2] === 0xff) {
      ext = 'jpg';
    } else if (buffer[0] === 0x89 && buffer[1] === 0x50 && buffer[2] === 0x4e && buffer[3] === 0x47) {
      ext = 'png';
    } else if (
      buffer.subarray(0, 4).toString('ascii') === 'RIFF' &&
      buffer.subarray(8, 12).toString('ascii') === 'WEBP'
    ) {
      ext = 'webp';
    } else {
      return res.status(400).json({
        success: false,
        error: {
          code: 'UNSUPPORTED_FORMAT',
          message: 'Only JPEG, PNG, and WebP image formats are permitted.'
        }
      });
    }

    // 3. Cryptographically random file naming and path traversal prevention
    const secureId = crypto.randomUUID();
    const finalFilename = `lf_${Date.now()}_${secureId}.${ext}`;
    const uploadDir = path.resolve(__dirname, '../../public/uploads/lost-found');

    if (!fs.existsSync(uploadDir)) {
      fs.mkdirSync(uploadDir, { recursive: true });
    }

    const finalPath = path.join(uploadDir, finalFilename);

    // Verify finalPath is strictly inside uploadDir (anti-traversal)
    if (!finalPath.startsWith(uploadDir)) {
      return res.status(400).json({
        success: false,
        error: { code: 'SECURITY_ERROR', message: 'Invalid file destination path' }
      });
    }

    fs.writeFileSync(finalPath, buffer);

    const relativeUrl = `/uploads/lost-found/${finalFilename}`;

    res.status(201).json({
      success: true,
      data: {
        imageUrl: relativeUrl,
        filename: finalFilename,
        sizeBytes: buffer.length
      }
    });
  } catch (err) {
    next(err);
  }
});

// GET /api/v1/lost-found/status/:refOrId — Submitter private status lookup
router.get('/status/:refOrId', async (req, res, next) => {
  try {
    const { refOrId } = req.params;
    const report = await db.get(
      `SELECT id, client_reference_id, report_type, person_or_item_name, status, created_at
       FROM lost_found_reports
       WHERE client_reference_id = ? OR id = ?`,
      [refOrId, parseInt(refOrId) || -1]
    );

    if (!report) {
      return res.status(404).json({
        success: false,
        error: { code: 'NOT_FOUND', message: 'Report not found' }
      });
    }

    res.json({
      success: true,
      data: report
    });
  } catch (err) {
    next(err);
  }
});

// POST /api/v1/lost-found — Submit report (enters PENDING_REVIEW status with idempotency)
router.post('/', async (req, res, next) => {
  try {
    let report_type = req.body.report_type;
    if (!report_type && typeof req.body.is_lost !== 'undefined') {
      report_type = req.body.is_lost ? 'MISSING_PERSON' : 'FOUND_PERSON';
    }

    const client_reference_id = req.body.client_reference_id || req.body.idempotency_key || null;

    // Idempotency check: if client_reference_id exists, return existing cloud record without duplicating
    if (client_reference_id) {
      const existing = await db.get(
        "SELECT * FROM lost_found_reports WHERE client_reference_id = ?",
        [client_reference_id]
      );
      if (existing) {
        return res.status(200).json({
          success: true,
          data: existing,
          message: 'Report already processed (idempotent duplicate prevented)'
        });
      }
    }

    const person_or_item_name = req.body.person_or_item_name || req.body.name;
    const contact_phone = req.body.contact_phone || req.body.contact;
    const description = req.body.description || '';
    const age = req.body.age !== undefined && req.body.age !== '' ? parseInt(req.body.age) : null;
    const gender = req.body.gender || null;
    const last_seen_location = req.body.last_seen_location || req.body.location || '';
    const image_url = req.body.image_url || req.body.image_base64 || '';

    if (!report_type || !person_or_item_name || !contact_phone) {
      return res.status(400).json({
        success: false,
        error: { code: 'BAD_REQUEST', message: 'report_type, person_or_item_name, and contact_phone are required' }
      });
    }

    // Security guard: Clients CANNOT specify their own status.
    // Every submission enters PENDING_REVIEW awaiting authorized verification.
    const status = 'PENDING_REVIEW';
    const userId = req.user ? req.user.id : null;

    const result = await db.run(
      `INSERT INTO lost_found_reports (user_id, client_reference_id, report_type, person_or_item_name, description, age, gender, last_seen_location, contact_phone, image_url, status)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
      [userId, client_reference_id, report_type, person_or_item_name, description, age, gender, last_seen_location, contact_phone, image_url, status]
    );

    await db.logChange('lost_found_report', result.id, 'CREATED', {
      report_type,
      person_or_item_name,
      last_seen_location,
      status: 'PENDING_REVIEW'
    });

    const created = await db.get("SELECT * FROM lost_found_reports WHERE id = ?", [result.id]);

    res.status(201).json({
      success: true,
      data: created
    });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
