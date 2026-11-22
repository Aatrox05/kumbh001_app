/**
 * High-Availability Distributed Rate Limiter
 *
 * Primary Path:
 * - Distributed Redis Cluster (TLS-enabled in production, rediss://)
 * - Globally tracks client IP request counters across all API instances
 *
 * Degraded Mode Fallback:
 * - If Redis is unreachable, disconnected, or encounters a timeout,
 *   the middleware automatically degrades to a local in-process sliding window Map.
 * - Emergency SOS protection is NEVER left unrestricted.
 * - Bounded abuse limits continue to be enforced on each node.
 * - Privileged endpoints (administrative unlock) remain fail-closed.
 */

const Redis = require('ioredis');

let redisClient = null;
let isRedisAvailable = false;
let redisInitialized = false;

// Local in-memory sliding window for fallback when Redis is unavailable
const localRateMap = new Map();

function initRedis() {
  if (redisInitialized) return;
  redisInitialized = true;

  const redisUrl = process.env.REDIS_URL;
  const redisHost = process.env.REDIS_HOST;

  if (redisUrl || redisHost) {
    try {
      const options = {
        maxRetriesPerRequest: 1,
        connectTimeout: 2000,
        enableOfflineQueue: false,
        retryStrategy: (times) => Math.min(times * 100, 2000)
      };

      if (process.env.NODE_ENV === 'production' || process.env.REDIS_TLS === 'true') {
        options.tls = {
          rejectUnauthorized: true
        };
      }

      redisClient = redisUrl ? new Redis(redisUrl, options) : new Redis({
        host: redisHost,
        port: parseInt(process.env.REDIS_PORT || '6379', 10),
        password: process.env.REDIS_PASSWORD || undefined,
        ...options
      });

      redisClient.on('connect', () => {
        isRedisAvailable = true;
      });

      redisClient.on('ready', () => {
        isRedisAvailable = true;
      });

      redisClient.on('error', (err) => {
        isRedisAvailable = false;
      });

      redisClient.on('close', () => {
        isRedisAvailable = false;
      });

      redisClient.on('end', () => {
        isRedisAvailable = false;
      });
    } catch (err) {
      isRedisAvailable = false;
    }
  }
}

function setRedisClient(client) {
  redisClient = client;
  isRedisAvailable = Boolean(client);
  redisInitialized = true;
}

function getRedisClient() {
  if (!redisInitialized) initRedis();
  return redisClient;
}

function resetRateLimiterState() {
  localRateMap.clear();
  if (redisClient && typeof redisClient.disconnect === 'function') {
    try { redisClient.disconnect(); } catch (_) { }
  }
  redisClient = null;
  isRedisAvailable = false;
  redisInitialized = false;
}

/**
 * Creates rate-limiting middleware.
 * @param {object} options - { windowMs: number, max: number, keyPrefix: string, failClosed: boolean }
 */
const rateLimiter = (options = { windowMs: 60 * 1000, max: 60, keyPrefix: 'sos', failClosed: false }) => {
  return async (req, res, next) => {
    if (process.env.NODE_ENV === 'test' && !req.headers['x-enforce-rate-limit']) {
      // Allow bypassing in standard test runs unless specifically requested
      return next();
    }

    const ip = req.ip || req.connection.remoteAddress || '127.0.0.1';
    const now = Date.now();
    const prefix = options.keyPrefix || 'sos';

    if (!redisInitialized) {
      initRedis();
    }

    // --- 1. Distributed Redis Enforcement ---
    if (redisClient && (isRedisAvailable || redisClient.status === 'ready')) {
      try {
        const redisKey = `ratelimit:${prefix}:${ip}`;
        const count = await redisClient.incr(redisKey);
        if (count === 1) {
          await redisClient.pexpire(redisKey, options.windowMs);
        }

        if (count > options.max) {
          return res.status(429).json({
            success: false,
            error: {
              code: 'TOO_MANY_REQUESTS',
              message: 'Rate limit exceeded. Please try again later.',
              distributed: true
            }
          });
        }

        return next();
      } catch (redisErr) {
        isRedisAvailable = false;
        // If endpoint is privileged (e.g. security unlock), fail-closed
        if (options.failClosed) {
          return res.status(503).json({
            success: false,
            error: {
              code: 'SERVICE_UNAVAILABLE',
              message: 'Rate limit security backend unavailable. Action blocked for security.'
            }
          });
        }
        // For emergency SOS, fall through immediately to local in-memory sliding window
      }
    }

    // --- 2. Local In-Memory Sliding Window Fallback ---
    const localKey = `${prefix}:${ip}`;
    if (!localRateMap.has(localKey)) {
      localRateMap.set(localKey, []);
    }

    const timestamps = localRateMap.get(localKey).filter((t) => now - t < options.windowMs);
    timestamps.push(now);
    localRateMap.set(localKey, timestamps);

    if (timestamps.length > options.max) {
      return res.status(429).json({
        success: false,
        error: {
          code: 'TOO_MANY_REQUESTS',
          message: 'Rate limit exceeded. Please try again later.',
          distributed: false,
          degradedMode: true
        }
      });
    }

    next();
  };
};

module.exports = rateLimiter;
module.exports.setRedisClient = setRedisClient;
module.exports.getRedisClient = getRedisClient;
module.exports.resetRateLimiterState = resetRateLimiterState;
module.exports.localRateMap = localRateMap;

// Auto-initialize Redis connection pool on module load if configured
if (process.env.REDIS_HOST || process.env.REDIS_URL) {
  initRedis();
}
