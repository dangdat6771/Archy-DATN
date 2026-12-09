const express = require('express');
const lessonController = require('./lesson.controller');
const { requireAuth, requireRole, requirePasswordChanged } = require('../../middleware/auth');

const router = express.Router();

// Phân tách nhiệm vụ (RBAC): Chỉ Khoa Ngoại ngữ (lecturer) mới có quyền soạn/sửa bài học
router.use(requireAuth, requireRole('lecturer'), requirePasswordChanged);

router.get('/', lessonController.listLessonsAdmin);
router.post('/', lessonController.createLesson);
router.get('/:id', lessonController.getLessonById);
router.patch('/:id', lessonController.updateLesson);
router.post('/:id/publish', lessonController.publishLesson);
router.post('/:id/hide', lessonController.hideLesson);
router.delete('/:id', lessonController.deleteLesson);

module.exports = router;
