const { getPool } = require('./connection');

function mapUserRow(row) {
  if (!row) return null;
  return {
    id: row.id,
    email: row.email,
    passwordHash: row.password_hash,
    displayName: row.display_name,
    role: row.role,
    status: row.status,
    tokenVersion: parseInt(row.token_version, 10) || 0,
    mustChangePassword: Boolean(row.must_change_password),
    createdAt: row.created_at,
    updatedAt: row.updated_at,
    lastLoginAt: row.last_login_at,
  };
}

function mapSessionRow(row) {
  if (!row) return null;
  return {
    id: row.id,
    userId: row.user_id,
    tokenHash: row.token_hash,
    familyId: row.family_id,
    clientType: row.client_type,
    isRevoked: Boolean(row.is_revoked),
    expiresAt: row.expires_at,
    createdAt: row.created_at,
  };
}

function mapTopicRow(row) {
  if (!row) return null;
  return {
    id: row.id,
    title: row.title,
    titleVi: row.title_vi || '',
    slug: row.slug,
    description: row.description || '',
    learningObjectives: row.learning_objectives || '',
    category: row.category || 'daily_communication',
    cefrLevel: row.cefr_level || 'A1',
    level: parseInt(row.level, 10) || 1,
    order: parseInt(row.sort_order, 10) || 1,
    imageUrl: row.image_url || '',
    status: row.status || 'draft',
    isDemo: Boolean(row.is_demo),
    createdBy: row.created_by || null,
    createdAt: row.created_at,
    updatedAt: row.updated_at,
    lessonCount: row.lesson_count !== undefined ? parseInt(row.lesson_count, 10) || 0 : undefined,
    exerciseCount: row.exercise_count !== undefined ? parseInt(row.exercise_count, 10) || 0 : undefined,
  };
}

function mapLessonRow(row) {
  if (!row) return null;
  const transcriptEn = row.transcript_en || '';
  const transcriptVi = row.transcript_vi || '';
  return {
    id: row.id,
    topicId: row.topic_id,
    topicTitle: row.topic_title || undefined,
    topicTitleVi: row.topic_title_vi || undefined,
    title: row.title,
    titleVi: row.title_vi || '',
    slug: row.slug || '',
    description: row.description || '',
    learningObjectives: row.learning_objectives || '',
    cefrLevel: row.cefr_level || 'A1',
    level: parseInt(row.level, 10) || 1,
    order: parseInt(row.sort_order, 10) || 1,
    imageUrl: row.image_url || '',
    audioAssetId: row.audio_asset_id || null,
    audioUrl: row.audio_url || '',
    transcript: transcriptEn,
    transcriptEn,
    transcriptVi,
    vocabulary: Array.isArray(row.vocabulary) ? row.vocabulary : [],
    status: row.status || 'draft',
    createdBy: row.created_by || null,
    createdAt: row.created_at,
    updatedAt: row.updated_at,
    exerciseCount: row.exercise_count !== undefined ? parseInt(row.exercise_count, 10) || 0 : undefined,
  };
}

function mapExerciseRow(row) {
  if (!row) return null;
  const transcriptEn = row.transcript_en || '';
  const transcriptVi = row.transcript_vi || '';
  return {
    id: row.id,
    topicId: row.topic_id,
    lessonId: row.lesson_id || null,
    lessonTitle: row.lesson_title || undefined,
    lessonTitleVi: row.lesson_title_vi || undefined,
    lessonOrder: row.lesson_order !== undefined && row.lesson_order !== null ? parseInt(row.lesson_order, 10) : undefined,
    category: row.category || 'practice',
    type: row.type || 'listening_general',
    title: row.title,
    titleVi: row.title_vi || '',
    instructions: row.instructions || '',
    cefrLevel: row.cefr_level || 'A1',
    level: parseInt(row.level, 10) || 1,
    order: parseInt(row.sort_order, 10) || 1,
    imageUrl: row.image_url || '',
    audioAssetId: row.audio_asset_id || null,
    audioUrl: row.audio_url || '',
    transcript: transcriptEn,
    transcriptEn,
    transcriptVi,
    questions: Array.isArray(row.questions) ? row.questions : [],
    speaking: row.speaking_config || null,
    status: row.status || 'draft',
    isDemo: Boolean(row.is_demo),
    createdBy: row.created_by || null,
    createdAt: row.created_at,
    updatedAt: row.updated_at,
  };
}

function mapAudioAssetRow(row) {
  if (!row) return null;
  return {
    id: row.id,
    originalName: row.original_name,
    storageFilename: row.storage_filename,
    mimeType: row.mime_type,
    sizeBytes: parseInt(row.size_bytes, 10) || 0,
    url: row.url || `/api/v1/audio/${row.id}`,
    status: row.status,
    uploadedBy: row.uploaded_by,
    createdAt: row.created_at,
  };
}

