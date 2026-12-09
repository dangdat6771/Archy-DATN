-- ==============================================================================
-- Archy English - Migration 03: Dọn sạch toàn bộ dữ liệu mẫu & Chuẩn hóa Chủ đề Cầu Rồng (Dragon Bridge)
-- Đảm bảo các chủ đề mẫu, bài tập mẫu và audio mẫu không còn tồn tại trong hệ thống
-- ==============================================================================

-- 1. Cập nhật constraint exercises_type_check hỗ trợ đầy đủ các phương pháp luyện tập
ALTER TABLE exercises DROP CONSTRAINT IF EXISTS exercises_type_check;
ALTER TABLE exercises ADD CONSTRAINT exercises_type_check CHECK (
    type IN (
        'listening_general',
        'listening_mcq',
        'listening_fill_blank',
        'listening_word_order',
        'listening_image_choice',
        'speaking_shadowing',
        'speaking_guided',
        'speaking_roleplay',
        'speaking_situational'
    )
);

-- 2. Xóa vĩnh viễn toàn bộ các bài tập mẫu, chủ đề mẫu, audio mẫu và tài khoản test tự động
DELETE FROM exercises
WHERE id IN (
    'e1111111-1111-4111-8111-111111111101',
    'e1111111-1111-4111-8111-111111111102',
    'e1111111-1111-4111-8111-111111111103',
    'e2222222-2222-4222-8222-222222222101',
    'e2222222-2222-4222-8222-222222222102',
    'e2222222-2222-4222-8222-222222222103',
    'e5555555-5555-4555-8555-555555555101',
    'e5555555-5555-4555-8555-555555555102',
    'e5555555-5555-4555-8555-555555555103'
)
OR topic_id IN (
    'd1111111-1111-4111-8111-111111111101',
    'd1111111-1111-4111-8111-111111111102',
    'd1111111-1111-4111-8111-111111111103'
)
OR is_demo = true;

DELETE FROM topics
WHERE id IN (
    'd1111111-1111-4111-8111-111111111101',
    'd1111111-1111-4111-8111-111111111102',
    'd1111111-1111-4111-8111-111111111103'
)
OR slug IN (
    'greeting-exploring-han-river-bridges-da-nang',
    'asking-for-directions-around-da-nang-city',
    'coffee-chat-coastal-spaces-son-tra-da-nang'
)
OR is_demo = true;

-- Gỡ tham chiếu audio_asset_id mẫu nếu có trước khi xóa audio_assets mẫu
UPDATE exercises
SET audio_asset_id = NULL
WHERE audio_asset_id IN (
    'a1111111-1111-4111-8111-111111111101',
    'a1111111-1111-4111-8111-111111111102',
    'a1111111-1111-4111-8111-111111111103'
);

DELETE FROM audio_assets
WHERE id IN (
    'a1111111-1111-4111-8111-111111111101',
    'a1111111-1111-4111-8111-111111111102',
    'a1111111-1111-4111-8111-111111111103'
)
OR storage_filename LIKE 'danang_topic%';

DELETE FROM users
WHERE email LIKE 'test.student.%@arch.edu.vn';

-- 3. Đặt Chủ đề Cầu Rồng (Dragon Bridge) làm Chủ đề #1 duy nhất
UPDATE topics
SET sort_order = 1,
    is_demo = false,
    status = 'published',
    updated_at = CURRENT_TIMESTAMP
WHERE id = 'a84e88ab-7d39-4ddd-9f6f-105e03991302';

-- 4. Chuẩn hóa thứ tự và nội dung thuần Chủ đề Cầu Rồng cho các bài tập thuộc Dragon Bridge
-- (4a) Bài 1: Nghe hiểu tổng quát - Cầu Rồng
UPDATE exercises
SET sort_order = 1,
    is_demo = false
WHERE id = '9538f1f7-cd99-452e-8c46-cfc5629a4b63'
  AND topic_id = 'a84e88ab-7d39-4ddd-9f6f-105e03991302';

