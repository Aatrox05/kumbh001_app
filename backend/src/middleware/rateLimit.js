const rateLimiter = require('./rateLimiter');

/**
 * High-Availability Rate Limiters backed by Distributed Redis with In-Memory Degraded Fallback.
 */
const authLimiter = rateLimiter({
  windowMs: 15 * 60 * 1000,
  max: 30,
  keyPrefix: 'auth',
  failClosed: false
});

const sosLimiter = rateLimiter({
  windowMs: 1 * 60 * 1000,
  max: 10,
  keyPrefix: 'sos',
  failClosed: false // SOS never fails closed on Redis outage
});

const generalLimiter = rateLimiter({
  windowMs: 15 * 60 * 1000,
  max: 500,
  keyPrefix: 'general',
  failClosed: false
});

function createRateLimiter(maxRequests = 100, windowMs = 15 * 60 * 1000, keyPrefix = 'custom') {
  return rateLimiter({
    windowMs,
    max: maxRequests,
    keyPrefix,
    failClosed: false
  });
}

module.exports = {
  authLimiter,
  sosLimiter,
  generalLimiter,
  createRateLimiter
};
