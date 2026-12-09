const exerciseService = require('./exercise.service');

// Admin handlers
async function listExercisesAdmin(req, res, next) {
  try {
    const { topicId, lessonId, type, status, category, page, limit } = req.query;
    const result = await exerciseService.listExercisesAdmin({ topicId, lessonId, type, status, category, page, limit });
    res.status(200).json({
      success: true,
      data: result,
    });
  } catch (error) {
    next(error);
  }
}

async function createExercise(req, res, next) {
  try {
    const exercise = await exerciseService.createExercise(req.body, req.user.id);
    res.status(201).json({
      success: true,
      data: {
        exercise,
      },
    });
  } catch (error) {
    next(error);
  }
}

async function getExerciseById(req, res, next) {
  try {
    const exercise = await exerciseService.getExerciseById(req.params.id);
    res.status(200).json({
      success: true,
      data: {
        exercise,
      },
    });
  } catch (error) {
    next(error);
  }
}

async function updateExercise(req, res, next) {
  try {
    const exercise = await exerciseService.updateExercise(req.params.id, req.body, req.user.id);
    res.status(200).json({
      success: true,
      data: {
        exercise,
      },
    });
  } catch (error) {
    next(error);
  }
}

async function publishExercise(req, res, next) {
  try {
    const exercise = await exerciseService.publishExercise(req.params.id, req.user.id);
    res.status(200).json({
      success: true,
      data: {
        exercise,
      },
    });
  } catch (error) {
    next(error);
  }
}

async function hideExercise(req, res, next) {
  try {
    const exercise = await exerciseService.hideExercise(req.params.id, req.user.id);
    res.status(200).json({
      success: true,
      data: {
        exercise,
      },
    });
  } catch (error) {
    next(error);
  }
}

// Student handlers
async function getExerciseForStudent(req, res, next) {
  try {
    const exercise = await exerciseService.getExerciseForStudent(req.params.id, req.user?.id || null);
    res.status(200).json({
      success: true,
      data: {
        exercise,
      },
    });
  } catch (error) {
    next(error);
  }
}

async function deleteExercise(req, res, next) {
  try {
    const result = await exerciseService.deleteExercise(req.params.id, req.user.id);
    res.status(200).json({
      success: true,
      message: 'Xóa bài học / bài tập thành công',
      data: result,
    });
  } catch (error) {
    next(error);
  }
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
