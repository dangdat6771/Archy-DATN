const { repositories } = require('../../database/repositories');
const { AppError } = require('../../middleware/error');

function generateSlug(title) {
  return String(title || '')
    .toLowerCase()
    .trim()
    .replace(/[àáạảãâầấậẩẫăằắặẳẵ]/g, 'a')
    .replace(/[èéẹẻẽêềếệểễ]/g, 'e')
    .replace(/[ìíịỉĩ]/g, 'i')
    .replace(/[òóọỏõôồốộổỗơờớợởỡ]/g, 'o')
    .replace(/[ùúụủũưừứựửữ]/g, 'u')
    .replace(/[ỳýỵỷỹ]/g, 'y')
    .replace(/đ/g, 'd')
    .replace(/[^a-z0-9 -]/g, '')
    .replace(/\s+/g, '-')
    .replace(/-+/g, '-');
}

function normalizeVocabulary(rawVocab) {
  if (!Array.isArray(rawVocab)) return [];
  return rawVocab
    .map((v) => ({
      word: String(v?.word || '').trim(),
      phonetic: String(v?.phonetic || '').trim(),
      meaningVi: String(v?.meaningVi || v?.vi || '').trim(),
      example: String(v?.example || '').trim(),
    }))
    .filter((v) => v.word.length > 0);
}

async function listLessonsAdmin({ topicId, status, q, page, limit } = {}) {
  return repositories.lessons.listAdmin({ topicId, status, q, page, limit });
}

async function getLessonById(id) {
  const lesson = await repositories.lessons.findById(id);
  if (!lesson) {
    throw new AppError('Không tìm thấy bài học', 404, 'LESSON_NOT_FOUND');
  }
  return lesson;
}

async function createLesson(payload, adminId) {
  const title = String(payload.title || '').trim();
  const topicId = payload.topicId;

  if (!topicId) {
    throw new AppError('Vui lòng chọn chủ đề cho bài học', 400, 'VALIDATION_ERROR');
  }
  if (!title) {
    throw new AppError('Tiêu đề bài học không được để trống', 400, 'VALIDATION_ERROR');
  }

  const topic = await repositories.topics.findById(topicId);
  if (!topic) {
    throw new AppError('Chủ đề được chọn không tồn tại', 404, 'TOPIC_NOT_FOUND');
  }

  const existingCount = await repositories.lessons.countByTopic(topicId);
  const order = Number(payload.order) || existingCount + 1;

  return repositories.lessons.create({
    topicId,
    title,
    titleVi: String(payload.titleVi || '').trim(),
    slug: String(payload.slug || '').trim() || generateSlug(title),
    description: String(payload.description || '').trim(),
    learningObjectives: String(payload.learningObjectives || '').trim(),
    cefrLevel: payload.cefrLevel || topic.cefrLevel || 'A1',
    level: Number(payload.level) || topic.level || 1,
    order,
    imageUrl: String(payload.imageUrl || topic.imageUrl || '').trim(),
    audioAssetId: payload.audioAssetId || null,
    audioUrl: String(payload.audioUrl || '').trim(),
    transcriptEn: String(payload.transcriptEn || payload.transcript || '').trim(),
    transcriptVi: String(payload.transcriptVi || '').trim(),
    vocabulary: normalizeVocabulary(payload.vocabulary),
    status: payload.status || 'draft',
    createdBy: adminId || null,
  });
}

async function updateLesson(id, payload) {
  const existing = await repositories.lessons.findById(id);
  if (!existing) {
    throw new AppError('Không tìm thấy bài học cần cập nhật', 404, 'LESSON_NOT_FOUND');
  }

  if (payload.topicId && payload.topicId !== existing.topicId) {
    const topic = await repositories.topics.findById(payload.topicId);
    if (!topic) {
      throw new AppError('Chủ đề được chọn không tồn tại', 404, 'TOPIC_NOT_FOUND');
    }
  }

  const nextPayload = { ...payload };
  if (payload.vocabulary !== undefined) {
    nextPayload.vocabulary = normalizeVocabulary(payload.vocabulary);
  }

  return repositories.lessons.update(id, nextPayload);
}

async function publishLesson(id) {
  const existing = await repositories.lessons.findById(id);
  if (!existing) {
    throw new AppError('Không tìm thấy bài học', 404, 'LESSON_NOT_FOUND');
  }
  return repositories.lessons.setStatus(id, 'published');
}

async function hideLesson(id) {
  const existing = await repositories.lessons.findById(id);
  if (!existing) {
    throw new AppError('Không tìm thấy bài học', 404, 'LESSON_NOT_FOUND');
  }
  return repositories.lessons.setStatus(id, 'hidden');
}

async function deleteLesson(id) {
  const existing = await repositories.lessons.findById(id);
  if (!existing) {
    throw new AppError('Không tìm thấy bài học cần xóa', 404, 'LESSON_NOT_FOUND');
  }
  await repositories.lessons.delete(id);
  return { id, deleted: true };
}

module.exports = {
  listLessonsAdmin,
  getLessonById,
  createLesson,
  updateLesson,
  publishLesson,
  hideLesson,
  deleteLesson,
};
