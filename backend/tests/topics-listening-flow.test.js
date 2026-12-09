const request = require('supertest');
const app = require('../src/app');
const { connectDB, disconnectDB } = require('../src/database/connection');

beforeAll(async () => {
  await connectDB();
});

afterAll(async () => {
  await disconnectDB();
});

describe('Luồng 2: Quản lý & Xuất bản 3 Chủ đề Đà Nẵng (Admin) + Học Nghe hiểu tổng quát (Student App)', () => {
  let adminToken = '';
  let studentToken = '';
  let tempTopicId = '';

  beforeAll(async () => {
    const adminLogin = await request(app).post('/api/v1/auth/login').send({
      email: 'admin@archy.edu.vn',
      password: 'Admin@12345',
      clientType: 'mobile',
    });
    adminToken = adminLogin.body.data.accessToken;

    const studentLogin = await request(app).post('/api/v1/auth/login').send({
      email: 'minhanh.k22@arch.edu.vn',
      password: 'Student@12345',
      clientType: 'mobile',
    });
    studentToken = studentLogin.body.data.accessToken;
  });

  it('1. [Admin Web] Lấy danh sách chủ đề có đủ 3 chủ đề Giao tiếp hằng ngày tại Đà Nẵng', async () => {
    const res = await request(app)
      .get('/api/v1/admin/topics?category=daily_communication')
      .set('Authorization', `Bearer ${adminToken}`);

    expect(res.status).toBe(200);
    expect(res.body.success).toBe(true);
    const items = res.body.data.items;
    expect(items.length).toBeGreaterThanOrEqual(3);

    const slugs = items.map((t) => t.slug);
    expect(slugs).toContain('greeting-exploring-han-river-bridges-da-nang');
    expect(slugs).toContain('asking-for-directions-around-da-nang-city');
    expect(slugs).toContain('coffee-chat-coastal-spaces-son-tra-da-nang');
  });

  it('2. [Admin Web] Soạn chủ đề mới (Draft) -> Cập nhật -> Xuất bản (Publish) -> Ẩn -> Xóa', async () => {
    // Dọn dẹp nếu có bản nháp cũ từ lần test trước
    const listRes = await request(app)
      .get('/api/v1/admin/topics')
      .set('Authorization', `Bearer ${adminToken}`);
    const oldTemp = (listRes.body?.data?.items || []).find((t) =>
      t.slug && t.slug.startsWith('visiting-han-market')
    );
    if (oldTemp) {
      await request(app)
        .delete(`/api/v1/admin/topics/${oldTemp.id}?force=true`)
        .set('Authorization', `Bearer ${adminToken}`);
    }

    // Tạo chủ đề nháp
    const uniqueSlug = `visiting-han-market-da-nang-${Date.now()}`;
    const createRes = await request(app)
      .post('/api/v1/admin/topics')
      .set('Authorization', `Bearer ${adminToken}`)
      .send({
        title: 'Visiting Han Market in Da Nang',
        titleVi: 'Tham quan & Mua sắm tại Chợ Hàn – Đà Nẵng',
        slug: uniqueSlug,
        category: 'daily_communication',
        cefrLevel: 'A1',
        level: 1,
        order: 4,
        description: 'Giao tiếp mua sắm đặc sản và hỏi giá hằng ngày tại chợ Hàn Đà Nẵng.',
        status: 'draft',
      });

    expect(createRes.status).toBe(201);
    expect(createRes.body.data.topic.status).toBe('draft');
    tempTopicId = createRes.body.data.topic.id;

    // Xuất bản chủ đề
    const pubRes = await request(app)
      .post(`/api/v1/admin/topics/${tempTopicId}/publish`)
      .set('Authorization', `Bearer ${adminToken}`);
    expect(pubRes.status).toBe(200);
    expect(pubRes.body.data.topic.status).toBe('published');

    // Ẩn chủ đề
    const hideRes = await request(app)
      .post(`/api/v1/admin/topics/${tempTopicId}/hide`)
      .set('Authorization', `Bearer ${adminToken}`);
    expect(hideRes.status).toBe(200);
    expect(hideRes.body.data.topic.status).toBe('hidden');

    // Xóa chủ đề thử nghiệm
    const delRes = await request(app)
      .delete(`/api/v1/admin/topics/${tempTopicId}?force=true`)
      .set('Authorization', `Bearer ${adminToken}`);
    expect(delRes.status).toBe(200);
  });

  it('3. [Student Mobile App] Sinh viên xem danh sách 3 chủ đề Đà Nẵng đã xuất bản', async () => {
    const res = await request(app)
      .get('/api/v1/topics')
      .set('Authorization', `Bearer ${studentToken}`);

    expect(res.status).toBe(200);
    expect(res.body.success).toBe(true);
    const topics = res.body.data.topics;
    expect(topics.length).toBeGreaterThanOrEqual(3);

    const danangTopic1 = topics.find((t) => t.id === 'd1111111-1111-4111-8111-111111111101');
    expect(danangTopic1).toBeDefined();
    expect(danangTopic1.titleVi).toContain('Đà Nẵng');
    expect(danangTopic1.exercises.length).toBeGreaterThanOrEqual(1);
  });

  let listeningExerciseId = 'e1111111-1111-4111-8111-111111111101';

  it('4. [Student Mobile App] Sinh viên chọn Chủ đề Đà Nẵng -> Lấy bài Nghe hiểu tổng quát (gồm Audio + 2 bản Transcript Anh & Việt)', async () => {
    const res = await request(app)
      .get('/api/v1/topics/d1111111-1111-4111-8111-111111111101')
      .set('Authorization', `Bearer ${studentToken}`);

    expect(res.status).toBe(200);
    const topic = res.body.data.topic;
    const generalListening = topic.exercises.find((e) => e.type === 'listening_general');

    expect(generalListening).toBeDefined();
    listeningExerciseId = generalListening.id;
    expect(generalListening.audioUrl).toContain('/api/v1/audio/');
    expect(generalListening.transcriptEn).toContain('Dragon Bridge');
    expect(generalListening.transcriptVi).toContain('Cầu Rồng');
    expect(generalListening.questions.length).toBe(3);

    // Kiểm tra stream file Audio thực tế
    const audioRes = await request(app).get(generalListening.audioUrl);
    expect(audioRes.status).toBe(200);
    expect(audioRes.headers['content-type']).toContain('audio/');
  });

  it('5. [Student Mobile App] Sinh viên nộp bài Nghe hiểu tổng quát và được chấm điểm chính xác', async () => {
    const res = await request(app)
      .post('/api/v1/attempts/listening')
      .set('Authorization', `Bearer ${studentToken}`)
      .send({
        exerciseId: listeningExerciseId,
        submissionId: `test_sub_${Date.now()}`,
        answers: [
          { qid: 'q1', value: 'Greeting a visitor and talking about the Dragon Bridge in Da Nang' },
          { qid: 'q2', value: 'By the Han River near the Dragon Bridge' },
          { qid: 'q3', value: 'The dragon breathes fire and water' },
        ],
      });

    expect(res.status).toBe(201);
    expect(res.body.success).toBe(true);
    expect(res.body.data.attempt.result.correct).toBe(3);
    expect(res.body.data.attempt.result.total).toBe(3);
    expect(res.body.data.attempt.result.percent).toBe(100);
  });
});
