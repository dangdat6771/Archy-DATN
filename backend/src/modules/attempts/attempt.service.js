const crypto = require('crypto');
const Attempt = require('./attempt.model');
const Exercise = require('../exercises/exercise.model');
const { AppError } = require('../../middleware/error');

/**
 * Compute SHA-256 fingerprint from exerciseId and normalized answers
 */
function computeFingerprint(exerciseId, answers) {
  const normalizedAnswers = Array.isArray(answers)
    ? [...answers]
        .sort((a, b) => String(a.qid).localeCompare(String(b.qid)))
        .map((a) => ({
          qid: String(a.qid),
          value: typeof a.value === 'string' ? a.value.trim().toLowerCase() : '',
        }))
    : [];

  const rawString = JSON.stringify({
    exerciseId: String(exerciseId),
    answers: normalizedAnswers,
  });

  return crypto.createHash('sha256').update(rawString).digest('hex');
}

/**
 * Submit and deterministically grade a listening exercise
 */
async function submitListening({ userId, exerciseId, submissionId, answers }) {
  if (!exerciseId || !submissionId) {
    throw new AppError('exerciseId và submissionId là bắt buộc', 400, 'VALIDATION_ERROR');
  }

  // Find Exercise
  const exercise = await Exercise.findById(exerciseId);
  if (!exercise) {
    throw new AppError('Không tìm thấy bài tập', 404, 'NOT_FOUND');
  }

  if (exercise.status !== 'published') {
    throw new AppError('Bài tập này chưa được công bố hoặc đang tạm ẩn', 400, 'EXERCISE_NOT_AVAILABLE');
  }

  if (!exercise.type.startsWith('listening_')) {
    throw new AppError('Bài tập này không phải là bài luyện nghe', 400, 'INVALID_EXERCISE_TYPE');
  }

  const fingerprint = computeFingerprint(exerciseId, answers);

  // Idempotency check: find by userId and submissionId
  const existingAttempt = await Attempt.findOne({ userId, submissionId });
  if (existingAttempt) {
    if (existingAttempt.requestFingerprint === fingerprint) {
      // Exactly same submission: return existing attempt
      return {
        attempt: existingAttempt.toJSON(),
        isDuplicate: true,
      };
    }
    // Same submissionId but different content
    throw new AppError(
      'Cùng submissionId nhưng nội dung câu trả lời bị thay đổi',
      409,
      'SUBMISSION_CONFLICT'
    );
  }

  // Build answer lookup map
  const answerMap = new Map();
  if (Array.isArray(answers)) {
    for (const ans of answers) {
      if (ans && ans.qid !== undefined) {
        answerMap.set(String(ans.qid), typeof ans.value === 'string' ? ans.value.trim() : '');
      }
    }
  }

  // Grade questions deterministically
  const itemResults = [];
  const storedAnswers = [];
  const questions = exercise.questions || [];

  for (let i = 0; i < questions.length; i++) {
    const q = questions[i];
    // Support either custom qid, _id string, or index string
    const qidKey = q.qid || (q._id ? q._id.toString() : String(i));
    const studentValue = answerMap.get(qidKey) || answerMap.get(String(i)) || '';

    storedAnswers.push({
      qid: qidKey,
      value: studentValue,
    });

    let isCorrect = false;

    if (exercise.type === 'listening_mcq') {
      const correctAnswers = q.correctAnswers || [];
      const cleanStudent = studentValue.toLowerCase().trim();
      isCorrect = correctAnswers.some((ans) => ans.toLowerCase().trim() === cleanStudent);
    } else if (exercise.type === 'listening_fill_blank') {
      const validAnswers = [
        ...(q.correctAnswers || []),
        ...(q.acceptedVariants || []),
      ];
      // Normalize: lowercase, trim, remove surrounding punctuation
      const cleanStudent = studentValue
        .toLowerCase()
        .trim()
        .replace(/[.,!?;:]/g, '');

      isCorrect = validAnswers.some((ans) => {
        const cleanValid = ans
          .toLowerCase()
          .trim()
          .replace(/[.,!?;:]/g, '');
        return cleanValid === cleanStudent && cleanValid.length > 0;
      });
    }

    itemResults.push({
      qid: qidKey,
      isCorrect,
      explanation: q.explanation || '',
      studentAnswer: studentValue,
      correctAnswers: q.correctAnswers || [],
    });
  }

  const correctCount = itemResults.filter((item) => item.isCorrect).length;
  const totalCount = questions.length;
  const percent = totalCount > 0 ? Math.round((correctCount / totalCount) * 100) : 0;

  // Create attempt record
  const attempt = await Attempt.create({
    userId,
    exerciseId: exercise._id,
    topicId: exercise.topicId,
    skill: 'listening',
    type: exercise.type,
    submissionId,
    requestFingerprint: fingerprint,
    status: 'completed',
    answers: storedAnswers,
    result: {
      correct: correctCount,
      total: totalCount,
      percent,
    },
    itemResults,
    exerciseUpdatedAt: exercise.updatedAt,
    submittedAt: new Date(),
  });

  return {
    attempt: attempt.toJSON(),
    isDuplicate: false,
  };
}

