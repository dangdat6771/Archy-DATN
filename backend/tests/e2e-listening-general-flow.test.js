const request = require('supertest');
const app = require('../src/app');
const { connectDB, getPool } = require('../src/database/connection');
const { repositories } = require('../src/database/repositories');

describe('E2E Test: Admin soạn bài tập Nghe hiểu tổng quát -> Công bố -> Sinh viên vào App làm bài', () => {
  let adminToken = '';
  let studentToken = '';
  let createdExerciseId = '';
  let testTopicId = '';

  beforeAll(async () => {
    await connectDB();

    // 1. Admin login
    const adminRes = await request(app)
      .post('/api/v1/auth/login')
      .send({
        email: 'admin@archy.edu.vn',
        password: 'Admin@12345',
        clientType: 'web',
      });
    expect(adminRes.status).toBe(200);
    adminToken = adminRes.body.data.accessToken;

    // 2. Student login
    const studentRes = await request(app)
      .post('/api/v1/auth/login')
      .send({
        email: 'minhanh.k22@arch.edu.vn',
        password: 'Student@12345',
        clientType: 'mobile',
      });
    expect(studentRes.status).toBe(200);
    studentToken = studentRes.body.data.accessToken;

    // 3. Get Da Nang topic UUID
    const topicsRes = await request(app)
      .get('/api/v1/admin/topics')
      .set('Authorization', `Bearer ${adminToken}`);
    expect(topicsRes.status).toBe(200);
    const targetTopic = topicsRes.body.data.items.find((t) => t.slug.includes('cau-rong')) || topicsRes.body.data.items[0];
    testTopicId = targetTopic.id;
  });

  afterAll(async () => {
    if (createdExerciseId) {
      await repositories.attempts.deleteByExerciseId?.(createdExerciseId);
      await repositories.exercises.delete(createdExerciseId);
    }
    const pool = getPool();
    if (pool) {
      await pool.end().catch(() => {});
    }
  });

  test('Bước 1: [Admin Web] Tạo bài tập Nghe hiểu tổng quát ở trạng thái Draft', async () => {
    const payload = {
      topicId: testTopicId,
      title: 'E2E Test: Dragon Bridge Architecture & Han River',
      titleVi: 'Kiểm thử E2E: Kiến trúc Cầu Rồng & Sông Hàn',
      type: 'listening_general',
      category: 'practice',
      instructions: 'Nghe đoạn hội thoại và chọn ý chính phù hợp nhất.',
      cefrLevel: 'A1',
      order: 10,
      audioUrl: '/api/v1/audio/a1111111-1111-4111-8111-111111111101',
      transcriptEn: 'Minh: Hi Emma! Welcome to Da Nang. Look at the Dragon Bridge across the Han River. It breathes fire and water every Saturday night.\nEmma: That is spectacular!',
      transcriptVi: 'Minh: Chào Emma! Chào mừng đến với Đà Nẵng. Hãy nhìn Cầu Rồng bắc qua sông Hàn kìa. Cầu phun lửa và nước vào mỗi tối thứ Bảy.\nEmma: Thật ngoạn mục!',
      status: 'draft',
      questions: [
        {
          qid: 'q1',
          prompt: 'What special feature does the Dragon Bridge have on weekend nights?',
          promptVi: 'Cầu Rồng có đặc điểm gì đặc biệt vào các tối cuối tuần?',
          options: [
            'A. It plays live classical music',
            'B. It breathes fire and water',
            'C. It opens for big cargo ships',
            'D. It closes completely to pedestrians',
          ],
          correctAnswers: ['B. It breathes fire and water'],
          explanation: 'Đoạn hội thoại nêu rõ: "It breathes fire and water every Saturday night."',
        },
      ],
    };

    const res = await request(app)
      .post('/api/v1/admin/exercises')
      .set('Authorization', `Bearer ${adminToken}`)
      .send(payload);

    if (res.status !== 201) {
      console.log('STEP 1 STATUS:', res.status, 'BODY:', JSON.stringify(res.body));
    }

    expect(res.status).toBe(201);
    expect(res.body.success).toBe(true);
    expect(res.body.data.exercise.id).toBeDefined();
    expect(res.body.data.exercise.status).toBe('draft');
    expect(res.body.data.exercise.titleVi).toBe('Kiểm thử E2E: Kiến trúc Cầu Rồng & Sông Hàn');
    expect(res.body.data.exercise.transcriptEn).toContain('Dragon Bridge across the Han River');
    expect(res.body.data.exercise.transcriptVi).toContain('Cầu Rồng bắc qua sông Hàn');

    createdExerciseId = res.body.data.exercise.id;
  });

  test('Bước 2: [Student App] Sinh viên CHƯA thấy bài tập khi còn ở trạng thái Draft', async () => {
    const res = await request(app)
      .get(`/api/v1/topics/${testTopicId}`)
      .set('Authorization', `Bearer ${studentToken}`);

    expect(res.status).toBe(200);
    const exercises = res.body.data.topic.exercises || [];
    const found = exercises.find((e) => e.id === createdExerciseId);
    expect(found).toBeUndefined();
  });

  test('Bước 3: [Admin Web] Admin bấm "Công bố" (Publish) bài tập', async () => {
    const res = await request(app)
      .post(`/api/v1/admin/exercises/${createdExerciseId}/publish`)
      .set('Authorization', `Bearer ${adminToken}`);

    expect(res.status).toBe(200);
    expect(res.body.success).toBe(true);
    expect(res.body.data.exercise.status).toBe('published');
  });

  test('Bước 4: [Student App] Sinh viên vào Topic -> Nhóm luyện nghe thấy bài tập vừa công bố', async () => {
    const res = await request(app)
      .get(`/api/v1/topics/${testTopicId}`)
      .set('Authorization', `Bearer ${studentToken}`);

    expect(res.status).toBe(200);
    const exercises = res.body.data.topic.exercises || [];
    const ex = exercises.find((e) => e.id === createdExerciseId);
    expect(ex).toBeDefined();
    expect(ex.type).toBe('listening_general');
    expect(ex.title).toBe('E2E Test: Dragon Bridge Architecture & Han River');
    expect(ex.titleVi).toBe('Kiểm thử E2E: Kiến trúc Cầu Rồng & Sông Hàn');
    expect(ex.audioUrl).toBe('/api/v1/audio/a1111111-1111-4111-8111-111111111101');
    // Song ngữ transcript
    expect(ex.transcriptEn).toBeDefined();
    expect(ex.transcriptVi).toBeDefined();
    expect(ex.questions.length).toBe(1);
    expect(ex.questions[0].promptVi).toBe('Cầu Rồng có đặc điểm gì đặc biệt vào các tối cuối tuần?');
  });

  test('Bước 5: [Student App] Sinh viên mở bài làm, phát Audio và xem Song ngữ Transcript', async () => {
    // Gọi endpoint lấy chi tiết bài tập
    const res = await request(app)
      .get(`/api/v1/exercises/${createdExerciseId}`)
      .set('Authorization', `Bearer ${studentToken}`);

    expect(res.status).toBe(200);
    const ex = res.body.data.exercise;
    expect(ex.transcriptEn).toContain('Dragon Bridge across the Han River');
    expect(ex.transcriptVi).toContain('Cầu Rồng bắc qua sông Hàn');

    // Kiểm tra Audio stream
    const audioRes = await request(app).get(ex.audioUrl);
    expect(audioRes.status).toBe(200);
    expect(audioRes.header['content-type']).toMatch(/audio/);
  });

  test('Bước 6: [Student App] Sinh viên nộp bài làm và nhận kết quả tức thì', async () => {
    const attemptPayload = {
      exerciseId: createdExerciseId,
      submissionId: `sub_e2e_${Date.now()}`,
      answers: [
        { qid: 'q1', value: 'B. It breathes fire and water' },
      ],
    };

    const res = await request(app)
      .post('/api/v1/attempts/listening')
      .set('Authorization', `Bearer ${studentToken}`)
      .send(attemptPayload);

    expect(res.status).toBe(201);
    expect(res.body.success).toBe(true);
    expect(res.body.data.attempt.result.percent).toBe(100);
    expect(res.body.data.attempt.result.correct).toBe(1);
    expect(res.body.data.attempt.itemResults[0].isCorrect).toBe(true);
    expect(res.body.data.attempt.itemResults[0].explanation).toContain('It breathes fire and water');
  });
});
