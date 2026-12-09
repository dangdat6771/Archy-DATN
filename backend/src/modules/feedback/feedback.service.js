const { getPool } = require('../../database/connection');
const { AppError } = require('../../middleware/error');
const r2Service = require('../uploads/r2.service');
const governanceService = require('../governance/governance.service');

const VALID_CATEGORIES = ['bug', 'ux', 'content', 'feature'];
const VALID_STATUSES = ['new', 'in_review', 'resolved', 'dismissed'];
const MAX_FEEDBACK_PER_DAY = 5;

function mapRow(r) {
  return {
    id: r.id,
    userId: r.user_id,
    studentName: r.student_name || '',
    studentEmail: r.student_email || '',
    category: r.category,
    rating: r.rating !== null && r.rating !== undefined ? Number(r.rating) : null,
    title: r.title,
    content: r.content,
    screenContext: r.screen_context || '',
    screenshotUrl: r.screenshot_url || '',
    status: r.status,
    adminReply: r.admin_reply || '',
    resolvedBy: r.resolved_by || null,
    resolverName: r.resolver_name || '',
    resolvedAt: r.resolved_at || null,
    createdAt: r.created_at,
    updatedAt: r.updated_at,
  };
}

/**
 * Sinh viên gửi phản hồi / báo lỗi / đề xuất cải tiến hệ thống
 */
async function submitFeedback({
  userId,
  category = 'bug',
  rating = null,
  title = '',
  content = '',
  screenContext = '',
  screenshotBase64 = '',
  screenshotMime = 'image/png',
}) {
  const cleanCat = VALID_CATEGORIES.includes(String(category)) ? String(category) : 'bug';
  const cleanTitle = String(title || '').trim();
  const cleanContent = String(content || '').trim();
  const cleanScreen = String(screenContext || '').trim().slice(0, 150);

  if (cleanTitle.length < 3 || cleanTitle.length > 160) {
    throw new AppError('Tiêu đề góp ý cần từ 3 đến 160 ký tự.', 400, 'VALIDATION_ERROR');
  }
  if (cleanContent.length < 8 || cleanContent.length > 3000) {
    throw new AppError('Nội dung mô tả cần từ 8 đến 3000 ký tự.', 400, 'VALIDATION_ERROR');
  }

  let parsedRating = null;
  if (rating !== null && rating !== undefined && rating !== '') {
    const r = Number(rating);
    if (!Number.isInteger(r) || r < 1 || r > 5) {
      throw new AppError('Đánh giá hài lòng phải là số nguyên từ 1 đến 5.', 400, 'VALIDATION_ERROR');
    }
    parsedRating = r;
  }

  const pool = getPool();

  // Chống spam: tối đa 5 phản hồi / 24h / sinh viên
  const rateRes = await pool.query(
    `SELECT COUNT(*)::int AS cnt
     FROM student_feedbacks
     WHERE user_id = $1 AND created_at >= NOW() - INTERVAL '24 hours'`,
    [userId]
  );
  if ((rateRes.rows[0]?.cnt || 0) >= MAX_FEEDBACK_PER_DAY) {
    throw new AppError(
      `Bạn đã gửi tối đa ${MAX_FEEDBACK_PER_DAY} phản hồi trong 24 giờ qua. Vui lòng thử lại sau nhé!`,
      429,
      'FEEDBACK_RATE_LIMITED'
    );
  }

  // Tải ảnh đính kèm lên R2 nếu có
  let screenshotUrl = '';
  if (screenshotBase64 && typeof screenshotBase64 === 'string' && screenshotBase64.trim().length > 50) {
    const stripped = screenshotBase64.replace(/^data:image\/\w+;base64,/, '');
    const buf = Buffer.from(stripped, 'base64');
    if (buf.length > 5 * 1024 * 1024) {
      throw new AppError('Ảnh đính kèm vượt quá dung lượng tối đa 5MB.', 400, 'FILE_TOO_LARGE');
    }
    const ext = screenshotMime === 'image/jpeg' ? '.jpg' : screenshotMime === 'image/webp' ? '.webp' : '.png';
    if (r2Service.isR2Configured()) {
      const uploaded = await r2Service.uploadFileToR2(
        {
          originalname: `feedback_${Date.now()}${ext}`,
          mimetype: screenshotMime || 'image/png',
          buffer: buf,
          size: buf.length,
        },
        { userId }
      );
      screenshotUrl = uploaded.url;
    }
  }

  const ins = await pool.query(
    `INSERT INTO student_feedbacks (user_id, category, rating, title, content, screen_context, screenshot_url)
     VALUES ($1, $2, $3, $4, $5, $6, $7)
     RETURNING *`,
    [userId, cleanCat, parsedRating, cleanTitle, cleanContent, cleanScreen, screenshotUrl]
  );

  return mapRow(ins.rows[0]);
}

/**
 * Sinh viên xem danh sách phản hồi mình đã gửi kèm câu trả lời của Admin
 */
async function listMyFeedbacks({ userId }) {
  const pool = getPool();
  const res = await pool.query(
    `SELECT f.*, r.display_name AS resolver_name
     FROM student_feedbacks f
     LEFT JOIN users r ON r.id = f.resolved_by
     WHERE f.user_id = $1
     ORDER BY f.created_at DESC
     LIMIT 50`,
    [userId]
  );
  return res.rows.map(mapRow);
}

