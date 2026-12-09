const { repositories } = require('../../database/repositories');
const { AppError } = require('../../middleware/error');

/**
 * Chuẩn hóa và kiểm tra hợp lệ danh sách câu hỏi cho bài tập Luyện nghe chọn hình (listening_image_choice)
 */
function normalizeImageChoiceQuestions(rawQuestions) {
  if (!Array.isArray(rawQuestions) || rawQuestions.length === 0) {
    throw new AppError('Bài tập Nghe chọn hình cần có ít nhất 1 câu hỏi.', 400, 'VALIDATION_ERROR');
  }

  return rawQuestions.map((q, idx) => {
    const prompt = String(q?.prompt || '').trim();
    if (!prompt) {
      throw new AppError(`Câu hỏi số ${idx + 1}: Vui lòng nhập nội dung câu nghe tiếng Anh (Prompt).`, 400, 'VALIDATION_ERROR');
    }

    const rawOptions = Array.isArray(q?.options) ? q.options : [];
    if (rawOptions.length < 2) {
      throw new AppError(`Câu hỏi số ${idx + 1}: Cần có ít nhất 2 phương án hình ảnh để sinh viên lựa chọn.`, 400, 'VALIDATION_ERROR');
    }

    const normalizedOptions = rawOptions.slice(0, 4).map((opt, optIdx) => {
      const optLetter = String.fromCharCode(65 + optIdx); // A, B, C, D
      if (typeof opt === 'string') {
        return {
          id: optLetter,
          label: `Option ${optLetter}`,
          labelVi: `Hình ${optLetter}`,
          imageUrl: opt.trim(),
        };
      }
      const id = String(opt?.id || optLetter).trim().toUpperCase();
      const imageUrl = String(opt?.imageUrl || opt?.image || opt?.url || '').trim();
      const label = String(opt?.label || opt?.en || opt?.text || `Option ${id}`).trim();
      const labelVi = String(opt?.labelVi || opt?.vi || '').trim();
      return {
        id,
        label,
        labelVi,
        imageUrl,
      };
    });

    for (let j = 0; j < normalizedOptions.length; j++) {
      if (!normalizedOptions[j].imageUrl) {
        throw new AppError(
          `Câu hỏi số ${idx + 1} - Hình ${normalizedOptions[j].id}: Vui lòng tải lên hoặc nhập đường dẫn hình ảnh.`,
          400,
          'VALIDATION_ERROR'
        );
      }
    }

    // Xác định phương án hình đúng (correctOptionId)
    let correctOptionId = String(q?.correctOptionId || '').trim().toUpperCase();
    const rawCorrectList = Array.isArray(q?.correctAnswers)
      ? q.correctAnswers.map((c) => String(c || '').trim())
      : (q?.correctAnswer ? [String(q.correctAnswer).trim()] : []);

    if (!correctOptionId || !normalizedOptions.some((o) => o.id === correctOptionId)) {
      const matchedOpt = normalizedOptions.find((o) =>
        rawCorrectList.some(
          (c) =>
            c.toUpperCase() === o.id ||
            (o.label && c.toLowerCase() === o.label.toLowerCase()) ||
            (o.imageUrl && c === o.imageUrl)
        )
      );
      correctOptionId = matchedOpt ? matchedOpt.id : normalizedOptions[0].id;
    }

    const correctOpt = normalizedOptions.find((o) => o.id === correctOptionId) || normalizedOptions[0];
    const correctAnswers = Array.from(
      new Set([correctOpt.id, correctOpt.label, correctOpt.imageUrl].filter(Boolean))
    );

    return {
      qid: String(q?.qid || `q${idx + 1}`),
      prompt,
      promptVi: String(q?.promptVi || '').trim(),
      questionText: String(
        q?.questionText || 'Hình ảnh nào minh họa đúng chỉ dẫn / mô tả bạn vừa nghe?'
      ).trim(),
      audioUrl: String(q?.audioUrl || '').trim(),
      options: normalizedOptions,
      correctOptionId: correctOpt.id,
      correctAnswers,
      explanation: String(q?.explanation || '').trim(),
    };
  });
}

