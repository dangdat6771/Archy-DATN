const express = require('express');
const userController = require('./user.controller');
const { requireAuth, requireRole, requirePasswordChanged } = require('../../middleware/auth');

const router = express.Router();

// Tất cả các routes trong admin users đều yêu cầu:
// 1. Phải đăng nhập (requireAuth)
// 2. Phải có role admin (requireRole('admin'))
// 3. Phải đã đổi mật khẩu lần đầu (requirePasswordChanged)
router.use(requireAuth, requireRole('admin'), requirePasswordChanged);

router.get('/', userController.listUsers);
router.post('/', userController.createStudent);
router.patch('/:id', userController.updateUser);
router.post('/:id/reset-password', userController.resetPassword);

module.exports = router;