function mapAttemptRow(row) {
  if (!row) return null;
  return {
    id: row.id,
    userId: row.user_id,
    exerciseId: row.exercise_id,
    topicId: row.topic_id,
    submissionId: row.submission_id,
    clientAttemptId: row.client_attempt_id || null,
    context: row.context || 'free',
    pathwayStageId: row.pathway_stage_id || null,
    pathwayLessonId: row.pathway_lesson_id || null,
    contentSnapshot: row.content_snapshot || null,
    currentIndex: Number(row.current_index) || 0,
    totalItems: Number(row.total_items) || 0,
    answeredCount: Number(row.answered_count) || 0,
    isComplete: Boolean(row.is_complete),
    countsAsAttempt: Boolean(row.counts_as_attempt),
    fingerprint: row.fingerprint || null,
    skill: row.skill || 'listening',
    type: row.type || 'listening_general',
    status: row.status || 'completed',
    result: row.result || { correct: 0, total: 0, percent: 0 },
    itemResults: Array.isArray(row.item_results) ? row.item_results : [],
    transcript: row.transcript || '',
    audioDurationSec: parseFloat(row.audio_duration_sec) || 0,
    aiEvaluation: row.ai_evaluation || null,
    audioUrl: row.audio_url || null,
    startedAt: row.started_at || row.submitted_at || null,
    lastActivityAt: row.last_activity_at || row.submitted_at || null,
    expiresAt: row.expires_at || null,
    deadlineAt: row.deadline_at || null,
    abandonedAt: row.abandoned_at || null,
    abandonReason: row.abandon_reason || null,
    submittedAt: row.submitted_at || null,
    exerciseTitle: row.exercise_title || row.content_snapshot?.title || undefined,
    topicTitle: row.topic_title || undefined,
  };
}

const users = {
  async findById(id) {
    const pool = getPool();
    const res = await pool.query('SELECT * FROM users WHERE id = $1', [id]);
    return mapUserRow(res.rows[0]);
  },

  async findByEmail(email) {
    if (!email) return null;
    const pool = getPool();
    const res = await pool.query('SELECT * FROM users WHERE LOWER(email) = LOWER($1)', [email.trim()]);
    return mapUserRow(res.rows[0]);
  },

  async list({ page = 1, limit = 20, role, status, q } = {}) {
    const pool = getPool();
    const p = Math.max(1, parseInt(page, 10) || 1);
    const l = Math.min(100, Math.max(1, parseInt(limit, 10) || 20));
    const offset = (p - 1) * l;

    const conditions = [];
    const values = [];

    if (role) {
      values.push(role);
      conditions.push(`role = $${values.length}`);
    }
    if (status) {
      values.push(status);
      conditions.push(`status = $${values.length}`);
    }
    if (q && q.trim()) {
      values.push(`%${q.trim()}%`);
      conditions.push(`(email ILIKE $${values.length} OR display_name ILIKE $${values.length})`);
    }

    const whereClause = conditions.length ? `WHERE ${conditions.join(' AND ')}` : '';
    const countRes = await pool.query(`SELECT COUNT(*) FROM users ${whereClause}`, values);
    const total = parseInt(countRes.rows[0].count, 10) || 0;

    const dataValues = [...values, l, offset];
    const query = `
      SELECT * FROM users 
      ${whereClause} 
      ORDER BY created_at DESC 
      LIMIT $${dataValues.length - 1} OFFSET $${dataValues.length}
    `;
    const dataRes = await pool.query(query, dataValues);

    return {
      users: dataRes.rows.map(mapUserRow),
      total,
      page: p,
      limit: l,
      totalPages: Math.ceil(total / l) || 1,
    };
  },

  async create({ email, passwordHash, displayName, role = 'student', status = 'active', mustChangePassword = false }) {
    const pool = getPool();
    const query = `
      INSERT INTO users (email, password_hash, display_name, role, status, must_change_password)
      VALUES (LOWER($1), $2, $3, $4, $5, $6)
      RETURNING *
    `;
    const res = await pool.query(query, [email.trim(), passwordHash, displayName.trim(), role, status, mustChangePassword]);
    return mapUserRow(res.rows[0]);
  },

  async update(id, updates) {
    const pool = getPool();
    const fields = [];
    const values = [];

    if (updates.displayName !== undefined) {
      values.push(updates.displayName.trim());
      fields.push(`display_name = $${values.length}`);
    }
    if (updates.status !== undefined) {
      values.push(updates.status);
      fields.push(`status = $${values.length}`);
    }
    if (updates.passwordHash !== undefined) {
      values.push(updates.passwordHash);
      fields.push(`password_hash = $${values.length}`);
    }
    if (updates.tokenVersion !== undefined) {
      values.push(updates.tokenVersion);
      fields.push(`token_version = $${values.length}`);
    }
    if (updates.mustChangePassword !== undefined) {
      values.push(updates.mustChangePassword);
      fields.push(`must_change_password = $${values.length}`);
    }
    if (updates.lastLoginAt !== undefined) {
      values.push(updates.lastLoginAt);
      fields.push(`last_login_at = $${values.length}`);
    }

    if (fields.length === 0) {
      return users.findById(id);
    }

    fields.push('updated_at = CURRENT_TIMESTAMP');
    values.push(id);

    const query = `
      UPDATE users 
      SET ${fields.join(', ')} 
      WHERE id = $${values.length} 
      RETURNING *
    `;
    const res = await pool.query(query, values);
    return mapUserRow(res.rows[0]);
  },
};

