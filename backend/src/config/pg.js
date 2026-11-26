// PostgreSQL connection wrapper for the authoritative SOS data access layer.
// Configuration is parsed from environment variables (DATABASE_URL or PGHOST/PGUSER/etc.)
//
// In production, TLS verification is strictly enforced with certificates.
// The pool is created lazily or set explicitly via setPool().

const { Pool } = require('pg');
const fs = require('fs');

let pool = null;
let poolInitialized = false;

function buildPoolConfig() {
  const isProduction = process.env.NODE_ENV === 'production';
  const databaseUrl = process.env.DATABASE_URL;

  let config = {};

  if (databaseUrl) {
    config.connectionString = databaseUrl;
  } else if (process.env.PGHOST || process.env.POSTGRES_HOST) {
    config = {
      host: process.env.POSTGRES_HOST || process.env.PGHOST,
      port: parseInt(process.env.POSTGRES_PORT || process.env.PGPORT || '5432', 10),
      user: process.env.POSTGRES_USER || process.env.PGUSER,
      password: process.env.POSTGRES_PASSWORD || process.env.PGPASSWORD,
      database: process.env.POSTGRES_DB || process.env.PGDATABASE,
    };
  } else {
    // No PostgreSQL configured
    return null;
  }

  // Connection pool tuning for high availability and low latency
  config.max = parseInt(process.env.PG_POOL_MAX || '10', 10);
  config.idleTimeoutMillis = parseInt(process.env.PG_IDLE_TIMEOUT || '30000', 10);
  config.connectionTimeoutMillis = parseInt(process.env.PG_CONNECT_TIMEOUT || '4000', 10);

  // TLS / SSL configuration
  const sslMode = process.env.PGSSLMODE || (process.env.PGSSL === 'true' ? 'require' : null);
  if (isProduction || sslMode) {
    const sslConfig = {
      rejectUnauthorized: true, // Never disable certificate validation in production
    };

    if (process.env.PG_CA_CERT) {
      if (fs.existsSync(process.env.PG_CA_CERT)) {
        sslConfig.ca = fs.readFileSync(process.env.PG_CA_CERT).toString();
      } else {
        sslConfig.ca = process.env.PG_CA_CERT;
      }
    }
    config.ssl = sslConfig;
  }

  return config;
}

function getPool() {
  if (!poolInitialized) {
    const config = buildPoolConfig();
    if (config) {
      pool = new Pool(config);
      pool.on('error', (err) => {
        console.error('Unexpected idle PostgreSQL client error:', err.message);
      });
    }
    poolInitialized = true;
  }
  return pool;
}

function setPool(customPool) {
  pool = customPool;
  poolInitialized = true;
}

function resetPool() {
  if (pool && typeof pool.end === 'function') {
    pool.end().catch(() => {});
  }
  pool = null;
  poolInitialized = false;
}

/**
 * Distinguishes transient connectivity / availability errors from permanent SQL/schema errors.
 * Transient errors warrant falling back to local SQLite queue during emergency SOS.
 */
function isTransientPgError(err) {
  if (!err) return false;
  if (err.isConnectionError) return true;

  const code = err.code || '';
  const message = (err.message || '').toLowerCase();

  // PostgreSQL Class 08 — Connection Exception
  // Class 57 — Operator Intervention (admin shutdown, crash shutdown)
  // Class 53 — Insufficient Resources
  const transientCodes = [
    '08000', '08003', '08006', '08001', '08004', '08007',
    '57P01', '57P02', '57P03', // admin_shutdown, crash_shutdown, cannot_connect_now
    '53300', // too_many_connections
    'ECONNREFUSED', 'ETIMEDOUT', 'ENOTFOUND', 'EAI_AGAIN', 'ECONNRESET', 'EPIPE'
  ];

  if (transientCodes.includes(code)) return true;

  if (
    message.includes('timeout') ||
    message.includes('connection refused') ||
    message.includes('connection terminated') ||
    message.includes('could not connect to server') ||
    message.includes('client has encountered a connection error') ||
    message.includes('server closed the connection')
  ) {
    return true;
  }

  return false;
}

/**
 * Safely executes a function with a pooled client, guaranteeing client release in finally block.
 * Handles client acquisition failures gracefully.
 */
async function withClient(fn) {
  const currentPool = getPool();
  if (!currentPool) return null;

  let client;
  try {
    client = await currentPool.connect();
  } catch (connErr) {
    connErr.isConnectionError = true;
    throw connErr;
  }

  try {
    return await fn(client);
  } finally {
    if (client && typeof client.release === 'function') {
      try {
        client.release();
      } catch (relErr) {
        console.error('Error releasing PostgreSQL client:', relErr.message);
      }
    }
  }
}

/**
 * Executes a function inside a PostgreSQL transaction.
 * Manages BEGIN, COMMIT, and safe ROLLBACK (preventing rollback failure from masking primary error).
 */
async function withTransaction(fn) {
  return await withClient(async (client) => {
    await client.query('BEGIN');
    try {
      const result = await fn(client);
      await client.query('COMMIT');
      return result;
    } catch (err) {
      try {
        await client.query('ROLLBACK');
      } catch (rollbackErr) {
        console.error('PostgreSQL rollback failed:', rollbackErr.message);
        err.rollbackError = rollbackErr;
      }
      throw err;
    }
  });
}

module.exports = {
  getPool,
  setPool,
  resetPool,
  isTransientPgError,
  withClient,
  withTransaction
};
