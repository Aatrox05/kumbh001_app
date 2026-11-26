const { getPool, withClient, withTransaction, isTransientPgError } = require('../config/pg');
const db = require('../config/database');
const crypto = require('crypto');
const uuidv4 = () => crypto.randomUUID();

const VALID_TRANSITIONS = {
  'RECEIVED': ['ACKNOWLEDGED', 'DISPATCHED', 'RESOLVED'],
  'ACKNOWLEDGED': ['DISPATCHED', 'RESOLVED'],
  'DISPATCHED': ['RESOLVED'],
  'RESOLVED': [] // Terminal state
};

function validateTransition(currentStatus, targetStatus, incidentId) {
  const allowed = VALID_TRANSITIONS[currentStatus] || [];
  if (!allowed.includes(targetStatus)) {
    const error = new Error(
      `Cannot transition SOS incident #${incidentId} from ${currentStatus} to ${targetStatus}. Allowed transitions: ${allowed.length > 0 ? allowed.join(', ') : 'None (incident is resolved)'}`
    );
    error.statusCode = 400;
    error.code = 'INVALID_TRANSITION';
    throw error;
  }
}

/**
 * Creates an SOS incident with strict idempotency and authoritative persistence.
 *
 * PostgreSQL is the authoritative store. If PostgreSQL is healthy, records commit directly
 * to PostgreSQL. If PostgreSQL is unavailable (transient connection loss, network partition,
 * timeout), the submission falls back durably to SQLite inside a transaction, writing both
 * the local queryable record and the persistent outbox queue (`sos_pending`).
 *
 * Returns:
 * {
 *   record: object,
 *   source: 'pg' | 'sqlite',
 *   deduplicated: boolean,
 *   idempotency_key: string,
 *   degradedMode: boolean
 * }
 */
