const express = require('express');
const exerciseController = require('./exercise.controller');
const { requireAuth, requireRole, requirePasswordChanged } = require('../../middleware/auth');

const router = express.Router();

router.use(requireAuth, requireRole('admin'), requirePasswordChanged);

router.get('/', exerciseController.listExercisesAdmin);
router.post('/', exerciseController.createExercise);
router.get('/:id', exerciseController.getExerciseById);
router.patch('/:id', exerciseController.updateExercise);
router.post('/:id/publish', exerciseController.publishExercise);
router.post('/:id/hide', exerciseController.hideExercise);

module.exports = router;
