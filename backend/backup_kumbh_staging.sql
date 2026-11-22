-- SIMHASTHA NASHIK KUMBH MELA DISASTER RECOVERY BACKUP
-- TIMESTAMP: 2026-11-22T12:41:11.128Z
-- SOURCE DATABASE: kumbh_staging
SET statement_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;


-- DDL MIGRATIONS
-- PostgreSQL Production Schema Migration Script for Nashik Kumbh Mela System
-- Execution Target: AWS RDS / Neon / Supabase / CockroachDB

CREATE TABLE IF NOT EXISTS users (
    id SERIAL PRIMARY KEY,
    username VARCHAR(100) UNIQUE NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    role VARCHAR(50) NOT NULL DEFAULT 'PUBLIC',
    name VARCHAR(150) NOT NULL,
    phone VARCHAR(20),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS places (
    id SERIAL PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    category VARCHAR(100) NOT NULL,
    description TEXT,
    latitude DOUBLE PRECISION NOT NULL,
    longitude DOUBLE PRECISION NOT NULL,
    address TEXT,
    opening_hours VARCHAR(100),
    image_url TEXT,
    crowd_level VARCHAR(50) DEFAULT 'LOW',
    is_verified INTEGER DEFAULT 1,
    version INTEGER DEFAULT 1,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS events (
    id SERIAL PRIMARY KEY,
    title VARCHAR(255) NOT NULL,
    category VARCHAR(100) NOT NULL,
    description TEXT,
    start_time TIMESTAMP WITH TIME ZONE NOT NULL,
    end_time TIMESTAMP WITH TIME ZONE NOT NULL,
    location_name VARCHAR(255) NOT NULL,
    latitude DOUBLE PRECISION,
    longitude DOUBLE PRECISION,
    organizer VARCHAR(255),
    is_verified INTEGER DEFAULT 1,
    version INTEGER DEFAULT 1,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS announcements (
    id SERIAL PRIMARY KEY,
    title VARCHAR(255) NOT NULL,
    content TEXT NOT NULL,
    priority VARCHAR(50) DEFAULT 'NORMAL',
    category VARCHAR(100) DEFAULT 'GENERAL',
    target_group VARCHAR(100) DEFAULT 'ALL',
    published_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    expires_at TIMESTAMP WITH TIME ZONE,
    created_by INTEGER REFERENCES users(id),
    source_name VARCHAR(255) DEFAULT 'Kumbh Disaster Control Command',
    version INTEGER DEFAULT 1,
    status VARCHAR(50) DEFAULT 'PUBLISHED'
);

CREATE TABLE IF NOT EXISTS sync_changes (
    version BIGSERIAL PRIMARY KEY,
    entity_type VARCHAR(100) NOT NULL,
    entity_id INTEGER NOT NULL,
    action VARCHAR(50) NOT NULL,
    payload JSONB,
    timestamp TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS external_sources (
    id SERIAL PRIMARY KEY,
    source_url TEXT NOT NULL,
    source_name VARCHAR(255) NOT NULL,
    trust_category VARCHAR(100) NOT NULL,
    content_hash VARCHAR(64),
    fetched_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    last_verified_at TIMESTAMP WITH TIME ZONE,
    provenance_metadata JSONB,
    verification_status VARCHAR(50) DEFAULT 'PENDING_HUMAN_APPROVAL'
);

CREATE TABLE IF NOT EXISTS sos_requests (
    id SERIAL PRIMARY KEY,
    user_id INTEGER REFERENCES users(id),
    device_id VARCHAR(255) NOT NULL,
    contact_name VARCHAR(150),
    contact_phone VARCHAR(20) NOT NULL,
    latitude DOUBLE PRECISION,
    longitude DOUBLE PRECISION,
    location_address TEXT,
    status VARCHAR(50) DEFAULT 'CREATED',
    emergency_type VARCHAR(50) NOT NULL DEFAULT 'GENERAL',
    remarks TEXT,
    assigned_to_user_id INTEGER REFERENCES users(id),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS device_tokens (
    id SERIAL PRIMARY KEY,
    user_id INTEGER REFERENCES users(id),
    token TEXT UNIQUE NOT NULL,
    platform VARCHAR(20) DEFAULT 'ANDROID',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS parking_facilities (
    id SERIAL PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    location_name VARCHAR(255) NOT NULL,
    latitude DOUBLE PRECISION NOT NULL,
    longitude DOUBLE PRECISION NOT NULL,
    total_capacity INTEGER NOT NULL,
    live_available_spaces INTEGER,
    availability_status VARCHAR(50) DEFAULT 'LIVE_UNAVAILABLE',
    vehicle_type VARCHAR(50) DEFAULT 'ALL',
    operating_hours VARCHAR(100) DEFAULT '24/7',
    is_accessible INTEGER DEFAULT 1,
    source_name VARCHAR(255) DEFAULT 'Nashik Municipal Transport',
    is_verified INTEGER DEFAULT 1,
    version INTEGER DEFAULT 1,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS lost_found_reports (
    id SERIAL PRIMARY KEY,
    user_id INTEGER REFERENCES users(id),
    client_reference_id VARCHAR(100) UNIQUE,
    report_type VARCHAR(50) NOT NULL,
    person_or_item_name VARCHAR(255) NOT NULL,
    description TEXT,
    age INTEGER,
    gender VARCHAR(20),
    last_seen_location VARCHAR(255),
    contact_phone VARCHAR(50) NOT NULL,
    status VARCHAR(50) DEFAULT 'PENDING_REVIEW',
    image_url TEXT,
    is_synced INTEGER DEFAULT 1,
    moderated_by INTEGER REFERENCES users(id),
    moderated_at TIMESTAMP WITH TIME ZONE,
    moderation_notes TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_lost_found_status ON lost_found_reports(status, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_lost_found_client_ref ON lost_found_reports(client_reference_id);

-- Indexing Strategy for High-Performance Queries & Incremental Sync
CREATE INDEX IF NOT EXISTS idx_sync_changes_version ON sync_changes(version);
CREATE INDEX IF NOT EXISTS idx_announcements_status_priority ON announcements(status, priority, published_at DESC);
CREATE INDEX IF NOT EXISTS idx_sos_requests_status ON sos_requests(status, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_places_category ON places(category);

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


-- TABLE DATA: sos_requests (23 rows)
INSERT INTO sos_requests (id, user_id, device_id, contact_name, contact_phone, latitude, longitude, location_address, status, emergency_type, remarks, assigned_to_user_id, created_at, updated_at, idempotency_key, assigned_team, resolution_notes) VALUES (368, NULL, 'dev_t1_a_1795351245067_0', 'Anonymous User', '+919876500001', NULL, NULL, NULL, 'RECEIVED', 'GENERAL', '', NULL, '2026-11-22T12:40:46.011Z', '2026-11-22T12:40:46.011Z', 'key_t1_a_1795351245067_0', NULL, NULL) ON CONFLICT DO NOTHING;
INSERT INTO sos_requests (id, user_id, device_id, contact_name, contact_phone, latitude, longitude, location_address, status, emergency_type, remarks, assigned_to_user_id, created_at, updated_at, idempotency_key, assigned_team, resolution_notes) VALUES (369, NULL, 'dev_t1_a_1795351245067_1', 'Anonymous User', '+919876500001', NULL, NULL, NULL, 'RECEIVED', 'GENERAL', '', NULL, '2026-11-22T12:40:46.116Z', '2026-11-22T12:40:46.116Z', 'key_t1_a_1795351245067_1', NULL, NULL) ON CONFLICT DO NOTHING;
INSERT INTO sos_requests (id, user_id, device_id, contact_name, contact_phone, latitude, longitude, location_address, status, emergency_type, remarks, assigned_to_user_id, created_at, updated_at, idempotency_key, assigned_team, resolution_notes) VALUES (370, NULL, 'dev_t1_a_1795351245067_2', 'Anonymous User', '+919876500001', NULL, NULL, NULL, 'RECEIVED', 'GENERAL', '', NULL, '2026-11-22T12:40:46.138Z', '2026-11-22T12:40:46.138Z', 'key_t1_a_1795351245067_2', NULL, NULL) ON CONFLICT DO NOTHING;
INSERT INTO sos_requests (id, user_id, device_id, contact_name, contact_phone, latitude, longitude, location_address, status, emergency_type, remarks, assigned_to_user_id, created_at, updated_at, idempotency_key, assigned_team, resolution_notes) VALUES (371, NULL, 'dev_t1_a_1795351245067_3', 'Anonymous User', '+919876500001', NULL, NULL, NULL, 'RECEIVED', 'GENERAL', '', NULL, '2026-11-22T12:40:46.162Z', '2026-11-22T12:40:46.162Z', 'key_t1_a_1795351245067_3', NULL, NULL) ON CONFLICT DO NOTHING;
INSERT INTO sos_requests (id, user_id, device_id, contact_name, contact_phone, latitude, longitude, location_address, status, emergency_type, remarks, assigned_to_user_id, created_at, updated_at, idempotency_key, assigned_team, resolution_notes) VALUES (372, NULL, 'dev_t1_a_1795351245067_4', 'Anonymous User', '+919876500001', NULL, NULL, NULL, 'RECEIVED', 'GENERAL', '', NULL, '2026-11-22T12:40:46.179Z', '2026-11-22T12:40:46.179Z', 'key_t1_a_1795351245067_4', NULL, NULL) ON CONFLICT DO NOTHING;
INSERT INTO sos_requests (id, user_id, device_id, contact_name, contact_phone, latitude, longitude, location_address, status, emergency_type, remarks, assigned_to_user_id, created_at, updated_at, idempotency_key, assigned_team, resolution_notes) VALUES (373, NULL, 'dev_t1_a_1795351245067_5', 'Anonymous User', '+919876500001', NULL, NULL, NULL, 'RECEIVED', 'GENERAL', '', NULL, '2026-11-22T12:40:46.198Z', '2026-11-22T12:40:46.198Z', 'key_t1_a_1795351245067_5', NULL, NULL) ON CONFLICT DO NOTHING;
INSERT INTO sos_requests (id, user_id, device_id, contact_name, contact_phone, latitude, longitude, location_address, status, emergency_type, remarks, assigned_to_user_id, created_at, updated_at, idempotency_key, assigned_team, resolution_notes) VALUES (374, NULL, 'dev_t1_b_1795351245067_0', 'Anonymous User', '+919876500002', NULL, NULL, NULL, 'RECEIVED', 'GENERAL', '', NULL, '2026-11-22T12:40:46.383Z', '2026-11-22T12:40:46.383Z', 'key_t1_b_1795351245067_0', NULL, NULL) ON CONFLICT DO NOTHING;
INSERT INTO sos_requests (id, user_id, device_id, contact_name, contact_phone, latitude, longitude, location_address, status, emergency_type, remarks, assigned_to_user_id, created_at, updated_at, idempotency_key, assigned_team, resolution_notes) VALUES (375, NULL, 'dev_t1_b_1795351245067_1', 'Anonymous User', '+919876500002', NULL, NULL, NULL, 'RECEIVED', 'GENERAL', '', NULL, '2026-11-22T12:40:46.430Z', '2026-11-22T12:40:46.430Z', 'key_t1_b_1795351245067_1', NULL, NULL) ON CONFLICT DO NOTHING;
INSERT INTO sos_requests (id, user_id, device_id, contact_name, contact_phone, latitude, longitude, location_address, status, emergency_type, remarks, assigned_to_user_id, created_at, updated_at, idempotency_key, assigned_team, resolution_notes) VALUES (376, NULL, 'dev_t1_b_1795351245067_2', 'Anonymous User', '+919876500002', NULL, NULL, NULL, 'RECEIVED', 'GENERAL', '', NULL, '2026-11-22T12:40:46.445Z', '2026-11-22T12:40:46.445Z', 'key_t1_b_1795351245067_2', NULL, NULL) ON CONFLICT DO NOTHING;
INSERT INTO sos_requests (id, user_id, device_id, contact_name, contact_phone, latitude, longitude, location_address, status, emergency_type, remarks, assigned_to_user_id, created_at, updated_at, idempotency_key, assigned_team, resolution_notes) VALUES (377, NULL, 'dev_t1_b_1795351245067_3', 'Anonymous User', '+919876500002', NULL, NULL, NULL, 'RECEIVED', 'GENERAL', '', NULL, '2026-11-22T12:40:46.461Z', '2026-11-22T12:40:46.461Z', 'key_t1_b_1795351245067_3', NULL, NULL) ON CONFLICT DO NOTHING;
INSERT INTO sos_requests (id, user_id, device_id, contact_name, contact_phone, latitude, longitude, location_address, status, emergency_type, remarks, assigned_to_user_id, created_at, updated_at, idempotency_key, assigned_team, resolution_notes) VALUES (378, NULL, 'dev_degraded_0', 'Anonymous User', '+919876500099', NULL, NULL, NULL, 'RECEIVED', 'GENERAL', '', NULL, '2026-11-22T12:40:48.000Z', '2026-11-22T12:40:48.000Z', 'key_degraded_0', NULL, NULL) ON CONFLICT DO NOTHING;
INSERT INTO sos_requests (id, user_id, device_id, contact_name, contact_phone, latitude, longitude, location_address, status, emergency_type, remarks, assigned_to_user_id, created_at, updated_at, idempotency_key, assigned_team, resolution_notes) VALUES (379, NULL, 'dev_degraded_1', 'Anonymous User', '+919876500099', NULL, NULL, NULL, 'RECEIVED', 'GENERAL', '', NULL, '2026-11-22T12:40:48.038Z', '2026-11-22T12:40:48.038Z', 'key_degraded_1', NULL, NULL) ON CONFLICT DO NOTHING;
INSERT INTO sos_requests (id, user_id, device_id, contact_name, contact_phone, latitude, longitude, location_address, status, emergency_type, remarks, assigned_to_user_id, created_at, updated_at, idempotency_key, assigned_team, resolution_notes) VALUES (380, NULL, 'dev_degraded_2', 'Anonymous User', '+919876500099', NULL, NULL, NULL, 'RECEIVED', 'GENERAL', '', NULL, '2026-11-22T12:40:48.129Z', '2026-11-22T12:40:48.129Z', 'key_degraded_2', NULL, NULL) ON CONFLICT DO NOTHING;
INSERT INTO sos_requests (id, user_id, device_id, contact_name, contact_phone, latitude, longitude, location_address, status, emergency_type, remarks, assigned_to_user_id, created_at, updated_at, idempotency_key, assigned_team, resolution_notes) VALUES (381, NULL, 'dev_degraded_3', 'Anonymous User', '+919876500099', NULL, NULL, NULL, 'RECEIVED', 'GENERAL', '', NULL, '2026-11-22T12:40:48.355Z', '2026-11-22T12:40:48.355Z', 'key_degraded_3', NULL, NULL) ON CONFLICT DO NOTHING;
INSERT INTO sos_requests (id, user_id, device_id, contact_name, contact_phone, latitude, longitude, location_address, status, emergency_type, remarks, assigned_to_user_id, created_at, updated_at, idempotency_key, assigned_team, resolution_notes) VALUES (382, NULL, 'dev_degraded_4', 'Anonymous User', '+919876500099', NULL, NULL, NULL, 'RECEIVED', 'GENERAL', '', NULL, '2026-11-22T12:40:48.437Z', '2026-11-22T12:40:48.437Z', 'key_degraded_4', NULL, NULL) ON CONFLICT DO NOTHING;
INSERT INTO sos_requests (id, user_id, device_id, contact_name, contact_phone, latitude, longitude, location_address, status, emergency_type, remarks, assigned_to_user_id, created_at, updated_at, idempotency_key, assigned_team, resolution_notes) VALUES (383, NULL, 'dev_degraded_5', 'Anonymous User', '+919876500099', NULL, NULL, NULL, 'RECEIVED', 'GENERAL', '', NULL, '2026-11-22T12:40:48.454Z', '2026-11-22T12:40:48.454Z', 'key_degraded_5', NULL, NULL) ON CONFLICT DO NOTHING;
INSERT INTO sos_requests (id, user_id, device_id, contact_name, contact_phone, latitude, longitude, location_address, status, emergency_type, remarks, assigned_to_user_id, created_at, updated_at, idempotency_key, assigned_team, resolution_notes) VALUES (384, NULL, 'dev_degraded_6', 'Anonymous User', '+919876500099', NULL, NULL, NULL, 'RECEIVED', 'GENERAL', '', NULL, '2026-11-22T12:40:48.519Z', '2026-11-22T12:40:48.519Z', 'key_degraded_6', NULL, NULL) ON CONFLICT DO NOTHING;
INSERT INTO sos_requests (id, user_id, device_id, contact_name, contact_phone, latitude, longitude, location_address, status, emergency_type, remarks, assigned_to_user_id, created_at, updated_at, idempotency_key, assigned_team, resolution_notes) VALUES (385, NULL, 'dev_degraded_7', 'Anonymous User', '+919876500099', NULL, NULL, NULL, 'RECEIVED', 'GENERAL', '', NULL, '2026-11-22T12:40:48.763Z', '2026-11-22T12:40:48.763Z', 'key_degraded_7', NULL, NULL) ON CONFLICT DO NOTHING;
INSERT INTO sos_requests (id, user_id, device_id, contact_name, contact_phone, latitude, longitude, location_address, status, emergency_type, remarks, assigned_to_user_id, created_at, updated_at, idempotency_key, assigned_team, resolution_notes) VALUES (386, NULL, 'dev_degraded_8', 'Anonymous User', '+919876500099', NULL, NULL, NULL, 'RECEIVED', 'GENERAL', '', NULL, '2026-11-22T12:40:48.802Z', '2026-11-22T12:40:48.802Z', 'key_degraded_8', NULL, NULL) ON CONFLICT DO NOTHING;
INSERT INTO sos_requests (id, user_id, device_id, contact_name, contact_phone, latitude, longitude, location_address, status, emergency_type, remarks, assigned_to_user_id, created_at, updated_at, idempotency_key, assigned_team, resolution_notes) VALUES (387, NULL, 'dev_degraded_9', 'Anonymous User', '+919876500099', NULL, NULL, NULL, 'RECEIVED', 'GENERAL', '', NULL, '2026-11-22T12:40:48.915Z', '2026-11-22T12:40:48.915Z', 'key_degraded_9', NULL, NULL) ON CONFLICT DO NOTHING;
INSERT INTO sos_requests (id, user_id, device_id, contact_name, contact_phone, latitude, longitude, location_address, status, emergency_type, remarks, assigned_to_user_id, created_at, updated_at, idempotency_key, assigned_team, resolution_notes) VALUES (388, NULL, 'dev_recovered_1', 'Anonymous User', '+919876500111', NULL, NULL, NULL, 'RECEIVED', 'GENERAL', '', NULL, '2026-11-22T12:40:52.917Z', '2026-11-22T12:40:52.917Z', 'key_recovered_1', NULL, NULL) ON CONFLICT DO NOTHING;
INSERT INTO sos_requests (id, user_id, device_id, contact_name, contact_phone, latitude, longitude, location_address, status, emergency_type, remarks, assigned_to_user_id, created_at, updated_at, idempotency_key, assigned_team, resolution_notes) VALUES (389, NULL, 'dev_post_restart', 'Anonymous User', '+919876500111', NULL, NULL, NULL, 'RECEIVED', 'GENERAL', '', NULL, '2026-11-22T12:41:00.620Z', '2026-11-22T12:41:00.620Z', 'key_post_restart', NULL, NULL) ON CONFLICT DO NOTHING;
INSERT INTO sos_requests (id, user_id, device_id, contact_name, contact_phone, latitude, longitude, location_address, status, emergency_type, remarks, assigned_to_user_id, created_at, updated_at, idempotency_key, assigned_team, resolution_notes) VALUES (390, NULL, 'device_node_a_99', 'Devotee Ramesh', '+919876543210', 20.0077, 73.7911, NULL, 'RESOLVED', 'MEDICAL', 'Chest discomfort near Ramkund', NULL, '2026-11-22T07:11:03.000Z', '2026-11-22T12:41:11.123Z', 'sos_cross_node_1795351263095', 'Ambulance Unit 4 - Ramkund Quick Response', 'Patient stabilized and transported to Civil Hospital Nashik.') ON CONFLICT DO NOTHING;