/**
 * Get user attempts history with pagination and filters
 */
async function getUserAttempts({ userId, page = 1, limit = 10, skill, topicId }) {
  const pageNum = Math.max(1, parseInt(page, 10) || 1);
  const limitNum = Math.min(50, Math.max(1, parseInt(limit, 10) || 10));
  const skip = (pageNum - 1) * limitNum;

  const filter = { userId };
  if (skill && ['listening', 'speaking'].includes(skill)) {
    filter.skill = skill;
  }
  if (topicId) {
    filter.topicId = topicId;
  }

  const [attempts, total] = await Promise.all([
    Attempt.find(filter)
      .sort({ submittedAt: -1 })
      .skip(skip)
      .limit(limitNum)
      .populate('exerciseId', 'title type level instructions')
      .populate('topicId', 'title level')
      .lean(),
    Attempt.countDocuments(filter),
  ]);

  return {
    attempts,
    meta: {
      page: pageNum,
      limit: limitNum,
      total,
      totalPages: Math.ceil(total / limitNum),
    },
  };
}

/**
 * Get detail of a single attempt (strictly owned by userId)
 */
async function getAttemptById({ userId, attemptId }) {
  const attempt = await Attempt.findOne({ _id: attemptId, userId })
    .populate('exerciseId', 'title type level instructions')
    .populate('topicId', 'title level')
    .lean();

  if (!attempt) {
    throw new AppError('Không tìm thấy bản ghi luyện tập', 404, 'NOT_FOUND');
  }

  return attempt;
}

/**
 * Delete a single attempt owned by user
 */
async function deleteAttemptById({ userId, attemptId }) {
  const attempt = await Attempt.findOne({ _id: attemptId, userId });
  if (!attempt) {
    throw new AppError('Không tìm thấy bản ghi luyện tập', 404, 'NOT_FOUND');
  }

  await Attempt.deleteOne({ _id: attemptId, userId });

  return {
    deletedId: attemptId,
  };
}

/**
 * Delete all attempts of user (requires confirm = true)
 */
async function deleteAllUserAttempts({ userId, confirm }) {
  if (confirm !== true) {
    throw new AppError(
      'Vui lòng xác nhận xóa toàn bộ lịch sử luyện tập bằng confirm: true',
      400,
      'VALIDATION_ERROR'
    );
  }

  const result = await Attempt.deleteMany({ userId });

  return {
    deletedCount: result.deletedCount,
  };
}

module.exports = {
  submitListening,
  computeFingerprint,
  getUserAttempts,
  getAttemptById,
  deleteAttemptById,
  deleteAllUserAttempts,
};
