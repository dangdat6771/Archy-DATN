const express = require('express');
const { requireAuth, requireRole, requirePasswordChanged } = require('../../middleware/auth');
const situationalService = require('./situational.service');

const studentRouter = express.Router();
const lecturerRouter = express.Router();

// ==================== STUDENT ROUTES (/api/v1/situational) ====================
studentRouter.use(requireAuth);

studentRouter.post('/submit', async (req, res, next) => {
  try {
    const data = await situationalService.submitSituational({
      userId: req.user.id,
      ...(req.body || {}),
    });
    res.status(201).json({
      success: true,
      message: 'Đã nộp bài nói cho Giảng viên Khoa Ngoại ngữ đánh giá!',
      data,
    });
  } catch (err) {
    next(err);
  }
});

studentRouter.get('/my', async (req, res, next) => {
  try {
    const items = await situationalService.listMySubmissions({
      userId: req.user.id,
      exerciseId: req.query.exerciseId || null,
    });
    res.json({ success: true, data: items });
  } catch (err) {
    next(err);
  }
});

// ==================== LECTURER ROUTES (/api/v1/admin/situational) ====================
// RBAC: CHỈ Khoa Ngoại ngữ (lecturer) được chấm bài nói của sinh viên
lecturerRouter.use(requireAuth, requireRole('lecturer'), requirePasswordChanged);

lecturerRouter.get('/submissions', async (req, res, next) => {
  try {
    const data = await situationalService.listSubmissionsForLecturer({
      status: req.query.status || '',
      topicId: req.query.topicId || '',
      page: req.query.page,
      limit: req.query.limit,
    });
    res.json({ success: true, data });
  } catch (err) {
    next(err);
  }
});

lecturerRouter.post('/submissions/:id/grade', async (req, res, next) => {
  try {
    const data = await situationalService.gradeSubmission({
      submissionId: req.params.id,
      actor: req.user,
      rubric: req.body?.rubric || {},
      lecturerFeedback: req.body?.lecturerFeedback || '',
      ipAddress: req.ip,
    });
    res.json({
      success: true,
      message: 'Đã lưu điểm và gửi góp ý về ứng dụng sinh viên!',
      data,
    });
  } catch (err) {
    next(err);
  }
});

module.exports = {
  studentRouter,
  lecturerRouter,
};