const sessions = {
  async create({ userId, tokenHash, familyId, clientType = 'web', expiresAt }) {
    const pool = getPool();
    const query = `
      INSERT INTO sessions (user_id, token_hash, family_id, client_type, expires_at)
      VALUES ($1, $2, $3, $4, $5)
      RETURNING *
    `;
    const res = await pool.query(query, [userId, tokenHash, familyId, clientType, expiresAt]);
    return mapSessionRow(res.rows[0]);
  },

  async findByTokenHash(tokenHash) {
    if (!tokenHash) return null;
    const pool = getPool();
    const query = `
      SELECT s.*, u.status as user_status, u.token_version as user_token_version, u.role as user_role
      FROM sessions s
      JOIN users u ON s.user_id = u.id
      WHERE s.token_hash = $1
    `;
    const res = await pool.query(query, [tokenHash]);
    return mapSessionRow(res.rows[0]);
  },

  async revokeByFamily(familyId) {
    if (!familyId) return false;
    const pool = getPool();
    await pool.query('UPDATE sessions SET is_revoked = true WHERE family_id = $1', [familyId]);
    return true;
  },

  async revokeByUser(userId) {
    if (!userId) return false;
    const pool = getPool();
    await pool.query('UPDATE sessions SET is_revoked = true WHERE user_id = $1', [userId]);
    return true;
  },

  async rotate({ oldTokenHash, nextTokenHash, expiresAt }) {
    const pool = getPool();
    const oldRes = await pool.query('SELECT * FROM sessions WHERE token_hash = $1', [oldTokenHash]);
    const oldSession = oldRes.rows[0];
    if (!oldSession) return null;

    await pool.query('UPDATE sessions SET is_revoked = true WHERE id = $1', [oldSession.id]);

    const insertQuery = `
      INSERT INTO sessions (user_id, token_hash, family_id, client_type, expires_at)
      VALUES ($1, $2, $3, $4, $5)
      RETURNING *
    `;
    const newRes = await pool.query(insertQuery, [
      oldSession.user_id,
      nextTokenHash,
      oldSession.family_id,
      oldSession.client_type,
      expiresAt,
    ]);
    return mapSessionRow(newRes.rows[0]);
  },
};

const topics = {
  async listAdmin({ page = 1, limit = 100, status, category } = {}) {
    const pool = getPool();
    const p = Math.max(1, parseInt(page, 10) || 1);
    const l = Math.min(500, Math.max(1, parseInt(limit, 10) || 100));
    const offset = (p - 1) * l;

    const conditions = [];
    const values = [];

    if (status) {
      values.push(status);
      conditions.push(`t.status = $${values.length}`);
    }
    if (category) {
      values.push(category);
      conditions.push(`t.category = $${values.length}`);
    }

    const whereClause = conditions.length ? `WHERE ${conditions.join(' AND ')}` : '';
    const countRes = await pool.query(`SELECT COUNT(*) FROM topics t ${whereClause}`, values);
    const total = parseInt(countRes.rows[0].count, 10) || 0;

    const dataValues = [...values, l, offset];
    const query = `
      SELECT t.*,
        (SELECT COUNT(*) FROM lessons l WHERE l.topic_id = t.id) AS lesson_count,
        (SELECT COUNT(*) FROM exercises e WHERE e.topic_id = t.id) AS exercise_count
      FROM topics t
      ${whereClause}
      ORDER BY t.sort_order ASC, t.created_at ASC
      LIMIT $${dataValues.length - 1} OFFSET $${dataValues.length}
    `;
    const res = await pool.query(query, dataValues);
    const items = res.rows.map(mapTopicRow);

    return {
      items,
      topics: items,
      pagination: {
        total,
        page: p,
        limit: l,
        totalPages: Math.ceil(total / l) || 1,
      },
    };
  },

  async create(data) {
    const pool = getPool();
    const query = `
      INSERT INTO topics (
        title, title_vi, slug, description, learning_objectives,
        category, cefr_level, level, sort_order, image_url, status, is_demo, created_by
      )
      VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13)
      RETURNING *
    `;
    const values = [
      data.title,
      data.titleVi || '',
      data.slug,
      data.description || '',
      data.learningObjectives || '',
      data.category || 'daily_communication',
      data.cefrLevel || 'A1',
      Number(data.level) || 1,
      Number(data.order) || 1,
      data.imageUrl || '',
      data.status || 'draft',
      Boolean(data.isDemo),
      data.createdBy || null,
    ];
    const res = await pool.query(query, values);
    return mapTopicRow(res.rows[0]);
  },

  async findById(id) {
    const pool = getPool();
    const res = await pool.query(
      `SELECT t.*,
         (SELECT COUNT(*) FROM lessons l WHERE l.topic_id = t.id) AS lesson_count,
         (SELECT COUNT(*) FROM exercises e WHERE e.topic_id = t.id) AS exercise_count
       FROM topics t WHERE t.id = $1`,
      [id]
    );
    return mapTopicRow(res.rows[0]);
  },

  async findBySlug(slug) {
    const pool = getPool();
    const res = await pool.query('SELECT * FROM topics WHERE LOWER(slug) = LOWER($1)', [slug.trim()]);
    return mapTopicRow(res.rows[0]);
  },

  async update(id, updates) {
    const pool = getPool();
    const fields = [];
    const values = [];

    const mapField = (key, col, transform = (v) => v) => {
      if (updates[key] !== undefined) {
        values.push(transform(updates[key]));
        fields.push(`${col} = $${values.length}`);
      }
    };

    mapField('title', 'title', (v) => String(v).trim());
    mapField('titleVi', 'title_vi', (v) => String(v).trim());
    mapField('slug', 'slug', (v) => String(v).trim().toLowerCase());
    mapField('description', 'description', (v) => String(v).trim());
    mapField('learningObjectives', 'learning_objectives', (v) => String(v).trim());
    mapField('category', 'category');
    mapField('cefrLevel', 'cefr_level');
    mapField('level', 'level', (v) => Number(v) || 1);
    mapField('order', 'sort_order', (v) => Number(v) || 1);
    mapField('imageUrl', 'image_url');
    mapField('status', 'status');
    mapField('isDemo', 'is_demo', Boolean);

    if (fields.length === 0) return topics.findById(id);

    fields.push('updated_at = CURRENT_TIMESTAMP');
    values.push(id);

    const query = `
      UPDATE topics
      SET ${fields.join(', ')}
      WHERE id = $${values.length}
      RETURNING *
    `;
    const res = await pool.query(query, values);
    return mapTopicRow(res.rows[0]);
  },

  async setStatus(id, status) {
    return topics.update(id, { status });
  },

  async delete(id) {
    const pool = getPool();
    const res = await pool.query('DELETE FROM topics WHERE id = $1 RETURNING id', [id]);
    return res.rowCount > 0;
  },

  async listPublished() {
    const pool = getPool();
    const res = await pool.query(
      `SELECT * FROM topics
       WHERE status = 'published'
       ORDER BY sort_order ASC, created_at ASC`
    );
    return res.rows.map(mapTopicRow);
  },

  async getPublishedById(id) {
    const pool = getPool();
    const res = await pool.query(
      `SELECT * FROM topics
       WHERE id = $1 AND status = 'published'`,
      [id]
    );
    return mapTopicRow(res.rows[0]);
  },

  async seedRecommended() {
    return topics.listPublished();
  },
};

