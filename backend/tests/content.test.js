const request = require('supertest');
const path = require('path');
const fs = require('fs');
const app = require('../src/app');
const { connectDB, disconnectDB } = require('../src/database/connection');
const User = require('../src/modules/users/user.model');
const Topic = require('../src/modules/topics/topic.model');
const Exercise = require('../src/modules/exercises/exercise.model');
const AudioAsset = require('../src/modules/audio/audio.model');
const { STORAGE_DIR } = require('../src/modules/audio/audio.service');

describe('Content Management API — Topics, Exercises, Audio (M3)', () => {
  let adminToken;
  let studentToken;
  let validAudioAssetId;

  beforeAll(async () => {
    await connectDB({ dbName: 'architecture_english_test' });
  });

  beforeEach(async () => {
    await User.deleteMany({});
    await Topic.deleteMany({});
    await Exercise.deleteMany({});
    await AudioAsset.deleteMany({});

    // Tạo Admin
    const adminHash = await User.hashPassword('AdminPass123');
    await User.create({
      email: 'admin@archy.edu.vn',
      displayName: 'Admin User',
      passwordHash: adminHash,
      role: 'admin',
      status: 'active',
      mustChangePassword: false,
    });

    const adminLogin = await request(app).post('/api/v1/auth/login').send({
      email: 'admin@archy.edu.vn',
      password: 'AdminPass123',
    });
    adminToken = adminLogin.body.data.accessToken;

    // Tạo Student
    const studentHash = await User.hashPassword('StudentPass123');
    await User.create({
      email: 'student@archy.edu.vn',
      displayName: 'Student User',
      passwordHash: studentHash,
      role: 'student',
      status: 'active',
      mustChangePassword: false,
    });

    const studentLogin = await request(app).post('/api/v1/auth/login').send({
      email: 'student@archy.edu.vn',
      password: 'StudentPass123',
    });
    studentToken = studentLogin.body.data.accessToken;

    // Tạo một AudioAsset mẫu cho test bài nghe
    const sampleStorageKey = 'sample-test-audio.mp3';
    const sampleFilePath = path.join(STORAGE_DIR, sampleStorageKey);
    fs.writeFileSync(sampleFilePath, Buffer.from([0xff, 0xfb, 0x90, 0x64])); // Fake MP3 header

    const asset = await AudioAsset.create({
      storageType: 'local',
      storageKey: sampleStorageKey,
      originalFilename: 'sample.mp3',
      mimeType: 'audio/mpeg',
      sizeBytes: 1024,
      status: 'active',
    });
    validAudioAssetId = asset._id;
  });

  afterAll(async () => {
    await User.deleteMany({});
    await Topic.deleteMany({});
    await Exercise.deleteMany({});
    await AudioAsset.deleteMany({});
    await disconnectDB();
  });

  describe('Quản lý Chủ đề (Topics)', () => {
    it('Admin tạo chủ đề mới (trạng thái ban đầu là draft)', async () => {
      const res = await request(app)
        .post('/api/v1/admin/topics')
        .set('Authorization', `Bearer ${adminToken}`)
        .send({
          title: 'Introducing Yourself',
          slug: 'introducing-yourself',
          description: 'Làm quen và giới thiệu bản thân trong ngành Kiến trúc',
          level: 1,
          isDemo: true,
        });

      expect(res.status).toBe(201);
      expect(res.body.success).toBe(true);
      expect(res.body.data.topic.status).toBe('draft');
      expect(res.body.data.topic.slug).toBe('introducing-yourself');
    });

    it('Sinh viên KHÔNG nhìn thấy chủ đề ở trạng thái draft', async () => {
      await Topic.create({
        title: 'Chủ đề nháp chưa công bố',
        slug: 'draft-topic',
        level: 1,
        status: 'draft',
      });

      const res = await request(app)
        .get('/api/v1/topics')
        .set('Authorization', `Bearer ${studentToken}`);

      expect(res.status).toBe(200);
      expect(res.body.data.topics).toHaveLength(0); // Không hiển thị bản nháp
    });

    it('Admin công bố chủ đề -> Sinh viên nhìn thấy chủ đề', async () => {
      const topic = await Topic.create({
        title: 'In the Design Studio',
        slug: 'in-the-design-studio',
        level: 1,
        status: 'draft',
      });

      // Admin publish
      const pubRes = await request(app)
        .post(`/api/v1/admin/topics/${topic._id}/publish`)
        .set('Authorization', `Bearer ${adminToken}`);

      expect(pubRes.status).toBe(200);
      expect(pubRes.body.data.topic.status).toBe('published');

      // Sinh viên xem danh sách
      const studentRes = await request(app)
        .get('/api/v1/topics')
        .set('Authorization', `Bearer ${studentToken}`);

      expect(studentRes.status).toBe(200);
      expect(studentRes.body.data.topics).toHaveLength(1);
      expect(studentRes.body.data.topics[0].slug).toBe('in-the-design-studio');
    });
  });

  describe('Upload và Stream Audio (Audio Assets)', () => {
    it('Từ chối upload file không phải định dạng MP3', async () => {
      const res = await request(app)
        .post('/api/v1/admin/audio')
        .set('Authorization', `Bearer ${adminToken}`)
        .attach('file', Buffer.from('not an audio file'), 'document.txt');

      expect(res.status).toBe(400);
      expect(res.body.error.message).toContain('chỉ chấp nhận định dạng audio/mpeg');
    });

    it('Upload file MP3 thành công và sinh storageKey UUID', async () => {
      const dummyMp3Buffer = Buffer.from([0xff, 0xfb, 0x90, 0x64, 0x00, 0x00]);

      const res = await request(app)
        .post('/api/v1/admin/audio')
        .set('Authorization', `Bearer ${adminToken}`)
        .attach('file', dummyMp3Buffer, { filename: 'test_audio.mp3', contentType: 'audio/mpeg' });

      expect(res.status).toBe(201);
      expect(res.body.data.audioAsset.storageKey).toMatch(/^[0-9a-f-]+\.mp3$/);
      expect(res.body.data.audioAsset.status).toBe('active');
    });

    it('Sinh viên đã đăng nhập có thể stream file audio', async () => {
      const res = await request(app)
        .get(`/api/v1/audio/${validAudioAssetId}`)
        .set('Authorization', `Bearer ${studentToken}`);

      expect(res.status).toBe(200);
      expect(res.headers['content-type']).toBe('audio/mpeg');
    });
  });

  describe('Quản lý Bài tập & Điều kiện Công bố (DATABASE.md §5.4)', () => {
    let topicId;

    beforeEach(async () => {
      const topic = await Topic.create({
        title: 'Describing a Building',
        slug: 'describing-a-building',
        level: 2,
        status: 'published',
      });
      topicId = topic._id;
    });

    it('Từ chối tạo bài tập có type ngoài 3 loại bài MVP', async () => {
      const res = await request(app)
        .post('/api/v1/admin/exercises')
        .set('Authorization', `Bearer ${adminToken}`)
        .send({
          topicId,
          title: 'Bài tập ngoài phạm vi',
          type: 'roleplay_conversation', // Không thuộc MVP
        });

      expect(res.status).toBe(400);
      expect(res.body.error.message).toContain('Loại bài tập không hợp lệ');
    });

    it('Publish bài nghe MCQ thất bại nếu thiếu audio hoặc đáp án đúng không nằm trong options (422 NOT_PUBLISHABLE)', async () => {
      // 1. Thiếu audio
      const exNoAudio = await Exercise.create({
        topicId,
        title: 'Nghe chọn đáp án',
        type: 'listening_mcq',
        questions: [
          {
            qid: 'q1',
            prompt: 'Where is the studio?',
            options: ['First floor', 'Second floor'],
            correctAnswers: ['First floor'],
          },
        ],
      });

      const pubRes1 = await request(app)
        .post(`/api/v1/admin/exercises/${exNoAudio._id}/publish`)
        .set('Authorization', `Bearer ${adminToken}`);

      expect(pubRes1.status).toBe(422);
      expect(pubRes1.body.error.code).toBe('NOT_PUBLISHABLE');
      expect(pubRes1.body.error.message).toContain('bắt buộc phải gắn file audio');

      // 2. Đáp án đúng không nằm trong options
      const exBadOptions = await Exercise.create({
        topicId,
        title: 'Nghe chọn đáp án lỗi',
        type: 'listening_mcq',
        audioAssetId: validAudioAssetId,
        questions: [
          {
            qid: 'q1',
            prompt: 'Where is the studio?',
            options: ['Option A', 'Option B'],
            correctAnswers: ['Option C'], // Không nằm trong options!
          },
        ],
      });

      const pubRes2 = await request(app)
        .post(`/api/v1/admin/exercises/${exBadOptions._id}/publish`)
        .set('Authorization', `Bearer ${adminToken}`);

      expect(pubRes2.status).toBe(422);
      expect(pubRes2.body.error.message).toContain('phải nằm trong danh sách lựa chọn');
    });

    it('Publish bài nghe điền từ thất bại nếu câu hỏi không chứa ___', async () => {
      const exNoBlank = await Exercise.create({
        topicId,
        title: 'Nghe điền từ lỗi',
        type: 'listening_fill_blank',
        audioAssetId: validAudioAssetId,
        questions: [
          {
            qid: 'q1',
            prompt: 'The columns are made of concrete.', // Thiếu ___
            correctAnswers: ['columns'],
          },
        ],
      });

      const res = await request(app)
        .post(`/api/v1/admin/exercises/${exNoBlank._id}/publish`)
        .set('Authorization', `Bearer ${adminToken}`);

      expect(res.status).toBe(422);
      expect(res.body.error.message).toContain("phải chứa ký hiệu '___'");
    });

    it('Publish bài nói shadowing thất bại nếu thiếu câu mẫu targetText', async () => {
      const exNoTarget = await Exercise.create({
        topicId,
        title: 'Shadowing thiếu mẫu',
        type: 'speaking_shadowing',
        instructions: 'Nghe và nhại lại câu mẫu',
        speaking: { targetText: '' },
      });

      const res = await request(app)
        .post(`/api/v1/admin/exercises/${exNoTarget._id}/publish`)
        .set('Authorization', `Bearer ${adminToken}`);

      expect(res.status).toBe(422);
      expect(res.body.error.message).toContain('bắt buộc phải có câu mẫu targetText');
    });

    it('Publish thành công khi bài tập đáp ứng đầy đủ điều kiện', async () => {
      const exValid = await Exercise.create({
        topicId,
        title: 'Nghe chọn phương án đúng chuẩn',
        type: 'listening_mcq',
        audioAssetId: validAudioAssetId,
        questions: [
          {
            qid: 'q1',
            prompt: 'What material is used for the facade?',
            options: ['Glass', 'Concrete', 'Wood'],
            correctAnswers: ['Glass'],
            explanation: 'The architect mentions laminated glass.',
          },
        ],
      });

      const res = await request(app)
        .post(`/api/v1/admin/exercises/${exValid._id}/publish`)
        .set('Authorization', `Bearer ${adminToken}`);

      expect(res.status).toBe(200);
      expect(res.body.data.exercise.status).toBe('published');
    });
  });

  describe('Bảo mật dữ liệu Sinh viên — Ẩn hoàn toàn đáp án đúng', () => {
    it('Sinh viên lấy chi tiết bài tập đã công bố: correctAnswers và acceptedVariants BỊ ẨN HOÀN TOÀN', async () => {
      const topic = await Topic.create({
        title: 'Bảo mật',
        slug: 'security-test',
        level: 1,
        status: 'published',
      });

      const exercise = await Exercise.create({
        topicId: topic._id,
        title: 'Bài nghe điền từ kiểm tra bảo mật',
        type: 'listening_fill_blank',
        status: 'published',
        audioAssetId: validAudioAssetId,
        questions: [
          {
            qid: 'q1',
            prompt: 'The main entrance is located on the ___ side.',
            correctAnswers: ['north'],
            acceptedVariants: ['North', 'northern'],
            explanation: 'The plan indicates north.',
          },
        ],
      });

      const res = await request(app)
        .get(`/api/v1/exercises/${exercise._id}`)
        .set('Authorization', `Bearer ${studentToken}`);

      expect(res.status).toBe(200);
      expect(res.body.data.exercise.title).toBe('Bài nghe điền từ kiểm tra bảo mật');

      const question = res.body.data.exercise.questions[0];
      expect(question.prompt).toBe('The main entrance is located on the ___ side.');

      // BẮT BUỘC: Không được lộ đáp án trước khi sinh viên nộp bài!
      expect(question.correctAnswers).toBeUndefined();
      expect(question.acceptedVariants).toBeUndefined();
    });
  });
});
