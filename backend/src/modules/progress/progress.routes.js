const express = require('express');
const progressController = require('./progress.controller');
const { requireAuth } = require('../../middleware/auth');

const router = express.Router();

router.get('/summary', requireAuth, progressController.getSummary);

module.exports = router;
