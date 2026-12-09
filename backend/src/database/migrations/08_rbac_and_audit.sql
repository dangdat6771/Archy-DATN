-- ============================================================
-- Archy English - Migration 08: RBAC Separation of Duties
-- (Admin vs Khoa Ngoại ngữ / Lecturer), Content Review & Audit Logs
-- ============================================================

-- 1. Bảng AUDIT_LOGS: Ghi nhật ký mọi thao tác nhạy cảm của Admin và Khoa Ngoại ngữ
CREATE TABLE IF NOT EXISTS audit_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    actor_id UUID REFERENCES users(id) ON DELETE SET NULL,
    actor_email VARCHAR(255) NOT NULL DEFAULT '',
    actor_role VARCHAR(32) NOT NULL DEFAULT '',
    action VARCHAR(80) NOT NULL,
    resource_type VARCHAR(50) NOT NULL DEFAULT '',
    resource_id VARCHAR(120) DEFAULT NULL,
    summary TEXT NOT NULL DEFAULT '',
    metadata JSONB NOT NULL DEFAULT '{}'::jsonb,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_audit_logs_created_at ON audit_logs (created_at DESC);
CREATE INDEX IF NOT EXISTS idx_audit_logs_actor ON audit_logs (actor_id, created_at DESC);

-- 2. Mở rộng trạng thái kiểm duyệt (draft -> pending_review -> published | rejected | hidden)
--    và thông tin người kiểm duyệt trên topics, lessons, exercises
ALTER TABLE topics ADD COLUMN IF NOT EXISTS reviewed_by UUID REFERENCES users(id) ON DELETE SET NULL;
ALTER TABLE topics ADD COLUMN IF NOT EXISTS reviewed_at TIMESTAMPTZ DEFAULT NULL;
ALTER TABLE topics ADD COLUMN IF NOT EXISTS review_note TEXT NOT NULL DEFAULT '';

ALTER TABLE lessons ADD COLUMN IF NOT EXISTS created_by UUID REFERENCES users(id) ON DELETE SET NULL;
ALTER TABLE lessons ADD COLUMN IF NOT EXISTS reviewed_by UUID REFERENCES users(id) ON DELETE SET NULL;
ALTER TABLE lessons ADD COLUMN IF NOT EXISTS reviewed_at TIMESTAMPTZ DEFAULT NULL;
ALTER TABLE lessons ADD COLUMN IF NOT EXISTS review_note TEXT NOT NULL DEFAULT '';

ALTER TABLE exercises ADD COLUMN IF NOT EXISTS reviewed_by UUID REFERENCES users(id) ON DELETE SET NULL;
ALTER TABLE exercises ADD COLUMN IF NOT EXISTS reviewed_at TIMESTAMPTZ DEFAULT NULL;
ALTER TABLE exercises ADD COLUMN IF NOT EXISTS review_note TEXT NOT NULL DEFAULT '';

-- Cập nhật CHECK constraint status cho topics, lessons, exercises (an toàn & idempotent)
DO $$
DECLARE
  r RECORD;
BEGIN
  FOR r IN (
    SELECT conname, conrelid::regclass::text AS tbl
    FROM pg_constraint
    WHERE contype = 'c'
      AND conrelid IN ('topics'::regclass, 'lessons'::regclass, 'exercises'::regclass)
      AND pg_get_constraintdef(oid) LIKE '%status%'
  ) LOOP
    EXECUTE format('ALTER TABLE %s DROP CONSTRAINT IF EXISTS %I', r.tbl, r.conname);
  END LOOP;
END $$;

ALTER TABLE topics
  ADD CONSTRAINT chk_topics_status
  CHECK (status IN ('draft', 'pending_review', 'published', 'rejected', 'hidden'));

ALTER TABLE lessons
  ADD CONSTRAINT chk_lessons_status
  CHECK (status IN ('draft', 'pending_review', 'published', 'rejected', 'hidden'));

ALTER TABLE exercises
  ADD CONSTRAINT chk_exercises_status
  CHECK (status IN ('draft', 'pending_review', 'published', 'rejected', 'hidden'));

-- 3. Tài khoản mẫu cho Khoa Ngoại ngữ (role = 'lecturer', MK: Faculty@123)
INSERT INTO users (email, password_hash, display_name, role, status, must_change_password)
VALUES (
    'faculty@archy.edu.vn',
    '$2b$10$wdbxO96m/7qEwAD326pFn.JUxIWHZA9RHY3I2TxZ.a.YIIIPmh0/O',
    'Khoa Ngoại ngữ (Kiểm duyệt)',
    'lecturer',
    'active',
    FALSE
)
ON CONFLICT (email) DO NOTHING;