async function createSos(payload, clientKey) {
  const key = clientKey || payload.idempotency_key || uuidv4();

  if (!payload.device_id || !payload.contact_phone) {
    const err = new Error('device_id and contact_phone are required');
    err.statusCode = 400;
    err.code = 'BAD_REQUEST';
    throw err;
  }

  const userId = payload.userId || null;
  const contactName = payload.contact_name || 'Anonymous User';
  const contactPhone = payload.contact_phone;
  const latitude = payload.latitude || null;
  const longitude = payload.longitude || null;
  const locationAddress = payload.location_address || null;
  const emergencyType = payload.emergency_type || 'GENERAL';
  const remarks = payload.remarks || '';
  const initialStatus = 'RECEIVED';

  // 1. Try PostgreSQL if configured
  if (getPool()) {
    try {
      const pgResult = await withTransaction(async (client) => {
        // Step A: Explicit idempotency query in PostgreSQL
        const existing = await client.query(
          'SELECT * FROM sos_requests WHERE idempotency_key = $1',
          [key]
        );
        if (existing.rows.length > 0) {
          return {
            record: existing.rows[0],
            source: 'pg',
            deduplicated: true,
            idempotency_key: key,
            degradedMode: false
          };
        }

        // Step B: Insert into PostgreSQL
        try {
          const insertSql = `
            INSERT INTO sos_requests (
              idempotency_key, user_id, device_id, contact_name, contact_phone,
              latitude, longitude, location_address, status, emergency_type, remarks,
              created_at, updated_at
            ) VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP)
            RETURNING *`;
          const res = await client.query(insertSql, [
            key, userId, payload.device_id, contactName, contactPhone,
            latitude, longitude, locationAddress, initialStatus, emergencyType, remarks
          ]);
          return {
            record: res.rows[0],
            source: 'pg',
            deduplicated: false,
            idempotency_key: key,
            degradedMode: false
          };
        } catch (insertErr) {
          // PostgreSQL unique_violation code 23505 (concurrent insertion with same key)
          if (insertErr.code === '23505') {
            const dup = await client.query(
              'SELECT * FROM sos_requests WHERE idempotency_key = $1',
              [key]
            );
            if (dup.rows.length > 0) {
              return {
                record: dup.rows[0],
                source: 'pg',
                deduplicated: true,
                idempotency_key: key,
                degradedMode: false
              };
            }
          }
          throw insertErr;
        }
      });

      if (pgResult) {
        // Keep SQLite local mirror in sync if possible (non-blocking)
        try {
          await db.run(
            `INSERT OR IGNORE INTO sos_requests (
              id, idempotency_key, user_id, device_id, contact_name, contact_phone,
              latitude, longitude, location_address, status, emergency_type, remarks,
              created_at, updated_at
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP)`,
            [
              pgResult.record.id, key, userId, payload.device_id, contactName, contactPhone,
              latitude, longitude, locationAddress, initialStatus, emergencyType, remarks
            ]
          );
        } catch (_) {}

        return pgResult;
      }
    } catch (pgErr) {
      if (!isTransientPgError(pgErr)) {
        // Permanent SQL or schema errors must not be masked
        throw pgErr;
      }
      console.warn(`[SOS-Service] PostgreSQL unavailable (${pgErr.message}). Entering durable SQLite fallback mode.`);
    }
  }

  // 2. Durable Fallback: SQLite with transaction consistency
  return await db.withTransaction(async () => {
    // Check for duplicate in SQLite sos_requests
    const existing = await db.get(
      'SELECT * FROM sos_requests WHERE idempotency_key = ?',
      [key]
    );
    if (existing) {
      return {
        record: existing,
        source: 'sqlite',
        deduplicated: true,
        idempotency_key: key,
        degradedMode: true
      };
    }

    // Insert into local queryable sos_requests with unique constraint race handling
    let record;
    try {
      const insertResult = await db.run(
        `INSERT INTO sos_requests (
          idempotency_key, user_id, device_id, contact_name, contact_phone,
          latitude, longitude, location_address, status, emergency_type, remarks,
          created_at, updated_at
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP)`,
        [
          key, userId, payload.device_id, contactName, contactPhone,
          latitude, longitude, locationAddress, initialStatus, emergencyType, remarks
        ]
      );
      record = await db.get('SELECT * FROM sos_requests WHERE id = ?', [insertResult.id]);
    } catch (sqliteInsertErr) {
      const errMsg = (sqliteInsertErr.message || '').toLowerCase();
      if (errMsg.includes('unique constraint') || errMsg.includes('constraint failed')) {
        const dupRecord = await db.get('SELECT * FROM sos_requests WHERE idempotency_key = ?', [key]);
        if (dupRecord) {
          return {
            record: dupRecord,
            source: 'sqlite',
            deduplicated: true,
            idempotency_key: key,
            degradedMode: true
          };
        }
      }
      throw sqliteInsertErr;
    }

    // Insert payload into durable pending queue for background synchronization
    const pendingPayload = JSON.stringify({
      idempotency_key: key,
      user_id: userId,
      device_id: payload.device_id,
      contact_name: contactName,
      contact_phone: contactPhone,
      latitude,
      longitude,
      location_address: locationAddress,
      status: initialStatus,
      emergency_type: emergencyType,
      remarks,
      created_at: record.created_at || new Date().toISOString()
    });

    await db.run(
      `INSERT OR REPLACE INTO sos_pending (idempotency_key, payload, attempt_count, created_at, updated_at)
       VALUES (?, ?, 0, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP)`,
      [key, pendingPayload]
    );

    return {
      record,
      source: 'sqlite',
      deduplicated: false,
      idempotency_key: key,
      degradedMode: true
    };
  });
}

/**
 * Reads an SOS record by ID from the authoritative data layer.
 */
async function getSosById(id) {
  if (getPool()) {
    try {
      const record = await withClient(async (client) => {
        const res = await client.query('SELECT * FROM sos_requests WHERE id = $1', [id]);
        return res.rows[0] || null;
      });
      if (record) return record;
    } catch (err) {
      if (!isTransientPgError(err)) throw err;
    }
  }

  // Fallback to SQLite
  return await db.get('SELECT * FROM sos_requests WHERE id = ?', [id]);
}

/**
 * Lists SOS alerts for the authority command desk.
 */
