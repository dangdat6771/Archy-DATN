const progressService = require('./progress.service');

async function getSummary(req, res, next) {
  try {
    const userId = req.user._id;
    const summary = await progressService.getProgressSummary(userId);

    res.status(200).json({
      success: true,
      data: summary,
    });
  } catch (error) {
    next(error);
  }
}

module.exports = {
  getSummary,
};
