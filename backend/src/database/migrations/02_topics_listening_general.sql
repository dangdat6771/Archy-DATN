-- ==============================================================================
-- Archy English - Migration 02: Core Content Schema (Topics, Audio Assets, Exercises, Attempts)
-- Đã loại bỏ toàn bộ dữ liệu mẫu ngoài luồng; chỉ khởi tạo cấu trúc bảng và Chủ đề Cầu Rồng (Dragon Bridge)
-- ==============================================================================

-- 1. Bảng TOPICS (Chủ đề học tập)
CREATE TABLE IF NOT EXISTS topics (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    title VARCHAR(200) NOT NULL,
    title_vi VARCHAR(200) DEFAULT '',
    slug VARCHAR(200) NOT NULL UNIQUE,
    description TEXT NOT NULL DEFAULT '',
    learning_objectives TEXT DEFAULT '',
    category VARCHAR(50) NOT NULL DEFAULT 'daily_communication'
        CHECK (category IN ('daily_communication', 'university_life', 'architecture_intro')),
    cefr_level VARCHAR(20) NOT NULL DEFAULT 'A1',
    level INT NOT NULL DEFAULT 1,
    sort_order INT NOT NULL DEFAULT 1,
    image_url TEXT DEFAULT '',
    status VARCHAR(20) NOT NULL DEFAULT 'draft'
        CHECK (status IN ('draft', 'published', 'hidden')),
    is_demo BOOLEAN NOT NULL DEFAULT false,
    created_by UUID REFERENCES users(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_topics_status_order ON topics (status, sort_order);
CREATE INDEX IF NOT EXISTS idx_topics_category ON topics (category);

-- 2. Bảng AUDIO_ASSETS (Quản lý file âm thanh bài học)
CREATE TABLE IF NOT EXISTS audio_assets (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    original_name VARCHAR(255) NOT NULL,
    storage_filename VARCHAR(255) NOT NULL,
    mime_type VARCHAR(100) NOT NULL DEFAULT 'audio/wav',
    size_bytes INT NOT NULL DEFAULT 0,
    url TEXT DEFAULT '',
    status VARCHAR(20) NOT NULL DEFAULT 'active'
        CHECK (status IN ('active', 'deleted')),
    uploaded_by UUID REFERENCES users(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 3. Bảng EXERCISES (Bài học & Bài tập thực hành)
CREATE TABLE IF NOT EXISTS exercises (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    topic_id UUID NOT NULL REFERENCES topics(id) ON DELETE CASCADE,
    lesson_id UUID REFERENCES exercises(id) ON DELETE SET NULL,
    category VARCHAR(30) NOT NULL DEFAULT 'practice'
        CHECK (category IN ('lesson', 'practice')),
    type VARCHAR(50) NOT NULL DEFAULT 'listening_general'
        CHECK (type IN (
            'listening_general',
            'listening_mcq',
            'listening_fill_blank',
            'listening_word_order',
            'listening_image_choice',
            'speaking_shadowing',
            'speaking_guided',
            'speaking_roleplay',
            'speaking_situational'
        )),
    title VARCHAR(255) NOT NULL,
    title_vi VARCHAR(255) DEFAULT '',
    instructions TEXT NOT NULL DEFAULT '',
    cefr_level VARCHAR(20) NOT NULL DEFAULT 'A1',
    level INT NOT NULL DEFAULT 1,
    sort_order INT NOT NULL DEFAULT 1,
    image_url TEXT DEFAULT '',
    audio_asset_id UUID REFERENCES audio_assets(id) ON DELETE SET NULL,
    audio_url TEXT DEFAULT '',
    transcript_en TEXT NOT NULL DEFAULT '',
    transcript_vi TEXT NOT NULL DEFAULT '',
    questions JSONB NOT NULL DEFAULT '[]'::jsonb,
    speaking_config JSONB DEFAULT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'draft'
        CHECK (status IN ('draft', 'published', 'hidden')),
    is_demo BOOLEAN NOT NULL DEFAULT false,
    created_by UUID REFERENCES users(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_exercises_topic_id ON exercises (topic_id, sort_order);
CREATE INDEX IF NOT EXISTS idx_exercises_type_status ON exercises (type, status);
CREATE INDEX IF NOT EXISTS idx_exercises_category ON exercises (category);

-- 4. Bảng ATTEMPTS (Lịch sử làm bài & chấm điểm của sinh viên)
CREATE TABLE IF NOT EXISTS attempts (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    exercise_id UUID NOT NULL REFERENCES exercises(id) ON DELETE CASCADE,
    topic_id UUID NOT NULL REFERENCES topics(id) ON DELETE CASCADE,
    submission_id VARCHAR(120) NOT NULL,
    fingerprint VARCHAR(120),
    skill VARCHAR(20) NOT NULL DEFAULT 'listening'
        CHECK (skill IN ('listening', 'speaking')),
    type VARCHAR(50) NOT NULL DEFAULT 'listening_general',
    status VARCHAR(20) NOT NULL DEFAULT 'completed',
    result JSONB NOT NULL DEFAULT '{}'::jsonb,
    item_results JSONB NOT NULL DEFAULT '[]'::jsonb,
    transcript TEXT DEFAULT '',
    audio_duration_sec NUMERIC(6,2) DEFAULT 0,
    ai_evaluation JSONB DEFAULT NULL,
    audio_url TEXT DEFAULT NULL,
    submitted_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

ALTER TABLE attempts ADD COLUMN IF NOT EXISTS audio_url TEXT DEFAULT NULL;

CREATE INDEX IF NOT EXISTS idx_attempts_user_id ON attempts (user_id, submitted_at DESC);
CREATE INDEX IF NOT EXISTS idx_attempts_exercise_id ON attempts (exercise_id);
CREATE INDEX IF NOT EXISTS idx_attempts_submission ON attempts (user_id, submission_id);

-- 5. Chủ đề duy nhất: Cầu Rồng (Dragon Bridge)
INSERT INTO topics (
    id, title, title_vi, slug, description, learning_objectives,
    category, cefr_level, level, sort_order, image_url, status, is_demo
)
VALUES (
    'a84e88ab-7d39-4ddd-9f6f-105e03991302',
    'Dragon Bridge',
    'Cầu Rồng',
    'dragon-bridge',
    'Mô tả 1 trong số cây cầu nổi tiếng ở Đà Nẵng',
    'Giúp sinh viên giới thiệu được Cầu Rồng ở Đà Nẵng',
    'daily_communication',
    'A1',
    1,
    1,
    'https://images.unsplash.com/photo-1559592413-7cec4d0cae2b?auto=format&fit=crop&w=1000&q=80',
    'published',
    false
)
ON CONFLICT (id) DO NOTHING;
