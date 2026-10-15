const Exercise = require('./exercise.model');
const Topic = require('../topics/topic.model');
const AudioAsset = require('../audio/audio.model');
const { AppError } = require('../../middleware/error');

/**
 * List exercises for Admin with filtering and pagination
 */
async function listExercisesAdmin({ topicId, type, status, page = 1, limit = 20 }) {
  const pageNum = Math.max(1, parseInt(page, 10) || 1);
  const limitNum = Math.min(100, Math.max(1, parseInt(limit, 10) || 20));
  const skip = (pageNum - 1) * limitNum;

  const filter = {};
  if (topicId) filter.topicId = topicId;
  if (type) filter.type = type;
  if (status && ['draft', 'published', 'hidden'].includes(status)) filter.status = status;

  const [items, total] = await Promise.all([
    Exercise.find(filter).sort({ order: 1, createdAt: -1 }).skip(skip).limit(limitNum),
    Exercise.countDocuments(filter),
  ]);

  return {
    items: items.map((e) => e.toJSON()),
    pagination: {
      page: pageNum,
      limit: limitNum,
      total,
      totalPages: Math.ceil(total / limitNum) || 1,
    },
  };
}

/**
 * Create a new Exercise in draft status
 */
async function createExercise(exerciseData, adminId) {
  const { topicId, title, type, instructions, level, order, questions, speaking, audioAssetId, isDemo } = exerciseData;

  if (!topicId || !title || !type) {
    throw new AppError('topicId, title và type là bắt buộc', 400, 'VALIDATION_ERROR');
  }

  const topic = await Topic.findById(topicId);
  if (!topic) {
    throw new AppError('Chủ đề (Topic) không tồn tại', 404, 'NOT_FOUND');
  }

  const validTypes = ['listening_mcq', 'listening_fill_blank', 'speaking_shadowing'];
  if (!validTypes.includes(type)) {
    throw new AppError('Loại bài tập không hợp lệ cho MVP', 400, 'VALIDATION_ERROR');
  }

  const exercise = await Exercise.create({
    topicId,
    title: title.trim(),
    type,
    instructions: instructions ? instructions.trim() : '',
    level: level ? parseInt(level, 10) : 1,
    order: order ? parseInt(order, 10) : 0,
    status: 'draft',
    audioAssetId: audioAssetId || null,
    questions: Array.isArray(questions) ? questions : [],
    speaking: speaking || {},
    isDemo: Boolean(isDemo),
    createdBy: adminId,
  });

  return exercise.toJSON();
}

/**
 * Get exercise by ID (Admin)
 */
async function getExerciseById(id) {
  const exercise = await Exercise.findById(id);
  if (!exercise) {
    throw new AppError('Không tìm thấy bài tập', 404, 'NOT_FOUND');
  }
  return exercise.toJSON();
}

/**
 * Update Exercise metadata
 */
async function updateExercise(id, updateData, adminId) {
  const exercise = await Exercise.findById(id);
  if (!exercise) {
    throw new AppError('Không tìm thấy bài tập', 404, 'NOT_FOUND');
  }

  if (updateData.title) exercise.title = updateData.title.trim();
  if (updateData.instructions !== undefined) exercise.instructions = updateData.instructions.trim();
  if (updateData.level !== undefined) exercise.level = parseInt(updateData.level, 10);
  if (updateData.order !== undefined) exercise.order = parseInt(updateData.order, 10);
  if (updateData.audioAssetId !== undefined) exercise.audioAssetId = updateData.audioAssetId || null;
  if (updateData.questions !== undefined) exercise.questions = updateData.questions;
  if (updateData.speaking !== undefined) exercise.speaking = updateData.speaking;
  if (updateData.isDemo !== undefined) exercise.isDemo = Boolean(updateData.isDemo);

  exercise.updatedBy = adminId;
  await exercise.save();

  return exercise.toJSON();
}

/**
 * Publish Exercise with strict quality and content verification (DATABASE.md §5.4)
 */
