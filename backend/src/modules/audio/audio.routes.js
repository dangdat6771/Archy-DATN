const express = require('express');
const audioController = require('./audio.controller');
const { requireAuth } = require('../../middleware/auth');

const router = express.Router();

// Stream audio for authenticated students/users
router.get('/:id', requireAuth, audioController.streamAudio);

module.exports = router;
