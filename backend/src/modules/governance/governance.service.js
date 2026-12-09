const { getPool } = require('../../database/connection');
const { AppError } = require('../../middleware/error');

/**
 * Ghi nhật ký kiểm toán (Audit Log) cho các thao tác quản trị & kiểm duyệt nội dung
 */
async function logAudit({
  actor = null,
  action,
  resourceType = '',
  resourceId = null,
  summary = '',
  metadata = {},
}) {
  try {
    const pool = getPool();
    await pool.query(
      `INSERT INTO audit_logs (actor_id, actor_email, actor_role, action, resource_type, resource_id, summary, metadata)
       VALUES ($1, $2, $3, $4, $5, $6, $7, $8::jsonb)`,
      [
        actor?.id || null,
        actor?.email || '',
        actor?.role || '',
        String(action || 'unknown'),
        String(resourceType || ''),
        resourceId ? String(resourceId) : null,
        String(summary || ''),
        JSON.stringify(metadata || {}),
      ]
    );
  } catch (err) {
    console.warn('[AuditLog] Không thể ghi nhật ký:', err.message);
  }
}

async function listAuditLogs({ page = 1, limit = 30, role = '', action = '' } = {}) {
  const pool = getPool();
  const p = Math.max(1, parseInt(page, 10) || 1);
  const l = Math.min(100, Math.max(1, parseInt(limit, 10) || 30));
  const offset = (p - 1) * l;

  const conds = [];
  const vals = [];
  if (role) {
    vals.push(role);
    conds.push(`actor_role = $${vals.length}`);
  }
  if (action) {
    vals.push(`%${action}%`);
    conds.push(`action ILIKE $${vals.length}`);
  }
  const where = conds.length ? `WHERE ${conds.join(' AND ')}` : '';

  const countRes = await pool.query(`SELECT COUNT(*)::int AS cnt FROM audit_logs ${where}`, vals);
  const total = countRes.rows[0]?.cnt || 0;

  const dataRes = await pool.query(
    `SELECT * FROM audit_logs ${where} ORDER BY created_at DESC LIMIT $${vals.length + 1} OFFSET $${vals.length + 2}`,
    [...vals, l, offset]
  );

  return {
    items: dataRes.rows.map((r) => ({
      id: r.id,
      actorId: r.actor_id,
      actorEmail: r.actor_email,
      actorRole: r.actor_role,
      action: r.action,
      resourceType: r.resource_type,
      resourceId: r.resource_id,
      summary: r.summary,
      metadata: r.metadata || {},
      createdAt: r.created_at,
    })),
    meta: {
      total,
      page: p,
      limit: l,
      totalPages: Math.ceil(total / l) || 1,
    },
  };
}

/**
 * Thống kê tổng quan CHỈ ĐỌC (dùng chung cho Dashboard Admin & Khoa Ngoại ngữ)
 */
async function getOverviewStats() {
  const pool = getPool();
  const [usersRes, topicsRes, lessonsRes, exRes, attemptsRes, aiRes, auditRes] =
    await Promise.all([
      pool.query(
        `SELECT role, COUNT(*)::int AS cnt FROM users GROUP BY role`
      ),
      pool.query(
        `SELECT status, COUNT(*)::int AS cnt FROM topics GROUP BY status`
      ),
      pool.query(
        `SELECT status, COUNT(*)::int AS cnt FROM lessons GROUP BY status`
      ),
      pool.query(
        `SELECT status, COUNT(*)::int AS cnt FROM exercises GROUP BY status`
      ),
      pool.query(
        `SELECT COUNT(*)::int AS total_completed FROM attempts WHERE status = 'completed'`
      ),
      pool.query(
        `SELECT COALESCE(SUM(used_count), 0)::int AS ai_calls_today FROM ai_user_daily_usage WHERE usage_date = CURRENT_DATE`
      ),
      pool.query(
        `SELECT COUNT(*)::int AS logs_count FROM audit_logs`
      ),
    ]);

  const toMap = (rows, keyField) => {
    const m = {};
    for (const r of rows) m[r[keyField]] = Number(r.cnt) || 0;
    return m;
  };

  const usersByRole = toMap(usersRes.rows, 'role');
  const topicsByStatus = toMap(topicsRes.rows, 'status');
  const lessonsByStatus = toMap(lessonsRes.rows, 'status');
  const exercisesByStatus = toMap(exRes.rows, 'status');

  const pendingReviewCount =
    (topicsByStatus.pending_review || 0) +
    (lessonsByStatus.pending_review || 0) +
    (exercisesByStatus.pending_review || 0);

  return {
    users: {
      total: Object.values(usersByRole).reduce((a, b) => a + b, 0),
      admin: usersByRole.admin || 0,
      lecturer: usersByRole.lecturer || 0,
      student: usersByRole.student || 0,
    },
    content: {
      topicsTotal: Object.values(topicsByStatus).reduce((a, b) => a + b, 0),
      topicsPublished: topicsByStatus.published || 0,
      lessonsTotal: Object.values(lessonsByStatus).reduce((a, b) => a + b, 0),
      lessonsPublished: lessonsByStatus.published || 0,
      exercisesTotal: Object.values(exercisesByStatus).reduce((a, b) => a + b, 0),
      exercisesPublished: exercisesByStatus.published || 0,
      pendingReviewCount,
    },
    activity: {
      completedAttempts: attemptsRes.rows[0]?.total_completed || 0,
      aiCallsToday: aiRes.rows[0]?.ai_calls_today || 0,
      auditLogsCount: auditRes.rows[0]?.logs_count || 0,
    },
  };
}

