const express = require('express');
const exerciseController = require('./exercise.controller');
const { requireAuth, requireRole, requirePasswordChanged } = require('../../middleware/auth');

const router = express.Router();

// Phân tách nhiệm vụ (RBAC): Chỉ Khoa Ngoại ngữ (lecturer) mới có quyền soạn/sửa bài luyện tập
router.use(requireAuth, requireRole('lecturer'), requirePasswordChanged);

router.get('/', exerciseController.listExercisesAdmin);
router.post('/', exerciseController.createExercise);
router.get('/:id', exerciseController.getExerciseById);
router.patch('/:id', exerciseController.updateExercise);
router.post('/:id/publish', exerciseController.publishExercise);
router.post('/:id/hide', exerciseController.hideExercise);
router.delete('/:id', exerciseController.deleteExercise);

module.exports = router;
