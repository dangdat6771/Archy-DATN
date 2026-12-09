const express = require('express');
const { requireAuth, requireRole, requirePasswordChanged } = require('../../middleware/auth');
const governanceService = require('./governance.service');

const router = express.Router();

// Thống kê tổng quan chỉ đọc (dùng cho cả Admin & Khoa Ngoại ngữ)
router.get(
  '/overview-stats',
  requireAuth,
  requireRole(['admin', 'lecturer']),
  requirePasswordChanged,
  async (req, res, next) => {
    try {
      const data = await governanceService.getOverviewStats();
      res.json({ success: true, data });
    } catch (err) {
      next(err);
    }
  }
);

// Nhật ký kiểm toán hệ thống (CHỈ dành cho Admin)
router.get(
  '/audit-logs',
  requireAuth,
  requireRole('admin'),
  requirePasswordChanged,
  async (req, res, next) => {
    try {
      const { page, limit, role, actorRole, action } = req.query;
      const data = await governanceService.listAuditLogs({
        page,
        limit,
        role: role || actorRole || '',
        action,
      });
      res.json({ success: true, data: data.items, meta: data.meta });
    } catch (err) {
      next(err);
    }
  }
);

// Hàng đợi kiểm duyệt nội dung học thuật (CHỈ dành cho Khoa Ngoại ngữ / lecturer)
router.get(
  '/review-queue',
  requireAuth,
  requireRole('lecturer'),
  requirePasswordChanged,
  async (req, res, next) => {
    try {
      const { status, resourceType } = req.query;
      const data = await governanceService.listReviewQueue({ status, resourceType });
      res.json({ success: true, data: data.items });
    } catch (err) {
      next(err);
    }
  }
);

router.post(
  '/review-queue/:resourceType/:id/decision',
  requireAuth,
  requireRole('lecturer'),
  requirePasswordChanged,
  async (req, res, next) => {
    try {
      const { resourceType, id } = req.params;
      const { decision, note } = req.body || {};
      const data = await governanceService.decideReview({
        actor: req.user,
        resourceType,
        id,
        decision,
        note,
      });
      res.json({ success: true, data });
    } catch (err) {
      next(err);
    }
  }
);

module.exports = router;