async function listExercisesAdmin({ topicId, lessonId, type, status, category, page, limit } = {}) {
  return repositories.exercises.listAdmin({ topicId, lessonId, type, status, category, page, limit });
}

async function createExercise(payload, adminId) {
  const title = (payload.title || '').trim();
  const lessonId = payload.lessonId || null;
  let topicId = payload.topicId || null;
  let lesson = null;

  if (!title) {
    throw new AppError('Tiêu đề bài tập không được để trống', 400, 'VALIDATION_ERROR');
  }

  if (lessonId) {
    lesson = await repositories.lessons.findById(lessonId);
    if (!lesson) {
      throw new AppError('Bài học nguồn được chọn không tồn tại', 404, 'LESSON_NOT_FOUND');
    }
    topicId = lesson.topicId;
  }

  if (!topicId) {
    throw new AppError('Vui lòng chọn bài học (thuộc chủ đề) cho bài tập', 400, 'VALIDATION_ERROR');
  }

  const topic = await repositories.topics.findById(topicId);
  if (!topic) {
    throw new AppError('Chủ đề được chọn không tồn tại', 404, 'TOPIC_NOT_FOUND');
  }

  const isRoleplay = payload.type === 'speaking_roleplay';
  const isImageChoice = payload.type === 'listening_image_choice';
  const rawTranscriptEn = (payload.transcriptEn || payload.transcript || '').trim();
  const rawTranscriptVi = (payload.transcriptVi || '').trim();
  const transcriptEn = isRoleplay ? '' : (rawTranscriptEn || lesson?.transcriptEn || '');
  const transcriptVi = isRoleplay ? '' : (rawTranscriptVi || lesson?.transcriptVi || '');

  if (isRoleplay && payload.speaking && Array.isArray(payload.speaking.roleplayTurns)) {
    if (payload.speaking.roleplayTurns.length > 10) {
      throw new AppError('Kịch bản hội thoại nhập vai chỉ được tối đa 10 lượt đối đáp.', 400, 'VALIDATION_ERROR');
    }
    payload.speaking.roleplayTurns = payload.speaking.roleplayTurns.slice(0, 10).map((t, idx) => ({
      ...t,
      turnIndex: idx + 1,
      audioUrl: (t.audioUrl || '').trim(),
    }));
  }

  let normalizedQuestions = Array.isArray(payload.questions) ? payload.questions : [];
  if (isImageChoice) {
    normalizedQuestions = normalizeImageChoiceQuestions(normalizedQuestions);
  }

  const created = await repositories.exercises.create({
    topicId,
    lessonId,
    category: payload.category || 'practice',
    type: payload.type || 'listening_general',
    title,
    titleVi: (payload.titleVi || '').trim(),
    instructions: (payload.instructions || '').trim(),
    cefrLevel: payload.cefrLevel || lesson?.cefrLevel || topic.cefrLevel || 'A1',
    level: Number(payload.level) || lesson?.level || topic.level || 1,
    order: Number(payload.order) || 1,
    imageUrl: (payload.imageUrl || lesson?.imageUrl || topic.imageUrl || '').trim(),
    audioAssetId: isRoleplay ? null : (payload.audioAssetId || lesson?.audioAssetId || null),
    audioUrl: isRoleplay ? '' : ((payload.audioUrl || '').trim() || lesson?.audioUrl || ''),
    transcriptEn,
    transcriptVi,
    questions: normalizedQuestions,
    speaking: payload.speaking || null,
    status: payload.status || 'draft',
    isDemo: Boolean(payload.isDemo),
    createdBy: adminId || null,
  });

  return created;
}

async function getExerciseById(id) {
  const exercise = await repositories.exercises.findById(id);
  if (!exercise) {
    throw new AppError('Không tìm thấy bài học / bài tập', 404, 'EXERCISE_NOT_FOUND');
  }
  return exercise;
}

