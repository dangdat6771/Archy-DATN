const express = require('express');
const audioController = require('./audio.controller');

const router = express.Router();

// Cho phép phát trực tiếp qua thẻ <audio> trên Web Admin & AudioPlayer trên Mobile App
router.get('/:id', audioController.streamAudio);

module.exports = router;
