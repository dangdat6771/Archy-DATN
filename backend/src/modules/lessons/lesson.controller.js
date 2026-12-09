const lessonService = require('./lesson.service');

async function listLessonsAdmin(req, res, next) {
  try {
    const { topicId, status, q, page, limit } = req.query;
    const result = await lessonService.listLessonsAdmin({ topicId, status, q, page, limit });
    res.status(200).json({
      success: true,
      data: result,
    });
  } catch (error) {
    next(error);
  }
}

async function getLessonById(req, res, next) {
  try {
    const lesson = await lessonService.getLessonById(req.params.id);
    res.status(200).json({
      success: true,
      data: { lesson },
    });
  } catch (error) {
    next(error);
  }
}

async function createLesson(req, res, next) {
  try {
    const lesson = await lessonService.createLesson(req.body, req.user.id);
    res.status(201).json({
      success: true,
      data: { lesson },
    });
  } catch (error) {
    next(error);
  }
}

async function updateLesson(req, res, next) {
  try {
    const lesson = await lessonService.updateLesson(req.params.id, req.body);
    res.status(200).json({
      success: true,
      data: { lesson },
    });
  } catch (error) {
    next(error);
  }
}

async function publishLesson(req, res, next) {
  try {
    const lesson = await lessonService.publishLesson(req.params.id);
    res.status(200).json({
      success: true,
      data: { lesson },
    });
  } catch (error) {
    next(error);
  }
}

async function hideLesson(req, res, next) {
  try {
    const lesson = await lessonService.hideLesson(req.params.id);
    res.status(200).json({
      success: true,
      data: { lesson },
    });
  } catch (error) {
    next(error);
  }
}

async function deleteLesson(req, res, next) {
  try {
    const result = await lessonService.deleteLesson(req.params.id);
    res.status(200).json({
      success: true,
      message: 'Xóa bài học thành công',
      data: result,
    });
  } catch (error) {
    next(error);
  }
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