-- (4b) Bài 2: Nghe và trả lời trắc nghiệm - Cầu Rồng (thuần nội dung Cầu Rồng)
INSERT INTO exercises (
    id, topic_id, lesson_id, category, type, title, title_vi, instructions,
    cefr_level, level, sort_order, image_url, audio_url,
    transcript_en, transcript_vi, questions, status, is_demo
)
VALUES (
    'd8888888-8888-4888-8888-888888888101',
    'a84e88ab-7d39-4ddd-9f6f-105e03991302',
    '9538f1f7-cd99-452e-8c46-cfc5629a4b63',
    'practice',
    'listening_mcq',
    'Nghe và trả lời trắc nghiệm - Cầu Rồng',
    'Nghe chi tiết thông số & đặc điểm kiến trúc Cầu Rồng',
    'Lắng nghe đoạn giới thiệu về Cầu Rồng tại Đà Nẵng và chọn đáp án đúng nhất cho từng câu hỏi.',
    'A1',
    1,
    2,
    'https://images.unsplash.com/photo-1559592413-7cec4d0cae2b?auto=format&fit=crop&w=1000&q=80',
    '/api/v1/uploads/file/audio/57e38722-70aa-47e7-97df-3c3a80d891e3.mp3',
    'Welcome to Da Nang, the city of famous bridges in Vietnam. The Dragon Bridge is 666 meters long and looks like a steel dragon. It breathes fire and water on weekend nights. The Han River Bridge is the first swing bridge in Vietnam. It turns 90 degrees at night to help big ships pass. The Thuan Phuoc Bridge is the longest suspension bridge in the country. These bridges are beautiful and famous symbols of Da Nang.',
    'Chào mừng đến với Đà Nẵng, thành phố của những cây cầu nổi tiếng tại Việt Nam. Cầu Rồng dài 666 mét và trông giống như một con rồng thép. Cầu phun lửa và nước vào các tối cuối tuần. Cầu Sông Hàn là cây cầu quay đầu tiên ở Việt Nam. Cầu xoay 90 độ vào ban đêm để giúp tàu lớn đi qua. Cầu Thuận Phước là cây cầu treo dài nhất cả nước. Những cây cầu này là các biểu tượng xinh đẹp và nổi tiếng của Đà Nẵng.',
    '[
        {
            "qid": "q1",
            "prompt": "How long is the Dragon Bridge in Da Nang?",
            "promptVi": "Cầu Rồng tại Đà Nẵng dài bao nhiêu mét?",
            "options": [
                "666 meters long",
                "300 meters long",
                "90 meters long",
                "1,000 meters long"
            ],
            "correctAnswers": ["666 meters long"],
            "explanation": "Trong bài nghe có nêu rõ: \"The Dragon Bridge is 666 meters long and looks like a steel dragon.\""
        },
        {
            "qid": "q2",
            "prompt": "What material and shape does the Dragon Bridge look like?",
            "promptVi": "Cầu Rồng có hình dáng và vật liệu kết cấu như thế nào?",
            "options": [
                "A steel dragon",
                "A wooden boat",
                "A stone tower",
                "A brick wall"
            ],
            "correctAnswers": ["A steel dragon"],
            "explanation": "Cầu Rồng được thiết kế mang hình dáng một con rồng bằng thép (\"looks like a steel dragon\")."
        },
        {
            "qid": "q3",
            "prompt": "Which bridge is the longest suspension bridge in Vietnam mentioned in the audio?",
            "promptVi": "Cây cầu nào được nhắc đến là cầu treo dài nhất Việt Nam trong đoạn nghe?",
            "options": [
                "The Thuan Phuoc Bridge",
                "The Han River Bridge",
                "The Dragon Bridge",
                "The Tran Thi Ly Bridge"
            ],
            "correctAnswers": ["The Thuan Phuoc Bridge"],
            "explanation": "Câu thứ 6 trong bài nghe: \"The Thuan Phuoc Bridge is the longest suspension bridge in the country.\""
        }
    ]'::jsonb,
    'published',
    false
)
ON CONFLICT (id) DO NOTHING;

-- (4c) Bài 3 & Bài 4: Nghe điền từ & Nghe sắp xếp thứ tự từ - Cầu Rồng
UPDATE exercises SET sort_order = 3, is_demo = false WHERE id = 'c0fcbc11-9701-4041-924d-96506db728c5';
UPDATE exercises SET sort_order = 4, is_demo = false WHERE id = '7fb05533-a889-4452-bb23-cddf88c2ebde';

