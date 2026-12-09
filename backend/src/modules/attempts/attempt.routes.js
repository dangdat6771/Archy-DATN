const express = require('express');
const attemptController = require('./attempt.controller');
const { requireAuth } = require('../../middleware/auth');

const multer = require('multer');

const router = express.Router();
const upload = multer({
  storage: multer.memoryStorage(),
  limits: { fileSize: 10 * 1024 * 1024 },
});

// Attempt session lifecycle (draft save, offline sync, resume, async speaking takes)
router.post('/start', requireAuth, attemptController.startSession);
router.get('/open', requireAuth, attemptController.getOpenAttempt);
router.put('/:id/answers/:qid', requireAuth, attemptController.saveAnswer);
router.post('/:id/sync', requireAuth, attemptController.syncOps);
router.post('/:id/abandon', requireAuth, attemptController.abandonSession);
router.post('/:id/submit', requireAuth, attemptController.submitSession);
router.post('/:id/speaking-takes', requireAuth, upload.single('audio'), attemptController.uploadSpeakingTake);

// Listening attempt submission (Deterministic grading - legacy compatible)
router.post('/listening', requireAuth, attemptController.submitListening);

// Speaking attempt submission (STT & AI feedback - legacy compatible)
router.post('/speaking', requireAuth, upload.single('audio'), attemptController.submitSpeaking);

// Student attempts history (?status=in_progress|completed|abandoned)
router.get('/', requireAuth, attemptController.listAttempts);
router.delete('/', requireAuth, attemptController.deleteAllAttempts);

// Single attempt detail and deletion
router.get('/:id', requireAuth, attemptController.getAttempt);
router.delete('/:id', requireAuth, attemptController.deleteAttempt);

module.exports = router;
