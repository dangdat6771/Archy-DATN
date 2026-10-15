const express = require('express');
const topicController = require('./topic.controller');
const { requireAuth, requireRole, requirePasswordChanged } = require('../../middleware/auth');

const router = express.Router();

router.use(requireAuth, requireRole('admin'), requirePasswordChanged);

router.get('/', topicController.listTopicsAdmin);
router.post('/', topicController.createTopic);
router.get('/:id', topicController.getTopicById);
router.patch('/:id', topicController.updateTopic);
router.post('/:id/publish', topicController.publishTopic);
router.post('/:id/hide', topicController.hideTopic);

module.exports = router;
