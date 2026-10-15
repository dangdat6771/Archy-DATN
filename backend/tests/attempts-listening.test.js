const request = require('supertest');
const crypto = require('crypto');
const app = require('../src/app');
const { connectDB, disconnectDB } = require('../src/database/connection');
const User = require('../src/modules/users/user.model');
const Topic = require('../src/modules/topics/topic.model');
const Exercise = require('../src/modules/exercises/exercise.model');
const AudioAsset = require('../src/modules/audio/audio.model');
const Attempt = require('../src/modules/attempts/attempt.model');

describe('Listening Practice API — Attempts & Deterministic Grading (M6)', () => {
  let studentToken;
  let otherStudentToken;
  let topicId;
  let mcqExerciseId;
  let fillBlankExerciseId;
  let draftExerciseId;
  let speakingExerciseId;
  let audioAssetId;

  beforeAll(async () => {
    await connectDB({ dbName: 'architecture_english_test' });
  });

  beforeEach(async () => {
    await User.deleteMany({});
    await Topic.deleteMany({});
    await Exercise.deleteMany({});
    await AudioAsset.deleteMany({});
    await Attempt.deleteMany({});

    // Tạo Student 1
    const studentHash = await User.hashPassword('Student1234');
    await User.create({
      email: 'student1@archy.edu.vn',
      displayName: 'Nguyen Student',
      passwordHash: studentHash,
      role: 'student',
      status: 'active',
      mustChangePassword: false,
    });

    const loginRes1 = await request(app).post('/api/v1/auth/login').send({
      email: 'student1@archy.edu.vn',
      password: 'Student1234',
    });
    studentToken = loginRes1.body.data.accessToken;

    // Tạo Student 2
    await User.create({
      email: 'student2@archy.edu.vn',
      displayName: 'Tran Student',
      passwordHash: studentHash,
      role: 'student',
      status: 'active',
      mustChangePassword: false,
    });

    const loginRes2 = await request(app).post('/api/v1/auth/login').send({
      email: 'student2@archy.edu.vn',
      password: 'Student1234',
    });
    otherStudentToken = loginRes2.body.data.accessToken;

    // Tạo AudioAsset
    const audio = await AudioAsset.create({
      originalName: 'studio_intro.mp3',
      storageKey: 'studio_intro_key.mp3',
      mimeType: 'audio/mpeg',
      sizeBytes: 1024,
      durationSeconds: 15,
      status: 'active',
    });
    audioAssetId = audio._id;

    // Tạo Topic
    const topic = await Topic.create({
      title: 'Studio Fundamentals',
      slug: 'studio-fundamentals',
      description: 'Giao tiếp trong xưởng kiến trúc',
      level: 1,
      status: 'published',
    });
    topicId = topic._id;

    // Tạo Exercise 1: Listening MCQ (Published)
    const mcqEx = await Exercise.create({
      topicId,
      title: 'Studio Equipment Quiz',
      type: 'listening_mcq',
      instructions: 'Listen and choose the right tool',
      level: 1,
      order: 1,
      status: 'published',
      audioAssetId,
      questions: [
        {
          qid: 'q1',
          prompt: 'What tool is used for drafting precise lines?',
          options: ['T-square', 'Scissors', 'Water color', 'Hammer'],
          correctAnswers: ['T-square'],
          explanation: 'A T-square is a technical drawing instrument.',
        },
        {
          qid: 'q2',
          prompt: 'Where should scale models be stored?',
          options: ['On the floor', 'In model rack', 'Outside'],
          correctAnswers: ['In model rack'],
          explanation: 'Model racks protect foam and balsa models.',
        },
      ],
    });
    mcqExerciseId = mcqEx._id;

    // Tạo Exercise 2: Listening Fill Blank (Published)
    const fillEx = await Exercise.create({
      topicId,
      title: 'Studio Vocabulary Fill',
      type: 'listening_fill_blank',
      instructions: 'Listen and fill in the blank',
      level: 1,
      order: 2,
      status: 'published',
      audioAssetId,
      questions: [
        {
          qid: 'q1',
          prompt: 'The architect created a conceptual ___ for the project.',
          options: [],
          correctAnswers: ['sketch'],
          acceptedVariants: ['drawing', 'diagram'],
          explanation: 'A sketch is a preliminary drawing.',
        },
      ],
    });
    fillBlankExerciseId = fillEx._id;

    // Tạo Exercise 3: Draft (Chưa công bố)
    const draftEx = await Exercise.create({
      topicId,
      title: 'Draft Listening',
      type: 'listening_mcq',
      status: 'draft',
      audioAssetId,
      questions: [
        {
          qid: 'q1',
          prompt: 'Test draft question',
          options: ['A', 'B'],
          correctAnswers: ['A'],
        },
      ],
    });
    draftExerciseId = draftEx._id;

    // Tạo Exercise 4: Speaking (Không phải listening)
    const speakEx = await Exercise.create({
      topicId,
      title: 'Studio Presentation',
      type: 'speaking_shadowing',
      status: 'published',
      speaking: {
        targetText: 'I would like to present our site plan.',
      },
    });
    speakingExerciseId = speakEx._id;
  });

  afterAll(async () => {
    await disconnectDB();
  });

  describe('Chấm điểm xác định (Deterministic Grading)', () => {
    it('Chấm đúng bài nghe MCQ: đúng 2/2 câu -> 100%, trả về itemResults chi tiết', async () => {
      const submissionId = crypto.randomUUID();
      const res = await request(app)
        .post('/api/v1/attempts/listening')
        .set('Authorization', `Bearer ${studentToken}`)
        .send({
          exerciseId: mcqExerciseId,
          submissionId,
          answers: [
            { qid: 'q1', value: 'T-square' },
            { qid: 'q2', value: 'In model rack' },
          ],
        });

      expect(res.status).toBe(201);
      expect(res.body.success).toBe(true);

      const attempt = res.body.data.attempt;
      expect(attempt.skill).toBe('listening');
      expect(attempt.type).toBe('listening_mcq');
      expect(attempt.result.correct).toBe(2);
      expect(attempt.result.total).toBe(2);
      expect(attempt.result.percent).toBe(100);
      expect(attempt.status).toBe('completed');
      expect(attempt.itemResults.length).toBe(2);
      expect(attempt.itemResults[0].isCorrect).toBe(true);
      expect(attempt.itemResults[1].isCorrect).toBe(true);
      expect(attempt.itemResults[0].explanation).toBe('A T-square is a technical drawing instrument.');
    });

    it('Chấm bài nghe MCQ có câu sai: đúng 1/2 câu -> 50%', async () => {
      const submissionId = crypto.randomUUID();
      const res = await request(app)
        .post('/api/v1/attempts/listening')
        .set('Authorization', `Bearer ${studentToken}`)
        .send({
          exerciseId: mcqExerciseId,
          submissionId,
          answers: [
            { qid: 'q1', value: 'T-square' },
            { qid: 'q2', value: 'On the floor' }, // Sai
          ],
        });

      expect(res.status).toBe(201);
      const attempt = res.body.data.attempt;
      expect(attempt.result.correct).toBe(1);
      expect(attempt.result.total).toBe(2);
      expect(attempt.result.percent).toBe(50);
      expect(attempt.itemResults[0].isCorrect).toBe(true);
      expect(attempt.itemResults[1].isCorrect).toBe(false);
    });

    it('Chấm bài nghe điền từ: chấp nhận cả đáp án chuẩn và biến thể acceptedVariants', async () => {
      // 1. Thử với đáp án chuẩn 'sketch' (viết hoa chữ cái đầu và có khoảng trắng)
      const res1 = await request(app)
        .post('/api/v1/attempts/listening')
        .set('Authorization', `Bearer ${studentToken}`)
        .send({
          exerciseId: fillBlankExerciseId,
          submissionId: crypto.randomUUID(),
          answers: [{ qid: 'q1', value: '  Sketch. ' }],
        });

      expect(res1.status).toBe(201);
      expect(res1.body.data.attempt.result.percent).toBe(100);
      expect(res1.body.data.attempt.itemResults[0].isCorrect).toBe(true);

      // 2. Thử với biến thể acceptedVariants 'drawing'
      const res2 = await request(app)
        .post('/api/v1/attempts/listening')
        .set('Authorization', `Bearer ${studentToken}`)
        .send({
          exerciseId: fillBlankExerciseId,
          submissionId: crypto.randomUUID(),
          answers: [{ qid: 'q1', value: 'DRAWING' }],
        });

      expect(res2.status).toBe(201);
      expect(res2.body.data.attempt.result.percent).toBe(100);
      expect(res2.body.data.attempt.itemResults[0].isCorrect).toBe(true);

      // 3. Thử với từ sai hoàn toàn
      const res3 = await request(app)
        .post('/api/v1/attempts/listening')
        .set('Authorization', `Bearer ${studentToken}`)
        .send({
          exerciseId: fillBlankExerciseId,
          submissionId: crypto.randomUUID(),
          answers: [{ qid: 'q1', value: 'computer' }],
        });

      expect(res3.status).toBe(201);
      expect(res3.body.data.attempt.result.percent).toBe(0);
      expect(res3.body.data.attempt.itemResults[0].isCorrect).toBe(false);
    });
  });

  describe('Cơ chế Idempotency & Conflict Guard (DATABASE.md §5.6)', () => {
    it('Gửi lặp (cùng submissionId và nội dung): Trả về bản ghi cũ, không tạo bản ghi mới', async () => {
      const submissionId = crypto.randomUUID();
      const payload = {
        exerciseId: mcqExerciseId,
        submissionId,
        answers: [
          { qid: 'q1', value: 'T-square' },
          { qid: 'q2', value: 'In model rack' },
        ],
      };

      // Lần gửi 1
      const res1 = await request(app)
        .post('/api/v1/attempts/listening')
        .set('Authorization', `Bearer ${studentToken}`)
        .send(payload);

      expect(res1.status).toBe(201);
      expect(res1.body.data.isDuplicate).toBe(false);
      const firstAttemptId = res1.body.data.attempt._id;

      // Lần gửi 2 (mạng gửi lặp lại)
      const res2 = await request(app)
        .post('/api/v1/attempts/listening')
        .set('Authorization', `Bearer ${studentToken}`)
        .send(payload);

      expect(res2.status).toBe(200);
      expect(res2.body.data.isDuplicate).toBe(true);
      expect(res2.body.data.attempt._id).toBe(firstAttemptId);

      // Kiểm tra trong database chỉ có đúng 1 attempt
      const count = await Attempt.countDocuments({ submissionId });
      expect(count).toBe(1);
    });

    it('Xung đột Idempotency: Cùng submissionId nhưng nội dung câu trả lời bị đổi -> 409 SUBMISSION_CONFLICT', async () => {
      const submissionId = crypto.randomUUID();

      // Lần 1
      await request(app)
        .post('/api/v1/attempts/listening')
        .set('Authorization', `Bearer ${studentToken}`)
        .send({
          exerciseId: mcqExerciseId,
          submissionId,
          answers: [{ qid: 'q1', value: 'T-square' }],
        });

      // Lần 2 gửi cùng submissionId nhưng đổi sang đáp án khác
      const res2 = await request(app)
        .post('/api/v1/attempts/listening')
        .set('Authorization', `Bearer ${studentToken}`)
        .send({
          exerciseId: mcqExerciseId,
          submissionId,
          answers: [{ qid: 'q1', value: 'Scissors' }],
        });

      expect(res2.status).toBe(409);
      expect(res2.body.error.code).toBe('SUBMISSION_CONFLICT');
    });

    it('Hai sinh viên khác nhau có thể sử dụng submissionId ngẫu nhiên độc lập', async () => {
      const sharedSubmissionId = crypto.randomUUID();

      const res1 = await request(app)
        .post('/api/v1/attempts/listening')
        .set('Authorization', `Bearer ${studentToken}`)
        .send({
          exerciseId: mcqExerciseId,
          submissionId: sharedSubmissionId,
          answers: [{ qid: 'q1', value: 'T-square' }],
        });

      const res2 = await request(app)
        .post('/api/v1/attempts/listening')
        .set('Authorization', `Bearer ${otherStudentToken}`)
        .send({
          exerciseId: mcqExerciseId,
          submissionId: sharedSubmissionId,
          answers: [{ qid: 'q1', value: 'T-square' }],
        });

      expect(res1.status).toBe(201);
      expect(res2.status).toBe(201);
    });
  });

  describe('Validation & Bảo mật', () => {
    it('Từ chối nộp bài khi chưa đăng nhập -> 401 UNAUTHORIZED', async () => {
      const res = await request(app)
        .post('/api/v1/attempts/listening')
        .send({
          exerciseId: mcqExerciseId,
          submissionId: crypto.randomUUID(),
        });

      expect(res.status).toBe(401);
    });

    it('Từ chối nộp bài cho exercise chưa công bố (draft) -> 400 EXERCISE_NOT_AVAILABLE', async () => {
      const res = await request(app)
        .post('/api/v1/attempts/listening')
        .set('Authorization', `Bearer ${studentToken}`)
        .send({
          exerciseId: draftExerciseId,
          submissionId: crypto.randomUUID(),
          answers: [{ qid: 'q1', value: 'A' }],
        });

      expect(res.status).toBe(400);
      expect(res.body.error.code).toBe('EXERCISE_NOT_AVAILABLE');
    });

    it('Từ chối nộp bài speaking vào endpoint listening -> 400 INVALID_EXERCISE_TYPE', async () => {
      const res = await request(app)
        .post('/api/v1/attempts/listening')
        .set('Authorization', `Bearer ${studentToken}`)
        .send({
          exerciseId: speakingExerciseId,
          submissionId: crypto.randomUUID(),
          answers: [],
        });

      expect(res.status).toBe(400);
      expect(res.body.error.code).toBe('INVALID_EXERCISE_TYPE');
    });
  });
});
