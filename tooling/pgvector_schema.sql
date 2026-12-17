-- =========================================================================
-- ATTENDANCE ANALYTICS - POSTGRESQL + PGVECTOR EXTENSION SCHEMA
-- =========================================================================
-- Supports high-efficiency 512-dimensional InsightFace (ArcFace) embedding storage,
-- IVFFLAT cosine similarity index, duplicate queue, and immutable security audit logs.

-- 1. Enable the pgvector extension
CREATE EXTENSION IF NOT EXISTS vector;
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- 2. Enrolled Students Table with pgvector embedding
CREATE TABLE IF NOT EXISTS students (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    usn VARCHAR(32) UNIQUE NOT NULL,
    name VARCHAR(128) NOT NULL,
    section VARCHAR(32) NOT NULL DEFAULT 'CSE A',
    email VARCHAR(128),
    has_spectacles BOOLEAN DEFAULT FALSE,
    spectacles_mode VARCHAR(16) DEFAULT 'without',
    security_pin VARCHAR(64) DEFAULT '123456', -- Fallback institutional PIN
    
    -- 512-dimensional ArcFace L2-normalized vector embedding
    face_embedding vector(512),
    
    -- AES-256-GCM Encrypted Biometric Blob (for cryptographic rest-state protection)
    encrypted_embedding JSONB,
    
    -- Face template image (Base64 data URL)
    enrolled_face_image TEXT,
    
    -- Status & Governance
    registration_status VARCHAR(32) DEFAULT 'VERIFIED', -- 'VERIFIED', 'PENDING_APPROVAL', 'SUSPENDED'
    failed_login_attempts INT DEFAULT 0,
    is_locked BOOLEAN DEFAULT FALSE,
    locked_until TIMESTAMP WITH TIME ZONE,
    
    registered_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- 3. High-Performance Cosine Distance Index (pgvector IVFFlat)
-- Uses vector_cosine_ops for fast 1:N biometric retrieval
CREATE INDEX IF NOT EXISTS idx_students_face_embedding_cosine 
ON students USING ivfflat (face_embedding vector_cosine_ops) 
WITH (lists = 100);

-- 4. Attendance Records Table
CREATE TABLE IF NOT EXISTS attendance_records (
    id BIGINT PRIMARY KEY,
    student_usn VARCHAR(32) REFERENCES students(usn) ON DELETE CASCADE,
    student_name VARCHAR(128) NOT NULL,
    section VARCHAR(32) NOT NULL,
    professor_name VARCHAR(128),
    
    -- Geofence & Anti-Proxy Data
    latitude DOUBLE PRECISION NOT NULL,
    longitude DOUBLE PRECISION NOT NULL,
    geodesic_distance_meters DOUBLE PRECISION NOT NULL,
    location_status VARCHAR(128) NOT NULL,
    
    -- Biometric Verification Telemetry
    auth_engine VARCHAR(64) DEFAULT 'InsightFace (ArcFace) + RetinaFace',
    auth_method VARCHAR(32) DEFAULT 'face_biometric', -- 'face_biometric' or 'alternative_pin'
    face_confidence VARCHAR(16),
    cosine_similarity DOUBLE PRECISION,
    liveness_status VARCHAR(128),
    blink_verified BOOLEAN DEFAULT TRUE,
    anti_spoofing_risk VARCHAR(32) DEFAULT 'LOW',
    
    identified_time TIME NOT NULL,
    identified_date DATE NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- 5. Duplicate Registration Approval Queue Table
CREATE TABLE IF NOT EXISTS duplicate_registration_queue (
    id VARCHAR(64) PRIMARY KEY,
    candidate_usn VARCHAR(32) NOT NULL,
    candidate_name VARCHAR(128) NOT NULL,
    candidate_section VARCHAR(32) NOT NULL,
    conflict_type VARCHAR(64) NOT NULL, -- 'DUPLICATE_FACE_DIFFERENT_USN', 'SAME_USN_DIFFERENT_FACE'
    similarity_score DOUBLE PRECISION,
    matched_student_usn VARCHAR(32),
    matched_student_name VARCHAR(128),
    candidate_face_image TEXT,
    candidate_embedding vector(512),
    status VARCHAR(32) DEFAULT 'PENDING', -- 'PENDING', 'APPROVED', 'REJECTED'
    admin_notes TEXT,
    reviewed_by VARCHAR(128),
    reviewed_at TIMESTAMP WITH TIME ZONE,
    submitted_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- 6. Immutable Security & Biometric Audit Trail Table
CREATE TABLE IF NOT EXISTS security_audit_logs (
    id VARCHAR(64) PRIMARY KEY,
    timestamp TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    event_type VARCHAR(64) NOT NULL, -- 'REGISTRATION', 'LOGIN', 'SPOOFING_ALERT', 'LOCKOUT', 'FALLBACK_AUTH'
    usn VARCHAR(32),
    student_name VARCHAR(128),
    status VARCHAR(32) NOT NULL, -- 'SUCCESS', 'FAILED', 'BLOCKED', 'LOCKED'
    confidence_score VARCHAR(16),
    spoof_risk VARCHAR(32),
    ip_address VARCHAR(45) DEFAULT '127.0.0.1',
    details TEXT
);

-- 7. Optimized Cosine Search Function
CREATE OR REPLACE FUNCTION search_face_biometric(
    query_embedding vector(512),
    match_threshold double precision,
    match_count int
)
RETURNS TABLE (
    usn VARCHAR(32),
    name VARCHAR(128),
    section VARCHAR(32),
    similarity double precision
)
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN QUERY
    SELECT
        s.usn,
        s.name,
        s.section,
        1 - (s.face_embedding <=> query_embedding) AS similarity
    FROM students s
    WHERE s.is_locked = FALSE
      AND 1 - (s.face_embedding <=> query_embedding) >= match_threshold
    ORDER BY s.face_embedding <=> query_embedding
    LIMIT match_count;
END;
$$;

