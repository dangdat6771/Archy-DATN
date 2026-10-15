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

module.exports = {
  submitListening,
};
