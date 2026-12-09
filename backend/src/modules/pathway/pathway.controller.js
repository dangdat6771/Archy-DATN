const pathwayService = require('./pathway.service');

async function getTopicPathway(req, res, next) {
  try {
    const data = await pathwayService.getTopicPathway(req.user.id, req.params.topicId);
    res.json({ success: true, data });
  } catch (err) {
    next(err);
  }
}

async function getLessonDetail(req, res, next) {
  try {
    const data = await pathwayService.getLessonDetail(req.user.id, req.params.lessonId);
    res.json({ success: true, data });
  } catch (err) {
    next(err);
  }
}

async function submitStageListening(req, res, next) {
  try {
    const data = await pathwayService.submitStageListening(
      req.user.id,
      req.params.stageId,
      req.body?.answers || {}
    );
    res.json({ success: true, data });
  } catch (err) {
    next(err);
  }
}

async function submitStageSpeaking(req, res, next) {
  try {
    const data = await pathwayService.submitStageSpeaking(
      req.user.id,
      req.params.stageId,
      req.body?.items || []
    );
    res.json({ success: true, data });
  } catch (err) {
    next(err);
  }
}

async function getChallengeExam(req, res, next) {
  try {
    const data = await pathwayService.getChallengeExam(req.user.id, req.params.lessonId);
    res.json({ success: true, data });
  } catch (err) {
    next(err);
  }
}

async function submitChallengeExam(req, res, next) {
  try {
    const data = await pathwayService.submitChallengeExam(req.user.id, req.params.lessonId, {
      attemptId: req.body?.attemptId || null,
      listeningAnswers: req.body?.listeningAnswers || {},
      speakingItems: req.body?.speakingItems || [],
    });
    res.json({ success: true, data });
  } catch (err) {
    next(err);
  }
}

async function getStageRemediation(req, res, next) {
  try {
    const data = await pathwayService.getStageRemediation(req.user.id, req.params.stageId);
    res.json({ success: true, data });
  } catch (err) {
    next(err);
  }
}

async function submitStageRemediation(req, res, next) {
  try {
    const data = await pathwayService.submitStageRemediation(req.user.id, req.params.stageId, {
      listeningAnswers: req.body?.listeningAnswers || {},
      speakingItems: req.body?.speakingItems || [],
    });
    res.json({ success: true, data });
  } catch (err) {
    next(err);
  }
}

async function getReviewList(req, res, next) {
  try {
    const data = await pathwayService.getReviewList(req.user.id);
    res.json({ success: true, data });
  } catch (err) {
    next(err);
  }
}

async function syncStageExerciseResult(req, res, next) {
  try {
    const data = await pathwayService.syncStageExerciseResult(
      req.user.id,
      req.params.stageId,
      {
        skill: req.body?.skill || 'listening',
        percent: req.body?.percent,
        tier: req.body?.tier,
      }
    );
    res.json({ success: true, data });
  } catch (err) {
    next(err);
  }
}

async function listTopicsWithChallengeSummaryAdmin(req, res, next) {
  try {
    const data = await pathwayService.listTopicsWithChallengeSummaryAdmin();
    res.json({ success: true, data });
  } catch (err) {
    next(err);
  }
}

async function createPathwayLessonAdmin(req, res, next) {
  try {
    const data = await pathwayService.createPathwayLessonAdmin(req.params.topicId, req.body || {});
    res.status(201).json({ success: true, data });
  } catch (err) {
    next(err);
  }
}

async function updateLessonChallengeBankAdmin(req, res, next) {
  try {
    const data = await pathwayService.updateLessonChallengeBankAdmin(
      req.params.lessonId,
      req.body?.questionBank || []
    );
    res.json({ success: true, data });
  } catch (err) {
    next(err);
  }
}

module.exports = {
  getTopicPathway,
  getLessonDetail,
  submitStageListening,
  submitStageSpeaking,
  syncStageExerciseResult,
  getChallengeExam,
  submitChallengeExam,
  getStageRemediation,
  submitStageRemediation,
  getReviewList,
  listTopicsWithChallengeSummaryAdmin,
  createPathwayLessonAdmin,
  updateLessonChallengeBankAdmin,
};
