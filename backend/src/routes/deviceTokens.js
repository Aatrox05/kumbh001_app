const express = require('express');
const router = express.Router();
const db = require('../config/database');
const { authenticateToken } = require('../middleware/auth');
const rateLimiter = require('../middleware/rateLimiter');

// SEC-06: Rate limit device token registration to prevent abuse
const tokenRegLimiter = rateLimiter({ windowMs: 15 * 60 * 1000, max: 10 });

// SEC-06: Validate FCM token format (base64-ish, 100-300 chars typical)
function isValidFcmToken(token) {
  if (typeof token !== 'string') return false;
  if (token.length < 32 || token.length > 4096) return false;
  // FCM tokens are alphanumeric with : _ - characters
  return /^[A-Za-z0-9:_\-]+$/.test(token);
}

// POST /api/v1/device-tokens (Register / Refresh device FCM token)
// SEC-06: Now requires authentication and validates token format
router.post('/', tokenRegLimiter, authenticateToken, async (req, res, next) => {
  try {
    const { token, platform = 'ANDROID' } = req.body;
    if (!token) {
      return res.status(400).json({
        success: false,
        error: { code: 'BAD_REQUEST', message: 'Device token is required' }
      });
    }

    if (!isValidFcmToken(token)) {
      return res.status(400).json({
        success: false,
        error: { code: 'BAD_REQUEST', message: 'Invalid device token format' }
      });
    }

    const validPlatforms = ['ANDROID', 'IOS', 'WEB'];
    const normalizedPlatform = validPlatforms.includes(platform.toUpperCase()) ? platform.toUpperCase() : 'ANDROID';

    // Use authenticated user's ID instead of accepting arbitrary user_id from body
    const userId = req.user.id;

    const existing = await db.get("SELECT id FROM device_tokens WHERE token = ?", [token]);
    if (existing) {
      await db.run(
        "UPDATE device_tokens SET user_id = ?, platform = ?, updated_at = CURRENT_TIMESTAMP WHERE token = ?",
        [userId, normalizedPlatform, token]
      );
      return res.json({ success: true, message: 'Device token updated', tokenId: existing.id });
    }

    const result = await db.run(
      "INSERT INTO device_tokens (token, platform, user_id) VALUES (?, ?, ?)",
      [token, normalizedPlatform, userId]
    );

    res.status(201).json({
      success: true,
      message: 'Device token registered successfully',
      tokenId: result.id
    });
  } catch (err) {
    next(err);
  }
});

// DELETE /api/v1/device-tokens/:token (Unregister on logout / uninstall)
// SEC-06: Requires authentication; users can only delete their own tokens
router.delete('/:token', authenticateToken, async (req, res, next) => {
  try {
    const token = req.params.token;

    if (!isValidFcmToken(token)) {
      return res.status(400).json({
        success: false,
        error: { code: 'BAD_REQUEST', message: 'Invalid device token format' }
      });
    }

    // Only allow users to delete their own device tokens
    await db.run("DELETE FROM device_tokens WHERE token = ? AND user_id = ?", [token, req.user.id]);
    res.json({ success: true, message: 'Device token removed successfully' });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
