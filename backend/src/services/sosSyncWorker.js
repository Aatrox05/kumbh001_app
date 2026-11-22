/**
 * SOS Outbox Synchronization Worker
 *
 * Supported Deployment Topology:
 * ------------------------------
 * Each backend node maintains its own local SQLite database file on local SSD/NVMe storage
 * (NOT shared network storage like EFS/NFS, which lacks safe POSIX byte-range locking semantics).
 * During a PostgreSQL or network outage, SOS submissions are durably queued into the local node's
 * `sos_pending` SQLite table.
 *
 * When PostgreSQL connectivity is restored:
 * - This worker drains local `sos_pending` rows into the authoritative PostgreSQL `sos_requests` table.
 * - Deduplication is enforced at the database level using `idempotency_key` (UNIQUE constraint).
 * - A 64-bit PostgreSQL session advisory lock (`pg_try_advisory_lock`) coordinates workers across nodes.
 * - Exponential backoff and retry tracking are persisted in `sos_pending`.
 * - Pending records are DELETED ONLY AFTER the PostgreSQL transaction commits.
 */

const { getPool, withClient, isTransientPgError } = require('../config/pg');
const db = require('../config/database');

const SOS_ADVISORY_LOCK_ID = 987654321; // 64-bit identifier for SOS sync worker lock
const MAX_BATCH_SIZE = 25;
const MAX_RETRY_ATTEMPTS = 10;

/**
 * Calculates exponential backoff delay in seconds with jitter.
 */
function calculateBackoffSeconds(attemptCount) {
  const base = Math.min(300, Math.pow(2, attemptCount) * 2); // 2s, 4s, 8s, 16s, 32s ... max 300s
  const jitter = Math.floor(Math.random() * 3);
  return base + jitter;
}

/**
 * Executes a single synchronization cycle.
 * Returns: { processed: number, succeeded: number, failed: number, skipped: boolean }
 */