const lessons = {
  async listAdmin({ topicId, status, q, page = 1, limit = 200 } = {}) {
    const pool = getPool();
    const p = Math.max(1, parseInt(page, 10) || 1);
    const l = Math.min(500, Math.max(1, parseInt(limit, 10) || 200));
    const offset = (p - 1) * l;

    const conditions = [];
    const values = [];

    if (topicId) {
      values.push(topicId);
      conditions.push(`l.topic_id = $${values.length}`);
    }
    if (status) {
      values.push(status);
      conditions.push(`l.status = $${values.length}`);
    }
    if (q && q.trim()) {
      values.push(`%${q.trim()}%`);
      conditions.push(`(l.title ILIKE $${values.length} OR l.title_vi ILIKE $${values.length} OR l.description ILIKE $${values.length})`);
    }

    const whereClause = conditions.length ? `WHERE ${conditions.join(' AND ')}` : '';
    const countRes = await pool.query(`SELECT COUNT(*) FROM lessons l ${whereClause}`, values);
    const total = parseInt(countRes.rows[0].count, 10) || 0;

    const dataValues = [...values, l, offset];
    const query = `
      SELECT l.*,
        t.title AS topic_title,
        t.title_vi AS topic_title_vi,
        (SELECT COUNT(*) FROM exercises e WHERE e.lesson_id = l.id) AS exercise_count
      FROM lessons l
      LEFT JOIN topics t ON l.topic_id = t.id
      ${whereClause}
      ORDER BY t.sort_order ASC, l.sort_order ASC, l.created_at ASC
      LIMIT $${dataValues.length - 1} OFFSET $${dataValues.length}
    `;
    const res = await pool.query(query, dataValues);
    const items = res.rows.map(mapLessonRow);

    return {
      items,
      lessons: items,
      pagination: {
        total,
        page: p,
        limit: l,
        totalPages: Math.ceil(total / l) || 1,
      },
    };
  },

  async create(data) {
    const pool = getPool();
    const query = `
      INSERT INTO lessons (
        topic_id, title, title_vi, slug, description, learning_objectives,
        cefr_level, level, sort_order, image_url, audio_asset_id, audio_url,
        transcript_en, transcript_vi, vocabulary, status, created_by
      )
      VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15::jsonb, $16, $17)
      RETURNING *
    `;
    const transcriptEn = data.transcriptEn || data.transcript || '';
    const values = [
      data.topicId,
      data.title,
      data.titleVi || '',
      data.slug || '',
      data.description || '',
      data.learningObjectives || '',
      data.cefrLevel || 'A1',
      Number(data.level) || 1,
      Number(data.order) || 1,
      data.imageUrl || '',
      data.audioAssetId || null,
      data.audioUrl || '',
      transcriptEn,
      data.transcriptVi || '',
      JSON.stringify(Array.isArray(data.vocabulary) ? data.vocabulary : []),
      data.status || 'draft',
      data.createdBy || null,
    ];
    const res = await pool.query(query, values);
    return lessons.findById(res.rows[0].id);
  },

  async findById(id) {
    const pool = getPool();
    const res = await pool.query(
      `SELECT l.*,
         t.title AS topic_title,
         t.title_vi AS topic_title_vi,
         (SELECT COUNT(*) FROM exercises e WHERE e.lesson_id = l.id) AS exercise_count
       FROM lessons l
       LEFT JOIN topics t ON l.topic_id = t.id
       WHERE l.id = $1`,
      [id]
    );
    return mapLessonRow(res.rows[0]);
  },

  async update(id, updates) {
    const pool = getPool();
    const fields = [];
    const values = [];

    const mapField = (key, col, transform = (v) => v, cast = '') => {
      if (updates[key] !== undefined) {
        values.push(transform(updates[key]));
        fields.push(`${col} = $${values.length}${cast}`);
      }
    };

    mapField('topicId', 'topic_id');
    mapField('title', 'title', (v) => String(v).trim());
    mapField('titleVi', 'title_vi', (v) => String(v).trim());
    mapField('slug', 'slug', (v) => String(v).trim().toLowerCase());
    mapField('description', 'description', (v) => String(v).trim());
    mapField('learningObjectives', 'learning_objectives', (v) => String(v).trim());
    mapField('cefrLevel', 'cefr_level');
    mapField('level', 'level', (v) => Number(v) || 1);
    mapField('order', 'sort_order', (v) => Number(v) || 1);
    mapField('imageUrl', 'image_url');
    mapField('audioAssetId', 'audio_asset_id');
    mapField('audioUrl', 'audio_url');

    if (updates.transcriptEn !== undefined || updates.transcript !== undefined) {
      const tEn = updates.transcriptEn !== undefined ? updates.transcriptEn : updates.transcript;
      values.push(String(tEn || ''));
      fields.push(`transcript_en = $${values.length}`);
    }
    mapField('transcriptVi', 'transcript_vi');

    if (updates.vocabulary !== undefined) {
      values.push(JSON.stringify(Array.isArray(updates.vocabulary) ? updates.vocabulary : []));
      fields.push(`vocabulary = $${values.length}::jsonb`);
    }

    mapField('status', 'status');

    if (fields.length === 0) return lessons.findById(id);

    fields.push('updated_at = CURRENT_TIMESTAMP');
    values.push(id);

    await pool.query(
      `UPDATE lessons SET ${fields.join(', ')} WHERE id = $${values.length}`,
      values
    );

    // Đồng bộ topic_id cho các bài luyện tập trực thuộc nếu bài học được chuyển sang chủ đề khác
    if (updates.topicId !== undefined) {
      await pool.query(
        'UPDATE exercises SET topic_id = $1, updated_at = CURRENT_TIMESTAMP WHERE lesson_id = $2',
        [updates.topicId, id]
      );
    }

    return lessons.findById(id);
  },

  async setStatus(id, status) {
    return lessons.update(id, { status });
  },

  async delete(id) {
    const pool = getPool();
    const res = await pool.query('DELETE FROM lessons WHERE id = $1 RETURNING id', [id]);
    return res.rowCount > 0;
  },

  async countByTopic(topicId) {
    const pool = getPool();
    const res = await pool.query('SELECT COUNT(*) FROM lessons WHERE topic_id = $1', [topicId]);
    return parseInt(res.rows[0].count, 10) || 0;
  },

  async listPublishedByTopic(topicId) {
    const pool = getPool();
    const res = await pool.query(
      `SELECT l.*,
         t.title AS topic_title,
         t.title_vi AS topic_title_vi,
         (SELECT COUNT(*) FROM exercises e WHERE e.lesson_id = l.id AND e.status = 'published') AS exercise_count
       FROM lessons l
       LEFT JOIN topics t ON l.topic_id = t.id
       WHERE l.topic_id = $1 AND l.status = 'published'
       ORDER BY l.sort_order ASC, l.created_at ASC`,
      [topicId]
    );
    return res.rows.map(mapLessonRow);
  },
};

