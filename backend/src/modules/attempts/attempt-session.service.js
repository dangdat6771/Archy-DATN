const { getPool } = require('../../database/connection');
const { repositories } = require('../../database/repositories');
const { config } = require('../../config');
const { AppError } = require('../../middleware/error');
const sttService = require('../ai/stt.service');
const aiService = require('../ai/ai.service');
const r2Service = require('../uploads/r2.service');

function normalizeAnswerText(val) {
  return String(val ?? '')
    .trim()
    .toLowerCase()
    .replace(/[.,!?;:'"()[\]{}]/g, '')
    .replace(/\s+/g, ' ');
}

function computeWordSimilarity(targetText, studentTranscript) {
  const clean = (s) =>
    String(s || '')
      .toLowerCase()
      .replace(/[^a-z0-9\s']/g, ' ')
      .split(/\s+/)
      .filter(Boolean);
  const targetWords = clean(targetText);
  const spokenWords = clean(studentTranscript);
  if (targetWords.length === 0) return spokenWords.length > 0 ? 70 : 0;
  if (spokenWords.length === 0) return 0;

  const spokenBag = [...spokenWords];
  let matched = 0;
  for (const tw of targetWords) {
    const idx = spokenBag.indexOf(tw);
    if (idx !== -1) {
      matched++;
      spokenBag.splice(idx, 1);
    }
  }
  const recall = matched / targetWords.length;
  const precision = matched / spokenWords.length;
  if (recall + precision === 0) return 0;
  return Math.round(((2 * recall * precision) / (recall + precision)) * 100);
}

function getResumeTtlHours() {
  return Math.max(1, Number(config.attempts?.resumeTtlHours) || 24);
}

function buildExerciseSnapshot(exercise) {
  const type = exercise.type || 'listening_general';
  const skill = String(type).startsWith('speaking') ? 'speaking' : 'listening';
  const questions = Array.isArray(exercise.questions) ? exercise.questions : [];
  const sentences = Array.isArray(exercise.sentences) ? exercise.sentences : [];
  const dialogue = Array.isArray(exercise.dialogue) ? exercise.dialogue : [];
  const roleplayTurns = dialogue.filter(
    (t) => t && (t.isStudent === true || t.role === 'student' || t.speaker === 'You')
  );

  let totalItems = questions.length;
  if (skill === 'speaking') {
    if (type === 'speaking_shadowing') {
      totalItems = sentences.length || questions.length || 1;
    } else if (type === 'speaking_roleplay') {
      totalItems = roleplayTurns.length || dialogue.length || questions.length || 1;
    } else {
      totalItems = Math.max(1, sentences.length || questions.length);
    }
  }

  return {
    snapshot: {
      exerciseId: exercise.id,
      topicId: exercise.topicId,
      title: exercise.title || 'Bài luyện tập',
      type,
      skill,
      updatedAt: exercise.updatedAt || null,
      audioUrl: exercise.audioUrl || null,
      transcript: exercise.transcript || '',
      questions,
      sentences,
      dialogue,
    },
    skill,
    type,
    totalItems,
  };
}

function mapSessionRow(row, answers = [], takes = []) {
  if (!row) return null;
  const totalItems = Number(row.total_items) || 0;
  const answeredCount = Number(row.answered_count) || 0;
  const isComplete = Boolean(row.is_complete) || (totalItems > 0 && answeredCount >= totalItems);
  return {
    id: row.id,
    userId: row.user_id,
    exerciseId: row.exercise_id,
    topicId: row.topic_id,
    clientAttemptId: row.client_attempt_id || null,
    context: row.context || 'free',
    pathwayStageId: row.pathway_stage_id || null,
    pathwayLessonId: row.pathway_lesson_id || null,
    skill: row.skill || 'listening',
    type: row.type || 'listening_general',
    status: row.status,
    currentIndex: Number(row.current_index) || 0,
    totalItems,
    answeredCount,
    isComplete,
    allAnswered: isComplete,
    countsAsAttempt: Boolean(row.counts_as_attempt),
    startedAt: row.started_at,
    lastActivityAt: row.last_activity_at,
    expiresAt: row.expires_at,
    deadlineAt: row.deadline_at,
    abandonedAt: row.abandoned_at,
    abandonReason: row.abandon_reason,
    submittedAt: row.submitted_at,
    result: row.result || { correct: 0, total: totalItems, percent: 0 },
    itemResults: Array.isArray(row.item_results) ? row.item_results : [],
    contentSnapshot: row.content_snapshot || null,
    exerciseTitle: row.exercise_title || row.content_snapshot?.title || 'Bài luyện tập',
    topicTitle: row.topic_title || '',
    answers: answers.map((a) => ({
      qid: a.qid,
      answer: a.answer,
      clientRev: Number(a.client_rev) || 1,
      answeredAt: a.answered_at,
    })),
    takes: takes.map((t) => ({
      id: t.id,
      itemId: t.item_id,
      takeNo: Number(t.take_no) || 1,
      targetText: t.target_text || '',
      audioUrl: t.audio_url || null,
      audioDurationSec: parseFloat(t.audio_duration_sec) || 0,
      scoringStatus: t.scoring_status,
      transcript: t.transcript || '',
      result: t.result || null,
      errorMessage: t.error_message || null,
      createdAt: t.created_at,
      scoredAt: t.scored_at || null,
    })),
  };
}

async function fetchAttemptDetails(pool, attemptId) {
  const [ansRes, takesRes] = await Promise.all([
    pool.query(
      `SELECT qid, answer, client_rev, answered_at
       FROM attempt_answers
       WHERE attempt_id = $1
       ORDER BY answered_at ASC`,
      [attemptId]
    ),
    pool.query(
      `SELECT id, item_id, take_no, target_text, audio_url, audio_duration_sec,
              scoring_status, transcript, result, error_message, created_at, scored_at
       FROM speaking_takes
       WHERE attempt_id = $1
       ORDER BY item_id ASC, take_no DESC`,
      [attemptId]
    ),
  ]);
  return { answers: ansRes.rows, takes: takesRes.rows };
}

/**
 * Kiểm tra hết hạn lười (lazy expiry) tại thời điểm mở bài / xem danh sách — không cần cron job.
 * - Lượt có deadline_at <= NOW() (bài giới hạn thời gian): tự nộp phần đã làm.
 * - Lượt thường quá hạn TTL (mặc định 24h): chuyển sang abandoned (reason = 'expired').
 */
async function expireStaleAttempts(userId) {
  const pool = getPool();
  const ttlHours = getResumeTtlHours();

  // 1. Tự nộp các bài có giới hạn thời gian đã hết giờ
  const timedOutRes = await pool.query(
    `SELECT id FROM attempts
     WHERE user_id = $1
       AND status = 'in_progress'
       AND deadline_at IS NOT NULL
       AND deadline_at <= NOW()`,
    [userId]
  );
  for (const row of timedOutRes.rows) {
    try {
      await submitSession({ userId, attemptId: row.id, isAutoSubmit: true });
    } catch (err) {
      console.error('[AttemptSession] Lỗi tự nộp bài hết giờ:', row.id, err.message);
    }
  }

  // 2. Chuyển các lượt quá hạn TTL (24h) sang abandoned (expired)
  const expiredRes = await pool.query(
    `UPDATE attempts
     SET status = 'abandoned',
         abandoned_at = NOW(),
         abandon_reason = 'expired'
     WHERE user_id = $1
       AND status = 'in_progress'
       AND deadline_at IS NULL
       AND (
         (expires_at IS NOT NULL AND expires_at <= NOW())
         OR last_activity_at < NOW() - ($2::int * INTERVAL '1 hour')
       )
     RETURNING id`,
    [userId, ttlHours]
  );

  return {
    autoSubmittedCount: timedOutRes.rows.length,
    expiredCount: expiredRes.rows.length,
  };
}

/**
 * Bắt đầu hoặc khôi phục lượt làm bài tự chọn (free practice)
 */
async function startSession({
  userId,
  clientAttemptId = null,
  exerciseId,
  context = 'free',
  forceRestart = false,
  timeLimitSec = null,
}) {
  if (!exerciseId) {
    throw new AppError('Thiếu mã bài tập (exerciseId)', 400, 'VALIDATION_ERROR');
  }

  const pool = getPool();
  await expireStaleAttempts(userId);

  // Idempotent theo clientAttemptId (hỗ trợ tạo phiên khi offline rồi sync lên)
  if (clientAttemptId) {
    const byClient = await pool.query(
      `SELECT a.*, e.title AS exercise_title, t.title AS topic_title
       FROM attempts a
       LEFT JOIN exercises e ON a.exercise_id = e.id
       LEFT JOIN topics t ON a.topic_id = t.id
       WHERE a.user_id = $1 AND a.client_attempt_id = $2
       LIMIT 1`,
      [userId, clientAttemptId]
    );
    if (byClient.rows.length > 0) {
      const row = byClient.rows[0];
      const { answers, takes } = await fetchAttemptDetails(pool, row.id);
      return {
        resumable: row.status === 'in_progress' && (answers.length > 0 || takes.length > 0),
        attempt: mapSessionRow(row, answers, takes),
      };
    }
  }

  // Kiểm tra lượt đang mở cho bài tập này
  const openRes = await pool.query(
    `SELECT a.*, e.title AS exercise_title, t.title AS topic_title
     FROM attempts a
     LEFT JOIN exercises e ON a.exercise_id = e.id
     LEFT JOIN topics t ON a.topic_id = t.id
     WHERE a.user_id = $1
       AND a.exercise_id = $2
       AND a.context = $3
       AND a.status = 'in_progress'
     LIMIT 1`,
    [userId, exerciseId, context]
  );

  if (openRes.rows.length > 0) {
    const existing = openRes.rows[0];
    if (!forceRestart) {
      const { answers, takes } = await fetchAttemptDetails(pool, existing.id);
      return {
        resumable: true,
        attempt: mapSessionRow(existing, answers, takes),
      };
    }
    // Sinh viên chọn "Làm lại từ đầu" -> chuyển lượt cũ sang abandoned (restart)
    await pool.query(
      `UPDATE attempts
       SET status = 'abandoned',
           abandoned_at = NOW(),
           abandon_reason = 'restart'
       WHERE id = $1 AND user_id = $2`,
      [existing.id, userId]
    );
  }

  const exercise = await repositories.exercises.findById(exerciseId);
  if (!exercise) {
    throw new AppError('Không tìm thấy bài tập', 404, 'EXERCISE_NOT_FOUND');
  }

  const { snapshot, skill, type, totalItems } = buildExerciseSnapshot(exercise);
  const ttlHours = getResumeTtlHours();
  const safeTimeLimit = Number(timeLimitSec) > 0 ? Math.floor(Number(timeLimitSec)) : null;

  const insertRes = await pool.query(
    `INSERT INTO attempts (
       user_id, exercise_id, topic_id, submission_id, client_attempt_id,
       context, skill, type, status, content_snapshot,
       current_index, total_items, answered_count, is_complete, counts_as_attempt,
       started_at, last_activity_at, expires_at, deadline_at
     )
     VALUES (
       $1, $2, $3, $4, $5,
       $6, $7, $8, 'in_progress', $9::jsonb,
       0, $10, 0, FALSE, FALSE,
       NOW(), NOW(),
       CASE WHEN $12::int IS NULL THEN NOW() + ($11::int * INTERVAL '1 hour') ELSE NULL END,
       CASE WHEN $12::int IS NOT NULL THEN NOW() + ($12::int * INTERVAL '1 second') ELSE NULL END
     )
     RETURNING *`,
    [
      userId,
      exercise.id,
      exercise.topicId,
      clientAttemptId || `draft_${Date.now()}_${Math.random().toString(36).slice(2, 8)}`,
      clientAttemptId || null,
      context,
      skill,
      type,
      JSON.stringify(snapshot),
      totalItems,
      ttlHours,
      safeTimeLimit,
    ]
  );

  const created = insertRes.rows[0];
  created.exercise_title = exercise.title;
  return {
    resumable: false,
    attempt: mapSessionRow(created, [], []),
  };
}

/**
 * Lấy lượt đang mở (in_progress) theo exerciseId hoặc toàn bộ danh sách đang làm dở
 */
async function getOpenAttempt({ userId, exerciseId }) {
  const pool = getPool();
  await expireStaleAttempts(userId);

  if (exerciseId) {
    const res = await pool.query(
      `SELECT a.*, e.title AS exercise_title, t.title AS topic_title
       FROM attempts a
       LEFT JOIN exercises e ON a.exercise_id = e.id
       LEFT JOIN topics t ON a.topic_id = t.id
       WHERE a.user_id = $1 AND a.exercise_id = $2 AND a.status = 'in_progress'
       ORDER BY a.last_activity_at DESC
       LIMIT 1`,
      [userId, exerciseId]
    );
    if (res.rows.length === 0) return null;
    const { answers, takes } = await fetchAttemptDetails(pool, res.rows[0].id);
    return mapSessionRow(res.rows[0], answers, takes);
  }

  const listRes = await pool.query(
    `SELECT a.*, e.title AS exercise_title, t.title AS topic_title
     FROM attempts a
     LEFT JOIN exercises e ON a.exercise_id = e.id
     LEFT JOIN topics t ON a.topic_id = t.id
     WHERE a.user_id = $1 AND a.status = 'in_progress'
     ORDER BY a.last_activity_at DESC
     LIMIT 30`,
    [userId]
  );

  const items = [];
  for (const row of listRes.rows) {
    const { answers, takes } = await fetchAttemptDetails(pool, row.id);
    items.push(mapSessionRow(row, answers, takes));
  }
  return items;
}

/**
 * Lưu ngay 1 câu trả lời (UPSERT theo client_rev chống ghi đè ngược)
 */
async function saveAnswer({ userId, attemptId, qid, answer, clientRev = 1, currentIndex }) {
  if (!attemptId || !qid) {
    throw new AppError('Thiếu attemptId hoặc qid', 400, 'VALIDATION_ERROR');
  }
  const pool = getPool();
  await expireStaleAttempts(userId);

  const attRes = await pool.query(
    `SELECT * FROM attempts WHERE id = $1 AND user_id = $2`,
    [attemptId, userId]
  );
  if (attRes.rows.length === 0) {
    throw new AppError('Không tìm thấy lượt làm bài', 404, 'ATTEMPT_NOT_FOUND');
  }
  const att = attRes.rows[0];
  if (att.status !== 'in_progress') {
    throw new AppError('Lượt làm bài này đã kết thúc hoặc hết hạn', 409, 'ATTEMPT_NOT_OPEN');
  }

  const rev = Math.max(1, parseInt(clientRev, 10) || 1);
  await pool.query(
    `INSERT INTO attempt_answers (attempt_id, qid, answer, client_rev, answered_at)
     VALUES ($1, $2, $3::jsonb, $4, NOW())
     ON CONFLICT (attempt_id, qid) DO UPDATE
     SET answer = EXCLUDED.answer,
         client_rev = EXCLUDED.client_rev,
         answered_at = NOW()
     WHERE EXCLUDED.client_rev >= attempt_answers.client_rev`,
    [attemptId, String(qid), JSON.stringify(answer ?? {}), rev]
  );

  const countRes = await pool.query(
    `SELECT COUNT(*)::int AS cnt FROM attempt_answers WHERE attempt_id = $1`,
    [attemptId]
  );
  const answeredCount = countRes.rows[0]?.cnt || 0;
  const totalItems = Number(att.total_items) || 0;
  const isComplete = totalItems > 0 && answeredCount >= totalItems;
  const nextIndex =
    currentIndex !== undefined && currentIndex !== null
      ? Math.max(0, parseInt(currentIndex, 10) || 0)
      : Number(att.current_index) || 0;
  const ttlHours = getResumeTtlHours();

  const updRes = await pool.query(
    `UPDATE attempts
     SET current_index = $3,
         answered_count = $4,
         is_complete = $5,
         last_activity_at = NOW(),
         expires_at = CASE WHEN deadline_at IS NULL THEN NOW() + ($6::int * INTERVAL '1 hour') ELSE expires_at END
     WHERE id = $1 AND user_id = $2
     RETURNING *`,
    [attemptId, userId, nextIndex, answeredCount, isComplete, ttlHours]
  );

  const { answers, takes } = await fetchAttemptDetails(pool, attemptId);
  return mapSessionRow(updRes.rows[0], answers, takes);
}

/**
 * Đồng bộ hàng loạt câu từ hàng đợi offline (outbox) — server là nguồn sự thật
 */
async function syncOps({ userId, attemptId, ops = [], currentIndex }) {
  const pool = getPool();
  await expireStaleAttempts(userId);

  const attRes = await pool.query(
    `SELECT * FROM attempts WHERE id = $1 AND user_id = $2`,
    [attemptId, userId]
  );
  if (attRes.rows.length === 0) {
    throw new AppError('Không tìm thấy lượt làm bài', 404, 'ATTEMPT_NOT_FOUND');
  }
  const att = attRes.rows[0];
  if (att.status !== 'in_progress') {
    const { answers, takes } = await fetchAttemptDetails(pool, attemptId);
    return {
      synced: 0,
      attempt: mapSessionRow(att, answers, takes),
    };
  }

  let synced = 0;
  const sortedOps = Array.isArray(ops)
    ? [...ops].sort((a, b) => (Number(a.clientRev) || 0) - (Number(b.clientRev) || 0))
    : [];

  for (const op of sortedOps) {
    if (!op || !op.qid) continue;
    const rev = Math.max(1, parseInt(op.clientRev, 10) || 1);
    await pool.query(
      `INSERT INTO attempt_answers (attempt_id, qid, answer, client_rev, answered_at)
       VALUES ($1, $2, $3::jsonb, $4, NOW())
       ON CONFLICT (attempt_id, qid) DO UPDATE
       SET answer = EXCLUDED.answer,
           client_rev = EXCLUDED.client_rev,
           answered_at = NOW()
       WHERE EXCLUDED.client_rev >= attempt_answers.client_rev`,
      [attemptId, String(op.qid), JSON.stringify(op.answer ?? {}), rev]
    );
    synced++;
  }

  const countRes = await pool.query(
    `SELECT COUNT(*)::int AS cnt FROM attempt_answers WHERE attempt_id = $1`,
    [attemptId]
  );
  const answeredCount = countRes.rows[0]?.cnt || 0;
  const totalItems = Number(att.total_items) || 0;
  const isComplete = totalItems > 0 && answeredCount >= totalItems;
  const nextIndex =
    currentIndex !== undefined && currentIndex !== null
      ? Math.max(0, parseInt(currentIndex, 10) || 0)
      : Number(att.current_index) || 0;
  const ttlHours = getResumeTtlHours();

  const updRes = await pool.query(
    `UPDATE attempts
     SET current_index = $3,
         answered_count = $4,
         is_complete = $5,
         last_activity_at = NOW(),
         expires_at = CASE WHEN deadline_at IS NULL THEN NOW() + ($6::int * INTERVAL '1 hour') ELSE expires_at END
     WHERE id = $1 AND user_id = $2
     RETURNING *`,
    [attemptId, userId, nextIndex, answeredCount, isComplete, ttlHours]
  );

  const { answers, takes } = await fetchAttemptDetails(pool, attemptId);
  return {
    synced,
    attempt: mapSessionRow(updRes.rows[0], answers, takes),
  };
}

/**
 * Đánh dấu bỏ dở (khi sinh viên chọn "Làm lại từ đầu")
 */
async function abandonSession({ userId, attemptId, reason = 'restart' }) {
  const pool = getPool();
  const res = await pool.query(
    `UPDATE attempts
     SET status = 'abandoned',
         abandoned_at = NOW(),
         abandon_reason = $3
     WHERE id = $1 AND user_id = $2 AND status = 'in_progress'
     RETURNING *`,
    [attemptId, userId, reason]
  );
  if (res.rows.length === 0) {
    const check = await pool.query(
      `SELECT * FROM attempts WHERE id = $1 AND user_id = $2`,
      [attemptId, userId]
    );
    if (check.rows.length === 0) {
      throw new AppError('Không tìm thấy lượt làm bài', 404, 'ATTEMPT_NOT_FOUND');
    }
    return mapSessionRow(check.rows[0], [], []);
  }
  return mapSessionRow(res.rows[0], [], []);
}

/**
 * Chấm điểm phần Nghe từ attempt_answers + content_snapshot (chấm theo đúng phiên bản đề lúc bắt đầu)
 */
function gradeListeningFromSnapshot(snapshot, answerRows) {
  const questions = Array.isArray(snapshot?.questions) ? snapshot.questions : [];
  const ansMap = new Map();
  for (const row of answerRows) {
    ansMap.set(String(row.qid), row.answer || {});
  }

  let correctCount = 0;
  const itemResults = [];

  for (let i = 0; i < questions.length; i++) {
    const q = questions[i];
    const qid = String(q.qid || `q${i + 1}`);
    const saved =
      ansMap.get(qid) || ansMap.get(`q_${i}`) || ansMap.get(`q${i + 1}`) || {};

    let studentAnswer = '';
    if (typeof saved === 'string') {
      studentAnswer = saved.trim();
    } else if (Array.isArray(saved.values) && saved.values.length > 0) {
      studentAnswer = saved.values.map((v) => String(v).trim()).filter(Boolean).join(', ');
    } else if (saved.value !== undefined) {
      studentAnswer = String(saved.value).trim();
    } else if (saved.answer !== undefined) {
      studentAnswer = String(saved.answer).trim();
    }

    const correctAnswers =
      Array.isArray(q.correctAnswers) && q.correctAnswers.length > 0
        ? q.correctAnswers
        : [q.correctAnswer !== undefined ? q.correctAnswer : ''];

    let isCorrect = false;
    const normStudent = normalizeAnswerText(studentAnswer);
    const accepted = Array.isArray(q.acceptedVariants) ? q.acceptedVariants : [];
    const allAcceptable = [...correctAnswers, ...accepted]
      .filter((x) => x !== undefined && x !== null && String(x).trim() !== '')
      .map((c) => normalizeAnswerText(c));

    if (normStudent.length > 0 && allAcceptable.includes(normStudent)) {
      isCorrect = true;
    } else if (
      saved.selectedIndex !== undefined &&
      q.correctIndex !== undefined &&
      Number(saved.selectedIndex) === Number(q.correctIndex)
    ) {
      isCorrect = true;
    } else if (
      Array.isArray(q.options) &&
      q.correctIndex !== undefined &&
      q.options[q.correctIndex] !== undefined
    ) {
      const opt = q.options[q.correctIndex];
      const optLabel = typeof opt === 'object' ? (opt.label || opt.text || opt.value || '') : opt;
      if (normStudent && normStudent === normalizeAnswerText(optLabel)) {
        isCorrect = true;
      }
    }

    if (isCorrect) correctCount++;

    itemResults.push({
      qid,
      questionIndex: i,
      questionText: q.question || q.prompt || q.sentence || '',
      studentAnswer,
      correctAnswer: correctAnswers.join(' / '),
      isCorrect,
      explanation: q.explanation || '',
    });
  }

  const total = questions.length;
  const percent = total > 0 ? Math.round((correctCount / total) * 100) : 0;
  return {
    result: { correct: correctCount, total, percent },
    itemResults,
    isComplete: total > 0 && answerRows.length >= total,
  };
}

/**
 * Chấm điểm phần Nói từ các speaking_takes đã chấm
 */
function gradeSpeakingFromTakes(snapshot, takesRows, totalItems) {
  // Chọn take có điểm cao nhất cho mỗi item_id
  const bestByItem = new Map();
  for (const t of takesRows) {
    const score = Number(t.result?.overallScore ?? t.result?.percent ?? 0);
    const prev = bestByItem.get(t.item_id);
    if (!prev || score > Number(prev.result?.overallScore ?? prev.result?.percent ?? 0)) {
      bestByItem.set(t.item_id, t);
    }
  }

  const bestList = Array.from(bestByItem.values());
  const total = Math.max(1, totalItems || bestList.length);
  const sumPercent = bestList.reduce(
    (acc, t) => acc + (Number(t.result?.overallScore ?? t.result?.percent) || 0),
    0
  );
  const percent = bestList.length > 0 ? Math.round(sumPercent / total) : 0;
  const passedCount = bestList.filter(
    (t) => (Number(t.result?.overallScore ?? t.result?.percent) || 0) >= 60
  ).length;
  const latest = bestList[0] || takesRows[0] || null;

  const itemResults = bestList.map((t) => ({
    qid: t.item_id,
    targetText: t.target_text,
    transcript: t.transcript || '',
    audioUrl: t.audio_url || null,
    scoringStatus: t.scoring_status,
    percent: Number(t.result?.overallScore ?? t.result?.percent) || 0,
    isCorrect: (Number(t.result?.overallScore ?? t.result?.percent) || 0) >= 60,
    feedback: t.result?.feedback || '',
  }));

  return {
    result: {
      correct: passedCount,
      total,
      percent,
      audioUrl: latest?.audio_url || null,
    },
    itemResults,
    transcript: bestList.map((t) => t.transcript).filter(Boolean).join(' | '),
    audioUrl: latest?.audio_url || null,
    aiEvaluation: latest?.result || null,
    isComplete: bestList.length >= total,
  };
}

/**
 * Nộp bài từ lượt đang mở — server tự chấm từ attempt_answers / speaking_takes
 */
async function submitSession({ userId, attemptId, isAutoSubmit = false }) {
  const pool = getPool();
  const attRes = await pool.query(
    `SELECT a.*, e.title AS exercise_title, t.title AS topic_title
     FROM attempts a
     LEFT JOIN exercises e ON a.exercise_id = e.id
     LEFT JOIN topics t ON a.topic_id = t.id
     WHERE a.id = $1 AND a.user_id = $2`,
    [attemptId, userId]
  );

  if (attRes.rows.length === 0) {
    throw new AppError('Không tìm thấy lượt làm bài', 404, 'ATTEMPT_NOT_FOUND');
  }
  const att = attRes.rows[0];

  // Idempotent: đã nộp rồi thì trả về luôn
  if (att.status === 'completed') {
    const { answers, takes } = await fetchAttemptDetails(pool, attemptId);
    return { attempt: mapSessionRow(att, answers, takes), isDuplicate: true };
  }

  if (att.status === 'abandoned') {
    throw new AppError('Lượt làm bài đã bị bỏ dở hoặc quá hạn', 409, 'ATTEMPT_ABANDONED');
  }

  const { answers, takes } = await fetchAttemptDetails(pool, attemptId);

  let graded;
  if (att.skill === 'speaking') {
    graded = gradeSpeakingFromTakes(att.content_snapshot, takes, Number(att.total_items));
  } else {
    graded = gradeListeningFromSnapshot(att.content_snapshot, answers);
  }

  const updRes = await pool.query(
    `UPDATE attempts
     SET status = 'completed',
         submitted_at = NOW(),
         last_activity_at = NOW(),
         counts_as_attempt = TRUE,
         is_complete = $3,
         result = $4::jsonb,
         item_results = $5::jsonb,
         transcript = COALESCE($6, transcript),
         audio_url = COALESCE($7, audio_url),
         ai_evaluation = COALESCE($8::jsonb, ai_evaluation),
         abandon_reason = CASE WHEN $9 THEN 'timeout_auto_submit' ELSE abandon_reason END
     WHERE id = $1 AND user_id = $2
     RETURNING *`,
    [
      attemptId,
      userId,
      graded.isComplete,
      JSON.stringify(graded.result),
      JSON.stringify(graded.itemResults),
      graded.transcript ?? null,
      graded.audioUrl ?? null,
      graded.aiEvaluation ? JSON.stringify(graded.aiEvaluation) : null,
      Boolean(isAutoSubmit),
    ]
  );

  const updated = updRes.rows[0];
  updated.exercise_title = att.exercise_title;
  updated.topic_title = att.topic_title;

  return {
    attempt: mapSessionRow(updated, answers, takes),
    isDuplicate: false,
  };
}

/**
 * Chấm điểm bất đồng bộ 1 speaking take (vẫn chạy tiếp kể cả khi sinh viên đã thoát app)
 */
async function scoreSpeakingTakeInBackground(takeId, audioBuffer = null, mimeType = 'audio/wav') {
  const pool = getPool();
  try {
    const takeRes = await pool.query(
      `SELECT st.*, a.type AS exercise_type
       FROM speaking_takes st
       JOIN attempts a ON a.id = st.attempt_id
       WHERE st.id = $1`,
      [takeId]
    );
    if (takeRes.rows.length === 0) return;
    const take = takeRes.rows[0];
    if (take.scoring_status === 'scored') return;

    await pool.query(
      `UPDATE speaking_takes SET scoring_status = 'scoring' WHERE id = $1`,
      [takeId]
    );

    let transcript = String(take.transcript || '').trim();
    if (!transcript && audioBuffer && audioBuffer.length > 0) {
      try {
        const sttRes = await sttService.transcribeAudio({
          audioBuffer,
          mimeType: mimeType || take.audio_mime || 'audio/wav',
          targetText: take.target_text || '',
        });
        if (sttRes && sttRes.transcript) {
          transcript = String(sttRes.transcript).trim();
        }
      } catch (err) {
        console.warn('[SpeakingTake] STT lỗi:', err.message);
      }
    }

    const simScore = computeWordSimilarity(take.target_text || '', transcript);
    let evaluation = {
      overallScore: simScore,
      percent: simScore,
      pronunciationScore: simScore,
      fluencyScore: simScore,
      feedback:
        simScore >= 80
          ? 'Phát âm rõ ràng và bám sát câu mẫu!'
          : simScore >= 60
            ? 'Khá tốt, bạn hãy chú ý thêm âm cuối và ngữ điệu.'
            : 'Hãy nghe lại câu mẫu và đọc chậm rõ từng từ hơn nhé.',
    };

    if (transcript && config.ai?.feedbackEnabled && config.ai?.geminiApiKey) {
      try {
        const aiEval = await aiService.evaluateSpeaking({
          targetText: take.target_text || '',
          studentTranscript: transcript,
          exerciseType: take.exercise_type || 'speaking_shadowing',
        });
        if (aiEval && typeof aiEval === 'object') {
          evaluation = {
            ...evaluation,
            ...aiEval,
            overallScore: Number(aiEval.overallScore ?? aiEval.score ?? simScore) || simScore,
            percent: Number(aiEval.overallScore ?? aiEval.score ?? simScore) || simScore,
          };
        }
      } catch (err) {
        console.warn('[SpeakingTake] AI eval fallback sang word similarity:', err.message);
      }
    }

    await pool.query(
      `UPDATE speaking_takes
       SET scoring_status = 'scored',
           transcript = $2,
           result = $3::jsonb,
           scored_at = NOW(),
           error_message = NULL
       WHERE id = $1`,
      [takeId, transcript, JSON.stringify(evaluation)]
    );
  } catch (err) {
    console.error('[SpeakingTake] Chấm nền thất bại:', takeId, err.message);
    await pool.query(
      `UPDATE speaking_takes
       SET scoring_status = 'failed',
           error_message = $2
       WHERE id = $1`,
      [takeId, err.message || 'Lỗi chấm điểm']
    );
  }
}

/**
 * Tải lên 1 bản thu nói -> lưu ngay thành 1 take -> trả về ngay -> chấm điểm bất đồng bộ ở nền
 */
async function uploadSpeakingTake({
  userId,
  attemptId,
  itemId,
  targetText = '',
  audioBuffer = null,
  mimeType = 'audio/wav',
  durationSec = 0,
  clientTranscript = '',
  currentIndex,
}) {
  if (!attemptId || !itemId) {
    throw new AppError('Thiếu attemptId hoặc itemId', 400, 'VALIDATION_ERROR');
  }
  const pool = getPool();
  await expireStaleAttempts(userId);

  const attRes = await pool.query(
    `SELECT * FROM attempts WHERE id = $1 AND user_id = $2`,
    [attemptId, userId]
  );
  if (attRes.rows.length === 0) {
    throw new AppError('Không tìm thấy lượt làm bài', 404, 'ATTEMPT_NOT_FOUND');
  }
  const att = attRes.rows[0];
  if (att.status !== 'in_progress') {
    throw new AppError('Lượt làm bài đã kết thúc hoặc hết hạn', 409, 'ATTEMPT_NOT_OPEN');
  }

  // Tải audio lên R2 (nếu có) trước khi ghi take
  let audioUrl = null;
  if (audioBuffer && audioBuffer.length > 0 && r2Service.isR2Configured && r2Service.isR2Configured()) {
    try {
      const uploadRes = await r2Service.uploadBufferToR2(audioBuffer, {
        folder: 'speaking-takes',
        mimeType,
        originalName: `take_${attemptId}_${itemId}.wav`,
      });
      audioUrl = uploadRes?.url || null;
    } catch (err) {
      console.warn('[SpeakingTake] Upload R2 thất bại, vẫn tiếp tục chấm:', err.message);
    }
  }

  const maxRes = await pool.query(
    `SELECT COALESCE(MAX(take_no), 0)::int AS max_no
     FROM speaking_takes
     WHERE attempt_id = $1 AND item_id = $2`,
    [attemptId, String(itemId)]
  );
  const takeNo = (maxRes.rows[0]?.max_no || 0) + 1;

  const insRes = await pool.query(
    `INSERT INTO speaking_takes (
       attempt_id, user_id, item_id, take_no, target_text,
       audio_url, audio_mime, audio_duration_sec, scoring_status, transcript
     )
     VALUES ($1, $2, $3, $4, $5, $6, $7, $8, 'pending', $9)
     RETURNING *`,
    [
      attemptId,
      userId,
      String(itemId),
      takeNo,
      String(targetText || ''),
      audioUrl,
      mimeType,
      Number(durationSec) || 0,
      String(clientTranscript || ''),
    ]
  );
  const take = insRes.rows[0];

  // Ghi nhận item đã có bản thu vào attempt_answers để cập nhật tiến độ làm bài ngay
  await saveAnswer({
    userId,
    attemptId,
    qid: String(itemId),
    answer: { takeId: take.id, takeNo, audioUrl, transcript: clientTranscript || '' },
    clientRev: Date.now(),
    currentIndex,
  });

  // Khởi chạy chấm điểm bất đồng bộ ngay sau khi trả response (vẫn chạy khi sinh viên thoát app)
  const bufferCopy = audioBuffer ? Buffer.from(audioBuffer) : null;
  setImmediate(() => {
    scoreSpeakingTakeInBackground(take.id, bufferCopy, mimeType);
  });

  return {
    id: take.id,
    attemptId: take.attempt_id,
    itemId: take.item_id,
    takeNo: take.take_no,
    audioUrl: take.audio_url,
    scoringStatus: take.scoring_status,
    transcript: take.transcript || '',
    createdAt: take.created_at,
  };
}

/**
 * Quét và chấm lại các speaking_takes còn pending/scoring khi server khởi động lại
 */
async function recoverPendingSpeakingTakes() {
  try {
    const pool = getPool();
    const res = await pool.query(
      `SELECT id FROM speaking_takes
       WHERE scoring_status IN ('pending', 'scoring')
       ORDER BY created_at ASC
       LIMIT 50`
    );
    if (res.rows.length > 0) {
      console.log(`[SpeakingTake] Khôi phục chấm nền cho ${res.rows.length} bản thu đang chờ...`);
      for (const row of res.rows) {
        setImmediate(() => scoreSpeakingTakeInBackground(row.id, null));
      }
    }
  } catch (err) {
    console.warn('[SpeakingTake] Bỏ qua khôi phục pending takes:', err.message);
  }
}

module.exports = {
  expireStaleAttempts,
  startSession,
  getOpenAttempt,
  saveAnswer,
  syncOps,
  abandonSession,
  submitSession,
  uploadSpeakingTake,
  recoverPendingSpeakingTakes,
};
