-- ============================================================
-- Archy English - Migration 06: Attempt Sessions, Draft Resume,
-- Speaking Takes & Anti-Preview Challenge Questions
-- ============================================================

-- 1. Mở rộng bảng attempts cho vòng đời: in_progress -> completed | abandoned
ALTER TABLE attempts ALTER COLUMN exercise_id DROP NOT NULL;
ALTER TABLE attempts ALTER COLUMN topic_id DROP NOT NULL;
ALTER TABLE attempts ALTER COLUMN submitted_at DROP NOT NULL;
ALTER TABLE attempts ALTER COLUMN submitted_at DROP DEFAULT;

ALTER TABLE attempts ADD COLUMN IF NOT EXISTS client_attempt_id VARCHAR(120);
ALTER TABLE attempts ADD COLUMN IF NOT EXISTS context VARCHAR(32) NOT NULL DEFAULT 'free';
ALTER TABLE attempts ADD COLUMN IF NOT EXISTS pathway_stage_id UUID REFERENCES pathway_stages(id) ON DELETE CASCADE;
ALTER TABLE attempts ADD COLUMN IF NOT EXISTS pathway_lesson_id UUID REFERENCES pathway_lessons(id) ON DELETE CASCADE;
ALTER TABLE attempts ADD COLUMN IF NOT EXISTS content_snapshot JSONB DEFAULT NULL;
ALTER TABLE attempts ADD COLUMN IF NOT EXISTS current_index INT NOT NULL DEFAULT 0;
ALTER TABLE attempts ADD COLUMN IF NOT EXISTS total_items INT NOT NULL DEFAULT 0;
ALTER TABLE attempts ADD COLUMN IF NOT EXISTS answered_count INT NOT NULL DEFAULT 0;
ALTER TABLE attempts ADD COLUMN IF NOT EXISTS is_complete BOOLEAN NOT NULL DEFAULT FALSE;
ALTER TABLE attempts ADD COLUMN IF NOT EXISTS counts_as_attempt BOOLEAN NOT NULL DEFAULT FALSE;
ALTER TABLE attempts ADD COLUMN IF NOT EXISTS started_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP;
ALTER TABLE attempts ADD COLUMN IF NOT EXISTS last_activity_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP;
ALTER TABLE attempts ADD COLUMN IF NOT EXISTS expires_at TIMESTAMPTZ DEFAULT NULL;
ALTER TABLE attempts ADD COLUMN IF NOT EXISTS deadline_at TIMESTAMPTZ DEFAULT NULL;
ALTER TABLE attempts ADD COLUMN IF NOT EXISTS abandoned_at TIMESTAMPTZ DEFAULT NULL;
ALTER TABLE attempts ADD COLUMN IF NOT EXISTS abandon_reason VARCHAR(32) DEFAULT NULL;

-- Dữ liệu cũ giữ nguyên status = 'completed' và is_complete = TRUE
UPDATE attempts
SET
  started_at = COALESCE(started_at, submitted_at, CURRENT_TIMESTAMP),
  last_activity_at = COALESCE(last_activity_at, submitted_at, CURRENT_TIMESTAMP),
  is_complete = TRUE,
  counts_as_attempt = TRUE
WHERE status = 'completed' AND is_complete = FALSE;

-- Ràng buộc status và context (idempotent)
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conname = 'chk_attempts_status'
  ) THEN
    ALTER TABLE attempts
      ADD CONSTRAINT chk_attempts_status
      CHECK (status IN ('in_progress', 'completed', 'abandoned'));
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conname = 'chk_attempts_context'
  ) THEN
    ALTER TABLE attempts
      ADD CONSTRAINT chk_attempts_context
      CHECK (context IN ('free', 'pathway_stage', 'challenge', 'placement'));
  END IF;
END $$;

CREATE UNIQUE INDEX IF NOT EXISTS uq_attempts_user_client_id
  ON attempts (user_id, client_attempt_id)
  WHERE client_attempt_id IS NOT NULL;

CREATE INDEX IF NOT EXISTS idx_attempts_user_status_activity
  ON attempts (user_id, status, last_activity_at DESC);