const exercises = {
  async listAdmin({ topicId, lessonId, type, status, category, page = 1, limit = 200 } = {}) {
    const pool = getPool();
    const p = Math.max(1, parseInt(page, 10) || 1);
    const l = Math.min(500, Math.max(1, parseInt(limit, 10) || 200));
    const offset = (p - 1) * l;

    const conditions = [];
    const values = [];

    if (topicId) {
      values.push(topicId);
      conditions.push(`e.topic_id = $${values.length}`);
    }
    if (lessonId) {
      values.push(lessonId);
      conditions.push(`e.lesson_id = $${values.length}`);
    }
    if (type) {
      values.push(type);
      conditions.push(`e.type = $${values.length}`);
    }
    if (status) {
      values.push(status);
      conditions.push(`e.status = $${values.length}`);
    }
    if (category) {
      values.push(category);
      conditions.push(`e.category = $${values.length}`);
    }

    const whereClause = conditions.length ? `WHERE ${conditions.join(' AND ')}` : '';
    const countRes = await pool.query(`SELECT COUNT(*) FROM exercises e ${whereClause}`, values);
    const total = parseInt(countRes.rows[0].count, 10) || 0;

    const dataValues = [...values, l, offset];
    const query = `
      SELECT e.*,
        l.title AS lesson_title,
        l.title_vi AS lesson_title_vi,
        l.sort_order AS lesson_order
      FROM exercises e
      LEFT JOIN lessons l ON e.lesson_id = l.id
      ${whereClause}
      ORDER BY e.sort_order ASC, e.created_at ASC
      LIMIT $${dataValues.length - 1} OFFSET $${dataValues.length}
    `;
    const res = await pool.query(query, dataValues);
    const items = res.rows.map(mapExerciseRow);

    return {
      items,
      exercises: items,
      pagination: {
        total,
        page: p,
        limit: l,
        totalPages: Math.ceil(total / l) || 1,
      },
    };
  },

  async create(data) {
    const pool = getPool();
    const query = `
      INSERT INTO exercises (
        topic_id, lesson_id, category, type, title, title_vi, instructions,
        cefr_level, level, sort_order, image_url, audio_asset_id, audio_url,
        transcript_en, transcript_vi, questions, speaking_config, status, is_demo, created_by
      )
      VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15, $16::jsonb, $17::jsonb, $18, $19, $20)
      RETURNING *
    `;
    const transcriptEn = data.transcriptEn || data.transcript || '';
    const values = [
      data.topicId,
      data.lessonId || null,
      data.category || 'practice',
      data.type || 'listening_general',
      data.title,
      data.titleVi || '',
      data.instructions || '',
      data.cefrLevel || 'A1',
      Number(data.level) || 1,
      Number(data.order) || 1,
      data.imageUrl || '',
      data.audioAssetId || null,
      data.audioUrl || '',
      transcriptEn,
      data.transcriptVi || '',
      JSON.stringify(Array.isArray(data.questions) ? data.questions : []),
      data.speaking ? JSON.stringify(data.speaking) : null,
      data.status || 'draft',
      Boolean(data.isDemo),
      data.createdBy || null,
    ];
    const res = await pool.query(query, values);
    return mapExerciseRow(res.rows[0]);
  },

  async findById(id) {
    const pool = getPool();
    const res = await pool.query('SELECT * FROM exercises WHERE id = $1', [id]);
    return mapExerciseRow(res.rows[0]);
  },

  async findByIdWithTopic(id) {
    const pool = getPool();
    const res = await pool.query(
      `SELECT e.*, t.status AS topic_status, t.title AS topic_title
       FROM exercises e
       JOIN topics t ON e.topic_id = t.id
       WHERE e.id = $1`,
      [id]
    );
    if (!res.rows[0]) return null;
    const ex = mapExerciseRow(res.rows[0]);
    ex.topicStatus = res.rows[0].topic_status;
    ex.topicTitle = res.rows[0].topic_title;
    return ex;
  },

  async findByIdentifier(identifier) {
    return exercises.findById(identifier);
  },

  async update(id, updates) {
    const pool = getPool();
    const fields = [];
    const values = [];

    const mapField = (key, col, transform = (v) => v, cast = '') => {
      if (updates[key] !== undefined) {
        values.push(transform(updates[key]));
        fields.push(`${col} = $${values.length}${cast}`);
      }
    };

    mapField('topicId', 'topic_id');
    mapField('lessonId', 'lesson_id');
    mapField('category', 'category');
    mapField('type', 'type');
    mapField('title', 'title', (v) => String(v).trim());
    mapField('titleVi', 'title_vi', (v) => String(v).trim());
    mapField('instructions', 'instructions', (v) => String(v).trim());
    mapField('cefrLevel', 'cefr_level');
    mapField('level', 'level', (v) => Number(v) || 1);
    mapField('order', 'sort_order', (v) => Number(v) || 1);
    mapField('imageUrl', 'image_url');
    mapField('audioAssetId', 'audio_asset_id');
    mapField('audioUrl', 'audio_url');

    if (updates.transcriptEn !== undefined || updates.transcript !== undefined) {
      const tEn = updates.transcriptEn !== undefined ? updates.transcriptEn : updates.transcript;
      values.push(String(tEn || ''));
      fields.push(`transcript_en = $${values.length}`);
    }
    mapField('transcriptVi', 'transcript_vi');

    if (updates.questions !== undefined) {
      values.push(JSON.stringify(Array.isArray(updates.questions) ? updates.questions : []));
      fields.push(`questions = $${values.length}::jsonb`);
    }
    if (updates.speaking !== undefined) {
      values.push(updates.speaking ? JSON.stringify(updates.speaking) : null);
      fields.push(`speaking_config = $${values.length}::jsonb`);
    }

    mapField('status', 'status');
    mapField('isDemo', 'is_demo', Boolean);

    if (fields.length === 0) return exercises.findById(id);

    fields.push('updated_at = CURRENT_TIMESTAMP');
    values.push(id);

    const query = `
      UPDATE exercises
      SET ${fields.join(', ')}
      WHERE id = $${values.length}
      RETURNING *
    `;
    const res = await pool.query(query, values);
    return mapExerciseRow(res.rows[0]);
  },

  async setStatus(id, status) {
    return exercises.update(id, { status });
  },

  async delete(id) {
    const pool = getPool();
    const res = await pool.query('DELETE FROM exercises WHERE id = $1 RETURNING id', [id]);
    return res.rowCount > 0;
  },

  async countByTopic(topicId) {
    const pool = getPool();
    const res = await pool.query('SELECT COUNT(*) FROM exercises WHERE topic_id = $1', [topicId]);
    return parseInt(res.rows[0].count, 10) || 0;
  },

  async listPublishedByTopic(topicId) {
    const pool = getPool();
    const res = await pool.query(
      `SELECT * FROM exercises
       WHERE topic_id = $1 AND status = 'published'
       ORDER BY CASE WHEN category = 'practice' THEN 0 ELSE 1 END, sort_order ASC, created_at ASC`,
      [topicId]
    );
    return res.rows.map(mapExerciseRow);
  },

  async listPublished() {
    const pool = getPool();
    const res = await pool.query(
      `SELECT e.* FROM exercises e
       JOIN topics t ON e.topic_id = t.id
       WHERE e.status = 'published' AND t.status = 'published'
       ORDER BY t.sort_order ASC, e.sort_order ASC`
    );
    return res.rows.map(mapExerciseRow);
  },

  async findForAi(id) {
    return exercises.findById(id);
  },
};

