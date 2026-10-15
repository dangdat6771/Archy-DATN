const express = require('express');
const attemptController = require('./attempt.controller');
const { requireAuth } = require('../../middleware/auth');

const router = express.Router();

// Listening attempt submission (Deterministic grading)
router.post('/listening', requireAuth, attemptController.submitListening);

module.exports = router;
