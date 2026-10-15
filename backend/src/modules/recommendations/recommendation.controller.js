const recommendationService = require('./recommendation.service');

async function getNext(req, res, next) {
  try {
    const userId = req.user._id;
    const recommendation = await recommendationService.getNextRecommendation(userId);

    res.status(200).json({
      success: true,
      data: recommendation,
    });
  } catch (error) {
    next(error);
  }
}

module.exports = {
  getNext,
};