/**
 * Admin / Giảng viên xem toàn bộ phản hồi sinh viên + KPI tổng hợp
 */
async function listAllFeedbacks({ status = '', category = '', q = '', page = 1, limit = 50 } = {}) {
  const pool = getPool();
  const conditions = [];
  const params = [];

  if (status && VALID_STATUSES.includes(status)) {
    params.push(status);
    conditions.push(`f.status = $${params.length}`);
  }
  if (category && VALID_CATEGORIES.includes(category)) {
    params.push(category);
    conditions.push(`f.category = $${params.length}`);
  }
  if (q && String(q).trim()) {
    params.push(`%${String(q).trim()}%`);
    const idx = params.length;
    conditions.push(
      `(f.title ILIKE $${idx} OR f.content ILIKE $${idx} OR u.display_name ILIKE $${idx} OR u.email ILIKE $${idx})`
    );
  }

  const whereClause = conditions.length > 0 ? `WHERE ${conditions.join(' AND ')}` : '';
  const safeLimit = Math.min(100, Math.max(1, Number(limit) || 50));
  const safeOffset = (Math.max(1, Number(page) || 1) - 1) * safeLimit;

  const listRes = await pool.query(
    `SELECT f.*, u.display_name AS student_name, u.email AS student_email, r.display_name AS resolver_name
     FROM student_feedbacks f
     JOIN users u ON u.id = f.user_id
     LEFT JOIN users r ON r.id = f.resolved_by
     ${whereClause}
     ORDER BY
       CASE f.status WHEN 'new' THEN 1 WHEN 'in_review' THEN 2 WHEN 'resolved' THEN 3 ELSE 4 END,
       f.created_at DESC
     LIMIT $${params.length + 1} OFFSET $${params.length + 2}`,
    [...params, safeLimit, safeOffset]
  );

  const statsRes = await pool.query(
    `SELECT
       COUNT(*)::int AS total,
       COUNT(*) FILTER (WHERE status = 'new')::int AS new_count,
       COUNT(*) FILTER (WHERE status = 'in_review')::int AS in_review_count,
       COUNT(*) FILTER (WHERE status = 'resolved')::int AS resolved_count,
       ROUND(AVG(rating)::numeric, 1) AS avg_rating
     FROM student_feedbacks`
  );
  const st = statsRes.rows[0] || {};

  return {
    items: listRes.rows.map(mapRow),
    stats: {
      total: st.total || 0,
      newCount: st.new_count || 0,
      inReviewCount: st.in_review_count || 0,
      resolvedCount: st.resolved_count || 0,
      avgRating: st.avg_rating !== null && st.avg_rating !== undefined ? Number(st.avg_rating) : null,
    },
  };
}

/**
 * Admin / Giảng viên cập nhật trạng thái và phản hồi lại sinh viên
 */
async function updateFeedback({ feedbackId, actorId, actorRole, status, adminReply }) {
  const pool = getPool();
  const existing = await pool.query(`SELECT * FROM student_feedbacks WHERE id = $1 LIMIT 1`, [feedbackId]);
  if (existing.rows.length === 0) {
    throw new AppError('Không tìm thấy phản hồi này.', 404, 'NOT_FOUND');
  }
  const cur = existing.rows[0];

  const nextStatus = status && VALID_STATUSES.includes(status) ? status : cur.status;
  const nextReply = adminReply !== undefined ? String(adminReply).trim().slice(0, 2000) : cur.admin_reply;
  const isClosing = nextStatus === 'resolved' || nextStatus === 'dismissed';

  const upd = await pool.query(
    `UPDATE student_feedbacks
     SET status = $1,
         admin_reply = $2,
         resolved_by = CASE WHEN $3 THEN $4::uuid ELSE resolved_by END,
         resolved_at = CASE WHEN $3 THEN NOW() ELSE resolved_at END,
         updated_at = NOW()
     WHERE id = $5
     RETURNING *`,
    [nextStatus, nextReply, isClosing || Boolean(nextReply), actorId, feedbackId]
  );

  // Ghi Nhật ký kiểm toán (Audit Logs)
  try {
    if (governanceService && typeof governanceService.logAudit === 'function') {
      await governanceService.logAudit({
        actorId,
        actorRole,
        action: 'feedback.update',
        targetType: 'student_feedback',
        targetId: feedbackId,
        metadata: { prevStatus: cur.status, nextStatus, hasReply: Boolean(nextReply) },
      });
    }
  } catch (_) {}

  const fullRes = await pool.query(
    `SELECT f.*, u.display_name AS student_name, u.email AS student_email, r.display_name AS resolver_name
     FROM student_feedbacks f
     JOIN users u ON u.id = f.user_id
     LEFT JOIN users r ON r.id = f.resolved_by
     WHERE f.id = $1`,
    [upd.rows[0].id]
  );

  return mapRow(fullRes.rows[0]);
}

module.exports = {
  submitFeedback,
  listMyFeedbacks,
  listAllFeedbacks,
  updateFeedback,
};