async function listSos({ status, emergency_type, limit = 50, offset = 0 }) {
  const safeLimit = Math.min(Math.max(parseInt(limit, 10) || 50, 1), 200);
  const safeOffset = Math.max(parseInt(offset, 10) || 0, 0);

  if (getPool()) {
    try {
      return await withClient(async (client) => {
        let sql = `
          SELECT s.*, u.name as responder_name, u.role as responder_role
          FROM sos_requests s
          LEFT JOIN users u ON s.assigned_to_user_id = u.id
          WHERE 1=1`;
        const params = [];
        let pIndex = 1;

        if (status) {
          sql += ` AND s.status = $${pIndex++}`;
          params.push(status);
        }
        if (emergency_type) {
          sql += ` AND s.emergency_type = $${pIndex++}`;
          params.push(emergency_type);
        }

        sql += ` ORDER BY s.created_at DESC LIMIT $${pIndex++} OFFSET $${pIndex++}`;
        params.push(safeLimit, safeOffset);

        const res = await client.query(sql, params);
        return res.rows;
      });
    } catch (err) {
      if (!isTransientPgError(err)) throw err;
    }
  }

  // Fallback to SQLite
  let sql = `
    SELECT s.*, u.name as responder_name, u.role as responder_role
    FROM sos_requests s
    LEFT JOIN users u ON s.assigned_to_user_id = u.id
    WHERE 1=1`;
  const params = [];

  if (status) {
    sql += ` AND s.status = ?`;
    params.push(status);
  }
  if (emergency_type) {
    sql += ` AND s.emergency_type = ?`;
    params.push(emergency_type);
  }

  sql += ` ORDER BY s.created_at DESC LIMIT ? OFFSET ?`;
  params.push(safeLimit, safeOffset);

  return await db.query(sql, params);
}

/**
 * Updates SOS incident status with state machine enforcement.
 * Updates authoritative PostgreSQL and maintains coherence with SQLite.
 */
