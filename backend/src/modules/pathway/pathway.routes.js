const express = require('express');
const pathwayController = require('./pathway.controller');
const { requireAuth } = require('../../middleware/auth');

const router = express.Router();

router.use(requireAuth);

router.get('/review-list', pathwayController.getReviewList);
router.get('/topics/:topicId', pathwayController.getTopicPathway);
router.get('/lessons/:lessonId', pathwayController.getLessonDetail);
router.get('/lessons/:lessonId/challenge', pathwayController.getChallengeExam);
router.post('/lessons/:lessonId/challenge/submit', pathwayController.submitChallengeExam);
router.post('/stages/:stageId/submit-listening', pathwayController.submitStageListening);
router.post('/stages/:stageId/submit-speaking', pathwayController.submitStageSpeaking);
router.post('/stages/:stageId/sync-exercise', pathwayController.syncStageExerciseResult);
router.get('/stages/:stageId/remediation', pathwayController.getStageRemediation);
router.post('/stages/:stageId/remediation/submit', pathwayController.submitStageRemediation);

module.exports = router;
