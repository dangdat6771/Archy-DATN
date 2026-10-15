const express = require('express');
const exerciseController = require('./exercise.controller');
const { requireAuth } = require('../../middleware/auth');

const router = express.Router();

router.use(requireAuth);

router.get('/:id', exerciseController.getExerciseForStudent);

module.exports = router;
