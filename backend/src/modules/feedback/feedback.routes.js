const express = require('express');
const { requireAuth, requireRole, requirePasswordChanged } = require('../../middleware/auth');
const feedbackService = require('./feedback.service');

const studentRouter = express.Router();
const adminRouter = express.Router();

// ==================== STUDENT ROUTES (/api/v1/feedback) ====================
studentRouter.use(requireAuth);

studentRouter.post('/', async (req, res, next) => {
  try {
    const data = await feedbackService.submitFeedback({
      userId: req.user.id,
      ...(req.body || {}),
    });
    res.status(201).json({
      success: true,
      message: 'Cảm ơn bạn đã gửi góp ý! Ban quản trị sẽ xem xét và cải thiện sớm nhất.',
      data,
    });
  } catch (err) {
    next(err);
  }
});

studentRouter.get('/my', async (req, res, next) => {
  try {
    const items = await feedbackService.listMyFeedbacks({ userId: req.user.id });
    res.json({ success: true, data: items });
  } catch (err) {
    next(err);
  }
});

// ==================== ADMIN / LECTURER ROUTES (/api/v1/admin/feedback) ====================
adminRouter.use(requireAuth, requireRole('admin', 'lecturer'), requirePasswordChanged);

adminRouter.get('/', async (req, res, next) => {
  try {
    const data = await feedbackService.listAllFeedbacks({
      status: req.query.status || '',
      category: req.query.category || '',
      q: req.query.q || '',
      page: req.query.page,
      limit: req.query.limit,
    });
    res.json({ success: true, data });
  } catch (err) {
    next(err);
  }
});

adminRouter.patch('/:id', async (req, res, next) => {
  try {
    const data = await feedbackService.updateFeedback({
      feedbackId: req.params.id,
      actorId: req.user.id,
      actorRole: req.user.role,
      status: req.body?.status,
      adminReply: req.body?.adminReply,
    });
    res.json({
      success: true,
      message: 'Đã cập nhật trạng thái và phản hồi cho sinh viên.',
      data,
    });
  } catch (err) {
    next(err);
  }
});

module.exports = { studentRouter, adminRouter };
