const { getPool } = require('../../database/connection');
const { repositories } = require('../../database/repositories');
const { AppError } = require('../../middleware/error');
const r2Service = require('../uploads/r2.service');
const sttService = require('../ai/stt.service');
const governanceService = require('../governance/governance.service');

/**
 * Sinh viên nộp bài Nói theo tình huống cho Giảng viên Khoa Ngoại ngữ chấm
 */
async function submitSituational({
  userId,
  exerciseId,
  audioBase64,
  mimeType = 'audio/wav',
  durationSec = 0,
  hasVoice = true,
}) {
  if (!exerciseId) {
    throw new AppError('Thiếu mã bài tập (exerciseId)', 400, 'VALIDATION_ERROR');
  }

  const dur = Math.max(0, Math.round(Number(durationSec) || 0));
  if (dur < 3) {
    throw new AppError(
      'Bài ghi âm quá ngắn (dưới 3 giây). Hãy trình bày rõ ràng hơn trước khi nộp cho giảng viên nhé!',
      400,
      'AUDIO_TOO_SHORT'
    );
  }

  if (hasVoice === false || hasVoice === 'false') {
    throw new AppError(
      'Micro không thu được giọng nói. Hãy kiểm tra lại Micro và thu âm lại nhé!',
      400,
      'NO_VOICE_DETECTED'
    );
  }

  if (!audioBase64 || typeof audioBase64 !== 'string' || audioBase64.trim().length < 100) {
    throw new AppError('Thiếu dữ liệu âm thanh ghi âm để nộp bài', 400, 'AUDIO_EMPTY');
  }

  const exercise = await repositories.exercises.findById(exerciseId);
  if (!exercise) {
    throw new AppError('Không tìm thấy bài tập nói theo tình huống', 404, 'EXERCISE_NOT_FOUND');
  }

  // 1. Giải mã & upload file ghi âm thật lên Cloudflare R2
  const cleanB64 = audioBase64.replace(/^data:audio\/[a-z0-9.+-]+;base64,/i, '');
  const audioBuffer = Buffer.from(cleanB64, 'base64');
  if (audioBuffer.length < 200) {
    throw new AppError('Dữ liệu file âm thanh không hợp lệ', 400, 'AUDIO_INVALID');
  }

  const safeMime = mimeType || 'audio/wav';
  const ext = safeMime.includes('mp4') || safeMime.includes('m4a')
    ? 'm4a'
    : safeMime.includes('mpeg') || safeMime.includes('mp3')
      ? 'mp3'
      : 'wav';

  let audioUrl = '';
  let audioKey = '';
  if (r2Service.isR2Configured()) {
    const upRes = await r2Service.uploadFileToR2(
      {
        originalname: `situational_${userId}_${Date.now()}.${ext}`,
        mimetype: safeMime,
        size: audioBuffer.length,
        buffer: audioBuffer,
      },
      { userId, purpose: 'student_speaking_situational' }
    );
    audioUrl = upRes.url || `/api/v1/uploads/file/${upRes.key}`;
    audioKey = upRes.key || '';
  } else {
    throw new AppError('Hệ thống lưu trữ âm thanh (R2) chưa được cấu hình', 503, 'STORAGE_NOT_CONFIGURED');
  }

  // 2. Gỡ băng tự động (Auto-STT) để hỗ trợ Giảng viên đọc nhanh khi chấm (không tự chấm thay giảng viên)
  let autoTranscript = '';
  try {
    const sttRes = await sttService.transcribeAudio({
      audioBuffer,
      mimeType: safeMime,
    });
    if (sttRes && sttRes.transcript) {
      autoTranscript = String(sttRes.transcript).trim();
    }
  } catch (err) {
    console.warn('[Situational] Auto-STT bỏ qua do lỗi:', err.message);
  }

  // 3. Tự nhận diện các từ khóa Kiến trúc mục tiêu xuất hiện trong bản gỡ băng
  const targetKeywords = Array.isArray(exercise.speaking?.keywords)
    ? exercise.speaking.keywords.map((k) => String(k || '').trim()).filter(Boolean)
    : [];
  const lowerTx = autoTranscript.toLowerCase();
  const detectedKeywords = targetKeywords.filter((kw) =>
    lowerTx.includes(kw.toLowerCase())
  );

  // 4. Lưu vào bảng situational_submissions ở trạng thái pending_grade
  const pool = getPool();
  const insRes = await pool.query(
    `INSERT INTO situational_submissions
       (user_id, exercise_id, topic_id, lesson_id, audio_url, audio_key, duration_sec, auto_transcript, detected_keywords, status)
     VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9::jsonb, 'pending_grade')
     RETURNING *`,
    [
      userId,
      exercise.id,
      exercise.topicId || null,
      exercise.lessonId || null,
      audioUrl,
      audioKey,
      dur,
      autoTranscript,
      JSON.stringify(detectedKeywords),
    ]
  );

  return formatSubmissionRow(insRes.rows[0]);
}

