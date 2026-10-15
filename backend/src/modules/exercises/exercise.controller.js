const exerciseService = require('./exercise.service');

// Admin handlers
async function listExercisesAdmin(req, res, next) {
  try {
    const { topicId, type, status, page, limit } = req.query;
    const result = await exerciseService.listExercisesAdmin({ topicId, type, status, page, limit });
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
    const exercise = await exerciseService.createExercise(req.body, req.user._id);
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
    const exercise = await exerciseService.updateExercise(req.params.id, req.body, req.user._id);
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
    const exercise = await exerciseService.publishExercise(req.params.id, req.user._id);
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
    const exercise = await exerciseService.hideExercise(req.params.id, req.user._id);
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
    const exercise = await exerciseService.getExerciseForStudent(req.params.id);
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

module.exports = {
  listExercisesAdmin,
  createExercise,
  getExerciseById,
  updateExercise,
  publishExercise,
  hideExercise,
  getExerciseForStudent,
};