async function updateSosStatus(id, { status, remarks, assigned_team, resolution_notes, officerId }) {
  const validStatuses = ['ACKNOWLEDGED', 'DISPATCHED', 'RESOLVED'];
  if (!validStatuses.includes(status)) {
    const error = new Error(`Invalid status. Must be one of: ${validStatuses.join(', ')}`);
    error.statusCode = 400;
    error.code = 'BAD_REQUEST';
    throw error;
  }

  if (getPool()) {
    try {
      return await withTransaction(async (client) => {
        const existingRes = await client.query('SELECT * FROM sos_requests WHERE id = $1', [id]);
        if (existingRes.rows.length === 0) {
          // Check if record exists in SQLite instead
          const sqliteRecord = await db.get('SELECT * FROM sos_requests WHERE id = ?', [id]);
          if (!sqliteRecord) {
            const notFound = new Error('SOS request not found');
            notFound.statusCode = 404;
            notFound.code = 'NOT_FOUND';
            throw notFound;
          }
        }

        const existing = existingRes.rows[0] || (await db.get('SELECT * FROM sos_requests WHERE id = ?', [id]));
        validateTransition(existing.status, status, id);

        const assignedTeam = assigned_team !== undefined ? assigned_team : (existing.assigned_team || null);
        const resolutionNotes = resolution_notes !== undefined ? resolution_notes : (existing.resolution_notes || null);
        const finalRemarks = remarks !== undefined ? remarks : existing.remarks;

        // Verify officerId exists in PostgreSQL users table to satisfy foreign key constraint
        let validOfficerId = officerId || null;
        if (validOfficerId && existingRes.rows.length > 0) {
          const userCheck = await client.query('SELECT id FROM users WHERE id = $1', [validOfficerId]);
          if (userCheck.rows.length === 0) {
            validOfficerId = null;
          }
        }

        if (existingRes.rows.length > 0) {
          await client.query(
            `UPDATE sos_requests
             SET status = $1, remarks = $2, assigned_team = $3, resolution_notes = $4,
                 assigned_to_user_id = $5, updated_at = CURRENT_TIMESTAMP
             WHERE id = $6`,
            [status, finalRemarks, assignedTeam, resolutionNotes, validOfficerId, id]
          );
        }

        // Keep SQLite synchronized
        await db.run(
          `UPDATE sos_requests
           SET status = ?, remarks = ?, assigned_team = ?, resolution_notes = ?,
               assigned_to_user_id = ?, updated_at = CURRENT_TIMESTAMP
           WHERE id = ?`,
          [status, finalRemarks, assignedTeam, resolutionNotes, officerId || null, id]
        );

        if (existingRes.rows.length > 0) {
          const updated = await client.query(
            `SELECT s.*, u.name as responder_name, u.role as responder_role
             FROM sos_requests s
             LEFT JOIN users u ON s.assigned_to_user_id = u.id
             WHERE s.id = $1`,
            [id]
          );
          return updated.rows[0];
        }

        return await db.get(
          `SELECT s.*, u.name as responder_name, u.role as responder_role
           FROM sos_requests s
           LEFT JOIN users u ON s.assigned_to_user_id = u.id
           WHERE s.id = ?`,
          [id]
        );
      });
    } catch (err) {
      if (err.statusCode || !isTransientPgError(err)) throw err;
    }
  }

  // Fallback to SQLite when PostgreSQL is unavailable
  const existing = await db.get('SELECT * FROM sos_requests WHERE id = ?', [id]);
  if (!existing) {
    const notFound = new Error('SOS request not found');
    notFound.statusCode = 404;
    notFound.code = 'NOT_FOUND';
    throw notFound;
  }

  validateTransition(existing.status, status, id);

  const assignedTeam = assigned_team !== undefined ? assigned_team : (existing.assigned_team || null);
  const resolutionNotes = resolution_notes !== undefined ? resolution_notes : (existing.resolution_notes || null);
  const finalRemarks = remarks !== undefined ? remarks : existing.remarks;

  // Verify officerId exists in SQLite users table to satisfy foreign key constraint
  let validOfficerId = officerId || null;
  if (validOfficerId) {
    try {
      const u = await db.get('SELECT id FROM users WHERE id = ?', [validOfficerId]);
      if (!u) validOfficerId = null;
    } catch (_) {
      validOfficerId = null;
    }
  }

  await db.run(
    `UPDATE sos_requests
     SET status = ?, remarks = ?, assigned_team = ?, resolution_notes = ?,
         assigned_to_user_id = ?, updated_at = CURRENT_TIMESTAMP
     WHERE id = ?`,
    [status, finalRemarks, assignedTeam, resolutionNotes, validOfficerId, id]
  );

  // If this incident is still in the fallback outbox queue, update its payload so subsequent sync preserves the officer's status update!
  if (existing.idempotency_key) {
    try {
      const pendingRow = await db.get('SELECT * FROM sos_pending WHERE idempotency_key = ?', [existing.idempotency_key]);
      if (pendingRow) {
        const payloadObj = typeof pendingRow.payload === 'string' ? JSON.parse(pendingRow.payload) : pendingRow.payload;
        payloadObj.status = status;
        payloadObj.remarks = finalRemarks;
        payloadObj.assigned_team = assignedTeam;
        payloadObj.resolution_notes = resolutionNotes;
        payloadObj.updated_at = new Date().toISOString();
        await db.run(
          'UPDATE sos_pending SET payload = ?, updated_at = CURRENT_TIMESTAMP WHERE id = ?',
          [JSON.stringify(payloadObj), pendingRow.id]
        );
      }
    } catch (syncErr) {
      console.warn('[SOS-Service] Warning: Failed to update pending queue payload with status change:', syncErr.message);
    }
  }

  return await db.get(
    `SELECT s.*, u.name as responder_name, u.role as responder_role
     FROM sos_requests s
     LEFT JOIN users u ON s.assigned_to_user_id = u.id
     WHERE s.id = ?`,
    [id]
  );
}

module.exports = {
  createSos,
  getSosById,
  listSos,
  updateSosStatus,
  validateTransition
};
