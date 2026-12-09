const { Pool } = require('pg');
const pool = new Pool({ connectionString: 'postgresql://archy_app:archyapp123@localhost:5432/archy' });

async function seedShadowing() {
  const topicId = 'a84e88ab-7d39-4ddd-9f6f-105e03991302';
  const audioUrl = '/api/v1/uploads/file/audio/57e38722-70aa-47e7-97df-3c3a80d891e3.mp3';
  const transcriptEn = 'Welcome to Da Nang, the city of famous bridges in Vietnam. The Dragon Bridge is 666 meters long and looks like a steel dragon. It breathes fire and water on weekend nights. The Han River Bridge is the first swing bridge in Vietnam. It turns 90 degrees at night to help big ships pass. The Thuan Phuoc Bridge is the longest suspension bridge in the country. These bridges are beautiful and famous symbols of Da Nang.';
  const transcriptVi = 'Chào mừng đến với Đà Nẵng, thành phố của những cây cầu nổi tiếng tại Việt Nam. Cầu Rồng dài 666 mét và trông giống như một con rồng thép. Cầu phun lửa và nước vào các tối cuối tuần. Cầu Sông Hàn là cây cầu quay đầu tiên ở Việt Nam. Cầu xoay 90 độ vào ban đêm để giúp tàu lớn đi qua. Cầu Thuận Phước là cây cầu treo dài nhất cả nước. Những cây cầu này là các biểu tượng xinh đẹp và nổi tiếng của Đà Nẵng.';

  const sentences = [
    {
      sentenceIndex: 1,
      text: 'Welcome to Da Nang, the city of famous bridges in Vietnam.',
      translation: 'Chào mừng đến với Đà Nẵng, thành phố của những cây cầu nổi tiếng tại Việt Nam.',
      hint: 'Nhấn rõ các từ khóa: Welcome, Da Nang, famous bridges.',
      maxSeconds: 15
    },
    {
      sentenceIndex: 2,
      text: 'The Dragon Bridge is 666 meters long and looks like a steel dragon.',
      translation: 'Cầu Rồng dài 666 mét và trông giống như một con rồng thép.',
      hint: 'Phát âm chuẩn cụm: Dragon Bridge, 666 meters, steel dragon.',
      maxSeconds: 18
    },
    {
      sentenceIndex: 3,
      text: 'It breathes fire and water on weekend nights.',
      translation: 'Cầu phun lửa và nước vào các tối cuối tuần.',
      hint: 'Nhấn mạnh động từ: breathes fire, and water, weekend nights.',
      maxSeconds: 15
    },
    {
      sentenceIndex: 4,
      text: 'The Han River Bridge is the first swing bridge in Vietnam.',
      translation: 'Cầu Sông Hàn là cây cầu quay đầu tiên ở Việt Nam.',
      hint: 'Phát âm chuẩn cụm thuật ngữ kiến trúc: swing bridge (cầu quay).',
      maxSeconds: 16
    },
    {
      sentenceIndex: 5,
      text: 'It turns 90 degrees at night to help big ships pass.',
      translation: 'Cầu xoay 90 độ vào ban đêm để giúp tàu lớn đi qua.',
      hint: "Ngắt nhẹ sau '90 degrees', nhấn rõ 'big ships pass'.",
      maxSeconds: 16
    },
    {
      sentenceIndex: 6,
      text: 'The Thuan Phuoc Bridge is the longest suspension bridge in the country.',
      translation: 'Cầu Thuận Phước là cây cầu treo dài nhất cả nước.',
      hint: 'Thuật ngữ kết cấu: suspension bridge /səˈspen.ʃən brɪdʒ/ (cầu treo).',
      maxSeconds: 18
    },
    {
      sentenceIndex: 7,
      text: 'These bridges are beautiful and famous symbols of Da Nang.',
      translation: 'Những cây cầu này là các biểu tượng xinh đẹp và nổi tiếng của Đà Nẵng.',
      hint: 'Ngữ điệu xuống giọng tự nhiên ở cuối câu: famous symbols of Da Nang.',
      maxSeconds: 16
    }
  ];

  const speaking = {
    targetText: transcriptEn,
    contextVietnamese: transcriptVi,
    maxSeconds: 114,
    sentences: sentences,
    keywords: ['Dragon Bridge', 'swing bridge', 'suspension bridge', 'steel dragon', 'symbols of Da Nang']
  };

  const existing = await pool.query('SELECT id FROM exercises WHERE topic_id = $1 AND type = $2', [topicId, 'speaking_shadowing']);
  if (existing.rows.length > 0) {
    const id = existing.rows[0].id;
    await pool.query(
      `UPDATE exercises SET 
        title = $1, title_vi = $2, instructions = $3, status = 'published', category = 'practice',
        audio_url = $4, transcript_en = $5, transcript_vi = $6, speaking_config = $7, updated_at = NOW()
       WHERE id = $8`,
      [
        'Nghe và nhắc lại — Shadowing Cầu Rồng',
        'Luyện phát âm & ngữ điệu các biểu tượng cầu Đà Nẵng',
        'Sinh viên nghe từng câu mẫu và nhại lại (shadowing) theo chuẩn phát âm và ngữ điệu kiến trúc.',
        audioUrl,
        transcriptEn,
        transcriptVi,
        JSON.stringify(speaking),
        id
      ]
    );
    console.log('Updated existing exercise:', id);
  } else {
    const res = await pool.query(
      `INSERT INTO exercises (
        id, topic_id, title, title_vi, type, category, instructions, level, sort_order, status,
        audio_url, transcript_en, transcript_vi, speaking_config, created_at, updated_at
      ) VALUES (
        gen_random_uuid(), $1, $2, $3, 'speaking_shadowing', 'practice', $4, 1, 4, 'published',
        $5, $6, $7, $8, NOW(), NOW()
      ) RETURNING id`,
      [
        topicId,
        'Nghe và nhắc lại — Shadowing Cầu Rồng',
        'Luyện phát âm & ngữ điệu các biểu tượng cầu Đà Nẵng',
        'Sinh viên nghe từng câu mẫu và nhại lại (shadowing) theo chuẩn phát âm và ngữ điệu kiến trúc.',
        audioUrl,
        transcriptEn,
        transcriptVi,
        JSON.stringify(speaking)
      ]
    );
    console.log('Created new Shadowing exercise:', res.rows[0].id);
  }

  pool.end();
}

seedShadowing().catch(e => { console.error(e); pool.end(); });
