const express = require('express');
const pathwayController = require('./pathway.controller');
const { requireAuth, requireRole, requirePasswordChanged } = require('../../middleware/auth');

const router = express.Router();

// Phân tách nhiệm vụ (RBAC): Chỉ Khoa Ngoại ngữ (lecturer) mới có quyền quản lý ngân hàng Thi vượt & Lộ trình
router.use(requireAuth, requireRole('lecturer'), requirePasswordChanged);

router.get('/topics', pathwayController.listTopicsWithChallengeSummaryAdmin);
router.post('/topics/:topicId/lessons', pathwayController.createPathwayLessonAdmin);
router.put('/lessons/:lessonId/challenge-bank', pathwayController.updateLessonChallengeBankAdmin);

module.exports = router;