/**
 * Sinh viên xem danh sách bài nộp Nói theo tình huống của chính mình (lọc theo exerciseId nếu có)
 */
async function listMySubmissions({ userId, exerciseId = null }) {
  const pool = getPool();
  const params = [userId];
  let where = 's.user_id = $1';
  if (exerciseId) {
    params.push(exerciseId);
    where += ` AND s.exercise_id = $${params.length}`;
  }

  const res = await pool.query(
    `SELECT s.*,
            e.title AS exercise_title,
            e.title_vi AS exercise_title_vi,
            g.display_name AS grader_name,
            g.email AS grader_email
     FROM situational_submissions s
     LEFT JOIN exercises e ON e.id = s.exercise_id
     LEFT JOIN users g ON g.id = s.graded_by
     WHERE ${where}
     ORDER BY s.created_at DESC
     LIMIT 30`,
    params
  );

  return res.rows.map(formatSubmissionRow);
}

/**
 * Khoa Ngoại ngữ (lecturer) xem danh sách bài nộp cần chấm / đã chấm
 */
async function listSubmissionsForLecturer({ status = '', topicId = '', page = 1, limit = 30 } = {}) {
  const pool = getPool();
  const p = Math.max(1, parseInt(page, 10) || 1);
  const l = Math.min(100, Math.max(1, parseInt(limit, 10) || 30));
  const offset = (p - 1) * l;

  const conds = [];
  const params = [];
  if (status && ['pending_grade', 'graded'].includes(status)) {
    params.push(status);
    conds.push(`s.status = $${params.length}`);
  }
  if (topicId) {
    params.push(topicId);
    conds.push(`s.topic_id = $${params.length}`);
  }
  const where = conds.length ? `WHERE ${conds.join(' AND ')}` : '';

  const [countRes, pendingRes, dataRes] = await Promise.all([
    pool.query(`SELECT COUNT(*)::int AS cnt FROM situational_submissions s ${where}`, params),
    pool.query(`SELECT COUNT(*)::int AS cnt FROM situational_submissions WHERE status = 'pending_grade'`),
    pool.query(
      `SELECT s.*,
              u.display_name AS student_name,
              u.email AS student_email,
              e.title AS exercise_title,
              e.title_vi AS exercise_title_vi,
              e.speaking_config AS exercise_speaking,
              t.title AS topic_title,
              l.title AS lesson_title,
              g.display_name AS grader_name
       FROM situational_submissions s
       LEFT JOIN users u ON u.id = s.user_id
       LEFT JOIN exercises e ON e.id = s.exercise_id
       LEFT JOIN topics t ON t.id = s.topic_id
       LEFT JOIN lessons l ON l.id = s.lesson_id
       LEFT JOIN users g ON g.id = s.graded_by
       ${where}
       ORDER BY
         CASE WHEN s.status = 'pending_grade' THEN 0 ELSE 1 END ASC,
         s.created_at DESC
       LIMIT $${params.length + 1} OFFSET $${params.length + 2}`,
      [...params, l, offset]
    ),
  ]);

  const total = countRes.rows[0]?.cnt || 0;
  return {
    items: dataRes.rows.map(formatSubmissionRow),
    pendingCount: pendingRes.rows[0]?.cnt || 0,
    pagination: {
      total,
      page: p,
      limit: l,
      totalPages: Math.ceil(total / l) || 1,
    },
  };
}

/**
 * Khoa Ngoại ngữ chấm điểm theo Rubric 4 tiêu chí & gửi nhận xét cho sinh viên
 */