async function syncOnce() {
  const pool = getPool();
  if (!pool) {
    return { processed: 0, succeeded: 0, failed: 0, skipped: true, reason: 'PG_NOT_CONFIGURED' };
  }

  let client;
  let lockAcquired = false;

  try {
    try {
      client = await pool.connect();
    } catch (connErr) {
      return { processed: 0, succeeded: 0, failed: 0, skipped: true, reason: 'PG_CONNECTION_ERROR', error: connErr.message };
    }

    // Try acquiring advisory lock to avoid contention across workers
    const lockResult = await client.query('SELECT pg_try_advisory_lock($1) AS acquired', [SOS_ADVISORY_LOCK_ID]);
    lockAcquired = Boolean(lockResult.rows && lockResult.rows[0] && lockResult.rows[0].acquired);

    if (!lockAcquired) {
      return { processed: 0, succeeded: 0, failed: 0, skipped: true, reason: 'LOCK_NOT_ACQUIRED' };
    }

    // Fetch batch of ready pending rows
    const rows = await db.query(
      `SELECT id, idempotency_key, payload, attempt_count
       FROM sos_pending
       WHERE next_retry_at <= CURRENT_TIMESTAMP AND attempt_count < ?
       ORDER BY id ASC
       LIMIT ?`,
      [MAX_RETRY_ATTEMPTS, MAX_BATCH_SIZE]
    );

    if (!rows || rows.length === 0) {
      return { processed: 0, succeeded: 0, failed: 0, skipped: false };
    }

    let succeeded = 0;
    let failed = 0;

    for (const row of rows) {
      let payload;
      try {
        payload = typeof row.payload === 'string' ? JSON.parse(row.payload) : row.payload;
      } catch (parseErr) {
        // Poisoned JSON payload — mark error and bump attempt to avoid infinite loop
        await db.run(
          `UPDATE sos_pending SET attempt_count = ?, last_error = ?, updated_at = CURRENT_TIMESTAMP WHERE id = ?`,
          [MAX_RETRY_ATTEMPTS, `MALFORMED_JSON: ${parseErr.message}`, row.id]
        );
        failed++;
        continue;
      }

      const key = row.idempotency_key || payload.idempotency_key;

      try {
        await client.query('BEGIN');

        const insertSql = `
          INSERT INTO sos_requests (
            idempotency_key, user_id, device_id, contact_name, contact_phone,
            latitude, longitude, location_address, status, emergency_type, remarks,
            assigned_team, resolution_notes, created_at, updated_at
          ) VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, CURRENT_TIMESTAMP)
          ON CONFLICT (idempotency_key) DO UPDATE
            SET status = CASE
                  WHEN sos_requests.status = 'RESOLVED' THEN 'RESOLVED'
                  WHEN sos_requests.status = 'DISPATCHED' AND EXCLUDED.status IN ('RECEIVED', 'ACKNOWLEDGED') THEN 'DISPATCHED'
                  WHEN sos_requests.status = 'ACKNOWLEDGED' AND EXCLUDED.status = 'RECEIVED' THEN 'ACKNOWLEDGED'
                  ELSE EXCLUDED.status
                END,
                remarks = COALESCE(NULLIF(EXCLUDED.remarks, ''), sos_requests.remarks),
                assigned_team = COALESCE(NULLIF(EXCLUDED.assigned_team, ''), sos_requests.assigned_team),
                resolution_notes = COALESCE(NULLIF(EXCLUDED.resolution_notes, ''), sos_requests.resolution_notes),
                updated_at = CURRENT_TIMESTAMP
          RETURNING id`;

        const values = [
          key,
          payload.user_id || payload.userId || null,
          payload.device_id,
          payload.contact_name || 'Anonymous User',
          payload.contact_phone,
          payload.latitude || null,
          payload.longitude || null,
          payload.location_address || null,
          payload.status || 'RECEIVED',
          payload.emergency_type || 'GENERAL',
          payload.remarks || '',
          payload.assigned_team || null,
          payload.resolution_notes || null,
          payload.created_at || new Date().toISOString()
        ];

        const insertRes = await client.query(insertSql, values);
        await client.query('COMMIT');

        // Critical durability invariant: Delete from SQLite ONLY after PostgreSQL commit succeeds
        await db.run('DELETE FROM sos_pending WHERE id = ?', [row.id]);
        succeeded++;
      } catch (syncErr) {
        try {
          await client.query('ROLLBACK');
        } catch (_) {}

        const newAttempts = (row.attempt_count || 0) + 1;
        const delaySec = calculateBackoffSeconds(newAttempts);

        await db.run(
          `UPDATE sos_pending
           SET attempt_count = ?,
               last_error = ?,
               next_retry_at = datetime('now', '+' || ? || ' seconds'),
               updated_at = CURRENT_TIMESTAMP
           WHERE id = ?`,
          [newAttempts, syncErr.message.substring(0, 500), delaySec, row.id]
        );
        failed++;
      }
    }

    return { processed: rows.length, succeeded, failed, skipped: false };
  } finally {
    if (client) {
      if (lockAcquired) {
        try {
          await client.query('SELECT pg_advisory_unlock($1)', [SOS_ADVISORY_LOCK_ID]);
        } catch (unlockErr) {
          console.warn('[SOS-SyncWorker] Failed to release advisory lock:', unlockErr.message);
        }
      }
      try {
        client.release();
      } catch (relErr) {
        console.warn('[SOS-SyncWorker] Failed to release client:', relErr.message);
      }
    }
  }
}

/**
 * Continuous worker loop for service execution.
 */
let isRunning = false;
let stopRequested = false;

async function startSyncWorker(options = { intervalMs: 3000 }) {
  if (isRunning) return;
  isRunning = true;
  stopRequested = false;

  console.log('🔄 SOS Outbox Sync Worker started');

  const onSignal = () => {
    console.log('🛑 SOS Outbox Sync Worker stopping gracefully...');
    stopRequested = true;
  };

  process.on('SIGTERM', onSignal);
  process.on('SIGINT', onSignal);

  while (!stopRequested) {
    try {
      const stats = await syncOnce();
      if (stats.succeeded > 0 || stats.failed > 0) {
        console.log(`[SOS-SyncWorker] Batch completed: ${stats.succeeded} synced, ${stats.failed} failed`);
      }
    } catch (cycleErr) {
      console.error('[SOS-SyncWorker] Error in sync cycle:', cycleErr.message);
    }

    if (!stopRequested) {
      await new Promise((r) => setTimeout(r, options.intervalMs || 3000));
    }
  }

  process.removeListener('SIGTERM', onSignal);
  process.removeListener('SIGINT', onSignal);
  isRunning = false;
  console.log('✅ SOS Outbox Sync Worker stopped');
}

function stopSyncWorker() {
  stopRequested = true;
}

if (require.main === module) {
  startSyncWorker().catch((err) => {
    console.error('Fatal SOS Sync Worker error:', err);
    process.exit(1);
  });
}

module.exports = {
  syncOnce,
  startSyncWorker,
  stopSyncWorker,
  calculateBackoffSeconds
};