const audioAssets = {
  async create(data) {
    const pool = getPool();
    const query = `
      INSERT INTO audio_assets (original_name, storage_filename, mime_type, size_bytes, url, status, uploaded_by)
      VALUES ($1, $2, $3, $4, $5, $6, $7)
      RETURNING *
    `;
    const res = await pool.query(query, [
      data.originalName,
      data.storageFilename,
      data.mimeType || 'audio/wav',
      data.sizeBytes || 0,
      data.url || '',
      data.status || 'active',
      data.uploadedBy || null,
    ]);
    const asset = mapAudioAssetRow(res.rows[0]);
    if (!data.url) {
      await pool.query('UPDATE audio_assets SET url = $1 WHERE id = $2', [`/api/v1/audio/${asset.id}`, asset.id]);
      asset.url = `/api/v1/audio/${asset.id}`;
    }
    return asset;
  },

  async findActiveById(id) {
    if (!id) return null;
    const pool = getPool();
    const isUuid = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(id);
    if (!isUuid) {
      const byStorage = await pool.query(
        `SELECT * FROM audio_assets WHERE storage_filename = $1 AND status = 'active' LIMIT 1`,
        [id]
      );
      return mapAudioAssetRow(byStorage.rows[0]);
    }
    const res = await pool.query(
      `SELECT * FROM audio_assets WHERE id = $1 AND status = 'active'`,
      [id]
    );
    return mapAudioAssetRow(res.rows[0]);
  },
};

