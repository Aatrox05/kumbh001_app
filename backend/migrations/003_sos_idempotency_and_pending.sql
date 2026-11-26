-- ==============================================================================
-- PostgreSQL Migration 003: SOS Idempotency, Status Tracking & Outbox Support
-- Target: Production PostgreSQL Cluster (RDS / Supabase / Neon / Self-hosted)
-- ==============================================================================

-- 1. Ensure idempotency key exists with UNIQUE constraint on sos_requests
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'sos_requests' AND column_name = 'idempotency_key'
    ) THEN
        ALTER TABLE sos_requests ADD COLUMN idempotency_key VARCHAR(255) UNIQUE;
    END IF;
END $$;

-- 2. Ensure authority response fields exist
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'sos_requests' AND column_name = 'assigned_team'
    ) THEN
        ALTER TABLE sos_requests ADD COLUMN assigned_team VARCHAR(100);
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'sos_requests' AND column_name = 'resolution_notes'
    ) THEN
        ALTER TABLE sos_requests ADD COLUMN resolution_notes TEXT;
    END IF;
END $$;

-- 3. Create unique index for fast idempotency lookups and deduplication
CREATE UNIQUE INDEX IF NOT EXISTS idx_sos_requests_idempotency_key ON sos_requests(idempotency_key);
CREATE INDEX IF NOT EXISTS idx_sos_requests_status_created ON sos_requests(status, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_sos_requests_device_created ON sos_requests(device_id, created_at DESC);
