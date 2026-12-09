const { repositories } = require('../../database/repositories');
const { getPool } = require('../../database/connection');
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

function selectStudentExercisesForTopic(allPublishedExercises) {
  if (!Array.isArray(allPublishedExercises) || allPublishedExercises.length === 0) {
    return [];
  }
  const practiceList = allPublishedExercises.filter((e) => e.category === 'practice');
  const lessonList = allPublishedExercises.filter((e) => e.category === 'lesson');

  if (practiceList.length > 0) {
    const existingTypes = new Set(practiceList.map((p) => p.type));
    const extraLessons = lessonList.filter((l) => !existingTypes.has(l.type));
    return [...practiceList, ...extraLessons];
  }
  return lessonList;
}

async function listTopicsAdmin({ page, limit, status, category } = {}) {
  return repositories.topics.listAdmin({ page, limit, status, category });
}

async function createTopic(payload, adminId) {
  const title = (payload.title || '').trim();
  if (!title) {
    throw new AppError('Tên chủ đề tiếng Anh không được để trống', 400, 'VALIDATION_ERROR');
  }

  const slug = (payload.slug ? payload.slug.trim() : generateSlug(title)).toLowerCase();
  if (!slug) {
    throw new AppError('Slug chủ đề không hợp lệ', 400, 'VALIDATION_ERROR');
  }

  const existing = await repositories.topics.findBySlug(slug);
  if (existing) {
    throw new AppError(`Slug "${slug}" đã tồn tại. Vui lòng chọn slug khác.`, 409, 'SLUG_EXISTS');
  }

  const topic = await repositories.topics.create({
    title,
    titleVi: (payload.titleVi || '').trim(),
    slug,
    description: (payload.description || '').trim(),
    learningObjectives: (payload.learningObjectives || '').trim(),
    category: payload.category || 'daily_communication',
    cefrLevel: payload.cefrLevel || 'A1',
    level: Number(payload.level) || 1,
    order: Number(payload.order) || 1,
    imageUrl: (payload.imageUrl || '').trim(),
    status: payload.status || 'draft',
    isDemo: Boolean(payload.isDemo),
    createdBy: adminId || null,
  });

  return topic;
}

async function getTopicById(id) {
  const topic = await repositories.topics.findById(id);
  if (!topic) {
    throw new AppError('Không tìm thấy chủ đề', 404, 'TOPIC_NOT_FOUND');
  }
  const exResult = await repositories.exercises.listAdmin({ topicId: id, limit: 200 });
  topic.exercises = exResult.items;
  return topic;
}

async function updateTopic(id, payload, adminId) {
  const existing = await repositories.topics.findById(id);
  if (!existing) {
    throw new AppError('Không tìm thấy chủ đề cần cập nhật', 404, 'TOPIC_NOT_FOUND');
  }

  if (payload.slug && payload.slug.trim().toLowerCase() !== existing.slug.toLowerCase()) {
    const duplicate = await repositories.topics.findBySlug(payload.slug);
    if (duplicate && duplicate.id !== id) {
      throw new AppError(`Slug "${payload.slug}" đã được sử dụng bởi chủ đề khác`, 409, 'SLUG_EXISTS');
    }
  }

  const updated = await repositories.topics.update(id, payload);
  return updated;
}

async function publishTopic(id, adminId) {
  const existing = await repositories.topics.findById(id);
  if (!existing) {
    throw new AppError('Không tìm thấy chủ đề', 404, 'TOPIC_NOT_FOUND');
  }
  return repositories.topics.setStatus(id, 'published');
}

async function hideTopic(id, adminId) {
  const existing = await repositories.topics.findById(id);
  if (!existing) {
    throw new AppError('Không tìm thấy chủ đề', 404, 'TOPIC_NOT_FOUND');
  }
  return repositories.topics.setStatus(id, 'hidden');
}

async function deleteTopic(id, force = false) {
  const existing = await repositories.topics.findById(id);
  if (!existing) {
    throw new AppError('Không tìm thấy chủ đề cần xóa', 404, 'TOPIC_NOT_FOUND');
  }

  const count = await repositories.exercises.countByTopic(id);
  if (count > 0 && !force) {
    throw new AppError(
      `Chủ đề đang chứa ${count} bài học/bài tập. Vui lòng xác nhận xóa toàn bộ (force=true).`,
      400,
      'TOPIC_HAS_EXERCISES'
    );
  }

  await repositories.topics.delete(id);
  return { id, deleted: true };
}

/**
 * Lấy danh sách thứ tự bài học (lesson_order) đã được mở khóa trong Học theo lộ trình
 * cho sinh viên hiện tại. Học tự chọn chỉ cho phép luyện tập các bài đã mở khóa.
 */