CREATE INDEX IF NOT EXISTS idx_attempts_challenge_window
  ON attempts (user_id, pathway_lesson_id, started_at DESC)
  WHERE context = 'challenge' AND counts_as_attempt = TRUE;

-- Mỗi bài tự chọn / mỗi chặng lộ trình (theo kỹ năng) / mỗi bài thi vượt chỉ có tối đa 1 lượt đang mở
CREATE UNIQUE INDEX IF NOT EXISTS uq_attempts_open_free
  ON attempts (user_id, exercise_id)
  WHERE status = 'in_progress' AND context = 'free' AND exercise_id IS NOT NULL;

CREATE UNIQUE INDEX IF NOT EXISTS uq_attempts_open_pathway_stage
  ON attempts (user_id, pathway_stage_id, skill)
  WHERE status = 'in_progress' AND context = 'pathway_stage' AND pathway_stage_id IS NOT NULL;

CREATE UNIQUE INDEX IF NOT EXISTS uq_attempts_open_challenge
  ON attempts (user_id, pathway_lesson_id)
  WHERE status = 'in_progress' AND context = 'challenge' AND pathway_lesson_id IS NOT NULL;

-- 2. Bảng ATTEMPT_ANSWERS: Lưu ngay từng câu đã trả lời
CREATE TABLE IF NOT EXISTS attempt_answers (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    attempt_id UUID NOT NULL REFERENCES attempts(id) ON DELETE CASCADE,
    qid VARCHAR(120) NOT NULL,
    answer JSONB NOT NULL DEFAULT '{}'::jsonb,
    client_rev BIGINT NOT NULL DEFAULT 1,
    answered_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE (attempt_id, qid)
);

CREATE INDEX IF NOT EXISTS idx_attempt_answers_attempt
  ON attempt_answers (attempt_id);

-- 3. Bảng ATTEMPT_QUESTIONS: Gắn cố định tập câu đã phát cho thi vượt / ngân hàng ngẫu nhiên
CREATE TABLE IF NOT EXISTS attempt_questions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    attempt_id UUID NOT NULL REFERENCES attempts(id) ON DELETE CASCADE,
    position INT NOT NULL,
    qid VARCHAR(120) NOT NULL,
    skill VARCHAR(20) NOT NULL DEFAULT 'listening' CHECK (skill IN ('listening', 'speaking')),
    question_snapshot JSONB NOT NULL DEFAULT '{}'::jsonb,
    UNIQUE (attempt_id, position),
    UNIQUE (attempt_id, qid)
);

CREATE INDEX IF NOT EXISTS idx_attempt_questions_attempt
  ON attempt_questions (attempt_id, position);

-- 4. Bảng SPEAKING_TAKES: Mỗi bản thu tải lên xong là một take đã lưu, chấm nền bất đồng bộ
CREATE TABLE IF NOT EXISTS speaking_takes (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    attempt_id UUID NOT NULL REFERENCES attempts(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    item_id VARCHAR(120) NOT NULL,
    take_no INT NOT NULL DEFAULT 1,
    target_text TEXT NOT NULL DEFAULT '',
    audio_url TEXT DEFAULT NULL,
    audio_mime VARCHAR(64) DEFAULT 'audio/wav',
    audio_duration_sec NUMERIC(6,2) DEFAULT 0,
    audio_local_path TEXT DEFAULT NULL,
    scoring_status VARCHAR(24) NOT NULL DEFAULT 'pending'
      CHECK (scoring_status IN ('pending', 'scoring', 'scored', 'failed')),
    transcript TEXT DEFAULT '',
    result JSONB DEFAULT NULL,
    error_message TEXT DEFAULT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    scored_at TIMESTAMPTZ DEFAULT NULL
);

CREATE INDEX IF NOT EXISTS idx_speaking_takes_attempt
  ON speaking_takes (attempt_id, item_id, take_no DESC);

CREATE INDEX IF NOT EXISTS idx_speaking_takes_pending
  ON speaking_takes (scoring_status, created_at ASC)
  WHERE scoring_status IN ('pending', 'scoring');
