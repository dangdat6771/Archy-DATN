const express = require('express');
const authController = require('./auth.controller');
const { requireAuth } = require('../../middleware/auth');

const router = express.Router();

// Public auth routes
router.post('/login', authController.login);
router.post('/refresh', authController.refresh);
router.post('/logout', authController.logout);

// Protected auth routes (require access token)
router.get('/me', requireAuth, authController.getMe);
router.patch('/me', requireAuth, authController.updateMe);
router.post('/change-password', requireAuth, authController.changePassword);

module.exports = router;
