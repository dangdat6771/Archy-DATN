const Topic = require('./topic.model');
const Exercise = require('../exercises/exercise.model');
const { AppError } = require('../../middleware/error');

/**
 * List topics for Admin with pagination and filter
 */
async function listTopicsAdmin({ page = 1, limit = 20, status }) {
  const pageNum = Math.max(1, parseInt(page, 10) || 1);
  const limitNum = Math.min(100, Math.max(1, parseInt(limit, 10) || 20));
  const skip = (pageNum - 1) * limitNum;

  const filter = {};
  if (status && ['draft', 'published', 'hidden'].includes(status)) {
    filter.status = status;
  }

  const [items, total] = await Promise.all([
    Topic.find(filter).sort({ order: 1, createdAt: -1 }).skip(skip).limit(limitNum),
    Topic.countDocuments(filter),
  ]);

  return {
    items: items.map((t) => t.toJSON()),
    pagination: {
      page: pageNum,
      limit: limitNum,
      total,
      totalPages: Math.ceil(total / limitNum) || 1,
    },
  };
}

/**
 * Create a new Topic in draft status
 */
async function createTopic({ title, slug, description, level, order, isDemo }, adminId) {
  if (!title || !slug) {
    throw new AppError('Tên chủ đề và slug là bắt buộc', 400, 'VALIDATION_ERROR');
  }

  const cleanSlug = slug.toLowerCase().trim();
  const existing = await Topic.findOne({ slug: cleanSlug });
  if (existing) {
    throw new AppError('Slug này đã được sử dụng bởi một chủ đề khác', 409, 'CONFLICT');
  }

  const topic = await Topic.create({
    title: title.trim(),
    slug: cleanSlug,
    description: description || '',
    level: level ? parseInt(level, 10) : 1,
    order: order ? parseInt(order, 10) : 0,
    status: 'draft',
    isDemo: Boolean(isDemo),
    createdBy: adminId,
  });

  return topic.toJSON();
}

/**
 * Get Topic by ID (Admin)
 */
async function getTopicById(id) {
  const topic = await Topic.findById(id);
  if (!topic) {
    throw new AppError('Không tìm thấy chủ đề', 404, 'NOT_FOUND');
  }
  return topic.toJSON();
}

/**
 * Update Topic metadata (Cannot directly change status here)
 */
async function updateTopic(id, updateData, adminId) {
  const topic = await Topic.findById(id);
  if (!topic) {
    throw new AppError('Không tìm thấy chủ đề', 404, 'NOT_FOUND');
  }

  if (updateData.slug && updateData.slug.toLowerCase().trim() !== topic.slug) {
    const cleanSlug = updateData.slug.toLowerCase().trim();
    const existing = await Topic.findOne({ slug: cleanSlug });
    if (existing) {
      throw new AppError('Slug này đã được sử dụng bởi một chủ đề khác', 409, 'CONFLICT');
    }
    topic.slug = cleanSlug;
  }

  if (updateData.title) topic.title = updateData.title.trim();
  if (updateData.description !== undefined) topic.description = updateData.description.trim();
  if (updateData.level !== undefined) topic.level = parseInt(updateData.level, 10);
  if (updateData.order !== undefined) topic.order = parseInt(updateData.order, 10);
  if (updateData.isDemo !== undefined) topic.isDemo = Boolean(updateData.isDemo);

  topic.updatedBy = adminId;
  await topic.save();

  return topic.toJSON();
}

/**
 * Publish Topic
 */
async function publishTopic(id, adminId) {
  const topic = await Topic.findById(id);
  if (!topic) {
    throw new AppError('Không tìm thấy chủ đề', 404, 'NOT_FOUND');
  }

  topic.status = 'published';
  topic.publishedAt = new Date();
  topic.updatedBy = adminId;
  await topic.save();

  return topic.toJSON();
}

/**
 * Hide Topic
 */
async function hideTopic(id, adminId) {
  const topic = await Topic.findById(id);
  if (!topic) {
    throw new AppError('Không tìm thấy chủ đề', 404, 'NOT_FOUND');
  }

  topic.status = 'hidden';
  topic.updatedBy = adminId;
  await topic.save();

  return topic.toJSON();
}

/**
 * List published topics for Students
 * Answers are strictly stripped from embedded exercises!
 */
async function listTopicsForStudent() {
  const topics = await Topic.find({ status: 'published' }).sort({ order: 1 });

  const result = await Promise.all(
    topics.map(async (t) => {
      const topicJson = t.toJSON();
      const exercises = await Exercise.find({
        topicId: t._id,
        status: 'published',
      }).sort({ order: 1 });

      topicJson.exercises = exercises.map((e) => e.toStudentJSON());
      return topicJson;
    })
  );

  return result;
}

/**
 * Get published Topic by ID for Student
 */
async function getTopicForStudent(id) {
  const topic = await Topic.findOne({ _id: id, status: 'published' });
  if (!topic) {
    throw new AppError('Không tìm thấy chủ đề hoặc chủ đề chưa được công bố', 404, 'NOT_FOUND');
  }

  const topicJson = topic.toJSON();
  const exercises = await Exercise.find({
    topicId: topic._id,
    status: 'published',
  }).sort({ order: 1 });

  topicJson.exercises = exercises.map((e) => e.toStudentJSON());
  return topicJson;
}

module.exports = {
  listTopicsAdmin,
  createTopic,
  getTopicById,
  updateTopic,
  publishTopic,
  hideTopic,
  listTopicsForStudent,
  getTopicForStudent,
};
