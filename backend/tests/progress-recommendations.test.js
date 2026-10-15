const request = require('supertest');
const app = require('../src/app');
const { connectDB, disconnectDB } = require('../src/database/connection');
const User = require('../src/modules/users/user.model');
const Topic = require('../src/modules/topics/topic.model');
const Exercise = require('../src/modules/exercises/exercise.model');
const Attempt = require('../src/modules/attempts/attempt.model');

describe('Progress, History, Data Ownership & Recommendations API (M7)', () => {
  let student1Token;
  let student1Id;
  let student2Token;
  let student2Id;

  let topic1;
  let topic2;
  let exT1L1;
  let exT1L2;
  let exT2L1;

  beforeAll(async () => {
    await connectDB({ dbName: 'architecture_english_test' });
  });

  afterAll(async () => {
    await disconnectDB();
  });

  beforeEach(async () => {
    await User.deleteMany({});
    await Topic.deleteMany({});
    await Exercise.deleteMany({});
    await Attempt.deleteMany({});

    const passwordHash = await User.hashPassword('Pass@123456');

    // Create student 1
    const s1 = await User.create({
      email: 'student1@archy.edu.vn',
      displayName: 'Sinh Vien Mot',
      passwordHash,
      role: 'student',
      status: 'active',
      mustChangePassword: false,
    });
    student1Id = s1._id;

    const loginRes1 = await request(app).post('/api/v1/auth/login').send({
      email: 'student1@archy.edu.vn',
      password: 'Pass@123456',
    });
    student1Token = loginRes1.body.data.accessToken;

    // Create student 2
    const s2 = await User.create({
      email: 'student2@archy.edu.vn',
      displayName: 'Sinh Vien Hai',
      passwordHash,
      role: 'student',
      status: 'active',
      mustChangePassword: false,
    });
    student2Id = s2._id;

    const loginRes2 = await request(app).post('/api/v1/auth/login').send({
      email: 'student2@archy.edu.vn',
      password: 'Pass@123456',
    });
    student2Token = loginRes2.body.data.accessToken;

    // Create topics
    topic1 = await Topic.create({
      title: 'Topic 1: Architectural Studio',
      slug: 'topic-1-architectural-studio',
      description: 'Studio vocabulary',
      level: 1,
      order: 1,
      status: 'published',
    });

    topic2 = await Topic.create({
      title: 'Topic 2: Building Materials',
      slug: 'topic-2-building-materials',
      description: 'Materials description',
      level: 2,
      order: 2,
      status: 'published',
    });

    // Create exercises
    exT1L1 = await Exercise.create({
      topicId: topic1._id,
      title: 'Studio Essentials (Level 1)',
      type: 'listening_mcq',
      level: 1,
      order: 1,
      status: 'published',
      questions: [
        {
          qid: 'q1',
          prompt: 'What is drafting?',
          options: ['A', 'B'],
          correctAnswers: ['A'],
        },
      ],
    });

    exT1L2 = await Exercise.create({
      topicId: topic1._id,
      title: 'Advanced Studio (Level 2)',
      type: 'listening_fill_blank',
      level: 2,
      order: 2,
      status: 'published',
      questions: [
        {
          qid: 'q1',
          prompt: 'The ___ is large.',
          correctAnswers: ['model'],
        },
      ],
    });

    exT2L1 = await Exercise.create({
      topicId: topic2._id,
      title: 'Concrete & Steel (Level 1)',
      type: 'listening_mcq',
      level: 1,
      order: 1,
      status: 'published',
      questions: [
        {
          qid: 'q1',
          prompt: 'Which is stronger?',
          options: ['A', 'B'],
          correctAnswers: ['B'],
        },
      ],
    });
  });

  describe('Lịch sử luyện tập (GET /api/v1/attempts & GET /api/v1/attempts/:id)', () => {
    it('Lấy danh sách các lần luyện tập của sinh viên, hỗ trợ lọc theo skill, topicId và phân trang', async () => {
      // Create 3 attempts for student 1
      await Attempt.create({
        userId: student1Id,
        exerciseId: exT1L1._id,
        topicId: topic1._id,
        skill: 'listening',
        type: 'listening_mcq',
        submissionId: 'sub-1',
        requestFingerprint: 'fp-1',
        status: 'completed',
        result: { correct: 1, total: 1, percent: 100 },
        submittedAt: new Date(Date.now() - 3000),
      });

      await Attempt.create({
        userId: student1Id,
        exerciseId: exT1L2._id,
        topicId: topic1._id,
        skill: 'listening',
        type: 'listening_fill_blank',
        submissionId: 'sub-2',
        requestFingerprint: 'fp-2',
        status: 'completed',
        result: { correct: 0, total: 1, percent: 0 },
        submittedAt: new Date(Date.now() - 2000),
      });

      await Attempt.create({
        userId: student1Id,
        exerciseId: exT2L1._id,
        topicId: topic2._id,
        skill: 'listening',
        type: 'listening_mcq',
        submissionId: 'sub-3',
        requestFingerprint: 'fp-3',
        status: 'completed',
        result: { correct: 1, total: 1, percent: 100 },
        submittedAt: new Date(Date.now() - 1000),
      });

      // Attempt của student 2 (không được lẫn vào kết quả của student 1)
      await Attempt.create({
        userId: student2Id,
        exerciseId: exT1L1._id,
        topicId: topic1._id,
        skill: 'listening',
        type: 'listening_mcq',
        submissionId: 'sub-other',
        requestFingerprint: 'fp-other',
        status: 'completed',
        result: { correct: 1, total: 1, percent: 100 },
        submittedAt: new Date(),
      });

      // Call GET /api/v1/attempts for student 1
      const res = await request(app)
        .get('/api/v1/attempts')
        .set('Authorization', `Bearer ${student1Token}`);

      expect(res.status).toBe(200);
      expect(res.body.success).toBe(true);
      expect(res.body.data.length).toBe(3);
      expect(res.body.meta.total).toBe(3);
      // Sắp xếp giảm dần theo thời gian (sub-3 mới nhất lên đầu)
      expect(res.body.data[0].submissionId).toBe('sub-3');

      // Test filter by topicId
      const resFilterTopic = await request(app)
        .get(`/api/v1/attempts?topicId=${topic1._id}`)
        .set('Authorization', `Bearer ${student1Token}`);

      expect(resFilterTopic.status).toBe(200);
      expect(resFilterTopic.body.data.length).toBe(2);

      // Test pagination
      const resPage = await request(app)
        .get('/api/v1/attempts?page=1&limit=2')
        .set('Authorization', `Bearer ${student1Token}`);

      expect(resPage.status).toBe(200);
      expect(resPage.body.data.length).toBe(2);
      expect(resPage.body.meta.totalPages).toBe(2);
    });

    it('Sinh viên lấy chi tiết bản ghi luyện tập của mình thành công', async () => {
      const att = await Attempt.create({
        userId: student1Id,
        exerciseId: exT1L1._id,
        topicId: topic1._id,
        skill: 'listening',
        type: 'listening_mcq',
        submissionId: 'sub-detail',
        requestFingerprint: 'fp-detail',
        status: 'completed',
        result: { correct: 1, total: 1, percent: 100 },
      });

      const res = await request(app)
        .get(`/api/v1/attempts/${att._id}`)
        .set('Authorization', `Bearer ${student1Token}`);

      expect(res.status).toBe(200);
      expect(res.body.success).toBe(true);
      expect(res.body.data._id).toBe(att._id.toString());
      expect(res.body.data.exerciseId.title).toBe(exT1L1.title);
    });

    it('BẢO MẬT: Sinh viên KHÔNG THỂ xem bản ghi của người khác -> 404 NOT_FOUND', async () => {
      const attOfStudent2 = await Attempt.create({
        userId: student2Id,
        exerciseId: exT1L1._id,
        topicId: topic1._id,
        skill: 'listening',
        type: 'listening_mcq',
        submissionId: 'sub-s2',
        requestFingerprint: 'fp-s2',
        status: 'completed',
        result: { correct: 1, total: 1, percent: 100 },
      });

      // Student 1 cố truy cập attempt của Student 2
      const res = await request(app)
        .get(`/api/v1/attempts/${attOfStudent2._id}`)
        .set('Authorization', `Bearer ${student1Token}`);

      expect(res.status).toBe(404);
      expect(res.body.success).toBe(false);
      expect(res.body.error.code).toBe('NOT_FOUND');
    });
  });

  describe('Quyền tự quyết dữ liệu & Xóa lịch sử (DELETE /api/v1/attempts)', () => {
    it('BẢO MẬT: Sinh viên KHÔNG THỂ xóa bản ghi của người khác -> 404 NOT_FOUND', async () => {
      const attOfStudent2 = await Attempt.create({
        userId: student2Id,
        exerciseId: exT1L1._id,
        topicId: topic1._id,
        skill: 'listening',
        type: 'listening_mcq',
        submissionId: 'sub-delete-other',
        requestFingerprint: 'fp-delete-other',
        status: 'completed',
      });

      const res = await request(app)
        .delete(`/api/v1/attempts/${attOfStudent2._id}`)
        .set('Authorization', `Bearer ${student1Token}`);

      expect(res.status).toBe(404);

      // Xác minh bản ghi của Student 2 vẫn còn nguyên
      const checkAtt = await Attempt.findById(attOfStudent2._id);
      expect(checkAtt).not.toBeNull();
    });

    it('Sinh viên xóa 1 bản ghi luyện tập của mình thành công -> 200 OK', async () => {
      const att = await Attempt.create({
        userId: student1Id,
        exerciseId: exT1L1._id,
        topicId: topic1._id,
        skill: 'listening',
        type: 'listening_mcq',
        submissionId: 'sub-del-1',
        requestFingerprint: 'fp-del-1',
        status: 'completed',
      });

      const res = await request(app)
        .delete(`/api/v1/attempts/${att._id}`)
        .set('Authorization', `Bearer ${student1Token}`);

      expect(res.status).toBe(200);
      expect(res.body.success).toBe(true);
      expect(res.body.data.deletedId).toBe(att._id.toString());

      // Gọi lại GET -> 404
      const resGet = await request(app)
        .get(`/api/v1/attempts/${att._id}`)
        .set('Authorization', `Bearer ${student1Token}`);
      expect(resGet.status).toBe(404);
    });

    it('Xóa toàn bộ lịch sử: Từ chối nếu thiếu confirm: true -> 400 VALIDATION_ERROR', async () => {
      const res = await request(app)
        .delete('/api/v1/attempts')
        .set('Authorization', `Bearer ${student1Token}`)
        .send({});

      expect(res.status).toBe(400);
      expect(res.body.error.code).toBe('VALIDATION_ERROR');
    });

    it('Xóa toàn bộ lịch sử thành công: Xóa toàn bộ của mình nhưng giữ nguyên của người khác', async () => {
      // 2 attempts của student 1
      await Attempt.create([
        {
          userId: student1Id,
          exerciseId: exT1L1._id,
          topicId: topic1._id,
          skill: 'listening',
          type: 'listening_mcq',
          submissionId: 's1-att-1',
          requestFingerprint: 'fp-s1-1',
          status: 'completed',
        },
        {
          userId: student1Id,
          exerciseId: exT1L2._id,
          topicId: topic1._id,
          skill: 'listening',
          type: 'listening_fill_blank',
          submissionId: 's1-att-2',
          requestFingerprint: 'fp-s1-2',
          status: 'completed',
        },
      ]);

      // 1 attempt của student 2
      const s2Att = await Attempt.create({
        userId: student2Id,
        exerciseId: exT1L1._id,
        topicId: topic1._id,
        skill: 'listening',
        type: 'listening_mcq',
        submissionId: 's2-att-1',
        requestFingerprint: 'fp-s2-1',
        status: 'completed',
      });

      const res = await request(app)
        .delete('/api/v1/attempts')
        .set('Authorization', `Bearer ${student1Token}`)
        .send({ confirm: true });

      expect(res.status).toBe(200);
      expect(res.body.data.deletedCount).toBe(2);

      // Student 1 kiểm tra lịch sử -> trống
      const resS1 = await request(app)
        .get('/api/v1/attempts')
        .set('Authorization', `Bearer ${student1Token}`);
      expect(resS1.body.data.length).toBe(0);

      // Student 2 kiểm tra lịch sử -> vẫn còn nguyên 1 bài
      const resS2 = await request(app)
        .get('/api/v1/attempts')
        .set('Authorization', `Bearer ${student2Token}`);
      expect(resS2.body.data.length).toBe(1);
      expect(resS2.body.data[0]._id).toBe(s2Att._id.toString());
    });
  });

  describe('Tiến độ động & Tự động đồng bộ sau khi xóa dữ liệu (GET /api/v1/progress/summary)', () => {
    it('Tính toán tiến độ động chính xác và tự động cập nhật lại khi xóa bản ghi luyện tập', async () => {
      // Tạo 2 attempts cho student 1: 1 bài 100%, 1 bài 50%
      const att1 = await Attempt.create({
        userId: student1Id,
        exerciseId: exT1L1._id,
        topicId: topic1._id,
        skill: 'listening',
        type: 'listening_mcq',
        submissionId: 'dyn-1',
        requestFingerprint: 'fp-dyn-1',
        status: 'completed',
        result: { correct: 2, total: 2, percent: 100 },
        submittedAt: new Date(Date.now() - 2000),
      });

      await Attempt.create({
        userId: student1Id,
        exerciseId: exT1L2._id,
        topicId: topic1._id,
        skill: 'listening',
        type: 'listening_fill_blank',
        submissionId: 'dyn-2',
        requestFingerprint: 'fp-dyn-2',
        status: 'completed',
        result: { correct: 1, total: 2, percent: 50 },
        submittedAt: new Date(Date.now() - 1000),
      });

      // Lấy summary ban đầu
      const res1 = await request(app)
        .get('/api/v1/progress/summary')
        .set('Authorization', `Bearer ${student1Token}`);

      expect(res1.status).toBe(200);
      expect(res1.body.data.totalCompleted).toBe(2);
      expect(res1.body.data.recent.length).toBe(2);

      const topic1Summary1 = res1.body.data.byTopic.find(
        (t) => t.topicId === topic1._id.toString()
      );
      expect(topic1Summary1).toBeDefined();
      expect(topic1Summary1.completedExercises).toBe(2);
      expect(topic1Summary1.totalPublishedExercises).toBe(2);
      // Điểm trung bình (100 + 50) / 2 = 75%
      expect(topic1Summary1.averagePercent).toBe(75);

      // Sinh viên xóa att1 (bài 100%)
      await request(app)
        .delete(`/api/v1/attempts/${att1._id}`)
        .set('Authorization', `Bearer ${student1Token}`);

      // Lấy summary sau khi xóa
      const res2 = await request(app)
        .get('/api/v1/progress/summary')
        .set('Authorization', `Bearer ${student1Token}`);

      expect(res2.body.data.totalCompleted).toBe(1);
      expect(res2.body.data.recent.length).toBe(1);

      const topic1Summary2 = res2.body.data.byTopic.find(
        (t) => t.topicId === topic1._id.toString()
      );
      expect(topic1Summary2.completedExercises).toBe(1);
      // Điểm trung bình mới chỉ còn bài 50%
      expect(topic1Summary2.averagePercent).toBe(50);
    });
  });

  describe('Thuật toán đề xuất bài học tiếp theo (GET /api/v1/recommendations/next)', () => {
    it('Nhánh NO_CONTENT: Trả về exercise: null khi không có bài học nào được công bố', async () => {
      // Ẩn toàn bộ bài tập
      await Exercise.updateMany({}, { status: 'draft' });

      const res = await request(app)
        .get('/api/v1/recommendations/next')
        .set('Authorization', `Bearer ${student1Token}`);

      expect(res.status).toBe(200);
      expect(res.body.data.exercise).toBeNull();
      expect(res.body.data.reasonCode).toBe('NO_CONTENT');
    });

    it('Nhánh 1 (START): Sinh viên mới chưa làm bài nào -> Đề xuất bài published đầu tiên', async () => {
      const res = await request(app)
        .get('/api/v1/recommendations/next')
        .set('Authorization', `Bearer ${student1Token}`);

      expect(res.status).toBe(200);
      expect(res.body.data.reasonCode).toBe('START');
      expect(res.body.data.exercise.id).toBe(exT1L1._id.toString());
    });

    it('Nhánh 2 (REVIEW_TOPIC & biên 59%): Làm bài nghe đạt 59% (< 60) -> Đề xuất củng cố chủ đề', async () => {
      await Attempt.create({
        userId: student1Id,
        exerciseId: exT1L1._id,
        topicId: topic1._id,
        skill: 'listening',
        type: 'listening_mcq',
        submissionId: 'rec-low',
        requestFingerprint: 'fp-rec-low',
        status: 'completed',
        result: { correct: 59, total: 100, percent: 59 }, // Ngưỡng biên 59% < 60%
        submittedAt: new Date(),
      });

      const res = await request(app)
        .get('/api/v1/recommendations/next')
        .set('Authorization', `Bearer ${student1Token}`);

      expect(res.status).toBe(200);
      expect(res.body.data.reasonCode).toBe('REVIEW_TOPIC');
      // Đề xuất bài luyện nghe trong chủ đề 1 để củng cố
      expect(res.body.data.exercise.topicId).toBe(topic1._id.toString());
    });

    it('Nhánh 3 (LEVEL_UP & biên 85%): Làm bài đạt 85% (>= 85) -> Đề xuất bài level cao hơn', async () => {
      await Attempt.create({
        userId: student1Id,
        exerciseId: exT1L1._id,
        topicId: topic1._id,
        skill: 'listening',
        type: 'listening_mcq',
        submissionId: 'rec-high',
        requestFingerprint: 'fp-rec-high',
        status: 'completed',
        result: { correct: 85, total: 100, percent: 85 }, // Ngưỡng biên 85% >= 85%
        submittedAt: new Date(),
      });

      const res = await request(app)
        .get('/api/v1/recommendations/next')
        .set('Authorization', `Bearer ${student1Token}`);

      expect(res.status).toBe(200);
      expect(res.body.data.reasonCode).toBe('LEVEL_UP');
      // exT1L2 có level = 2 (cao hơn exT1L1 có level = 1 cùng topic 1)
      expect(res.body.data.exercise.id).toBe(exT1L2._id.toString());
    });

    it('Nhánh 4 (CONTINUE & biên 60% và 84%): Làm bài đạt 84% -> Đề xuất bài kế tiếp theo lộ trình chung', async () => {
      await Attempt.create({
        userId: student1Id,
        exerciseId: exT1L1._id,
        topicId: topic1._id,
        skill: 'listening',
        type: 'listening_mcq',
        submissionId: 'rec-mid',
        requestFingerprint: 'fp-rec-mid',
        status: 'completed',
        result: { correct: 84, total: 100, percent: 84 }, // Ngưỡng biên 84%
        submittedAt: new Date(),
      });

      const res = await request(app)
        .get('/api/v1/recommendations/next')
        .set('Authorization', `Bearer ${student1Token}`);

      expect(res.status).toBe(200);
      expect(res.body.data.reasonCode).toBe('CONTINUE');
      expect(res.body.data.exercise.id).toBe(exT1L2._id.toString());
    });

    it('Nhánh 5 (PRACTICE_AGAIN): Đã hoàn thành tất cả các bài published -> Đề xuất bài làm lâu nhất', async () => {
      // Làm cả 3 bài
      await Attempt.create([
        {
          userId: student1Id,
          exerciseId: exT1L1._id,
          topicId: topic1._id,
          skill: 'listening',
          type: 'listening_mcq',
          submissionId: 'all-1',
          requestFingerprint: 'fp-all-1',
          status: 'completed',
          result: { correct: 1, total: 1, percent: 80 },
          submittedAt: new Date(Date.now() - 5000), // Làm lâu nhất
        },
        {
          userId: student1Id,
          exerciseId: exT1L2._id,
          topicId: topic1._id,
          skill: 'listening',
          type: 'listening_fill_blank',
          submissionId: 'all-2',
          requestFingerprint: 'fp-all-2',
          status: 'completed',
          result: { correct: 1, total: 1, percent: 80 },
          submittedAt: new Date(Date.now() - 3000),
        },
        {
          userId: student1Id,
          exerciseId: exT2L1._id,
          topicId: topic2._id,
          skill: 'listening',
          type: 'listening_mcq',
          submissionId: 'all-3',
          requestFingerprint: 'fp-all-3',
          status: 'completed',
          result: { correct: 1, total: 1, percent: 80 },
          submittedAt: new Date(Date.now() - 1000),
        },
      ]);

      const res = await request(app)
        .get('/api/v1/recommendations/next')
        .set('Authorization', `Bearer ${student1Token}`);

      expect(res.status).toBe(200);
      expect(res.body.data.reasonCode).toBe('PRACTICE_AGAIN');
      // exT1L1 làm lâu nhất nên được gợi ý luyện lại
      expect(res.body.data.exercise.id).toBe(exT1L1._id.toString());
    });
  });
});
