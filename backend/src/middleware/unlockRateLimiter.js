// Unlock endpoint rate‑limiting middleware
// Allows max 3 unlock attempts per hour per administrator (by user id)
// Tracks timestamps in memory (reset on server restart). For production, replace with persistent store.

const unlockAttemptsMap = new Map(); // key: adminUserId, value: array of epoch ms timestamps

function unlockRateLimiter(options = { windowMs: 60 * 60 * 1000, max: 3 }) {
  return (req, res, next) => {
    const adminId = req.user && req.user.id ? req.user.id : 'anonymous';
    const now = Date.now();
    if (!unlockAttemptsMap.has(adminId)) {
      unlockAttemptsMap.set(adminId, []);
    }
    const timestamps = unlockAttemptsMap.get(adminId).filter(t => now - t < options.windowMs);
    timestamps.push(now);
    unlockAttemptsMap.set(adminId, timestamps);
    if (timestamps.length > options.max) {
      // Log audit event
      const Logger = require('../utils/logger');
      Logger.warn('Unlock endpoint rate limit exceeded', { adminId, attempts: timestamps.length });
      return res.status(429).json({
        success: false,
        error: {
          code: 'TOO_MANY_UNLOCK_ATTEMPTS',
          message: 'Too many unlock attempts. Please try again later.'
        }
      });
    }
    next();
  };
}

module.exports = unlockRateLimiter;
