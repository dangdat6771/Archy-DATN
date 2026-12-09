-- ============================================================
-- Archy English - Migration 07: AI Vocab Cache & Per-User Daily Quota
-- ============================================================

-- 1. Cache tra từ vựng dùng chung cho mọi sinh viên (tiết kiệm quota AI miễn phí)
CREATE TABLE IF NOT EXISTS ai_vocab_cache (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    normalized_term VARCHAR(160) NOT NULL,
    context_key VARCHAR(120) NOT NULL DEFAULT '',
    term_display VARCHAR(160) NOT NULL,
    result_json JSONB NOT NULL DEFAULT '{}'::jsonb,
    hit_count INT NOT NULL DEFAULT 1,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE (normalized_term, context_key)
);

CREATE INDEX IF NOT EXISTS idx_ai_vocab_cache_term
  ON ai_vocab_cache (normalized_term);

-- 2. Bộ đếm hạn mức AI theo từng sinh viên mỗi ngày
CREATE TABLE IF NOT EXISTS ai_user_daily_usage (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    usage_date DATE NOT NULL DEFAULT CURRENT_DATE,
    feature VARCHAR(40) NOT NULL,
    used_count INT NOT NULL DEFAULT 0,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE (user_id, usage_date, feature)
);

CREATE INDEX IF NOT EXISTS idx_ai_daily_usage_user_date
  ON ai_user_daily_usage (user_id, usage_date);

-- 3. Phiên nhập vai với AI (tính theo lượt bài/ngày, VD: tối đa 2 bài nhập vai AI/ngày/sinh viên)
CREATE TABLE IF NOT EXISTS ai_roleplay_sessions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    exercise_id UUID REFERENCES exercises(id) ON DELETE SET NULL,
    client_session_id VARCHAR(120) NOT NULL,
    usage_date DATE NOT NULL DEFAULT CURRENT_DATE,
    mode VARCHAR(20) NOT NULL DEFAULT 'ai' CHECK (mode IN ('ai', 'scripted')),
    turns_count INT NOT NULL DEFAULT 0,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE (user_id, client_session_id)
);

CREATE INDEX IF NOT EXISTS idx_ai_roleplay_sessions_user_date
  ON ai_roleplay_sessions (user_id, usage_date);