const attempts = {
  async findBySubmission(userId, submissionId) {
    if (!submissionId) return null;
    const pool = getPool();
    const res = await pool.query(
      `SELECT * FROM attempts WHERE user_id = $1 AND submission_id = $2 LIMIT 1`,
      [userId, submissionId]
    );
    return mapAttemptRow(res.rows[0]);
  },

  async create(data) {
    const pool = getPool();
    const status = data.status || 'completed';
    const isCompleted = status === 'completed';
    const query = `
      INSERT INTO attempts (
        user_id, exercise_id, topic_id, submission_id, fingerprint,
        skill, type, status, result, item_results, transcript, audio_duration_sec, ai_evaluation, audio_url,
        context, is_complete, counts_as_attempt, submitted_at, started_at, last_activity_at
      )
      VALUES (
        $1, $2, $3, $4, $5,
        $6, $7, $8, $9::jsonb, $10::jsonb, $11, $12, $13::jsonb, $14,
        $15, $16, $17, CASE WHEN $18 THEN CURRENT_TIMESTAMP ELSE NULL END, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
      )
      RETURNING *
    `;
    const values = [
      data.userId,
      data.exerciseId || null,
      data.topicId || null,
      data.submissionId || `sub_${Date.now()}`,
      data.fingerprint || null,
      data.skill || 'listening',
      data.type || 'listening_general',
      status,
      JSON.stringify(data.result || { correct: 0, total: 0, percent: 0 }),
      JSON.stringify(Array.isArray(data.itemResults) ? data.itemResults : []),
      data.transcript || '',
      Number(data.audioDurationSec) || 0,
      data.aiEvaluation ? JSON.stringify(data.aiEvaluation) : null,
      data.audioUrl || null,
      data.context || 'free',
      data.isComplete !== undefined ? Boolean(data.isComplete) : isCompleted,
      data.countsAsAttempt !== undefined ? Boolean(data.countsAsAttempt) : isCompleted,
      isCompleted,
    ];
    const res = await pool.query(query, values);
    return mapAttemptRow(res.rows[0]);
  },

  async listOwned({ userId, page = 1, limit = 20, skill, topicId, status, abandonedRetentionDays = 30 } = {}) {
    const pool = getPool();
    const p = Math.max(1, parseInt(page, 10) || 1);
    const l = Math.min(100, Math.max(1, parseInt(limit, 10) || 20));
    const offset = (p - 1) * l;

    const conditions = ['a.user_id = $1'];
    const values = [userId];

    if (status && ['in_progress', 'completed', 'abandoned'].includes(status)) {
      values.push(status);
      conditions.push(`a.status = $${values.length}`);
      if (status === 'abandoned') {
        values.push(Math.max(1, parseInt(abandonedRetentionDays, 10) || 30));
        conditions.push(`COALESCE(a.abandoned_at, a.last_activity_at) >= NOW() - ($${values.length}::int * INTERVAL '1 day')`);
      }
    } else {
      // Mặc định chỉ trả lượt đã nộp để tương thích ngược các màn chỉ xem điểm
      conditions.push(`a.status = 'completed'`);
    }

    if (skill) {
      values.push(skill);
      conditions.push(`a.skill = $${values.length}`);
    }
    if (topicId) {
      values.push(topicId);
      conditions.push(`a.topic_id = $${values.length}`);
    }

    const whereClause = `WHERE ${conditions.join(' AND ')}`;
    const countRes = await pool.query(`SELECT COUNT(*) FROM attempts a ${whereClause}`, values);
    const total = parseInt(countRes.rows[0].count, 10) || 0;

    const orderBy =
      status === 'in_progress'
        ? 'a.last_activity_at DESC'
        : status === 'abandoned'
          ? 'COALESCE(a.abandoned_at, a.last_activity_at) DESC'
          : 'COALESCE(a.submitted_at, a.last_activity_at) DESC';

    const dataValues = [...values, l, offset];
    const query = `
      SELECT a.*, e.title AS exercise_title, t.title AS topic_title
      FROM attempts a
      LEFT JOIN exercises e ON a.exercise_id = e.id
      LEFT JOIN topics t ON a.topic_id = t.id
      ${whereClause}
      ORDER BY ${orderBy}
      LIMIT $${dataValues.length - 1} OFFSET $${dataValues.length}
    `;
    const res = await pool.query(query, dataValues);
    return {
      attempts: res.rows.map(mapAttemptRow),
      meta: {
        total,
        page: p,
        limit: l,
        totalPages: Math.ceil(total / l) || 1,
      },
    };
  },

  async findOwned(userId, attemptId) {
    const pool = getPool();
    const res = await pool.query(
      `SELECT a.*, e.title AS exercise_title, t.title AS topic_title
       FROM attempts a
       LEFT JOIN exercises e ON a.exercise_id = e.id
       LEFT JOIN topics t ON a.topic_id = t.id
       WHERE a.id = $1 AND a.user_id = $2`,
      [attemptId, userId]
    );
    return mapAttemptRow(res.rows[0]);
  },

  async deleteOwned(userId, attemptId) {
    const pool = getPool();
    const res = await pool.query('DELETE FROM attempts WHERE id = $1 AND user_id = $2 RETURNING id', [attemptId, userId]);
    return res.rowCount > 0;
  },

  async deleteByExerciseId(exerciseId) {
    const pool = getPool();
    const res = await pool.query('DELETE FROM attempts WHERE exercise_id = $1', [exerciseId]);
    return res.rowCount;
  },

  async deleteAllOwned(userId) {
    const pool = getPool();
    // Không xóa các lượt đang làm dở (in_progress) để tránh mất bài đang làm
    const res = await pool.query(
      `DELETE FROM attempts WHERE user_id = $1 AND status <> 'in_progress'`,
      [userId]
    );
    return res.rowCount;
  },

  async listForProgress(userId) {
    const pool = getPool();
    const res = await pool.query(
      `SELECT a.*, e.title AS exercise_title, t.title AS topic_title
       FROM attempts a
       LEFT JOIN exercises e ON a.exercise_id = e.id
       LEFT JOIN topics t ON a.topic_id = t.id
       WHERE a.user_id = $1 AND a.status = 'completed'
       ORDER BY a.submitted_at DESC`,
      [userId]
    );
    return res.rows.map(mapAttemptRow);
  },

  async listForRecommendation(userId) {
    return attempts.listForProgress(userId);
  },
};

const postgresAdapter = {
  users,
  sessions,
  topics,
  lessons,
  exercises,
  audioAssets,
  attempts,
};

module.exports = {
  postgresAdapter,
  mapUserRow,
  mapSessionRow,
  mapTopicRow,
  mapLessonRow,
  mapExerciseRow,
  mapAudioAssetRow,
  mapAttemptRow,
};
