const express = require('express');
const topicController = require('./topic.controller');
const { requireAuth } = require('../../middleware/auth');

const router = express.Router();

router.use(requireAuth);

router.get('/', topicController.listTopicsForStudent);
router.get('/:id', topicController.getTopicForStudent);

module.exports = router;
