-- Migration 09: Bảng nộp bài & chấm điểm Giảng viên cho bài Nói theo tình huống (speaking_situational)

CREATE TABLE IF NOT EXISTS situational_submissions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  exercise_id UUID NOT NULL REFERENCES exercises(id) ON DELETE CASCADE,
  topic_id UUID,
  lesson_id UUID,
  attempt_id UUID,
  audio_url TEXT NOT NULL,
  audio_key TEXT DEFAULT '',
  duration_sec INT NOT NULL DEFAULT 0,
  auto_transcript TEXT DEFAULT '',
  detected_keywords JSONB NOT NULL DEFAULT '[]'::jsonb,
  status TEXT NOT NULL DEFAULT 'pending_grade'
    CHECK (status IN ('pending_grade', 'graded')),
  rubric JSONB NOT NULL DEFAULT '{}'::jsonb,
  overall_score INT,
  passed BOOLEAN NOT NULL DEFAULT FALSE,
  lecturer_feedback TEXT DEFAULT '',
  graded_by UUID REFERENCES users(id) ON DELETE SET NULL,
  graded_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_situational_sub_status_created
  ON situational_submissions (status, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_situational_sub_user_ex
  ON situational_submissions (user_id, exercise_id, created_at DESC);
