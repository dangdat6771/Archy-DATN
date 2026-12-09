-- 04_learning_pathway.sql
-- Lộ trình học tập (Learning Pathway):
--   Chủ đề -> Bài học từ dễ đến khó -> 3 Giai đoạn (Làm quen, Hiểu, Vận dụng)
--   Mỗi giai đoạn lưu tiến độ Nghe & Nói riêng biệt
--   Thi vượt (5 câu: 3 nghe + 2 nói từ ngân hàng câu hỏi bài học)
--   Mở khóa tạm (> 3 lần chưa đạt -> mở khóa bài kế + đánh dấu Cần ôn lại)
--   Bài sửa ngắn 3-5 phút từ chính các lỗi sai

CREATE TABLE IF NOT EXISTS pathway_lessons (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  topic_id UUID NOT NULL REFERENCES topics(id) ON DELETE CASCADE,
  lesson_order INT NOT NULL,
  title VARCHAR(200) NOT NULL,
  title_vi VARCHAR(200) NOT NULL,
  description TEXT NOT NULL DEFAULT '',
  cefr_level VARCHAR(16) NOT NULL DEFAULT 'A1',
  difficulty_label VARCHAR(40) NOT NULL DEFAULT 'Dễ',
  estimated_minutes INT NOT NULL DEFAULT 10,
  vocab_json JSONB NOT NULL DEFAULT '[]'::jsonb,
  question_bank_json JSONB NOT NULL DEFAULT '[]'::jsonb,
  status VARCHAR(24) NOT NULL DEFAULT 'published' CHECK (status IN ('draft', 'published', 'archived')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE(topic_id, lesson_order)
);

CREATE TABLE IF NOT EXISTS pathway_stages (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  lesson_id UUID NOT NULL REFERENCES pathway_lessons(id) ON DELETE CASCADE,
  stage_key VARCHAR(32) NOT NULL CHECK (stage_key IN ('familiarize', 'understand', 'apply')),
  stage_order INT NOT NULL CHECK (stage_order IN (1, 2, 3)),
  title VARCHAR(160) NOT NULL,
  title_vi VARCHAR(160) NOT NULL,
  description TEXT NOT NULL DEFAULT '',
  audio_url TEXT,
  listening_questions_json JSONB NOT NULL DEFAULT '[]'::jsonb,
  speaking_sentences_json JSONB NOT NULL DEFAULT '[]'::jsonb,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE(lesson_id, stage_key)
);

CREATE TABLE IF NOT EXISTS student_pathway_lesson_progress (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  lesson_id UUID NOT NULL REFERENCES pathway_lessons(id) ON DELETE CASCADE,
  is_unlocked BOOLEAN NOT NULL DEFAULT FALSE,
  is_passed BOOLEAN NOT NULL DEFAULT FALSE,
  temp_unlocked BOOLEAN NOT NULL DEFAULT FALSE,
  needs_review BOOLEAN NOT NULL DEFAULT FALSE,
  failed_attempts INT NOT NULL DEFAULT 0,
  listening_best_percent INT NOT NULL DEFAULT 0,
  listening_passed BOOLEAN NOT NULL DEFAULT FALSE,
  speaking_best_tier VARCHAR(24) CHECK (speaking_best_tier IN ('clear', 'almost', 'practice')),
  speaking_passed BOOLEAN NOT NULL DEFAULT FALSE,
  challenge_passed BOOLEAN NOT NULL DEFAULT FALSE,
  stars INT NOT NULL DEFAULT 0 CHECK (stars >= 0 AND stars <= 3),
  completed_at TIMESTAMPTZ,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE(user_id, lesson_id)
);

CREATE TABLE IF NOT EXISTS student_pathway_stage_progress (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  lesson_id UUID NOT NULL REFERENCES pathway_lessons(id) ON DELETE CASCADE,
  stage_id UUID NOT NULL REFERENCES pathway_stages(id) ON DELETE CASCADE,
  listening_status VARCHAR(24) NOT NULL DEFAULT 'not_started' CHECK (listening_status IN ('not_started', 'in_progress', 'passed', 'needs_remediation')),
  listening_best_percent INT NOT NULL DEFAULT 0,
  listening_attempts INT NOT NULL DEFAULT 0,
  listening_wrong_items_json JSONB NOT NULL DEFAULT '[]'::jsonb,
  speaking_status VARCHAR(24) NOT NULL DEFAULT 'not_started' CHECK (speaking_status IN ('not_started', 'in_progress', 'passed', 'needs_remediation')),
  speaking_best_tier VARCHAR(24) CHECK (speaking_best_tier IN ('clear', 'almost', 'practice')),
  speaking_attempts INT NOT NULL DEFAULT 0,
  speaking_missed_items_json JSONB NOT NULL DEFAULT '[]'::jsonb,
  remediation_completed BOOLEAN NOT NULL DEFAULT FALSE,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE(user_id, stage_id)
);

CREATE INDEX IF NOT EXISTS idx_pathway_lessons_topic ON pathway_lessons(topic_id, lesson_order);
CREATE INDEX IF NOT EXISTS idx_pathway_stages_lesson ON pathway_stages(lesson_id, stage_order);
CREATE INDEX IF NOT EXISTS idx_student_lesson_prog_user ON student_pathway_lesson_progress(user_id, lesson_id);
CREATE INDEX IF NOT EXISTS idx_student_stage_prog_user ON student_pathway_stage_progress(user_id, lesson_id);

-- ============================================================
-- SEED: Lộ trình 3 bài học (Dễ -> Khó) cho chủ đề Dragon Bridge
-- Chỉ giữ dữ liệu chủ đề Cầu Rồng hiện có trong hệ thống
-- ============================================================
DO $$
DECLARE
  v_topic_id UUID := 'a84e88ab-7d39-4ddd-9f6f-105e03991302';
  v_audio_url TEXT := '/api/v1/uploads/file/audio/57e38722-70aa-47e7-97df-3c3a80d891e3.mp3';
  v_lesson1 UUID := '11111111-1111-4111-8111-000000000001';
  v_lesson2 UUID := '11111111-1111-4111-8111-000000000002';
  v_lesson3 UUID := '11111111-1111-4111-8111-000000000003';
BEGIN
  IF EXISTS (SELECT 1 FROM topics WHERE id = v_topic_id) THEN

    -- BÀI 1: Dễ (A1)
    INSERT INTO pathway_lessons (
      id, topic_id, lesson_order, title, title_vi, description, cefr_level, difficulty_label, estimated_minutes, vocab_json, question_bank_json, status
    ) VALUES (
      v_lesson1, v_topic_id, 1,
      'Dragon Bridge Overview',
      'Bài 1 · Tổng quan Cầu Rồng',
      'Làm quen vị trí, tên gọi và chiều dài cơ bản của Cầu Rồng tại Đà Nẵng.',
      'A1', 'Dễ', 8,
      '[
        {"word":"bridge","vi":"cây cầu","phonetic":"/brɪdʒ/"},
        {"word":"river","vi":"dòng sông","phonetic":"/ˈrɪv.ər/"},
        {"word":"landmark","vi":"biểu tượng","phonetic":"/ˈlænd.mɑːrk/"}
      ]'::jsonb,
      '[
        {"id":"qb1-l1","skill":"listening","stage":"familiarize","prompt":"Where is the Dragon Bridge located?","promptVi":"Cầu Rồng nằm ở thành phố nào?","options":["Da Nang","Hue","Hoi An","Nha Trang"],"correctIndex":0,"explanation":"Cầu Rồng bắc qua sông Hàn tại trung tâm Đà Nẵng."},
        {"id":"qb1-l2","skill":"listening","stage":"understand","prompt":"Which river does the Dragon Bridge cross?","promptVi":"Cầu Rồng bắc qua con sông nào?","options":["Saigon River","Han River","Red River","Perfume River"],"correctIndex":1,"explanation":"Cầu bắc qua sông Hàn (Han River)."},
        {"id":"qb1-l3","skill":"listening","stage":"understand","prompt":"How long is the Dragon Bridge?","promptVi":"Cầu Rồng dài bao nhiêu mét?","options":["500 meters","666 meters","888 meters","1000 meters"],"correctIndex":1,"explanation":"Tổng chiều dài của cầu là 666 mét."},
        {"id":"qb1-l4","skill":"listening","stage":"apply","prompt":"Why is the bridge famous to tourists?","promptVi":"Vì sao cây cầu nổi tiếng với du khách?","options":["It is shaped like a dragon","It is made of bamboo","It only allows trains","It is underwater"],"correctIndex":0,"explanation":"Cầu được thiết kế mang hình dáng con rồng vàng."},
        {"id":"qb1-s1","skill":"speaking","stage":"familiarize","text":"The Dragon Bridge crosses the Han River.","textVi":"Cầu Rồng bắc qua sông Hàn."},
        {"id":"qb1-s2","skill":"speaking","stage":"understand","text":"It is a famous landmark in Da Nang.","textVi":"Đây là biểu tượng nổi tiếng ở Đà Nẵng."},
        {"id":"qb1-s3","skill":"speaking","stage":"apply","text":"The bridge is six hundred sixty six meters long.","textVi":"Cây cầu dài sáu trăm sáu mươi sáu mét."}
      ]'::jsonb,
      'published'
    ) ON CONFLICT (topic_id, lesson_order) DO NOTHING;

    INSERT INTO pathway_stages (id, lesson_id, stage_key, stage_order, title, title_vi, description, audio_url, listening_questions_json, speaking_sentences_json)
    VALUES
      (
        '22222222-1111-4111-8111-000000000101', v_lesson1, 'familiarize', 1,
        'Familiarize · Key Words & Intro', 'Làm quen · Từ khóa & Giới thiệu',
        'Nghe nhận diện từ khóa và lặp lại câu ngắn giới thiệu Cầu Rồng.',
        v_audio_url,
        '[
          {"id":"b1-s1-l1","prompt":"Which city is mentioned as home to the Dragon Bridge?","promptVi":"Thành phố nào được nhắc tới?","options":["Da Nang","Hanoi","Hue","Can Tho"],"correctIndex":0,"explanation":"Nghe rõ cụm “in Da Nang”.","errorRule":"Chú ý tên địa danh riêng ở đầu câu."},
          {"id":"b1-s1-l2","prompt":"What animal shape does the bridge have?","promptVi":"Cây cầu có hình dáng con vật gì?","options":["A lion","A dragon","A phoenix","A turtle"],"correctIndex":1,"explanation":"Từ khóa chính là “dragon”.","errorRule":"Phân biệt từ chỉ linh vật trong mô tả kiến trúc."},
          {"id":"b1-s1-l3","prompt":"What river flows under the bridge?","promptVi":"Dòng sông nào chảy dưới cầu?","options":["Han River","Mekong River","Thu Bon River","Red River"],"correctIndex":0,"explanation":"“Han River” xuất hiện ngay sau “crosses the”.","errorRule":"Nghe kỹ danh từ đi sau động từ crosses."},
          {"id":"b1-s1-l4","prompt":"What kind of structure is it?","promptVi":"Đây là công trình gì?","options":["A museum","A bridge","A tower","A stadium"],"correctIndex":1,"explanation":"“Bridge” là danh từ trung tâm của bài.","errorRule":"Xác định danh từ chính của câu giới thiệu."}
        ]'::jsonb,
        '[
          {"id":"b1-s1-s1","text":"Welcome to Da Nang city.","textVi":"Chào mừng đến thành phố Đà Nẵng."},
          {"id":"b1-s1-s2","text":"The Dragon Bridge crosses the Han River.","textVi":"Cầu Rồng bắc qua sông Hàn."}
        ]'::jsonb
      ),
      (
        '22222222-1111-4111-8111-000000000102', v_lesson1, 'understand', 2,
        'Understand · Basic Facts', 'Hiểu · Thông số cơ bản',
        'Nghe hiểu chiều dài, vai trò giao thông và nói câu hoàn chỉnh.',
        v_audio_url,
        '[
          {"id":"b1-s2-l1","prompt":"How long is the Dragon Bridge?","promptVi":"Chiều dài cây cầu là bao nhiêu?","options":["466 meters","566 meters","666 meters","766 meters"],"correctIndex":2,"explanation":"Nghe kỹ số đếm 666 meters.","errorRule":"Luyện nghe số hàng trăm (six hundred sixty-six)."},
          {"id":"b1-s2-l2","prompt":"How many traffic lanes does the bridge carry?","promptVi":"Cầu có mấy làn xe?","options":["Two lanes","Four lanes","Six lanes","Eight lanes"],"correctIndex":2,"explanation":"Cầu có 6 làn xe rộng rãi.","errorRule":"Nghe số lượng đi kèm danh từ lanes."},
          {"id":"b1-s2-l3","prompt":"What does the bridge connect?","promptVi":"Cầu kết nối khu vực nào?","options":["Airport and beach","Train and port","Mountain and forest","Old town and lake"],"correctIndex":0,"explanation":"Kết nối sân bay quốc tế với bãi biển phía Đông.","errorRule":"Chú ý cặp danh từ địa điểm sau động từ connect."},
          {"id":"b1-s2-l4","prompt":"When was the bridge opened to traffic?","promptVi":"Cầu khánh thành năm nào?","options":["2010","2013","2016","2019"],"correctIndex":1,"explanation":"Khánh thành vào năm 2013.","errorRule":"Nghe tách hai chữ số năm (twenty thirteen)."}
        ]'::jsonb,
        '[
          {"id":"b1-s2-s1","text":"The Dragon Bridge is six hundred meters long.","textVi":"Cầu Rồng dài sáu trăm mét."},
          {"id":"b1-s2-s2","text":"It connects the airport to the beach.","textVi":"Cầu nối sân bay với bãi biển."}
        ]'::jsonb
      ),
      (
        '22222222-1111-4111-8111-000000000103', v_lesson1, 'apply', 3,
        'Apply · Mini Tour Guide', 'Vận dụng · Giới thiệu ngắn',
        'Vận dụng mô tả nhanh biểu tượng Cầu Rồng cho bạn bè quốc tế.',
        v_audio_url,
        '[
          {"id":"b1-s3-l1","prompt":"Which phrase best summarizes the Dragon Bridge?","promptVi":"Cụm nào tóm tắt đúng nhất về Cầu Rồng?","options":["A modern landmark of Da Nang","An ancient wooden temple","A quiet mountain road","A private harbor"],"correctIndex":0,"explanation":"Là biểu tượng hiện đại của Đà Nẵng.","errorRule":"Nắm ý khái quát thay vì chỉ nghe một từ lẻ."},
          {"id":"b1-s3-l2","prompt":"Who visits the bridge most often at night?","promptVi":"Ai thường ghé thăm cầu vào ban đêm?","options":["Tourists and locals","Only fishermen","Only pilots","Factory workers"],"correctIndex":0,"explanation":"Cả du khách và người dân địa phương đều tới ngắm cầu.","errorRule":"Chú ý liên từ and nối hai nhóm chủ ngữ."},
          {"id":"b1-s3-l3","prompt":"What makes photos of the bridge special?","promptVi":"Điều gì làm ảnh chụp cây cầu đặc biệt?","options":["Colorful LED lights","Snow on the roof","Tall brick walls","Underground tunnels"],"correctIndex":0,"explanation":"Hệ thống đèn LED đổi màu rực rỡ.","errorRule":"Nghe tính từ miêu tả ánh sáng (colorful)."},
          {"id":"b1-s3-l4","prompt":"Where is the best spot to see the bridge?","promptVi":"Đâu là góc ngắm cầu đẹp nhất?","options":["Along the riverside walk","Inside a subway","Behind a warehouse","On a highway"],"correctIndex":0,"explanation":"Dọc lối đi bộ ven sông Hàn.","errorRule":"Nghe giới từ chỉ vị trí along the riverside."}
        ]'::jsonb,
        '[
          {"id":"b1-s3-s1","text":"It is a famous landmark in Da Nang.","textVi":"Đây là biểu tượng nổi tiếng tại Đà Nẵng."},
          {"id":"b1-s3-s2","text":"Many tourists take photos along the river.","textVi":"Nhiều du khách chụp ảnh dọc bờ sông."}
        ]'::jsonb
      )
    ON CONFLICT (lesson_id, stage_key) DO NOTHING;

    -- BÀI 2: Trung bình (A1+)
    INSERT INTO pathway_lessons (
      id, topic_id, lesson_order, title, title_vi, description, cefr_level, difficulty_label, estimated_minutes, vocab_json, question_bank_json, status
    ) VALUES (
      v_lesson2, v_topic_id, 2,
      'Steel Arch & Architecture',
      'Bài 2 · Kiến trúc & Vòm Thép',
      'Hiểu cấu trúc vòm thép, màu sơn vàng và hệ thống chiếu sáng kiến trúc.',
      'A1+', 'Trung bình', 10,
      '[
        {"word":"steel arch","vi":"vòm thép","phonetic":"/stiːl ɑːrtʃ/"},
        {"word":"golden","vi":"màu vàng óng","phonetic":"/ˈɡoʊl.dən/"},
        {"word":"illumination","vi":"hệ thống chiếu sáng","phonetic":"/ɪˌluː.məˈneɪ.ʃən/"}
      ]'::jsonb,
      '[
        {"id":"qb2-l1","skill":"listening","stage":"familiarize","prompt":"What main material forms the dragon body?","promptVi":"Vật liệu chính tạo nên thân rồng là gì?","options":["Steel","Brick","Timber","Glass"],"correctIndex":0,"explanation":"Thân rồng làm từ kết cấu thép uốn lượn."},
        {"id":"qb2-l2","skill":"listening","stage":"understand","prompt":"What color is the steel dragon painted?","promptVi":"Thân rồng thép được sơn màu gì?","options":["Silver","Gold","Green","White"],"correctIndex":1,"explanation":"Sơn màu vàng rực rỡ (golden yellow)."},
        {"id":"qb2-l3","skill":"listening","stage":"understand","prompt":"How many steel arches support the deck?","promptVi":"Có mấy nhịp vòm thép nâng đỡ mặt cầu?","options":["Three arches","Five arches","Seven arches","Nine arches"],"correctIndex":1,"explanation":"Thiết kế gồm 5 nhịp vòm uốn lượn như thân rồng."},
        {"id":"qb2-l4","skill":"listening","stage":"apply","prompt":"Which architectural dynasty inspired the dragon head?","promptVi":"Đầu rồng lấy cảm hứng từ triều đại nào?","options":["Ly Dynasty","Nguyen Dynasty","Tran Dynasty","Le Dynasty"],"correctIndex":0,"explanation":"Lấy cảm hứng từ hình tượng rồng thời Lý."},
        {"id":"qb2-s1","skill":"speaking","stage":"familiarize","text":"The dragon body is built from curved steel.","textVi":"Thân rồng được dựng từ thép uốn cong."},
        {"id":"qb2-s2","skill":"speaking","stage":"understand","text":"Five golden arches support the wide bridge deck.","textVi":"Năm vòm vàng nâng đỡ mặt cầu rộng."},
        {"id":"qb2-s3","skill":"speaking","stage":"apply","text":"Thousands of LED lights illuminate the steel arch.","textVi":"Hàng nghìn đèn LED chiếu sáng vòm thép."}
      ]'::jsonb,
      'published'
    ) ON CONFLICT (topic_id, lesson_order) DO NOTHING;

    INSERT INTO pathway_stages (id, lesson_id, stage_key, stage_order, title, title_vi, description, audio_url, listening_questions_json, speaking_sentences_json)
    VALUES
      (
        '22222222-1111-4111-8111-000000000201', v_lesson2, 'familiarize', 1,
        'Familiarize · Materials', 'Làm quen · Vật liệu kiến trúc',
        'Nhận biết từ vựng thép, vòm cong và màu sắc công trình.',
        v_audio_url,
        '[
          {"id":"b2-s1-l1","prompt":"What material is the dragon frame made of?","promptVi":"Khung thân rồng làm từ gì?","options":["Steel","Stone","Wood","Plastic"],"correctIndex":0,"explanation":"Nghe rõ từ “steel”.","errorRule":"Phân biệt vật liệu steel và stone."},
          {"id":"b2-s1-l2","prompt":"What shape does the steel frame form?","promptVi":"Khung thép tạo thành hình gì?","options":["Flat box","Curved arch","Square tower","Round dome"],"correctIndex":1,"explanation":"“Curved arch” tạo độ uốn lượn.","errorRule":"Nghe cặp tính từ + danh từ hình khối."},
          {"id":"b2-s1-l3","prompt":"What color dominates the structure?","promptVi":"Màu sắc chủ đạo của cầu là gì?","options":["Golden yellow","Dark blue","Pale gray","Deep red"],"correctIndex":0,"explanation":"Sơn màu vàng kim (golden).","errorRule":"Nghe tính từ màu sắc trước danh từ."},
          {"id":"b2-s1-l4","prompt":"Which part faces the East Sea?","promptVi":"Phần nào của rồng hướng ra Biển Đông?","options":["The tail","The head","The wing","The leg"],"correctIndex":1,"explanation":"Đầu rồng hướng ra biển Đông.","errorRule":"Xác định bộ phận công trình và hướng."}
        ]'::jsonb,
        '[
          {"id":"b2-s1-s1","text":"The dragon frame is made of strong steel.","textVi":"Khung rồng được làm từ thép bền chắc."},
          {"id":"b2-s1-s2","text":"Its golden head faces the East Sea.","textVi":"Đầu rồng vàng hướng ra Biển Đông."}
        ]'::jsonb
      ),
      (
        '22222222-1111-4111-8111-000000000202', v_lesson2, 'understand', 2,
        'Understand · Structural Span', 'Hiểu · Kết cấu nhịp vòm',
        'Hiểu số nhịp vòm, chiều rộng mặt cầu và ý nghĩa văn hóa.',
        v_audio_url,
        '[
          {"id":"b2-s2-l1","prompt":"How many arches form the winding dragon?","promptVi":"Thân rồng gồm mấy nhịp vòm?","options":["Three","Five","Seven","Ten"],"correctIndex":1,"explanation":"Có 5 nhịp vòm thép uốn lượn.","errorRule":"Chú ý số đếm đứng trước arches."},
          {"id":"b2-s2-l2","prompt":"Which historical era inspired the dragon head?","promptVi":"Đầu rồng mang dấu ấn triều đại nào?","options":["Ly Dynasty","Cham Era","Qing Era","Modern Pop"],"correctIndex":0,"explanation":"Cảm hứng từ rồng thời Lý.","errorRule":"Nghe tên riêng lịch sử trong thuyết minh."},
          {"id":"b2-s2-l3","prompt":"How wide is the bridge deck?","promptVi":"Mặt cầu rộng khoảng bao nhiêu mét?","options":["15 meters","25 meters","37 meters","50 meters"],"correctIndex":2,"explanation":"Mặt cầu rộng 37,5 mét.","errorRule":"Luyện nghe số đo kích thước công trình."},
          {"id":"b2-s2-l4","prompt":"What supports the bridge above the water?","promptVi":"Bộ phận nào nâng cầu trên mặt nước?","options":["Concrete piers","Wooden poles","Floating rafts","Rope cables"],"correctIndex":0,"explanation":"Các trụ bê tông vững chắc dưới sông.","errorRule":"Phân biệt concrete piers với rope cables."}
        ]'::jsonb,
        '[
          {"id":"b2-s2-s1","text":"Five golden arches support the bridge deck.","textVi":"Năm vòm vàng nâng đỡ mặt cầu."},
          {"id":"b2-s2-s2","text":"The design honors traditional Vietnamese art.","textVi":"Thiết kế tôn vinh nghệ thuật truyền thống Việt Nam."}
        ]'::jsonb
      ),
      (
        '22222222-1111-4111-8111-000000000203', v_lesson2, 'apply', 3,
        'Apply · Architectural Pitch', 'Vận dụng · Thuyết minh kiến trúc',
        'Trình bày kết cấu thép và hiệu ứng chiếu sáng ban đêm.',
        v_audio_url,
        '[
          {"id":"b2-s3-l1","prompt":"What illuminates the steel dragon at night?","promptVi":"Cái gì chiếu sáng rồng thép vào ban đêm?","options":["2,500 LED lights","Oil lamps","Candles","Solar mirrors"],"correctIndex":0,"explanation":"Hơn 2.500 bóng đèn LED đổi màu.","errorRule":"Nghe số lượng lớn đi kèm thiết bị chiếu sáng."},
          {"id":"b2-s3-l2","prompt":"Why did architects choose a steel arch system?","promptVi":"Vì sao kiến trúc sư chọn hệ vòm thép?","options":["To create a flowing dragon curve","To hide the river","To block big boats","To save paint"],"correctIndex":0,"explanation":"Để tạo đường cong mềm mại như rồng bay.","errorRule":"Nghe mệnh đề chỉ mục đích bắt đầu bằng To."},
          {"id":"b2-s3-l3","prompt":"What reflects on the Han River after sunset?","promptVi":"Điều gì phản chiếu xuống sông Hàn sau hoàng hôn?","options":["Changing neon colors","Gray smoke","White snow","Thick fog"],"correctIndex":0,"explanation":"Ánh đèn đổi màu phản chiếu xuống mặt nước.","errorRule":"Chú ý động từ reflects và tân ngữ."},
          {"id":"b2-s3-l4","prompt":"How do pedestrians cross the bridge safely?","promptVi":"Người đi bộ qua cầu bằng lối nào?","options":["Dedicated side walkways","Middle car lane","Underground pipe","Small boat"],"correctIndex":0,"explanation":"Có lối đi bộ riêng hai bên cầu.","errorRule":"Nghe từ khóa pedestrians và walkways."}
        ]'::jsonb,
        '[
          {"id":"b2-s3-s1","text":"Thousands of LED lights shine on the steel arch.","textVi":"Hàng nghìn đèn LED tỏa sáng trên vòm thép."},
          {"id":"b2-s3-s2","text":"Pedestrians can walk safely along both sides.","textVi":"Người đi bộ có thể dạo bước an toàn hai bên cầu."}
        ]'::jsonb
      )
    ON CONFLICT (lesson_id, stage_key) DO NOTHING;

    -- BÀI 3: Vận dụng (A2)
    INSERT INTO pathway_lessons (
      id, topic_id, lesson_order, title, title_vi, description, cefr_level, difficulty_label, estimated_minutes, vocab_json, question_bank_json, status
    ) VALUES (
      v_lesson3, v_topic_id, 3,
      'Fire Show & Visitor Guide',
      'Bài 3 · Phun Lửa & Hướng dẫn Du khách',
      'Nghe lịch trình phun lửa, phun nước cuối tuần và chỉ đường cho du khách.',
      'A2', 'Vận dụng', 12,
      '[
        {"word":"breathe fire","vi":"phun lửa","phonetic":"/briːð faɪər/"},
        {"word":"weekend","vi":"cuối tuần","phonetic":"/ˈwiːk.end/"},
        {"word":"schedule","vi":"lịch trình","phonetic":"/ˈskedʒ.uːl/"}
      ]'::jsonb,
      '[
        {"id":"qb3-l1","skill":"listening","stage":"familiarize","prompt":"What special show happens at the dragon head?","promptVi":"Màn trình diễn đặc biệt nào diễn ra ở đầu rồng?","options":["Fire and water show","Laser dance","Balloon drop","Ice skating"],"correctIndex":0,"explanation":"Đầu rồng phun lửa và phun nước."},
        {"id":"qb3-l2","skill":"listening","stage":"understand","prompt":"Which days can visitors watch the fire show?","promptVi":"Du khách xem phun lửa vào những ngày nào?","options":["Monday and Tuesday","Saturday and Sunday","Wednesday only","Every morning"],"correctIndex":1,"explanation":"Diễn ra vào tối Thứ Bảy và Chủ Nhật."},
        {"id":"qb3-l3","skill":"listening","stage":"understand","prompt":"What time does the evening show start?","promptVi":"Mấy giờ màn phun lửa bắt đầu?","options":["7:00 PM","8:00 PM","9:00 PM","10:30 PM"],"correctIndex":2,"explanation":"Bắt đầu lúc 9 giờ tối (9:00 PM)."},
        {"id":"qb3-l4","skill":"listening","stage":"apply","prompt":"Why is traffic briefly stopped during the show?","promptVi":"Vì sao tạm dừng xe cộ khi cầu phun lửa?","options":["For visitor safety","For bridge painting","For morning market","For rain check"],"correctIndex":0,"explanation":"Để đảm bảo an toàn cho người xem trên cầu."},
        {"id":"qb3-s1","skill":"speaking","stage":"familiarize","text":"The dragon breathes fire on weekend nights.","textVi":"Con rồng phun lửa vào các tối cuối tuần."},
        {"id":"qb3-s2","skill":"speaking","stage":"understand","text":"The show starts at nine PM every weekend.","textVi":"Màn trình diễn bắt đầu lúc chín giờ tối mỗi cuối tuần."},
        {"id":"qb3-s3","skill":"speaking","stage":"apply","text":"Please arrive early for the best riverside view.","textVi":"Hãy đến sớm để có góc nhìn bờ sông đẹp nhất."}
      ]'::jsonb,
      'published'
    ) ON CONFLICT (topic_id, lesson_order) DO NOTHING;

    INSERT INTO pathway_stages (id, lesson_id, stage_key, stage_order, title, title_vi, description, audio_url, listening_questions_json, speaking_sentences_json)
    VALUES
      (
        '22222222-1111-4111-8111-000000000301', v_lesson3, 'familiarize', 1,
        'Familiarize · Fire & Water', 'Làm quen · Phun lửa & Nước',
        'Làm quen từ vựng lịch trình và hiệu ứng trình diễn cuối tuần.',
        v_audio_url,
        '[
          {"id":"b3-s1-l1","prompt":"What comes out of the dragon mouth first?","promptVi":"Đầu rồng phun ra thứ gì trước?","options":["Fire","Snow","Confetti","Sand"],"correctIndex":0,"explanation":"Phun lửa (fire) trước rồi tới phun nước.","errorRule":"Chú ý trình tự sự kiện (first / then)."},
          {"id":"b3-s1-l2","prompt":"What follows right after the fire bursts?","promptVi":"Ngay sau đợt phun lửa là gì?","options":["Water spray","Music bell","Bridge tilt","Train horn"],"correctIndex":0,"explanation":"Phun nước (water spray) tiếp theo.","errorRule":"Nghe cặp từ fire and water."},
          {"id":"b3-s1-l3","prompt":"When does the show take place?","promptVi":"Chương trình diễn ra vào buổi nào?","options":["At night","At noon","At dawn","At 3 PM"],"correctIndex":0,"explanation":"Diễn ra vào buổi tối (at night).","errorRule":"Nghe cụm thời gian cuối câu."},
          {"id":"b3-s1-l4","prompt":"Who gathers along Bach Dang Street?","promptVi":"Ai tập trung dọc đường Bạch Đằng?","options":["Crowds of tourists","Only runners","Construction crews","Bus drivers"],"correctIndex":0,"explanation":"Rất đông du khách đứng xem dọc bờ sông.","errorRule":"Nghe danh từ crowds of tourists."}
        ]'::jsonb,
        '[
          {"id":"b3-s1-s1","text":"The dragon breathes fire and water at night.","textVi":"Cầu rồng phun lửa và nước vào ban đêm."},
          {"id":"b3-s1-s2","text":"Crowds gather along the river to watch.","textVi":"Đám đông tập trung dọc sông để ngắm xem."}
        ]'::jsonb
      ),
      (
        '22222222-1111-4111-8111-000000000302', v_lesson3, 'understand', 2,
        'Understand · Show Schedule', 'Hiểu · Lịch trình cuối tuần',
        'Nắm chính xác ngày, giờ và lưu ý an toàn khi hướng dẫn khách.',
        v_audio_url,
        '[
          {"id":"b3-s2-l1","prompt":"At what exact time does the show begin?","promptVi":"Mấy giờ chính xác chương trình bắt đầu?","options":["8:00 PM","8:30 PM","9:00 PM","10:00 PM"],"correctIndex":2,"explanation":"Bắt đầu đúng 9:00 PM.","errorRule":"Nghe giờ chẵn với PM."},
          {"id":"b3-s2-l2","prompt":"Which two days host the show every week?","promptVi":"Hai ngày nào có trình diễn hàng tuần?","options":["Friday and Saturday","Saturday and Sunday","Monday and Friday","Tuesday and Thursday"],"correctIndex":1,"explanation":"Thứ Bảy và Chủ Nhật hàng tuần.","errorRule":"Phân biệt tên các ngày cuối tuần."},
          {"id":"b3-s2-l3","prompt":"How long does the whole performance last?","promptVi":"Toàn bộ màn trình diễn kéo dài khoảng bao lâu?","options":["About 5 minutes","About 15 minutes","About 45 minutes","About 2 hours"],"correctIndex":1,"explanation":"Kéo dài khoảng 15 phút.","errorRule":"Nghe khoảng thời gian với about + số phút."},
          {"id":"b3-s2-l4","prompt":"Why should tourists arrive 20 minutes early?","promptVi":"Vì sao du khách nên đến sớm 20 phút?","options":["To get a good viewing spot","To buy a train ticket","To paint the rail","To cross by ferry"],"correctIndex":0,"explanation":"Để chọn được vị trí đứng ngắm đẹp nhất.","errorRule":"Nghe mục đích sau câu khuyên nên đến sớm."}
        ]'::jsonb,
        '[
          {"id":"b3-s2-s1","text":"The show starts at nine PM every weekend.","textVi":"Màn trình diễn bắt đầu lúc chín giờ tối cuối tuần."},
          {"id":"b3-s2-s2","text":"It lasts about fifteen minutes for visitors.","textVi":"Chương trình kéo dài khoảng mười lăm phút."}
        ]'::jsonb
      ),
      (
        '22222222-1111-4111-8111-000000000303', v_lesson3, 'apply', 3,
        'Apply · Visitor Directions', 'Vận dụng · Chỉ đường & Lưu ý',
        'Hướng dẫn du khách di chuyển, giữ an toàn và trải nghiệm trọn vẹn.',
        v_audio_url,
        '[
          {"id":"b3-s3-l1","prompt":"What happens to vehicles on the bridge at 8:55 PM?","promptVi":"Xe cộ trên cầu thế nào lúc 8:55 tối?","options":["Traffic temporarily stops","Speed doubles","Trucks park on lanes","Buses turn back"],"correctIndex":0,"explanation":"Giao thông tạm dừng ngắn để đảm bảo an toàn.","errorRule":"Nghe động từ stops và trạng từ temporarily."},
          {"id":"b3-s3-l2","prompt":"Where should you stand to avoid getting wet?","promptVi":"Nên đứng ở đâu để tránh bị ướt khi phun nước?","options":["Slightly behind the head","Directly under the mouth","On the middle road","Inside the river"],"correctIndex":0,"explanation":"Đứng lùi nhẹ phía sau đầu rồng hoặc bên bờ sông.","errorRule":"Nghe giới từ chỉ vị trí an toàn."},
          {"id":"b3-s3-l3","prompt":"What can visitors do right after the show?","promptVi":"Du khách có thể làm gì ngay sau màn trình diễn?","options":["Walk around the night market","Board a morning flight","Visit an office","Take a subway"],"correctIndex":0,"explanation":"Dạo chợ đêm Sơn Trà ngay chân cầu.","errorRule":"Nghe địa điểm lân cận night market."},
          {"id":"b3-s3-l4","prompt":"How would you advise a friend before visiting?","promptVi":"Lời khuyên hữu ích nhất cho bạn bè là gì?","options":["Arrive early on Saturday night","Come on Monday noon","Bring heavy winter coats","Drive fast across the bridge"],"correctIndex":0,"explanation":"Đến sớm vào tối Thứ Bảy để xem trọn vẹn.","errorRule":"Tổng hợp lời khuyên phù hợp với ngữ cảnh."}
        ]'::jsonb,
        '[
          {"id":"b3-s3-s1","text":"Please arrive early for the best riverside view.","textVi":"Vui lòng đến sớm để có góc ngắm sông đẹp nhất."},
          {"id":"b3-s3-s2","text":"You can visit the night market after the show.","textVi":"Bạn có thể ghé chợ đêm sau màn trình diễn."}
        ]'::jsonb
      )
    ON CONFLICT (lesson_id, stage_key) DO NOTHING;

  END IF;
END $$;
