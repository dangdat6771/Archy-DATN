const express = require('express');
const recommendationController = require('./recommendation.controller');
const { requireAuth } = require('../../middleware/auth');

const router = express.Router();

router.get('/next', requireAuth, recommendationController.getNext);

module.exports = router;
