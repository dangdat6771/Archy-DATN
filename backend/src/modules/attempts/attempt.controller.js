const attemptService = require('./attempt.service');

async function submitListening(req, res, next) {
  try {
    const { exerciseId, submissionId, answers } = req.body;
    const userId = req.user._id;

    const { attempt, isDuplicate } = await attemptService.submitListening({
      userId,
      exerciseId,
      submissionId,
      answers,
    });

    res.status(isDuplicate ? 200 : 201).json({
      success: true,
      data: {
        attempt,
        isDuplicate,
      },
    });
  } catch (error) {
    next(error);
  }
}

async function listAttempts(req, res, next) {
  try {
    const { page, limit, skill, topicId } = req.query;
    const userId = req.user._id;

    const result = await attemptService.getUserAttempts({
      userId,
      page,
      limit,
      skill,
      topicId,
    });

    res.status(200).json({
      success: true,
      data: result.attempts,
      meta: result.meta,
    });
  } catch (error) {
    next(error);
  }
}

async function getAttempt(req, res, next) {
  try {
    const userId = req.user._id;
    const { id } = req.params;

    const attempt = await attemptService.getAttemptById({
      userId,
      attemptId: id,
    });

    res.status(200).json({
      success: true,
      data: attempt,
    });
  } catch (error) {
    next(error);
  }
}

async function deleteAttempt(req, res, next) {
  try {
    const userId = req.user._id;
    const { id } = req.params;

    const result = await attemptService.deleteAttemptById({
      userId,
      attemptId: id,
    });

    res.status(200).json({
      success: true,
      data: result,
    });
  } catch (error) {
    next(error);
  }
}

async function deleteAllAttempts(req, res, next) {
  try {
    const userId = req.user._id;
    const { confirm } = req.body || {};

    const result = await attemptService.deleteAllUserAttempts({
      userId,
      confirm,
    });

    res.status(200).json({
      success: true,
      data: result,
    });
  } catch (error) {
    next(error);
  }
}

module.exports = {
  submitListening,
  listAttempts,
  getAttempt,
  deleteAttempt,
  deleteAllAttempts,
};
