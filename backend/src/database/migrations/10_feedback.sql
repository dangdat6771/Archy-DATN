-- Migration 10: Student Feedback & System Improvement Reports
-- Cho phép sinh viên gửi phản hồi lỗi, góp ý giao diện/học liệu, đề xuất cải tiến lên Admin/Giảng viên

CREATE TABLE IF NOT EXISTS student_feedbacks (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  category VARCHAR(30) NOT NULL DEFAULT 'bug'
    CHECK (category IN ('bug', 'ux', 'content', 'feature')),
  rating SMALLINT NULL CHECK (rating IS NULL OR (rating >= 1 AND rating <= 5)),
  title VARCHAR(160) NOT NULL,
  content TEXT NOT NULL,
  screen_context VARCHAR(160) NOT NULL DEFAULT '',
  screenshot_url TEXT NOT NULL DEFAULT '',
  status VARCHAR(20) NOT NULL DEFAULT 'new'
    CHECK (status IN ('new', 'in_review', 'resolved', 'dismissed')),
  admin_reply TEXT NOT NULL DEFAULT '',
  resolved_by UUID NULL REFERENCES users(id) ON DELETE SET NULL,
  resolved_at TIMESTAMPTZ NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_student_feedbacks_user ON student_feedbacks(user_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_student_feedbacks_status ON student_feedbacks(status, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_student_feedbacks_category ON student_feedbacks(category);