async function updateExercise(id, payload, adminId) {
  const existing = await repositories.exercises.findById(id);
  if (!existing) {
    throw new AppError('Không tìm thấy bài học / bài tập cần cập nhật', 404, 'EXERCISE_NOT_FOUND');
  }

  if (payload.lessonId) {
    const lesson = await repositories.lessons.findById(payload.lessonId);
    if (!lesson) {
      throw new AppError('Bài học nguồn được chọn không tồn tại', 404, 'LESSON_NOT_FOUND');
    }
    payload.topicId = lesson.topicId;
  }

  const effectiveType = payload.type || existing.type;
  if (effectiveType === 'speaking_roleplay') {
    payload.audioUrl = '';
    payload.transcriptEn = '';
    payload.transcriptVi = '';
    payload.transcript = '';
    if (payload.speaking && Array.isArray(payload.speaking.roleplayTurns)) {
      if (payload.speaking.roleplayTurns.length > 10) {
        throw new AppError('Kịch bản hội thoại nhập vai chỉ được tối đa 10 lượt đối đáp.', 400, 'VALIDATION_ERROR');
      }
      payload.speaking.roleplayTurns = payload.speaking.roleplayTurns.slice(0, 10).map((t, idx) => ({
        ...t,
        turnIndex: idx + 1,
        audioUrl: (t.audioUrl || '').trim(),
      }));
    }
  } else if (effectiveType === 'listening_image_choice' && payload.questions !== undefined) {
    payload.questions = normalizeImageChoiceQuestions(payload.questions);
  }

  const updated = await repositories.exercises.update(id, payload);
  return updated;
}

async function publishExercise(id, adminId) {
  const existing = await repositories.exercises.findById(id);
  if (!existing) {
    throw new AppError('Không tìm thấy bài học / bài tập', 404, 'EXERCISE_NOT_FOUND');
  }
  return repositories.exercises.setStatus(id, 'published');
}

async function hideExercise(id, adminId) {
  const existing = await repositories.exercises.findById(id);
  if (!existing) {
    throw new AppError('Không tìm thấy bài học / bài tập', 404, 'EXERCISE_NOT_FOUND');
  }
  return repositories.exercises.setStatus(id, 'hidden');
}

async function deleteExercise(id, adminId) {
  const existing = await repositories.exercises.findById(id);
  if (!existing) {
    throw new AppError('Không tìm thấy bài học / bài tập cần xóa', 404, 'EXERCISE_NOT_FOUND');
  }
  await repositories.exercises.delete(id);
  return { id, deleted: true };
}

async function getExerciseForStudent(id, userId = null) {
  const exercise = await repositories.exercises.findById(id);
  if (!exercise || exercise.status !== 'published') {
    throw new AppError('Bài tập không tồn tại hoặc chưa được công bố', 404, 'EXERCISE_NOT_FOUND');
  }

  // Phương án 2: Chặn truy cập trực tiếp bài tập thuộc bài học chưa mở khóa ở Học theo lộ trình
  if (userId && exercise.lessonId && exercise.topicId) {
    const { getTopicPathwayUnlockInfo } = require('../topics/topic.service');
    const [unlockInfo, publishedLessons] = await Promise.all([
      getTopicPathwayUnlockInfo(userId, exercise.topicId),
      repositories.lessons.listPublishedByTopic(exercise.topicId),
    ]);
    if (unlockInfo.hasPathway) {
      const idx = (publishedLessons || []).findIndex(
        (l) => String(l.id) === String(exercise.lessonId)
      );
      if (idx > 0) {
        const lessonOrder = Number(publishedLessons[idx].order) || idx + 1;
        if (!unlockInfo.unlockedOrders.has(lessonOrder)) {
          throw new AppError(
            'Bài học này đang khóa. Hãy hoàn thành bài trước ở Học theo lộ trình hoặc Thi vượt để mở khóa ôn tập tự chọn.',
            403,
            'EXERCISE_LOCKED'
          );
        }
      }
    }
  }

  return exercise;
}

module.exports = {
  listExercisesAdmin,
  createExercise,
  getExerciseById,
  updateExercise,
  publishExercise,
  hideExercise,
  deleteExercise,
  getExerciseForStudent,
};