async function gradeSubmission({
  submissionId,
  actor,
  rubric = {},
  lecturerFeedback = '',
  ipAddress = '',
}) {
  const pool = getPool();
  const findRes = await pool.query(
    `SELECT * FROM situational_submissions WHERE id = $1 LIMIT 1`,
    [submissionId]
  );
  const sub = findRes.rows[0];
  if (!sub) {
    throw new AppError('Không tìm thấy bài nộp cần chấm', 404, 'SUBMISSION_NOT_FOUND');
  }

  const clamp = (v) => Math.max(0, Math.min(100, Math.round(Number(v) || 0)));
  const cleanRubric = {
    content: clamp(rubric.content ?? 75),
    vocab: clamp(rubric.vocab ?? 75),
    grammar: clamp(rubric.grammar ?? 75),
    pronunciation: clamp(rubric.pronunciation ?? 75),
  };

  // Trọng số chuẩn: Nội dung 30% · Từ vựng 25% · Ngữ pháp 20% · Phát âm 25%
  const overallScore = Math.round(
    cleanRubric.content * 0.3 +
      cleanRubric.vocab * 0.25 +
      cleanRubric.grammar * 0.2 +
      cleanRubric.pronunciation * 0.25
  );
  const passed = overallScore >= 60;
  const cleanFeedback = String(lecturerFeedback || '').trim();

  // Ghi nhận vào bảng attempts để đồng bộ tiến độ & lịch sử luyện tập của sinh viên
  let attemptId = sub.attempt_id || null;
  try {
    if (!attemptId) {
      const attempt = await repositories.attempts.create({
        userId: sub.user_id,
        exerciseId: sub.exercise_id,
        topicId: sub.topic_id,
        skill: 'speaking',
        type: 'speaking_situational',
        submissionId: `sub_sit_${sub.id}`,
        status: 'completed',
        audioUrl: sub.audio_url,
        result: {
          correctCount: passed ? 1 : 0,
          totalQuestions: 1,
          percent: overallScore,
        },
        speaking: {
          sttProvider: 'lecturer_graded',
          sttStatus: 'done',
          transcript: sub.auto_transcript || '',
          similarity: {
            matchedWords: 0,
            totalWords: 0,
            percent: overallScore,
            missingWords: [],
          },
          matchedKeywords: Array.isArray(sub.detected_keywords) ? sub.detected_keywords : [],
          percent: overallScore,
          rubric: cleanRubric,
          feedbackStatus: 'done',
          feedbackText: cleanFeedback || 'Giảng viên đã chấm điểm bài nói tình huống của bạn.',
          audioUrl: sub.audio_url,
          durationSec: sub.duration_sec || 0,
        },
      });
      attemptId = attempt?.id || null;
    } else {
      await pool.query(
        `UPDATE attempts
         SET result = jsonb_set(COALESCE(result, '{}'::jsonb), '{percent}', to_jsonb($2::int)),
             speaking = COALESCE(speaking, '{}'::jsonb) || $3::jsonb,
             updated_at = NOW()
         WHERE id = $1`,
        [
          attemptId,
          overallScore,
          JSON.stringify({
            percent: overallScore,
            rubric: cleanRubric,
            feedbackText: cleanFeedback,
          }),
        ]
      );
    }
  } catch (err) {
    console.warn('[Situational] Không thể đồng bộ bảng attempts:', err.message);
  }

  const updRes = await pool.query(
    `UPDATE situational_submissions
     SET status = 'graded',
         rubric = $2::jsonb,
         overall_score = $3,
         passed = $4,
         lecturer_feedback = $5,
         graded_by = $6,
         graded_at = NOW(),
         attempt_id = COALESCE($7, attempt_id),
         updated_at = NOW()
     WHERE id = $1
     RETURNING *`,
    [
      submissionId,
      JSON.stringify(cleanRubric),
      overallScore,
      passed,
      cleanFeedback,
      actor.id,
      attemptId,
    ]
  );

  await governanceService.logAudit({
    actor,
    action: 'speaking.grade',
    resourceType: 'situational_submission',
    resourceId: submissionId,
    summary: `Chấm bài Nói theo tình huống đạt ${overallScore}% (${passed ? 'Đạt' : 'Cần luyện thêm'})`,
    metadata: { rubric: cleanRubric, overallScore, passed },
    ipAddress,
  });

  return formatSubmissionRow({
    ...updRes.rows[0],
    grader_name: actor.displayName || actor.email,
  });
}

function formatSubmissionRow(r) {
  if (!r) return null;
  const speaking = r.exercise_speaking && typeof r.exercise_speaking === 'object'
    ? r.exercise_speaking
    : {};
  return {
    id: r.id,
    userId: r.user_id,
    exerciseId: r.exercise_id,
    topicId: r.topic_id,
    lessonId: r.lesson_id,
    attemptId: r.attempt_id || null,
    studentName: r.student_name || '',
    studentEmail: r.student_email || '',
    exerciseTitle: r.exercise_title || '',
    exerciseTitleVi: r.exercise_title_vi || '',
    topicTitle: r.topic_title || '',
    lessonTitle: r.lesson_title || '',
    scenario: speaking.scenario || speaking.promptQuestion || '',
    scenarioVi: speaking.contextVietnamese || '',
    targetKeywords: Array.isArray(speaking.keywords) ? speaking.keywords : [],
    audioUrl: r.audio_url || '',
    durationSec: Number(r.duration_sec) || 0,
    autoTranscript: r.auto_transcript || '',
    detectedKeywords: Array.isArray(r.detected_keywords) ? r.detected_keywords : [],
    status: r.status || 'pending_grade',
    rubric: r.rubric && typeof r.rubric === 'object' ? r.rubric : {},
    overallScore: r.overall_score != null ? Number(r.overall_score) : null,
    passed: Boolean(r.passed),
    lecturerFeedback: r.lecturer_feedback || '',
    gradedBy: r.graded_by || null,
    graderName: r.grader_name || '',
    gradedAt: r.graded_at || null,
    createdAt: r.created_at,
    updatedAt: r.updated_at,
  };
}

module.exports = {
  submitSituational,
  listMySubmissions,
  listSubmissionsForLecturer,
  gradeSubmission,
};
