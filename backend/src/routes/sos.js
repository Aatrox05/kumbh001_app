const express = require('express');
const router = express.Router();
const jwt = require('jsonwebtoken');
const db = require('../config/database');
const { authenticateToken, requireRole, JWT_SECRET } = require('../middleware/auth');
const rateLimiter = require('../middleware/rateLimiter');
const sosService = require('../services/sosService');

// POST /api/v1/sos (Create SOS Emergency Alert)
// Distributed rate limiting is enforced at route mount by sosLimiter in app.js
router.post('/', async (req, res, next) => {
  try {
    const {
      device_id,
      contact_name,
      contact_phone,
      latitude,
      longitude,
      location_address,
      emergency_type = 'GENERAL',
      remarks,
      idempotency_key
    } = req.body;

    const headerKey = req.headers['x-idempotency-key'];
    const activeKey = idempotency_key || headerKey;

    if (!device_id || !contact_phone) {
      return res.status(400).json({
        success: false,
        error: { code: 'BAD_REQUEST', message: 'device_id and contact_phone are required' }
      });
    }

    const payload = {
      device_id,
      contact_name,
      contact_phone,
      latitude,
      longitude,
      location_address,
      emergency_type,
      remarks,
      userId: req.user ? req.user.id : null
    };

    // Delegate persistence & idempotency to authoritative SOS service
    const result = await sosService.createSos(payload, activeKey);

    // Audit log wrapped safely so audit table error never masks successfully stored emergency
    try {
      const userId = req.user ? req.user.id : null;
      await db.run(
        "INSERT INTO audit_logs (user_id, action, resource, details, ip_address) VALUES (?, ?, ?, ?, ?)",
        [userId, 'CREATE_SOS', `sos_requests:${result.record.id}`, `Emergency SOS triggered (${emergency_type})`, req.ip]
      );
    } catch (auditErr) {
      console.warn('[SOS-Route] Warning: Failed to record audit log for SOS:', auditErr.message);
    }

    if (result.deduplicated) {
      return res.status(200).json({
        success: true,
        deduplicated: true,
        data: {
          sos: result.record,
          idempotency_key: result.idempotency_key,
          message: 'Duplicate SOS request intercepted safely. Emergency incident already registered.'
        }
      });
    }

    return res.status(201).json({
      success: true,
      deduplicated: false,
      data: {
        sos: result.record,
        idempotency_key: result.idempotency_key,
        degradedMode: Boolean(result.degradedMode),
        message: 'SOS received by Nashik Central Command. Response team notified.'
      }
    });
  } catch (err) {
    next(err);
  }
});

// GET /api/v1/sos/:id (Get SOS status)
// SEC-05: Unauthenticated callers receive only non-sensitive tracking fields.
// Authenticated authority users receive full record including contact info and location.
router.get('/:id', async (req, res, next) => {
  try {
    const sos = await sosService.getSosById(req.params.id);
    if (!sos) {
      return res.status(404).json({
        success: false,
        error: { code: 'NOT_FOUND', message: 'SOS request not found' }
      });
    }

    // Try optional authentication
    let isAuthorized = false;
    const authHeader = req.headers.authorization;
    if (authHeader && authHeader.startsWith('Bearer ')) {
      try {
        const token = authHeader.split(' ')[1];
        const decoded = jwt.verify(token, JWT_SECRET, { algorithms: ['HS256'] });
        const AUTHORITY_ROLES = ['POLICE', 'MEDICAL', 'FIRE', 'DISASTER_ADMIN'];
        if (decoded.role && AUTHORITY_ROLES.includes(decoded.role)) {
          isAuthorized = true;
        }
        // Original requester can view their own full record
        if (decoded.id && sos.user_id && decoded.id === sos.user_id) {
          isAuthorized = true;
        }
      } catch (_) {
        // Invalid token treated as unauthenticated
      }
    }

    if (isAuthorized) {
      return res.json({ success: true, data: sos });
    }

    // Public callers get safe tracking fields only
    const safeSos = {
      id: sos.id,
      status: sos.status,
      emergency_type: sos.emergency_type,
      created_at: sos.created_at,
      updated_at: sos.updated_at,
      assigned_team: sos.assigned_team || null
    };

    res.json({
      success: true,
      data: safeSos
    });
  } catch (err) {
    next(err);
  }
});

// GET /api/v1/sos (Authority command desk list active alerts)
router.get('/', authenticateToken, requireRole(['POLICE', 'MEDICAL', 'FIRE', 'DISASTER_ADMIN']), async (req, res, next) => {
  try {
    const { status, emergency_type, limit = 50, offset = 0 } = req.query;
    const sosList = await sosService.listSos({ status, emergency_type, limit, offset });
    res.json({
      success: true,
      data: sosList
    });
  } catch (err) {
    next(err);
  }
});

// PATCH /api/v1/sos/:id/status (Authority status transitions)
router.patch('/:id/status', authenticateToken, requireRole(['POLICE', 'MEDICAL', 'FIRE', 'DISASTER_ADMIN']), async (req, res, next) => {
  try {
    const { status, remarks, assigned_team, resolution_notes } = req.body;
    const updated = await sosService.updateSosStatus(req.params.id, {
      status,
      remarks,
      assigned_team,
      resolution_notes,
      officerId: req.user.id
    });

    // Audit log with officer details
    try {
      let auditAction = 'UPDATE_SOS_STATUS';
      if (status === 'ACKNOWLEDGED') auditAction = 'ACKNOWLEDGE_SOS';
      else if (status === 'DISPATCHED') auditAction = 'DISPATCH_SOS';
      else if (status === 'RESOLVED') auditAction = 'RESOLVE_SOS';

      await db.run(
        "INSERT INTO audit_logs (user_id, action, resource, details, ip_address) VALUES (?, ?, ?, ?, ?)",
        [
          req.user.id,
          auditAction,
          `sos_requests:${req.params.id}`,
          `Status transitioned to ${status}. Officer: ${req.user.name || req.user.username} (${req.user.role}). Team: ${assigned_team || 'None'}`,
          req.ip
        ]
      );
    } catch (auditErr) {
      console.warn('[SOS-Route] Warning: Failed to record audit log for status update:', auditErr.message);
    }

    res.json({
      success: true,
      data: updated
    });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