/**
 * Hàng đợi kiểm duyệt nội dung dành riêng cho Khoa Ngoại ngữ (lecturer)
 */
async function listReviewQueue({ status = '', resourceType = '' } = {}) {
  const pool = getPool();
  const items = [];

  const allowStatus = (s) => !status || s === status;

  if (!resourceType || resourceType === 'topic') {
    const res = await pool.query(
      `SELECT t.id, t.title, t.title_vi, t.cefr_level, t.status, t.review_note, t.reviewed_at, t.updated_at,
              u.display_name AS reviewer_name
       FROM topics t
       LEFT JOIN users u ON u.id = t.reviewed_by
       ORDER BY t.updated_at DESC`
    );
    for (const r of res.rows) {
      if (!allowStatus(r.status)) continue;
      items.push({
        id: r.id,
        resourceType: 'topic',
        resourceLabel: 'Chủ đề',
        title: r.title,
        subtitle: r.title_vi || r.cefr_level || '',
        status: r.status,
        reviewNote: r.review_note || '',
        reviewerName: r.reviewer_name || '',
        reviewedAt: r.reviewed_at,
        updatedAt: r.updated_at,
      });
    }
  }

  if (!resourceType || resourceType === 'lesson') {
    const res = await pool.query(
      `SELECT l.id, l.title, l.title_vi, l.status, l.review_note, l.reviewed_at, l.updated_at,
              t.title AS topic_title, u.display_name AS reviewer_name
       FROM lessons l
       LEFT JOIN topics t ON t.id = l.topic_id
       LEFT JOIN users u ON u.id = l.reviewed_by
       ORDER BY l.updated_at DESC`
    );
    for (const r of res.rows) {
      if (!allowStatus(r.status)) continue;
      items.push({
        id: r.id,
        resourceType: 'lesson',
        resourceLabel: 'Bài học',
        title: r.title,
        subtitle: r.topic_title || r.title_vi || '',
        status: r.status,
        reviewNote: r.review_note || '',
        reviewerName: r.reviewer_name || '',
        reviewedAt: r.reviewed_at,
        updatedAt: r.updated_at,
      });
    }
  }

  if (!resourceType || resourceType === 'exercise') {
    const res = await pool.query(
      `SELECT e.id, e.title, e.type, e.status, e.review_note, e.reviewed_at, e.updated_at,
              t.title AS topic_title, u.display_name AS reviewer_name
       FROM exercises e
       LEFT JOIN topics t ON t.id = e.topic_id
       LEFT JOIN users u ON u.id = e.reviewed_by
       ORDER BY e.updated_at DESC`
    );
    for (const r of res.rows) {
      if (!allowStatus(r.status)) continue;
      items.push({
        id: r.id,
        resourceType: 'exercise',
        resourceLabel: 'Bài luyện tập',
        title: r.title,
        subtitle: `${r.type || ''}${r.topic_title ? ` · ${r.topic_title}` : ''}`,
        status: r.status,
        reviewNote: r.review_note || '',
        reviewerName: r.reviewer_name || '',
        reviewedAt: r.reviewed_at,
        updatedAt: r.updated_at,
      });
    }
  }

  // Ưu tiên đưa các mục pending_review và draft lên đầu
  const rank = { pending_review: 0, rejected: 1, draft: 2, hidden: 3, published: 4 };
  items.sort((a, b) => (rank[a.status] ?? 9) - (rank[b.status] ?? 9));

  return { items };
}

/**
 * Quyết định kiểm duyệt của Khoa Ngoại ngữ:
 * - approve -> published
 * - reject -> rejected (kèm ghi chú yêu cầu chỉnh sửa)
 * - submit_review -> pending_review
 * - hide -> hidden
 */
async function decideReview({ actor, resourceType, id, decision, note = '' }) {
  const tableMap = {
    topic: 'topics',
    lesson: 'lessons',
    exercise: 'exercises',
  };
  const table = tableMap[resourceType];
  if (!table) {
    throw new AppError('Loại nội dung kiểm duyệt không hợp lệ', 400, 'VALIDATION_ERROR');
  }

  const statusMap = {
    approve: 'published',
    publish: 'published',
    reject: 'rejected',
    submit_review: 'pending_review',
    hide: 'hidden',
  };
  const nextStatus = statusMap[decision];
  if (!nextStatus) {
    throw new AppError('Hành động kiểm duyệt không hợp lệ', 400, 'VALIDATION_ERROR');
  }

  const pool = getPool();
  const updRes = await pool.query(
    `UPDATE ${table}
     SET status = $2,
         reviewed_by = $3,
         reviewed_at = NOW(),
         review_note = $4,
         updated_at = NOW()
     WHERE id = $1
     RETURNING id, title, status, review_note, reviewed_at`,
    [id, nextStatus, actor.id, String(note || '').trim()]
  );

  if (updRes.rows.length === 0) {
    throw new AppError('Không tìm thấy nội dung cần kiểm duyệt', 404, 'NOT_FOUND');
  }

  const row = updRes.rows[0];
  await logAudit({
    actor,
    action: `content.${decision === 'approve' ? 'publish' : decision}`,
    resourceType,
    resourceId: row.id,
    summary: `Khoa Ngoại ngữ chuyển ${resourceType} "${row.title}" sang trạng thái ${nextStatus}${note ? ` (${note})` : ''}`,
    metadata: { decision, nextStatus, note },
  });

  return row;
}

module.exports = {
  logAudit,
  listAuditLogs,
  getOverviewStats,
  listReviewQueue,
  decideReview,
};
