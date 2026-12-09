const express = require('express');
const topicController = require('./topic.controller');
const { requireAuth, requireRole, requirePasswordChanged } = require('../../middleware/auth');

const router = express.Router();

// Phân tách nhiệm vụ (RBAC): Chỉ Khoa Ngoại ngữ (lecturer) mới có quyền soạn/sửa/duyệt chủ đề
router.use(requireAuth, requireRole('lecturer'), requirePasswordChanged);

router.get('/', topicController.listTopicsAdmin);
router.post('/', topicController.createTopic);
router.get('/:id', topicController.getTopicById);
router.patch('/:id', topicController.updateTopic);
router.post('/:id/publish', topicController.publishTopic);
router.post('/:id/hide', topicController.hideTopic);
router.delete('/:id', topicController.deleteTopic);

module.exports = router;