async function publishExercise(id, adminId) {
  const exercise = await Exercise.findById(id);
  if (!exercise) {
    throw new AppError('Không tìm thấy bài tập', 404, 'NOT_FOUND');
  }

  const topic = await Topic.findById(exercise.topicId);
  if (!topic) {
    throw new AppError('Chủ đề của bài tập không tồn tại', 422, 'NOT_PUBLISHABLE');
  }

  // 1. Kiểm tra bài nghe (listening_*)
  if (exercise.type.startsWith('listening_')) {
    if (!exercise.audioAssetId) {
      throw new AppError('Bài nghe bắt buộc phải gắn file audio hợp lệ trước khi công bố', 422, 'NOT_PUBLISHABLE');
    }

    const audioAsset = await AudioAsset.findById(exercise.audioAssetId);
    if (!audioAsset || audioAsset.status !== 'active') {
      throw new AppError('File audio của bài nghe không tồn tại hoặc đã bị xóa', 422, 'NOT_PUBLISHABLE');
    }

    if (!Array.isArray(exercise.questions) || exercise.questions.length === 0) {
      throw new AppError('Bài nghe phải có ít nhất 1 câu hỏi', 422, 'NOT_PUBLISHABLE');
    }

    for (let i = 0; i < exercise.questions.length; i++) {
      const q = exercise.questions[i];
      if (!q.correctAnswers || q.correctAnswers.length === 0 || !q.correctAnswers[0].trim()) {
        throw new AppError(`Câu hỏi số ${i + 1} chưa có đáp án đúng (correctAnswers)`, 422, 'NOT_PUBLISHABLE');
      }

      if (exercise.type === 'listening_mcq') {
        if (!Array.isArray(q.options) || q.options.length < 2 || q.options.length > 6) {
          throw new AppError(`Câu hỏi số ${i + 1} dạng MCQ phải có từ 2 đến 6 lựa chọn`, 422, 'NOT_PUBLISHABLE');
        }
        const hasValidAnswer = q.correctAnswers.every((ans) => q.options.includes(ans));
        if (!hasValidAnswer) {
          throw new AppError(`Đáp án đúng của câu hỏi số ${i + 1} phải nằm trong danh sách lựa chọn`, 422, 'NOT_PUBLISHABLE');
        }
      }

      if (exercise.type === 'listening_fill_blank') {
        if (!q.prompt.includes('___')) {
          throw new AppError(`Câu hỏi số ${i + 1} dạng điền từ phải chứa ký hiệu '___'`, 422, 'NOT_PUBLISHABLE');
        }
      }
    }
  }

  // 2. Kiểm tra bài nói (speaking_shadowing)
  if (exercise.type === 'speaking_shadowing') {
    if (!exercise.speaking || !exercise.speaking.targetText || !exercise.speaking.targetText.trim()) {
      throw new AppError('Bài luyện nói shadowing bắt buộc phải có câu mẫu targetText', 422, 'NOT_PUBLISHABLE');
    }

    if (!exercise.instructions || !exercise.instructions.trim()) {
      throw new AppError('Bài luyện nói bắt buộc phải có hướng dẫn thực hiện instructions', 422, 'NOT_PUBLISHABLE');
    }
  }

  exercise.status = 'published';
  exercise.publishedAt = new Date();
  exercise.updatedBy = adminId;
  await exercise.save();

  return exercise.toJSON();
}

/**
 * Hide Exercise
 */
async function hideExercise(id, adminId) {
  const exercise = await Exercise.findById(id);
  if (!exercise) {
    throw new AppError('Không tìm thấy bài tập', 404, 'NOT_FOUND');
  }

  exercise.status = 'hidden';
  exercise.updatedBy = adminId;
  await exercise.save();

  return exercise.toJSON();
}

/**
 * Get exercise for Student (Answers strictly hidden!)
 */
async function getExerciseForStudent(id) {
  const exercise = await Exercise.findOne({ _id: id, status: 'published' });
  if (!exercise) {
    throw new AppError('Không tìm thấy bài tập hoặc bài tập chưa được công bố', 404, 'NOT_FOUND');
  }

  return exercise.toStudentJSON();
}

module.exports = {
  listExercisesAdmin,
  createExercise,
  getExerciseById,
  updateExercise,
  publishExercise,
  hideExercise,
  getExerciseForStudent,
};