-- (4d) Bài 5: Nghe và chọn hình - Cầu Rồng (cập nhật 100% nội dung Cầu Rồng, bỏ câu mẫu biển Mỹ Khê)
UPDATE exercises
SET title = 'Nghe và chọn hình - Cầu Rồng',
    title_vi = 'Luyện nghe mô tả kiến trúc Cầu Rồng và chọn hình đúng',
    instructions = 'Lắng nghe từng câu mô tả đặc điểm kiến trúc của Cầu Rồng và các cây cầu tại Đà Nẵng, sau đó chọn bức hình khớp nhất.',
    sort_order = 5,
    is_demo = false,
    audio_url = '/api/v1/uploads/file/audio/57e38722-70aa-47e7-97df-3c3a80d891e3.mp3',
    questions = '[
        {
            "qid": "q1",
            "prompt": "The Dragon Bridge is 666 meters long and looks like a steel dragon.",
            "promptVi": "Cầu Rồng dài 666 mét và trông giống như một con rồng thép.",
            "questionText": "Hình ảnh nào khớp với mô tả kiến trúc Cầu Rồng bằng thép dài 666 mét?",
            "correctOptionId": "A",
            "correctAnswers": ["A", "The Dragon Bridge shaped like a golden steel dragon"],
            "options": [
                {
                    "id": "A",
                    "label": "The Dragon Bridge shaped like a golden steel dragon",
                    "labelVi": "Cầu Rồng với kết cấu vòm rồng thép màu vàng",
                    "imageUrl": "https://images.unsplash.com/photo-1559592413-7cec4d0cae2b?auto=format&fit=crop&w=800&q=80"
                },
                {
                    "id": "B",
                    "label": "High-rise glass office tower",
                    "labelVi": "Tòa tháp văn phòng mặt dựng kính",
                    "imageUrl": "https://images.unsplash.com/photo-1486406146926-c627a92ad1ab?auto=format&fit=crop&w=800&q=80"
                },
                {
                    "id": "C",
                    "label": "Architectural blueprint and scale model",
                    "labelVi": "Bản vẽ kỹ thuật và mô hình tỷ lệ",
                    "imageUrl": "https://images.unsplash.com/photo-1503387762-592deb58ef4e?auto=format&fit=crop&w=800&q=80"
                },
                {
                    "id": "D",
                    "label": "Interior library reading hall",
                    "labelVi": "Không gian phòng đọc sách trong nhà",
                    "imageUrl": "https://images.unsplash.com/photo-1521587760476-6c12a4b040da?auto=format&fit=crop&w=800&q=80"
                }
            ],
            "explanation": "Câu nghe mô tả: \"The Dragon Bridge is 666 meters long and looks like a steel dragon\" — tương ứng với hình A."
        },
        {
            "qid": "q2",
            "prompt": "It turns 90 degrees at night to help big ships pass.",
            "promptVi": "Cầu xoay 90 độ vào ban đêm để giúp tàu lớn đi qua.",
            "questionText": "Hình ảnh nào minh họa tàu thuyền lưu thông qua sông vào ban đêm?",
            "correctOptionId": "B",
            "correctAnswers": ["B", "Ships passing along the illuminated river at night"],
            "options": [
                {
                    "id": "A",
                    "label": "Mountain cable car line",
                    "labelVi": "Tuyến cáp treo trên núi cao",
                    "imageUrl": "https://images.unsplash.com/photo-1509316975850-ff9c5deb0cd9?auto=format&fit=crop&w=800&q=80"
                },
                {
                    "id": "B",
                    "label": "Ships passing along the illuminated river at night",
                    "labelVi": "Tàu thuyền di chuyển trên sông Hàn rực sáng ban đêm",
                    "imageUrl": "https://images.unsplash.com/photo-1544551763-46a013bb70d5?auto=format&fit=crop&w=800&q=80"
                },
                {
                    "id": "C",
                    "label": "Underground train station",
                    "labelVi": "Nhà ga tàu điện ngầm dưới lòng đất",
                    "imageUrl": "https://images.unsplash.com/photo-1515165562839-978bbcf18277?auto=format&fit=crop&w=800&q=80"
                },
                {
                    "id": "D",
                    "label": "Indoor wooden staircase",
                    "labelVi": "Cầu thang nội thất trong nhà",
                    "imageUrl": "https://images.unsplash.com/photo-1513694203232-719a280e022f?auto=format&fit=crop&w=800&q=80"
                }
            ],
            "explanation": "Câu nghe nói về hoạt động quay cầu ban đêm để tàu thuyền lớn đi qua (\"help big ships pass\") — tương ứng hình B."
        }
    ]'::jsonb,
    updated_at = CURRENT_TIMESTAMP
WHERE id = '5fe4f2d7-62d6-43f6-ba81-e065338e7a1c'
  AND topic_id = 'a84e88ab-7d39-4ddd-9f6f-105e03991302';

-- (4e) Bài 6: Nghe và nhắc lại Shadowing - Cầu Rồng
UPDATE exercises SET sort_order = 6, is_demo = false WHERE id = 'da28d541-2cb2-42ca-8375-f56cf2934988';

-- (4f) Bài 7: Đối thoại nhập vai Cầu Rồng (thay link audio mẫu a1111111 đã xóa bằng audio thật của Cầu Rồng)
UPDATE exercises
SET sort_order = 7,
    is_demo = false,
    speaking_config = REPLACE(
        REPLACE(
            REPLACE(
                speaking_config::text,
                '/api/v1/audio/a1111111-1111-4111-8111-111111111101',
                '/api/v1/uploads/file/audio/57e38722-70aa-47e7-97df-3c3a80d891e3.mp3'
            ),
            '/api/v1/audio/a1111111-1111-4111-8111-111111111102',
            '/api/v1/uploads/file/audio/57e38722-70aa-47e7-97df-3c3a80d891e3.mp3'
        ),
        '/api/v1/audio/a1111111-1111-4111-8111-111111111103',
        '/api/v1/uploads/file/audio/57e38722-70aa-47e7-97df-3c3a80d891e3.mp3'
    )::jsonb
WHERE id = '60373ebd-89cf-4b16-ac97-bb47d782aea8';
