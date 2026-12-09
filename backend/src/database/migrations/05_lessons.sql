-- ==============================================================================
-- Archy English - Migration 05: Lessons (Chủ đề -> Bài học -> Bài luyện tập)
-- 1 Chủ đề (topics) có nhiều Bài học (lessons).
-- Các Bài luyện tập (exercises) liên kết tới Bài học (lesson_id) và kế thừa nội dung từ Bài học.
-- ==============================================================================

CREATE TABLE IF NOT EXISTS lessons (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    topic_id UUID NOT NULL REFERENCES topics(id) ON DELETE CASCADE,
    title VARCHAR(255) NOT NULL,
    title_vi VARCHAR(255) DEFAULT '',
    slug VARCHAR(255) DEFAULT '',
    description TEXT NOT NULL DEFAULT '',
    learning_objectives TEXT DEFAULT '',
    cefr_level VARCHAR(20) NOT NULL DEFAULT 'A1',
    level INT NOT NULL DEFAULT 1,
    sort_order INT NOT NULL DEFAULT 1,
    image_url TEXT DEFAULT '',
    audio_asset_id UUID REFERENCES audio_assets(id) ON DELETE SET NULL,
    audio_url TEXT DEFAULT '',
    transcript_en TEXT NOT NULL DEFAULT '',
    transcript_vi TEXT NOT NULL DEFAULT '',
    vocabulary JSONB NOT NULL DEFAULT '[]'::jsonb,
    status VARCHAR(20) NOT NULL DEFAULT 'draft'
        CHECK (status IN ('draft', 'published', 'hidden')),
    created_by UUID REFERENCES users(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_lessons_topic_order ON lessons (topic_id, sort_order);
CREATE INDEX IF NOT EXISTS idx_lessons_status ON lessons (status);

-- Khởi tạo các bài học mẫu cho chủ đề Cầu Rồng (Dragon Bridge) nếu tồn tại
DO $$
DECLARE
    v_topic_id UUID := 'a84e88ab-7d39-4ddd-9f6f-105e03991302';
    v_audio_url TEXT := '/api/v1/uploads/file/audio/57e38722-70aa-47e7-97df-3c3a80d891e3.mp3';
    v_lesson_1 UUID := '33333333-1111-4111-8111-000000000001';
    v_lesson_2 UUID := '33333333-1111-4111-8111-000000000002';
    v_lesson_3 UUID := '33333333-1111-4111-8111-000000000003';
BEGIN
    IF EXISTS (SELECT 1 FROM topics WHERE id = v_topic_id) THEN
        INSERT INTO lessons (
            id, topic_id, title, title_vi, slug, description, learning_objectives,
            cefr_level, level, sort_order, image_url, audio_url,
            transcript_en, transcript_vi, vocabulary, status
        ) VALUES
        (
            v_lesson_1,
            v_topic_id,
            'Dragon Bridge Overview',
            'Bài 1: Tổng quan Cầu Rồng & Sông Hàn',
            'dragon-bridge-overview',
            'Giới thiệu tổng quan về Cầu Rồng, chiều dài 666 mét và các cây cầu biểu tượng của thành phố Đà Nẵng.',
            'Nghe hiểu thông số cơ bản và giới thiệu ngắn gọn về Cầu Rồng bằng tiếng Anh.',
            'A1', 1, 1,
            'https://images.unsplash.com/photo-1559592413-7cec4d0cae2b?auto=format&fit=crop&w=1000&q=80',
            v_audio_url,
            'Welcome to Da Nang, the city of famous bridges in Vietnam. The Dragon Bridge is 666 meters long and looks like a steel dragon. It breathes fire and water on weekend nights. The Han River Bridge is the first swing bridge in Vietnam. It turns 90 degrees at night to help big ships pass. The Thuan Phuoc Bridge is the longest suspension bridge in the country. These bridges are beautiful and famous symbols of Da Nang.',
            'Chào mừng đến với Đà Nẵng, thành phố của những cây cầu nổi tiếng tại Việt Nam. Cầu Rồng dài 666 mét và trông giống như một con rồng thép. Cầu phun lửa và nước vào các tối cuối tuần. Cầu Sông Hàn là cây cầu quay đầu tiên ở Việt Nam. Cầu xoay 90 độ vào ban đêm để giúp tàu lớn đi qua. Cầu Thuận Phước là cây cầu treo dài nhất cả nước. Những cây cầu này là các biểu tượng xinh đẹp và nổi tiếng của Đà Nẵng.',
            '[
                {"word":"steel dragon","phonetic":"/stiːl ˈdræɡ.ən/","meaningVi":"rồng thép","example":"The Dragon Bridge looks like a steel dragon."},
                {"word":"swing bridge","phonetic":"/swɪŋ brɪdʒ/","meaningVi":"cầu quay","example":"The Han River Bridge is the first swing bridge in Vietnam."},
                {"word":"suspension bridge","phonetic":"/səˈspen.ʃən brɪdʒ/","meaningVi":"cầu treo dây võng","example":"The Thuan Phuoc Bridge is the longest suspension bridge."}
            ]'::jsonb,
            'published'
        ),
        (
            v_lesson_2,
            v_topic_id,
            'Steel Arch & Lighting Design',
            'Bài 2: Kết cấu Vòm Thép & Chiếu sáng Kiến trúc',
            'steel-arch-lighting-design',
            'Tìm hiểu kết cấu vòm thép uốn lượn, màu sơn vàng kim và hệ thống đèn LED đổi màu trên Cầu Rồng.',
            'Mô tả vật liệu, hình khối kiến trúc và hệ thống chiếu sáng ban đêm của công trình.',
            'A1', 1, 2,
            'https://images.unsplash.com/photo-1559592413-7cec4d0cae2b?auto=format&fit=crop&w=1000&q=80',
            v_audio_url,
            'The Dragon Bridge features a unique steel arch structure painted in bright gold. Five curved steel arches form the flowing body of a dragon across the Han River. The dragon head faces the East Sea and was inspired by traditional Ly Dynasty art. At night, more than two thousand five hundred LED lights illuminate the bridge in changing colors.',
            'Cầu Rồng nổi bật với kết cấu vòm thép độc đáo được sơn màu vàng rực rỡ. Năm nhịp vòm thép uốn cong tạo thành thân rồng mềm mại bắc qua sông Hàn. Đầu rồng hướng ra Biển Đông và lấy cảm hứng từ nghệ thuật truyền thống thời Lý. Vào ban đêm, hơn hai nghìn năm trăm bóng đèn LED chiếu sáng cây cầu với nhiều màu sắc biến đổi.',
            '[
                {"word":"steel arch","phonetic":"/stiːl ɑːrtʃ/","meaningVi":"vòm thép","example":"Five curved steel arches form the dragon body."},
                {"word":"illuminate","phonetic":"/ɪˈluː.mə.neɪt/","meaningVi":"chiếu sáng","example":"Thousands of LED lights illuminate the bridge at night."}
            ]'::jsonb,
            'published'
        ),
        (
            v_lesson_3,
            v_topic_id,
            'Weekend Fire & Water Show',
            'Bài 3: Trình diễn Phun Lửa & Hướng dẫn Du khách',
            'weekend-fire-water-show',
            'Lịch trình trình diễn phun lửa, phun nước vào tối Thứ Bảy và Chủ Nhật cùng hướng dẫn vị trí ngắm đẹp cho du khách.',
            'Nói được thời gian trình diễn và chỉ dẫn an toàn cho khách tham quan tại Cầu Rồng.',
            'A2', 2, 3,
            'https://images.unsplash.com/photo-1559592413-7cec4d0cae2b?auto=format&fit=crop&w=1000&q=80',
            v_audio_url,
            'Every Saturday and Sunday night at nine PM, crowds gather along the Han River to watch the Dragon Bridge show. Traffic temporarily stops for safety before the dragon breathes fire and sprays water into the sky. The exciting performance lasts about fifteen minutes. Visitors should arrive early to find a great viewing spot along Bach Dang Street.',
            'Vào mỗi tối Thứ Bảy và Chủ Nhật lúc 9 giờ tối, rất đông du khách tập trung dọc sông Hàn để xem trình diễn Cầu Rồng. Giao thông tạm dừng để đảm bảo an toàn trước khi đầu rồng phun lửa và phun nước lên bầu trời. Màn trình diễn sôi động kéo dài khoảng mười lăm phút. Du khách nên đến sớm để chọn vị trí ngắm đẹp dọc đường Bạch Đằng.',
            '[
                {"word":"breathe fire","phonetic":"/briːð faɪər/","meaningVi":"phun lửa","example":"The dragon breathes fire on weekend nights."},
                {"word":"viewing spot","phonetic":"/ˈvjuː.ɪŋ spɒt/","meaningVi":"vị trí ngắm cảnh","example":"Arrive early to find a great viewing spot."}
            ]'::jsonb,
            'published'
        )
        ON CONFLICT (id) DO NOTHING;
    END IF;
END $$;

-- Chuyển khóa ngoại exercises.lesson_id sang bảng lessons(id)
ALTER TABLE exercises DROP CONSTRAINT IF EXISTS exercises_lesson_id_fkey;

UPDATE exercises
SET lesson_id = NULL
WHERE lesson_id IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM lessons l WHERE l.id = exercises.lesson_id);

-- Gán các bài luyện tập hiện có của chủ đề Cầu Rồng về Bài 1 nếu chưa có lesson_id
UPDATE exercises
SET lesson_id = '33333333-1111-4111-8111-000000000001'
WHERE topic_id = 'a84e88ab-7d39-4ddd-9f6f-105e03991302'
  AND lesson_id IS NULL
  AND EXISTS (SELECT 1 FROM lessons WHERE id = '33333333-1111-4111-8111-000000000001');

ALTER TABLE exercises
    ADD CONSTRAINT exercises_lesson_id_fkey
    FOREIGN KEY (lesson_id) REFERENCES lessons(id) ON DELETE SET NULL;

CREATE INDEX IF NOT EXISTS idx_exercises_lesson_id ON exercises (lesson_id, sort_order);