async function getTopicPathwayUnlockInfo(userId, topicId) {
  if (!userId || !topicId) {
    return { hasPathway: false, unlockedOrders: null };
  }
  const pool = getPool();
  const res = await pool.query(
    `SELECT l.lesson_order,
            COALESCE(p.is_unlocked, FALSE) AS is_unlocked,
            COALESCE(p.is_passed, FALSE) AS is_passed
     FROM pathway_lessons l
     LEFT JOIN student_pathway_lesson_progress p
       ON p.lesson_id = l.id AND p.user_id = $1
     WHERE l.topic_id = $2 AND l.status = 'published'
     ORDER BY l.lesson_order ASC`,
    [userId, topicId]
  );

  if (res.rows.length === 0) {
    return { hasPathway: false, unlockedOrders: null };
  }

  const unlockedOrders = new Set();
  res.rows.forEach((row, idx) => {
    const orderNum = Number(row.lesson_order) || idx + 1;
    if (idx === 0 || row.is_unlocked || row.is_passed) {
      unlockedOrders.add(orderNum);
    }
  });

  return { hasPathway: true, unlockedOrders };
}

function attachExercisesToLessons(publishedLessons, exercises, unlockInfo = null) {
  const hasPathway = Boolean(unlockInfo?.hasPathway);
  const unlockedOrders = unlockInfo?.unlockedOrders;

  return (publishedLessons || []).map((lesson, idx) => {
    const lessonOrder = Number(lesson.order) || idx + 1;
    const isUnlocked =
      !hasPathway || idx === 0 || Boolean(unlockedOrders && unlockedOrders.has(lessonOrder));

    const lessonExercises = exercises
      .filter((ex) => ex.lessonId && String(ex.lessonId) === String(lesson.id))
      .map((ex) => {
        if (isUnlocked) return { ...ex, isLocked: false };
        // Chống xem trước đáp án của bài học đang khóa
        return {
          ...ex,
          isLocked: true,
          questions: [],
          speaking: null,
        };
      });

    return {
      ...lesson,
      isUnlocked,
      lockReason: isUnlocked
        ? null
        : 'Hoàn thành bài trước ở Học theo lộ trình hoặc Thi vượt để mở khóa ôn tập tự chọn.',
      exerciseCount: lessonExercises.length,
      exercises: lessonExercises,
    };
  });
}

async function listTopicsForStudent(userId = null) {
  const publishedTopics = await repositories.topics.listPublished();
  const results = [];

  for (const topic of publishedTopics) {
    const [rawExercises, publishedLessons, unlockInfo] = await Promise.all([
      repositories.exercises.listPublishedByTopic(topic.id),
      repositories.lessons.listPublishedByTopic(topic.id),
      getTopicPathwayUnlockInfo(userId, topic.id),
    ]);
    const exercises = selectStudentExercisesForTopic(rawExercises);
    const lessons = attachExercisesToLessons(publishedLessons, exercises, unlockInfo);
    const unlockedLessonIds = new Set(
      lessons.filter((l) => l.isUnlocked).map((l) => String(l.id))
    );
    const safeExercises = exercises.map((ex) => {
      if (!unlockInfo.hasPathway || !ex.lessonId || unlockedLessonIds.has(String(ex.lessonId))) {
        return { ...ex, isLocked: false };
      }
      return { ...ex, isLocked: true, questions: [], speaking: null };
    });

    results.push({
      ...topic,
      lessonCount: lessons.length,
      unlockedLessonCount: lessons.filter((l) => l.isUnlocked).length,
      exerciseCount: safeExercises.length,
      lessons,
      exercises: safeExercises,
    });
  }

  return results;
}

async function getTopicForStudent(id, userId = null) {
  const topic = await repositories.topics.getPublishedById(id);
  if (!topic) {
    throw new AppError('Chủ đề không tồn tại hoặc chưa được công bố', 404, 'TOPIC_NOT_FOUND');
  }

  const [rawExercises, publishedLessons, unlockInfo] = await Promise.all([
    repositories.exercises.listPublishedByTopic(topic.id),
    repositories.lessons.listPublishedByTopic(topic.id),
    getTopicPathwayUnlockInfo(userId, topic.id),
  ]);
  const exercises = selectStudentExercisesForTopic(rawExercises);
  const lessons = attachExercisesToLessons(publishedLessons, exercises, unlockInfo);
  const unlockedLessonIds = new Set(
    lessons.filter((l) => l.isUnlocked).map((l) => String(l.id))
  );
  const safeExercises = exercises.map((ex) => {
    if (!unlockInfo.hasPathway || !ex.lessonId || unlockedLessonIds.has(String(ex.lessonId))) {
      return { ...ex, isLocked: false };
    }
    return { ...ex, isLocked: true, questions: [], speaking: null };
  });

  return {
    ...topic,
    lessonCount: lessons.length,
    unlockedLessonCount: lessons.filter((l) => l.isUnlocked).length,
    exerciseCount: safeExercises.length,
    lessons,
    exercises: safeExercises,
  };
}

module.exports = {
  listTopicsAdmin,
  createTopic,
  getTopicById,
  updateTopic,
  publishTopic,
  hideTopic,
  deleteTopic,
  listTopicsForStudent,
  getTopicForStudent,
  getTopicPathwayUnlockInfo,
};
