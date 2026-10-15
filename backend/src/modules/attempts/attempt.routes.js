const express = require('express');
const attemptController = require('./attempt.controller');
const { requireAuth } = require('../../middleware/auth');

const router = express.Router();

// Listening attempt submission (Deterministic grading)
router.post('/listening', requireAuth, attemptController.submitListening);

// Student attempts history
router.get('/', requireAuth, attemptController.listAttempts);
router.delete('/', requireAuth, attemptController.deleteAllAttempts);

// Single attempt detail and deletion
router.get('/:id', requireAuth, attemptController.getAttempt);
router.delete('/:id', requireAuth, attemptController.deleteAttempt);

module.exports = router;
