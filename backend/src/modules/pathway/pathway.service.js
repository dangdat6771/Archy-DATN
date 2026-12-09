const { getPool } = require('../../database/connection');
const { AppError } = require('../../middleware/error');

const LISTENING_PASS_PERCENT = 80; // Đạt >= 80% mới qua chặng Nghe
const TEMP_UNLOCK_FAIL_THRESHOLD = 3; // Quá 3 lần chưa đạt -> mở khóa tạm

const TIER_RANK = { practice: 1, almost: 2, clear: 3 };
const TIER_LABELS = {
  clear: 'Rõ',
  almost: 'Gần đúng',
  practice: 'Cần luyện',
};

const STAGE_EXERCISE_PLAN = {
  familiarize: {
    listeningTypes: ['listening_general', 'listening_image_choice'],
    speakingTypes: ['speaking_shadowing'],
    speakingMode: 'slow',
    speakingTag: 'Shadowing 0.75x',
  },
  understand: {
    listeningTypes: ['listening_mcq', 'listening_fill_blank'],
    speakingTypes: ['speaking_shadowing'],
    speakingMode: 'normal',
    speakingTag: 'Shadowing 1.0x',
  },
  apply: {
    listeningTypes: ['listening_word_order'],
    speakingTypes: ['speaking_roleplay'],
    speakingMode: 'roleplay',
    speakingTag: 'Nhập vai A–B',
  },
};

const EXERCISE_TYPE_META = {
  listening_general: { labelVi: 'Tổng quát', emoji: '🎧' },
  listening_image_choice: { labelVi: 'Chọn hình', emoji: '🖼️' },
  listening_mcq: { labelVi: 'Trắc nghiệm', emoji: '✨' },
  listening_fill_blank: { labelVi: 'Điền từ', emoji: '🧲' },
  listening_word_order: { labelVi: 'Sắp xếp từ', emoji: '🧩' },
  speaking_shadowing: { labelVi: 'Shadowing', emoji: '🎙️' },
  speaking_roleplay: { labelVi: 'Nhập vai A–B', emoji: '💬' },
};

function normalizeWords(text) {
  return String(text || '')
    .toLowerCase()
    .replace(/[^a-z0-9\s']/g, ' ')
    .split(/\s+/)
    .map((w) => w.trim())
    .filter(Boolean);
}

/**
 * Chấm điểm Nói theo mức định tính: Rõ / Gần đúng / Cần luyện (không chấm theo %)
 * Ví dụ: câu 6 từ khớp >= 4 từ (~66.7%) -> Gần đúng -> Đạt!
 */
function evaluateSpeakingTier(targetSentence, spokenText) {
  const targetWords = normalizeWords(targetSentence);
  const spokenWords = normalizeWords(spokenText);

  const spokenFreq = new Map();
  for (const w of spokenWords) {
    spokenFreq.set(w, (spokenFreq.get(w) || 0) + 1);
  }

  const matchedWords = [];
  const missedWords = [];
  for (const w of targetWords) {
    const count = spokenFreq.get(w) || 0;
    if (count > 0) {
      matchedWords.push(w);
      spokenFreq.set(w, count - 1);
    } else {
      missedWords.push(w);
    }
  }

  const totalWords = targetWords.length;
  const matchedCount = matchedWords.length;
  const ratio = totalWords > 0 ? matchedCount / totalWords : 0;

  let tier = 'practice';
  if (ratio >= 0.85) {
    tier = 'clear';
  } else if (ratio >= 0.65) {
    tier = 'almost';
  }

  return {
    tier,
    tierLabel: TIER_LABELS[tier],
    passed: tier !== 'practice',
    matchedCount,
    totalWords,
    matchedWords,
    missedWords,
  };
}

function pickHigherTier(a, b) {
  if (!a) return b || null;
  if (!b) return a || null;
  return (TIER_RANK[a] || 0) >= (TIER_RANK[b] || 0) ? a : b;
}

function shuffleArray(arr) {
  const copy = [...arr];
  for (let i = copy.length - 1; i > 0; i--) {
    const j = Math.floor(Math.random() * (i + 1));
    [copy[i], copy[j]] = [copy[j], copy[i]];
  }
  return copy;
}

async function ensureLessonProgressRow(pool, userId, lessonId, isUnlocked = false) {
  await pool.query(
    `INSERT INTO student_pathway_lesson_progress (user_id, lesson_id, is_unlocked)
     VALUES ($1, $2, $3)
     ON CONFLICT (user_id, lesson_id) DO NOTHING`,
    [userId, lessonId, isUnlocked]
  );
}

async function ensureStageProgressRow(pool, userId, lessonId, stageId) {
  await pool.query(
    `INSERT INTO student_pathway_stage_progress (user_id, lesson_id, stage_id)
     VALUES ($1, $2, $3)
     ON CONFLICT (user_id, stage_id) DO NOTHING`,
    [userId, lessonId, stageId]
  );
}

async function unlockNextLesson(pool, userId, topicId, currentOrder, { isTemporary = false } = {}) {
  const nextRes = await pool.query(
    `SELECT id FROM pathway_lessons
     WHERE topic_id = $1 AND status = 'published' AND lesson_order > $2
     ORDER BY lesson_order ASC
     LIMIT 1`,
    [topicId, currentOrder]
  );
  if (nextRes.rows.length === 0) return null;
  const nextLessonId = nextRes.rows[0].id;

  await pool.query(
    `INSERT INTO student_pathway_lesson_progress (user_id, lesson_id, is_unlocked, temp_unlocked)
     VALUES ($1, $2, TRUE, $3)
     ON CONFLICT (user_id, lesson_id) DO UPDATE SET
       is_unlocked = TRUE,
       temp_unlocked = CASE
         WHEN student_pathway_lesson_progress.is_passed THEN student_pathway_lesson_progress.temp_unlocked
         ELSE (student_pathway_lesson_progress.temp_unlocked OR $3)
       END,
       updated_at = NOW()`,
    [userId, nextLessonId, isTemporary]
  );
  return nextLessonId;
}

async function handleFailedAttempt(pool, userId, lesson) {
  await ensureLessonProgressRow(pool, userId, lesson.id, true);
  const res = await pool.query(
    `UPDATE student_pathway_lesson_progress
     SET failed_attempts = failed_attempts + 1,
         updated_at = NOW()
     WHERE user_id = $1 AND lesson_id = $2
     RETURNING failed_attempts, is_passed, needs_review`,
    [userId, lesson.id]
  );

  const row = res.rows[0];
  let tempUnlockedNext = false;
  let nextLessonId = null;

  // Chỉ được phép xét mở khóa tạm bài tiếp theo khi sinh viên đã hoàn thành
  // ít nhất các giai đoạn trước giai đoạn cuối (Giai đoạn 1 & Giai đoạn 2).
  // Tuyệt đối KHÔNG mở khóa bài tiếp theo nếu mới làm sai ở Giai đoạn 1 hoặc 2!
  const stagesCheck = await pool.query(
    `SELECT s.stage_order,
            COALESCE(p.listening_status, 'not_started') AS listening_status,
            COALESCE(p.speaking_status, 'not_started') AS speaking_status
     FROM pathway_stages s
     LEFT JOIN student_pathway_stage_progress p
       ON p.stage_id = s.id AND p.user_id = $1
     WHERE s.lesson_id = $2
     ORDER BY s.stage_order ASC`,
    [userId, lesson.id]
  );
  const stagesList = stagesCheck.rows;
  const priorStages = stagesList.length > 1 ? stagesList.slice(0, -1) : [];
  const allPriorStagesPassed =
    stagesList.length > 0 &&
    priorStages.every(
      (s) => s.listening_status === 'passed' && s.speaking_status === 'passed'
    );

  if (
    row &&
    !row.is_passed &&
    allPriorStagesPassed &&
    row.failed_attempts > TEMP_UNLOCK_FAIL_THRESHOLD
  ) {
    await pool.query(
      `UPDATE student_pathway_lesson_progress
       SET needs_review = TRUE,
           updated_at = NOW()
       WHERE user_id = $1 AND lesson_id = $2`,
      [userId, lesson.id]
    );
    nextLessonId = await unlockNextLesson(pool, userId, lesson.topic_id, lesson.lesson_order, {
      isTemporary: true,
    });
    tempUnlockedNext = true;
  }

  return {
    failedAttempts: row ? row.failed_attempts : 1,
    tempUnlockedNext,
    nextLessonId,
    needsReview: tempUnlockedNext || Boolean(row?.needs_review),
  };
}

async function syncLessonCompletion(pool, userId, lesson) {
  const stagesRes = await pool.query(
    `SELECT s.id,
            COALESCE(p.listening_status, 'not_started') AS listening_status,
            COALESCE(p.listening_best_percent, 0) AS listening_best_percent,
            COALESCE(p.speaking_status, 'not_started') AS speaking_status,
            p.speaking_best_tier
     FROM pathway_stages s
     LEFT JOIN student_pathway_stage_progress p
       ON p.stage_id = s.id AND p.user_id = $1
     WHERE s.lesson_id = $2
     ORDER BY s.stage_order ASC`,
    [userId, lesson.id]
  );

  const stages = stagesRes.rows;
  if (stages.length === 0) return { lessonPassed: false, unlockedNextLessonId: null };

  const allListeningPassed = stages.every((s) => s.listening_status === 'passed');
  const allSpeakingPassed = stages.every((s) => s.speaking_status === 'passed');
  const avgListening = Math.round(
    stages.reduce((acc, s) => acc + Number(s.listening_best_percent || 0), 0) / stages.length
  );

  let bestSpeakingTier = null;
  for (const s of stages) {
    bestSpeakingTier = pickHigherTier(bestSpeakingTier, s.speaking_best_tier);
  }

  const allClear = stages.every((s) => s.speaking_best_tier === 'clear');
  const lessonPassed = allListeningPassed && allSpeakingPassed;
  const stars = lessonPassed ? (avgListening >= 95 && allClear ? 3 : avgListening >= 85 ? 2 : 1) : 0;

  await ensureLessonProgressRow(pool, userId, lesson.id, true);
  await pool.query(
    `UPDATE student_pathway_lesson_progress
     SET listening_best_percent = GREATEST(listening_best_percent, $3),
         listening_passed = (listening_passed OR $4),
         speaking_best_tier = COALESCE($5, speaking_best_tier),
         speaking_passed = (speaking_passed OR $6),
         is_passed = (is_passed OR $7),
         needs_review = CASE WHEN $7 THEN FALSE ELSE needs_review END,
         stars = GREATEST(stars, $8),
         completed_at = CASE WHEN $7 AND completed_at IS NULL THEN NOW() ELSE completed_at END,
         updated_at = NOW()
     WHERE user_id = $1 AND lesson_id = $2`,
    [
      userId,
      lesson.id,
      avgListening,
      allListeningPassed,
      bestSpeakingTier,
      allSpeakingPassed,
      lessonPassed,
      stars,
    ]
  );

  let unlockedNextLessonId = null;
  if (lessonPassed) {
    unlockedNextLessonId = await unlockNextLesson(pool, userId, lesson.topic_id, lesson.lesson_order, {
      isTemporary: false,
    });
  }

  return {
    lessonPassed,
    allListeningPassed,
    allSpeakingPassed,
    unlockedNextLessonId,
  };
}

async function getTopicPathway(userId, topicId) {
  const pool = getPool();

  const topicRes = await pool.query(
    `SELECT id, title, title_vi, description, category, cefr_level
     FROM topics WHERE id = $1 AND status = 'published'`,
    [topicId]
  );
  if (topicRes.rows.length === 0) {
    throw new AppError('Không tìm thấy chủ đề lộ trình.', 404, 'TOPIC_NOT_FOUND');
  }
  const topic = topicRes.rows[0];

  const lessonsRes = await pool.query(
    `SELECT * FROM pathway_lessons
     WHERE topic_id = $1 AND status = 'published'
     ORDER BY lesson_order ASC`,
    [topicId]
  );
  const lessons = lessonsRes.rows;

  if (lessons.length > 0) {
    await ensureLessonProgressRow(pool, userId, lessons[0].id, true);
  }

  const progRes = await pool.query(
    `SELECT * FROM student_pathway_lesson_progress
     WHERE user_id = $1 AND lesson_id = ANY($2::uuid[])`,
    [userId, lessons.map((l) => l.id)]
  );
  const progByLesson = new Map(progRes.rows.map((r) => [r.lesson_id, r]));

  const stagesRes = await pool.query(
    `SELECT s.id, s.lesson_id, s.stage_key, s.stage_order, s.title, s.title_vi,
            COALESCE(sp.listening_status, 'not_started') AS listening_status,
            COALESCE(sp.listening_best_percent, 0) AS listening_best_percent,
            COALESCE(jsonb_array_length(sp.listening_wrong_items_json), 0) AS listening_wrong_count,
            COALESCE(sp.speaking_status, 'not_started') AS speaking_status,
            sp.speaking_best_tier,
            COALESCE(jsonb_array_length(sp.speaking_missed_items_json), 0) AS speaking_missed_count
     FROM pathway_stages s
     LEFT JOIN student_pathway_stage_progress sp
       ON sp.stage_id = s.id AND sp.user_id = $1
     WHERE s.lesson_id = ANY($2::uuid[])
     ORDER BY s.stage_order ASC`,
    [userId, lessons.map((l) => l.id)]
  );

  const stagesByLesson = new Map();
  for (const st of stagesRes.rows) {
    if (!stagesByLesson.has(st.lesson_id)) stagesByLesson.set(st.lesson_id, []);
    stagesByLesson.get(st.lesson_id).push({
      id: st.id,
      stageKey: st.stage_key,
      stageOrder: st.stage_order,
      title: st.title,
      titleVi: st.title_vi,
      listeningStatus: st.listening_status,
      listeningBestPercent: Number(st.listening_best_percent || 0),
      listeningWrongCount: Number(st.listening_wrong_count || 0),
      speakingStatus: st.speaking_status,
      speakingBestTier: st.speaking_best_tier,
      speakingBestTierLabel: st.speaking_best_tier ? TIER_LABELS[st.speaking_best_tier] : null,
      speakingMissedCount: Number(st.speaking_missed_count || 0),
    });
  }

  let completedCount = 0;
  let reviewCount = 0;
  const formattedLessons = lessons.map((l, idx) => {
    const p = progByLesson.get(l.id);
    const isUnlocked = idx === 0 ? true : Boolean(p?.is_unlocked);
    const isPassed = Boolean(p?.is_passed);
    if (isPassed) completedCount++;
    if (p?.needs_review) reviewCount++;

    return {
      id: l.id,
      topicId: l.topic_id,
      lessonOrder: l.lesson_order,
      title: l.title,
      titleVi: l.title_vi,
      description: l.description,
      cefrLevel: l.cefr_level,
      difficultyLabel: l.difficulty_label,
      estimatedMinutes: l.estimated_minutes,
      isUnlocked,
      isPassed,
      tempUnlocked: Boolean(p?.temp_unlocked),
      needsReview: Boolean(p?.needs_review),
      failedAttempts: Number(p?.failed_attempts || 0),
      listeningBestPercent: Number(p?.listening_best_percent || 0),
      listeningPassed: Boolean(p?.listening_passed),
      speakingBestTier: p?.speaking_best_tier || null,
      speakingBestTierLabel: p?.speaking_best_tier ? TIER_LABELS[p.speaking_best_tier] : null,
      speakingPassed: Boolean(p?.speaking_passed),
      challengePassed: Boolean(p?.challenge_passed),
      canChallenge: isUnlocked && !isPassed,
      stars: Number(p?.stars || 0),
      stages: stagesByLesson.get(l.id) || [],
    };
  });

  return {
    topic: {
      id: topic.id,
      title: topic.title,
      titleVi: topic.title_vi,
      description: topic.description,
      category: topic.category,
      cefrLevel: topic.cefr_level,
      coverImageUrl: topic.cover_image_url,
    },
    summary: {
      totalLessons: lessons.length,
      completedLessons: completedCount,
      reviewCount,
    },
    lessons: formattedLessons,
  };
}

async function getLessonDetail(userId, lessonId) {
  const pool = getPool();
  const lessonRes = await pool.query(
    `SELECT l.*, t.title AS topic_title, t.title_vi AS topic_title_vi
     FROM pathway_lessons l
     JOIN topics t ON t.id = l.topic_id
     WHERE l.id = $1 AND l.status = 'published'`,
    [lessonId]
  );
  if (lessonRes.rows.length === 0) {
    throw new AppError('Không tìm thấy bài học.', 404, 'LESSON_NOT_FOUND');
  }
  const lesson = lessonRes.rows[0];

  if (lesson.lesson_order === 1) {
    await ensureLessonProgressRow(pool, userId, lesson.id, true);
  }

  const progRes = await pool.query(
    `SELECT * FROM student_pathway_lesson_progress WHERE user_id = $1 AND lesson_id = $2`,
    [userId, lesson.id]
  );
  const progress = progRes.rows[0];
  const isUnlocked = lesson.lesson_order === 1 || Boolean(progress?.is_unlocked);
  if (!isUnlocked) {
    throw new AppError(
      'Bài học này đang khóa. Hãy hoàn thành bài trước hoặc vượt qua bài Thi vượt.',
      403,
      'LESSON_LOCKED'
    );
  }

  const stagesRes = await pool.query(
    `SELECT s.*,
            sp.listening_status, sp.listening_best_percent, sp.listening_attempts, sp.listening_wrong_items_json,
            sp.speaking_status, sp.speaking_best_tier, sp.speaking_attempts, sp.speaking_missed_items_json,
            sp.remediation_completed
     FROM pathway_stages s
     LEFT JOIN student_pathway_stage_progress sp
       ON sp.stage_id = s.id AND sp.user_id = $1
     WHERE s.lesson_id = $2
     ORDER BY s.stage_order ASC`,
    [userId, lesson.id]
  );

  const exercisesRes = await pool.query(
    `SELECT id, type, title
     FROM exercises
     WHERE topic_id = $1 AND status = 'published'
     ORDER BY sort_order ASC`,
    [lesson.topic_id]
  );
  const topicExercises = exercisesRes.rows;

  const stages = stagesRes.rows.map((s) => {
    const wrongListening = Array.isArray(s.listening_wrong_items_json) ? s.listening_wrong_items_json : [];
    const missedSpeaking = Array.isArray(s.speaking_missed_items_json) ? s.speaking_missed_items_json : [];
    const plan = STAGE_EXERCISE_PLAN[s.stage_key] || STAGE_EXERCISE_PLAN.familiarize;

    const listeningExercises = plan.listeningTypes
      .map((type) => {
        const found = topicExercises.find((e) => e.type === type);
        const meta = EXERCISE_TYPE_META[type] || { labelVi: type, emoji: '🎧' };
        if (!found) return null;
        return {
          id: found.id,
          type: found.type,
          title: found.title,
          labelVi: meta.labelVi,
          emoji: meta.emoji,
          mode: 'standard',
        };
      })
      .filter(Boolean);

    const speakingExercises = plan.speakingTypes
      .map((type) => {
        const found = topicExercises.find((e) => e.type === type);
        const meta = EXERCISE_TYPE_META[type] || { labelVi: type, emoji: '🎙️' };
        if (!found) return null;
        return {
          id: found.id,
          type: found.type,
          title: found.title,
          labelVi: plan.speakingTag || meta.labelVi,
          emoji: meta.emoji,
          mode: plan.speakingMode || 'normal',
        };
      })
      .filter(Boolean);

    return {
      id: s.id,
      stageKey: s.stage_key,
      stageOrder: s.stage_order,
      title: s.title,
      titleVi: s.title_vi,
      description: s.description,
      audioUrl: s.audio_url,
      listeningExercises,
      speakingExercises,
      listeningQuestions: s.listening_questions_json || [],
      speakingSentences: s.speaking_sentences_json || [],
      listeningProgress: {
        status: s.listening_status || 'not_started',
        bestPercent: Number(s.listening_best_percent || 0),
        attempts: Number(s.listening_attempts || 0),
        wrongCount: wrongListening.length,
      },
      speakingProgress: {
        status: s.speaking_status || 'not_started',
        bestTier: s.speaking_best_tier || null,
        bestTierLabel: s.speaking_best_tier ? TIER_LABELS[s.speaking_best_tier] : null,
        attempts: Number(s.speaking_attempts || 0),
        missedCount: missedSpeaking.length,
      },
      hasRemediation: wrongListening.length > 0 || missedSpeaking.length > 0,
      remediationCompleted: Boolean(s.remediation_completed),
    };
  });

  return {
    lesson: {
      id: lesson.id,
      topicId: lesson.topic_id,
      topicTitle: lesson.topic_title,
      topicTitleVi: lesson.topic_title_vi,
      coverImageUrl: lesson.cover_image_url,
      lessonOrder: lesson.lesson_order,
      title: lesson.title,
      titleVi: lesson.title_vi,
      description: lesson.description,
      cefrLevel: lesson.cefr_level,
      difficultyLabel: lesson.difficulty_label,
      estimatedMinutes: lesson.estimated_minutes,
      vocab: lesson.vocab_json || [],
      isUnlocked: true,
      isPassed: Boolean(progress?.is_passed),
      tempUnlocked: Boolean(progress?.temp_unlocked),
      needsReview: Boolean(progress?.needs_review),
      failedAttempts: Number(progress?.failed_attempts || 0),
      canChallenge: !Boolean(progress?.is_passed),
      stars: Number(progress?.stars || 0),
    },
    stages,
  };
}

async function getStageWithLesson(pool, stageId) {
  const res = await pool.query(
    `SELECT s.*, l.topic_id, l.lesson_order, l.title AS lesson_title, l.title_vi AS lesson_title_vi
     FROM pathway_stages s
     JOIN pathway_lessons l ON l.id = s.lesson_id
     WHERE s.id = $1 AND l.status = 'published'`,
    [stageId]
  );
  if (res.rows.length === 0) {
    throw new AppError('Không tìm thấy giai đoạn học tập.', 404, 'STAGE_NOT_FOUND');
  }
  return res.rows[0];
}

async function submitStageListening(userId, stageId, answers = {}) {
  const pool = getPool();
  const stage = await getStageWithLesson(pool, stageId);
  const questions = Array.isArray(stage.listening_questions_json) ? stage.listening_questions_json : [];

  if (questions.length === 0) {
    throw new AppError('Giai đoạn này chưa có câu hỏi nghe.', 400, 'NO_LISTENING_QUESTIONS');
  }

  let correctCount = 0;
  const wrongItems = [];
  const itemResults = [];

  for (const q of questions) {
    const selected = answers[q.id] !== undefined ? Number(answers[q.id]) : -1;
    const isCorrect = selected === Number(q.correctIndex);
    if (isCorrect) {
      correctCount++;
    } else {
      wrongItems.push({
        id: q.id,
        prompt: q.prompt,
        promptVi: q.promptVi || '',
        options: q.options || [],
        selectedIndex: selected,
        correctIndex: Number(q.correctIndex),
        explanation: q.explanation || '',
        errorRule: q.errorRule || 'Nghe lại từ khóa trọng tâm trong câu.',
      });
    }
    itemResults.push({
      id: q.id,
      isCorrect,
      selectedIndex: selected,
      correctIndex: Number(q.correctIndex),
      explanation: q.explanation || '',
    });
  }

  const total = questions.length;
  const percent = Math.round((correctCount * 100) / total);
  const passed = percent >= LISTENING_PASS_PERCENT;

  await ensureLessonProgressRow(pool, userId, stage.lesson_id, true);
  await ensureStageProgressRow(pool, userId, stage.lesson_id, stage.id);

  await pool.query(
    `UPDATE student_pathway_stage_progress
     SET listening_status = CASE
           WHEN $3 THEN 'passed'
           WHEN listening_status = 'passed' THEN 'passed'
           ELSE 'needs_remediation'
         END,
         listening_best_percent = GREATEST(listening_best_percent, $4),
         listening_attempts = listening_attempts + 1,
         listening_wrong_items_json = $5::jsonb,
         remediation_completed = CASE WHEN $3 THEN TRUE ELSE FALSE END,
         updated_at = NOW()
     WHERE user_id = $1 AND stage_id = $2`,
    [userId, stage.id, passed, percent, JSON.stringify(wrongItems)]
  );

  const answeredCount = questions.filter((q) => {
    const val = answers?.[q.id];
    return val !== undefined && val !== null && String(val).trim() !== '';
  }).length;
  const isComplete = total > 0 && answeredCount >= total;

  let failMeta = null;
  if (!passed && isComplete) {
    failMeta = await handleFailedAttempt(pool, userId, {
      id: stage.lesson_id,
      topic_id: stage.topic_id,
      lesson_order: stage.lesson_order,
    });
  }

  const lessonSync = await syncLessonCompletion(pool, userId, {
    id: stage.lesson_id,
    topic_id: stage.topic_id,
    lesson_order: stage.lesson_order,
  });

  return {
    skill: 'listening',
    stageId: stage.id,
    correctCount,
    total,
    percent,
    passThreshold: LISTENING_PASS_PERCENT,
    passed,
    wrongItems,
    itemResults,
    hasRemediation: wrongItems.length > 0,
    failMeta,
    lessonSync,
  };
}

async function submitStageSpeaking(userId, stageId, items = []) {
  const pool = getPool();
  const stage = await getStageWithLesson(pool, stageId);
  const sentences = Array.isArray(stage.speaking_sentences_json) ? stage.speaking_sentences_json : [];

  if (sentences.length === 0) {
    throw new AppError('Giai đoạn này chưa có câu luyện nói.', 400, 'NO_SPEAKING_SENTENCES');
  }

  const inputMap = new Map();
  for (const item of Array.isArray(items) ? items : []) {
    if (item && item.id) {
      inputMap.set(String(item.id), String(item.spokenText || ''));
    }
  }

  const sentenceResults = [];
  const missedItems = [];
  let lowestRank = 3;

  for (const s of sentences) {
    const spokenText = inputMap.get(String(s.id)) || '';
    const evalResult = evaluateSpeakingTier(s.text, spokenText);
    const rank = TIER_RANK[evalResult.tier] || 1;
    if (rank < lowestRank) lowestRank = rank;

    sentenceResults.push({
      id: s.id,
      text: s.text,
      textVi: s.textVi || '',
      spokenText,
      tier: evalResult.tier,
      tierLabel: evalResult.tierLabel,
      passed: evalResult.passed,
      matchedCount: evalResult.matchedCount,
      totalWords: evalResult.totalWords,
      missedWords: evalResult.missedWords,
    });

    if (!evalResult.passed) {
      missedItems.push({
        id: s.id,
        text: s.text,
        textVi: s.textVi || '',
        spokenText,
        tier: evalResult.tier,
        tierLabel: evalResult.tierLabel,
        matchedCount: evalResult.matchedCount,
        totalWords: evalResult.totalWords,
        missedWords: evalResult.missedWords,
      });
    }
  }

  const overallTier = lowestRank === 3 ? 'clear' : lowestRank === 2 ? 'almost' : 'practice';
  const passed = overallTier !== 'practice';

  await ensureLessonProgressRow(pool, userId, stage.lesson_id, true);
  await ensureStageProgressRow(pool, userId, stage.lesson_id, stage.id);

  const curStageRes = await pool.query(
    `SELECT speaking_best_tier FROM student_pathway_stage_progress WHERE user_id = $1 AND stage_id = $2`,
    [userId, stage.id]
  );
  const nextBestTier = pickHigherTier(curStageRes.rows[0]?.speaking_best_tier, overallTier);

  await pool.query(
    `UPDATE student_pathway_stage_progress
     SET speaking_status = CASE
           WHEN $3 THEN 'passed'
           WHEN speaking_status = 'passed' THEN 'passed'
           ELSE 'needs_remediation'
         END,
         speaking_best_tier = $4,
         speaking_attempts = speaking_attempts + 1,
         speaking_missed_items_json = $5::jsonb,
         remediation_completed = CASE WHEN $3 THEN TRUE ELSE FALSE END,
         updated_at = NOW()
     WHERE user_id = $1 AND stage_id = $2`,
    [userId, stage.id, passed, nextBestTier, JSON.stringify(missedItems)]
  );

  const answeredSpeakingCount = sentenceResults.filter(
    (r) => String(r.spokenText || '').trim().length > 0
  ).length;
  const isSpeakingComplete = sentences.length > 0 && answeredSpeakingCount >= sentences.length;

  let failMeta = null;
  if (!passed && isSpeakingComplete) {
    failMeta = await handleFailedAttempt(pool, userId, {
      id: stage.lesson_id,
      topic_id: stage.topic_id,
      lesson_order: stage.lesson_order,
    });
  }

  const lessonSync = await syncLessonCompletion(pool, userId, {
    id: stage.lesson_id,
    topic_id: stage.topic_id,
    lesson_order: stage.lesson_order,
  });

  return {
    skill: 'speaking',
    stageId: stage.id,
    tier: overallTier,
    tierLabel: TIER_LABELS[overallTier],
    passed,
    sentenceResults,
    missedItems,
    hasRemediation: missedItems.length > 0,
    failMeta,
    lessonSync,
  };
}

function normalizeChallengeText(str) {
  return String(str || '')
    .trim()
    .toLowerCase()
    .replace(/\s+/g, ' ');
}

function stripChallengePunct(str) {
  return normalizeChallengeText(String(str || '').replace(/[.,!?;:"'()[\]—–-]+/g, ' '));
}

function hasVietnameseDiacritics(str) {
  return /[àáạảãâầấậẩẫăằắặẳẵèéẹẻẽêềếệểễìíịỉĩòóọỏõôồốộổỗơờớợởỡùúụủũưừứựửữỳýỵỷỹđ]/i.test(
    String(str || '')
  );
}

function buildScrambledWords(sentence) {
  const tokens = String(sentence || '')
    .replace(/[.,!?;:"'()[\]]+/g, '')
    .trim()
    .split(/\s+/)
    .filter(Boolean);
  if (tokens.length <= 1) return tokens;
  let shuffled = shuffleArray(tokens);
  if (shuffled.join(' ') === tokens.join(' ') && tokens.length > 1) {
    shuffled = [...tokens.slice(1), tokens[0]];
  }
  return shuffled;
}

function formatClientListeningQuestion(q, fallbackId) {
  const questionType = q?.questionType || 'listening_mcq';
  const base = {
    id: String(q?.id || fallbackId || ''),
    skill: 'listening',
    questionType,
    stage: q?.stage || 'understand',
    sectionLabel:
      questionType === 'listening_mcq'
        ? 'Nghe trắc nghiệm'
        : questionType === 'listening_fill_blank'
          ? 'Nghe điền từ'
          : 'Nghe sắp xếp câu',
    audioUrl: q?.audioUrl || null,
    prompt: q?.prompt || '',
    promptVi: q?.promptVi || '',
    options: Array.isArray(q?.options) ? q.options : [],
    wordBank: Array.isArray(q?.wordBank) ? q.wordBank : [],
    scrambledWords: Array.isArray(q?.scrambledWords) ? q.scrambledWords : [],
    blankCount: Number(q?.blankCount) || 1,
  };
  return base;
}

function formatClientSpeakingQuestion(q, fallbackId) {
  return {
    id: String(q?.id || fallbackId || ''),
    skill: 'speaking',
    questionType: 'speaking_shadowing',
    stage: q?.stage || 'apply',
    sectionLabel: 'Nói Shadowing',
    audioUrl: q?.audioUrl || null,
    text: q?.text || '',
    textVi: q?.textVi || '',
  };
}

/**
 * Xây dựng bộ đề Thi vượt 4 phần liên tiếp từ Nghe hiểu đến Vận dụng:
 * 1. Nghe trắc nghiệm (listening_mcq)
 * 2. Nghe điền từ còn thiếu (listening_fill_blank)
 * 3. Nghe sắp xếp câu (listening_word_order)
 * 4. Nói Shadowing (speaking_shadowing)
 */
async function buildChallengeGauntlet(pool, lesson, recentQids) {
  const [exRes, stagesRes] = await Promise.all([
    pool.query(
      `SELECT id, type, title, audio_url, questions, speaking_config
       FROM exercises
       WHERE topic_id = $1
         AND status = 'published'
         AND type IN ('listening_mcq', 'listening_fill_blank', 'listening_word_order', 'speaking_shadowing')
       ORDER BY sort_order ASC`,
      [lesson.topic_id]
    ),
    pool.query(
      `SELECT stage_key, audio_url, speaking_sentences_json
       FROM pathway_stages
       WHERE lesson_id = $1
       ORDER BY stage_order ASC`,
      [lesson.id]
    ),
  ]);

  const stageAudio = stagesRes.rows.find((s) => s.audio_url)?.audio_url || null;
  const sortPreferFresh = (items) => {
    const fresh = shuffleArray(items.filter((q) => !recentQids.has(String(q.id))));
    const seen = shuffleArray(items.filter((q) => recentQids.has(String(q.id))));
    return [...fresh, ...seen];
  };

  // Ưu tiên đúng 2 câu giảng viên đã đánh dấu "Dùng thi vượt" trên trang web;
  // chỉ fallback chọn từ ngân hàng nếu bài chưa đánh dấu câu nào.
  const pickChallengeItems = (poolItems, limit = 2) => {
    const lecturerPicked = poolItems.filter((q) => q.includeInChallenge === true);
    if (lecturerPicked.length > 0) {
      return lecturerPicked.slice(0, limit);
    }
    return sortPreferFresh(poolItems).slice(0, limit);
  };

  const bank = Array.isArray(lesson.question_bank_json) ? lesson.question_bank_json : [];
  const vocabWords = (Array.isArray(lesson.vocab_json) ? lesson.vocab_json : [])
    .map((v) => String(v?.word || '').trim())
    .filter(Boolean);

  // --- PHẦN 1: NGHE TRẮC NGHIỆM (listening_mcq) ---
  const mcqPool = [];
  for (const ex of exRes.rows.filter((e) => e.type === 'listening_mcq')) {
    const qs = Array.isArray(ex.questions) ? ex.questions : [];
    qs.forEach((q, idx) => {
      const opts = Array.isArray(q.options) ? q.options.map((o) => String(o)) : [];
      if (opts.length < 2) return;
      const correctAnsList = Array.isArray(q.correctAnswers)
        ? q.correctAnswers.map((a) => String(a))
        : q.correctAnswer != null
          ? [String(q.correctAnswer)]
          : [];
      let correctIndex = Number.isInteger(Number(q.correctIndex)) ? Number(q.correctIndex) : -1;
      if (correctIndex < 0 && correctAnsList.length > 0) {
        const targetNorm = normalizeChallengeText(correctAnsList[0]);
        correctIndex = opts.findIndex((o) => normalizeChallengeText(o) === targetNorm);
      }
      if (correctIndex < 0) correctIndex = 0;

      mcqPool.push({
        id: `mcq_${ex.id.slice(0, 8)}_${q.qid || idx}`,
        skill: 'listening',
        questionType: 'listening_mcq',
        stage: 'understand',
        audioUrl: q.audioUrl || ex.audio_url || stageAudio,
        prompt: q.prompt || q.questionText || '',
        promptVi: q.promptVi || '',
        options: opts,
        correctIndex,
        correctAnswers: correctAnsList.length > 0 ? correctAnsList : [opts[correctIndex]],
        explanation: q.explanation || '',
        includeInChallenge: Boolean(q.includeInChallenge),
      });
    });
  }
  if (mcqPool.length < 2) {
    for (const q of bank.filter((b) => b.skill === 'listening')) {
      const opts = Array.isArray(q.options) ? q.options.map((o) => String(o)) : [];
      if (opts.length < 2) continue;
      mcqPool.push({
        id: String(q.id || `bank_mcq_${mcqPool.length}`),
        skill: 'listening',
        questionType: 'listening_mcq',
        stage: q.stage || 'understand',
        audioUrl: q.audioUrl || stageAudio,
        prompt: q.prompt || '',
        promptVi: q.promptVi || '',
        options: opts,
        correctIndex: Number(q.correctIndex) || 0,
        correctAnswers: [opts[Number(q.correctIndex) || 0] || ''],
        explanation: q.explanation || '',
      });
    }
  }
  const selectedMcq = pickChallengeItems(mcqPool, 2);

  // --- PHẦN 2: NGHE ĐIỀN TỪ CÒN THIẾU (listening_fill_blank) ---
  const fillPool = [];
  const allFillAnswers = [];
  for (const ex of exRes.rows.filter((e) => e.type === 'listening_fill_blank')) {
    const qs = Array.isArray(ex.questions) ? ex.questions : [];
    for (const q of qs) {
      const ans = Array.isArray(q.correctAnswers)
        ? q.correctAnswers.map((a) => String(a).trim()).filter(Boolean)
        : [];
      allFillAnswers.push(...ans);
    }
  }

  for (const ex of exRes.rows.filter((e) => e.type === 'listening_fill_blank')) {
    const qs = Array.isArray(ex.questions) ? ex.questions : [];
    qs.forEach((q, idx) => {
      const prompt = String(q.prompt || q.questionText || '').trim();
      const correctAnswers = Array.isArray(q.correctAnswers)
        ? q.correctAnswers.map((a) => String(a).trim()).filter(Boolean)
        : [];
      if (!prompt || correctAnswers.length === 0) return;

      const blankMatches = prompt.match(/_{2,}|\[\s*blank\s*\]/gi);
      const blankCount = Math.max(blankMatches ? blankMatches.length : 1, correctAnswers.length);

      let wordBank = Array.isArray(q.options) && q.options.length > 0
        ? q.options.map((o) => String(o).trim()).filter(Boolean)
        : [];
      if (wordBank.length === 0) {
        const distractors = shuffleArray(
          [...allFillAnswers, ...vocabWords].filter(
            (w) =>
              w &&
              !correctAnswers.some((c) => normalizeChallengeText(c) === normalizeChallengeText(w))
          )
        ).slice(0, Math.max(3, 6 - correctAnswers.length));
        wordBank = shuffleArray([...new Set([...correctAnswers, ...distractors])]);
      }

      fillPool.push({
        id: `fill_${ex.id.slice(0, 8)}_${q.qid || idx}`,
        skill: 'listening',
        questionType: 'listening_fill_blank',
        stage: 'understand',
        audioUrl: q.audioUrl || ex.audio_url || stageAudio,
        prompt,
        promptVi: q.promptVi || '',
        wordBank,
        blankCount,
        correctAnswers,
        acceptedVariants: Array.isArray(q.acceptedVariants) ? q.acceptedVariants : [],
        explanation: q.explanation || '',
        includeInChallenge: Boolean(q.includeInChallenge),
      });
    });
  }
  const selectedFill = pickChallengeItems(fillPool, 2);

  // --- PHẦN 3: NGHE SẮP XẾP CÂU (listening_word_order) ---
  const orderPool = [];
  for (const ex of exRes.rows.filter((e) => e.type === 'listening_word_order')) {
    const qs = Array.isArray(ex.questions) ? ex.questions : [];
    qs.forEach((q, idx) => {
      const correctAnswers = Array.isArray(q.correctAnswers)
        ? q.correctAnswers.map((a) => String(a).trim()).filter(Boolean)
        : [];
      const targetSentence = (correctAnswers.join(' ') || String(q.prompt || '')).trim();
      if (!targetSentence) return;

      const rawScrambled = Array.isArray(q.options) && q.options.length > 1
        ? shuffleArray(q.options.map((o) => String(o).trim()).filter(Boolean))
        : buildScrambledWords(targetSentence);

      if (rawScrambled.length < 2) return;

      orderPool.push({
        id: `ord_${ex.id.slice(0, 8)}_${q.qid || idx}`,
        skill: 'listening',
        questionType: 'listening_word_order',
        stage: 'apply',
        audioUrl: q.audioUrl || ex.audio_url || stageAudio,
        prompt: 'Nghe và sắp xếp các từ thành câu hoàn chỉnh',
        promptVi: q.promptVi || '',
        scrambledWords: rawScrambled,
        targetSentence,
        correctAnswers: correctAnswers.length > 0 ? correctAnswers : [targetSentence],
        acceptedVariants: Array.isArray(q.acceptedVariants) ? q.acceptedVariants : [],
        explanation: q.explanation || '',
        includeInChallenge: Boolean(q.includeInChallenge),
      });
    });
  }
  const selectedOrder = pickChallengeItems(orderPool, 2);

  // --- PHẦN 4: NÓI SHADOWING (speaking_shadowing) ---
  const speakingPool = [];
  for (const ex of exRes.rows.filter((e) => e.type === 'speaking_shadowing')) {
    const sc = ex.speaking_config || {};
    const sentences = Array.isArray(sc.sentences) ? sc.sentences : [];
    sentences.forEach((s, idx) => {
      const text = String(s?.text || s?.en || '').trim();
      if (!text) return;
      speakingPool.push({
        id: `shd_${ex.id.slice(0, 8)}_${s.sentenceIndex || idx}`,
        skill: 'speaking',
        questionType: 'speaking_shadowing',
        stage: 'apply',
        audioUrl: s.audioUrl || ex.audio_url || stageAudio,
        text,
        textVi: String(s?.translation || s?.vi || s?.textVi || '').trim(),
        includeInChallenge: Boolean(s?.includeInChallenge),
      });
    });
  }
  if (speakingPool.length < 2) {
    for (const q of bank.filter((b) => b.skill === 'speaking')) {
      const text = String(q.text || '').trim();
      if (!text) continue;
      speakingPool.push({
        id: String(q.id || `bank_shd_${speakingPool.length}`),
        skill: 'speaking',
        questionType: 'speaking_shadowing',
        stage: q.stage || 'apply',
        audioUrl: q.audioUrl || stageAudio,
        text,
        textVi: q.textVi || '',
      });
    }
  }
  const selectedSpeaking = pickChallengeItems(speakingPool, 2);

  // Fallback nếu chủ đề chưa có bài word_order: tự tạo 1 câu sắp xếp từ câu nói của bài
  if (selectedOrder.length === 0 && speakingPool.length > 0) {
    const candidate = speakingPool.find((s) => s.text.split(/\s+/).length >= 4) || speakingPool[0];
    if (candidate) {
      selectedOrder.push({
        id: `ord_auto_${candidate.id}`,
        skill: 'listening',
        questionType: 'listening_word_order',
        stage: 'apply',
        audioUrl: candidate.audioUrl || stageAudio,
        prompt: 'Nghe và sắp xếp các từ thành câu hoàn chỉnh',
        promptVi: candidate.textVi || '',
        scrambledWords: buildScrambledWords(candidate.text),
        targetSentence: candidate.text,
        correctAnswers: [candidate.text],
        acceptedVariants: [],
        explanation: '',
      });
    }
  }

  return {
    selectedListening: [...selectedMcq, ...selectedFill, ...selectedOrder],
    selectedSpeaking,
  };
}

/**
 * Thi vượt: chỉ áp dụng cho bài ĐANG MỞ và CHƯA QUA.
 * Chạy liên tiếp 4 phần: Nghe trắc nghiệm -> Nghe điền từ -> Nghe sắp xếp câu -> Nói Shadowing.
 */
async function getChallengeExam(userId, lessonId) {
  const pool = getPool();
  const attemptSessionService = require('../attempts/attempt-session.service');
  const { config } = require('../../config');
  await attemptSessionService.expireStaleAttempts(userId);

  const lessonRes = await pool.query(
    `SELECT * FROM pathway_lessons WHERE id = $1 AND status = 'published'`,
    [lessonId]
  );
  if (lessonRes.rows.length === 0) {
    throw new AppError('Không tìm thấy bài học.', 404, 'LESSON_NOT_FOUND');
  }
  const lesson = lessonRes.rows[0];

  if (lesson.lesson_order === 1) {
    await ensureLessonProgressRow(pool, userId, lesson.id, true);
  }

  const progRes = await pool.query(
    `SELECT * FROM student_pathway_lesson_progress WHERE user_id = $1 AND lesson_id = $2`,
    [userId, lesson.id]
  );
  const progress = progRes.rows[0];
  const isUnlocked = lesson.lesson_order === 1 || Boolean(progress?.is_unlocked);

  if (!isUnlocked) {
    throw new AppError('Bài học đang khóa, không thể nhảy cóc làm bài thi vượt.', 403, 'CHALLENGE_LOCKED');
  }
  if (progress?.is_passed) {
    throw new AppError('Bài học này đã qua rồi, không cần thi vượt.', 400, 'CHALLENGE_ALREADY_PASSED');
  }

  const maxAttempts24h = Math.max(1, Number(config.attempts?.challengeMaxAttempts24h) || 1);
  const countRes = await pool.query(
    `SELECT COUNT(*)::int AS cnt
     FROM attempts
     WHERE user_id = $1
       AND pathway_lesson_id = $2
       AND context = 'challenge'
       AND counts_as_attempt = TRUE
       AND started_at >= NOW() - INTERVAL '24 hours'`,
    [userId, lesson.id]
  );
  const attemptsUsed24h = countRes.rows[0]?.cnt || 0;

  // Nếu đang có lượt thi vượt mở -> trả đúng tập câu hỏi đã phát (chống thoát ra xem trước đề)
  const openRes = await pool.query(
    `SELECT * FROM attempts
     WHERE user_id = $1 AND pathway_lesson_id = $2 AND context = 'challenge' AND status = 'in_progress'
     LIMIT 1`,
    [userId, lesson.id]
  );

  if (openRes.rows.length > 0) {
    const openAttempt = openRes.rows[0];
    const [qRes, aRes] = await Promise.all([
      pool.query(
        `SELECT position, qid, skill, question_snapshot
         FROM attempt_questions
         WHERE attempt_id = $1
         ORDER BY position ASC`,
        [openAttempt.id]
      ),
      pool.query(
        `SELECT qid, answer, client_rev FROM attempt_answers WHERE attempt_id = $1`,
        [openAttempt.id]
      ),
    ]);
    const listeningQuestions = qRes.rows
      .filter((r) => r.skill === 'listening')
      .map((r) => formatClientListeningQuestion(r.question_snapshot, r.qid));
    const speakingQuestions = qRes.rows
      .filter((r) => r.skill === 'speaking')
      .map((r) => formatClientSpeakingQuestion(r.question_snapshot, r.qid));

    return {
      attemptId: openAttempt.id,
      resumable: true,
      attemptsUsed24h,
      maxAttempts24h,
      expiresAt: openAttempt.expires_at,
      lesson: {
        id: lesson.id,
        title: lesson.title,
        titleVi: lesson.title_vi,
        lessonOrder: lesson.lesson_order,
      },
      totalQuestions: listeningQuestions.length + speakingQuestions.length,
      listeningQuestions,
      speakingQuestions,
      answers: aRes.rows.map((a) => ({
        qid: a.qid,
        answer: a.answer,
        clientRev: Number(a.client_rev) || 1,
      })),
    };
  }

  // Chặn lách: đã dùng hết số lượt thi vượt trong 24h
  if (attemptsUsed24h >= maxAttempts24h) {
    const limitMsg =
      maxAttempts24h === 1
        ? 'Bạn đã dùng hết 1 lượt thi vượt hôm nay cho bài này. Hãy học các chặng của bài hoặc thử lại sau 24 giờ nhé!'
        : `Bạn đã dùng hết ${maxAttempts24h} lượt thi vượt cho bài này trong 24 giờ qua. Hãy học các chặng của bài hoặc thử lại sau nhé!`;
    throw new AppError(limitMsg, 429, 'CHALLENGE_RATE_LIMITED');
  }

  // Ưu tiên bốc các câu chưa phát ở lượt gần nhất
  const prevQRes = await pool.query(
    `SELECT DISTINCT aq.qid
     FROM attempt_questions aq
     JOIN attempts a ON a.id = aq.attempt_id
     WHERE a.user_id = $1 AND a.pathway_lesson_id = $2 AND a.context = 'challenge'
       AND a.started_at >= NOW() - INTERVAL '24 hours'`,
    [userId, lesson.id]
  );
  const recentQids = new Set(prevQRes.rows.map((r) => String(r.qid)));

  const { selectedListening, selectedSpeaking } = await buildChallengeGauntlet(pool, lesson, recentQids);
  const totalQuestions = selectedListening.length + selectedSpeaking.length;
  const ttlHours = Math.max(1, Number(config.attempts?.resumeTtlHours) || 24);

  // Tính 1 lượt thi NGAY KHI PHÁT CÂU ĐẦU TIÊN (counts_as_attempt = TRUE) dù sinh viên có thoát hay không
  const attInsert = await pool.query(
    `INSERT INTO attempts (
       user_id, topic_id, pathway_lesson_id, submission_id,
       context, skill, type, status,
       total_items, answered_count, is_complete, counts_as_attempt,
       started_at, last_activity_at, expires_at
     )
     VALUES (
       $1, $2, $3, $4,
       'challenge', 'listening', 'pathway_challenge', 'in_progress',
       $5, 0, FALSE, TRUE,
       NOW(), NOW(), NOW() + ($6::int * INTERVAL '1 hour')
     )
     RETURNING id, expires_at`,
    [
      userId,
      lesson.topic_id,
      lesson.id,
      `chl_${Date.now()}_${Math.random().toString(36).slice(2, 8)}`,
      totalQuestions,
      ttlHours,
    ]
  );
  const newAttemptId = attInsert.rows[0].id;

  // Lưu tập câu đã phát vào attempt_questions
  let pos = 0;
  for (const q of selectedListening) {
    await pool.query(
      `INSERT INTO attempt_questions (attempt_id, position, qid, skill, question_snapshot)
       VALUES ($1, $2, $3, 'listening', $4::jsonb)
       ON CONFLICT DO NOTHING`,
      [newAttemptId, pos++, String(q.id), JSON.stringify(q)]
    );
  }
  for (const q of selectedSpeaking) {
    await pool.query(
      `INSERT INTO attempt_questions (attempt_id, position, qid, skill, question_snapshot)
       VALUES ($1, $2, $3, 'speaking', $4::jsonb)
       ON CONFLICT DO NOTHING`,
      [newAttemptId, pos++, String(q.id), JSON.stringify(q)]
    );
  }

  return {
    attemptId: newAttemptId,
    resumable: false,
    attemptsUsed24h: attemptsUsed24h + 1,
    maxAttempts24h,
    expiresAt: attInsert.rows[0].expires_at,
    lesson: {
      id: lesson.id,
      title: lesson.title,
      titleVi: lesson.title_vi,
      lessonOrder: lesson.lesson_order,
    },
    totalQuestions,
    listeningQuestions: selectedListening.map((q) => formatClientListeningQuestion(q)),
    speakingQuestions: selectedSpeaking.map((q) => formatClientSpeakingQuestion(q)),
    answers: [],
  };
}

async function submitChallengeExam(
  userId,
  lessonId,
  { attemptId = null, listeningAnswers = {}, speakingItems = [] }
) {
  const pool = getPool();
  const sttService = require('../ai/stt.service');

  const lessonRes = await pool.query(
    `SELECT * FROM pathway_lessons WHERE id = $1 AND status = 'published'`,
    [lessonId]
  );
  if (lessonRes.rows.length === 0) {
    throw new AppError('Không tìm thấy bài học.', 404, 'LESSON_NOT_FOUND');
  }
  const lesson = lessonRes.rows[0];

  const progRes = await pool.query(
    `SELECT * FROM student_pathway_lesson_progress WHERE user_id = $1 AND lesson_id = $2`,
    [userId, lesson.id]
  );
  const progress = progRes.rows[0];
  const isUnlocked = lesson.lesson_order === 1 || Boolean(progress?.is_unlocked);
  if (!isUnlocked) {
    throw new AppError('Bài học đang khóa, không thể nộp bài thi vượt.', 403, 'CHALLENGE_LOCKED');
  }
  if (progress?.is_passed) {
    throw new AppError('Bài học này đã hoàn thành trước đó.', 400, 'CHALLENGE_ALREADY_PASSED');
  }

  // Tìm lượt thi vượt đang mở (hoặc theo attemptId) để chấm đúng tập câu trong attempt_questions
  let openAttempt = null;
  if (attemptId) {
    const r = await pool.query(
      `SELECT * FROM attempts WHERE id = $1 AND user_id = $2 AND context = 'challenge'`,
      [attemptId, userId]
    );
    openAttempt = r.rows[0] || null;
  } else {
    const r = await pool.query(
      `SELECT * FROM attempts
       WHERE user_id = $1 AND pathway_lesson_id = $2 AND context = 'challenge' AND status = 'in_progress'
       ORDER BY started_at DESC LIMIT 1`,
      [userId, lesson.id]
    );
    openAttempt = r.rows[0] || null;
  }

  const bank = Array.isArray(lesson.question_bank_json) ? lesson.question_bank_json : [];
  let bankMap = new Map(bank.map((q) => [String(q.id), q]));
  let orderedListening = [];
  let orderedSpeaking = [];

  if (openAttempt) {
    const aqRes = await pool.query(
      `SELECT qid, skill, question_snapshot FROM attempt_questions WHERE attempt_id = $1 ORDER BY position ASC`,
      [openAttempt.id]
    );
    if (aqRes.rows.length > 0) {
      bankMap = new Map(aqRes.rows.map((r) => [String(r.qid), { ...r.question_snapshot, id: r.qid, skill: r.skill }]));
      orderedListening = aqRes.rows
        .filter((r) => r.skill === 'listening')
        .map((r) => ({ ...r.question_snapshot, id: r.qid, skill: 'listening' }));
      orderedSpeaking = aqRes.rows
        .filter((r) => r.skill === 'speaking')
        .map((r) => ({ ...r.question_snapshot, id: r.qid, skill: 'speaking' }));
    }
  }

  const expectedListeningCount = orderedListening.length;
  const expectedSpeakingCount = orderedSpeaking.length;

  // Grade listening answers across 3 types: listening_mcq, listening_fill_blank, listening_word_order
  const sectionStats = {
    mcq: { label: 'Nghe trắc nghiệm', emoji: '🎧', correct: 0, total: 0 },
    fillBlank: { label: 'Nghe điền từ', emoji: '🧲', correct: 0, total: 0 },
    wordOrder: { label: 'Nghe sắp xếp câu', emoji: '🧩', correct: 0, total: 0 },
  };

  const questionsToGrade =
    orderedListening.length > 0
      ? orderedListening
      : Object.keys(listeningAnswers || {})
          .map((qid) => bankMap.get(String(qid)))
          .filter((q) => q && q.skill === 'listening');

  let lCorrect = 0;
  let lAnswered = 0;
  const listeningResults = [];

  for (const q of questionsToGrade) {
    const qid = String(q.id);
    const qType = q.questionType || 'listening_mcq';
    const rawAns = listeningAnswers ? listeningAnswers[qid] : undefined;
    const hasAnswer =
      rawAns !== undefined &&
      rawAns !== null &&
      (typeof rawAns === 'number' ||
        (typeof rawAns === 'string' && rawAns.trim().length > 0) ||
        (Array.isArray(rawAns) && rawAns.some((v) => String(v || '').trim().length > 0)));
    if (hasAnswer) lAnswered++;

    let isCorrect = false;
    let correctDisplay = '';
    let studentDisplay = '';

    if (qType === 'listening_mcq') {
      sectionStats.mcq.total++;
      const selected = typeof rawAns === 'number' ? rawAns : Number(rawAns);
      isCorrect = hasAnswer && !Number.isNaN(selected) && selected === Number(q.correctIndex);
      if (isCorrect) sectionStats.mcq.correct++;
      const opts = Array.isArray(q.options) ? q.options : [];
      correctDisplay = opts[Number(q.correctIndex)] || '';
      studentDisplay = !Number.isNaN(selected) && opts[selected] ? opts[selected] : String(rawAns ?? '');
    } else if (qType === 'listening_fill_blank') {
      sectionStats.fillBlank.total++;
      const correctAnswers = Array.isArray(q.correctAnswers) ? q.correctAnswers : [];
      const acceptedVariants = Array.isArray(q.acceptedVariants) ? q.acceptedVariants : [];
      correctDisplay = correctAnswers.join(', ');

      let studentParts = [];
      if (Array.isArray(rawAns)) {
        studentParts = rawAns.map((v) => normalizeChallengeText(v));
        studentDisplay = rawAns.map((v) => String(v || '').trim()).join(', ');
      } else {
        const str = String(rawAns || '').trim();
        studentDisplay = str;
        studentParts =
          correctAnswers.length > 1
            ? str.split(/[,;/|\n]+/).map((v) => normalizeChallengeText(v)).filter(Boolean)
            : [normalizeChallengeText(str)];
      }

      if (hasAnswer && correctAnswers.length > 1) {
        if (studentParts.length >= correctAnswers.length) {
          isCorrect = correctAnswers.every(
            (ans, idx) => stripChallengePunct(studentParts[idx]) === stripChallengePunct(ans)
          );
        }
      } else if (hasAnswer && correctAnswers.length === 1) {
        const normStudent = stripChallengePunct(studentParts[0] || '');
        const allAccepted = [...correctAnswers, ...acceptedVariants].map(stripChallengePunct);
        isCorrect = normStudent.length > 0 && allAccepted.includes(normStudent);
      }
      if (isCorrect) sectionStats.fillBlank.correct++;
    } else if (qType === 'listening_word_order') {
      sectionStats.wordOrder.total++;
      const targetSentence = String(
        q.targetSentence || (Array.isArray(q.correctAnswers) ? q.correctAnswers.join(' ') : '')
      ).trim();
      correctDisplay = targetSentence;
      const studentJoined = Array.isArray(rawAns)
        ? rawAns.map((v) => String(v || '').trim()).join(' ')
        : String(rawAns || '').trim();
      studentDisplay = studentJoined;

      const normStudent = stripChallengePunct(studentJoined);
      const normTarget = stripChallengePunct(targetSentence);
      const variants = (Array.isArray(q.acceptedVariants) ? q.acceptedVariants : []).map(stripChallengePunct);
      isCorrect =
        normStudent.length > 0 &&
        (normStudent === normTarget || variants.includes(normStudent));
      if (isCorrect) sectionStats.wordOrder.correct++;
    }

    if (isCorrect) lCorrect++;
    listeningResults.push({
      id: qid,
      questionType: qType,
      isCorrect,
      studentAnswer: studentDisplay,
      correctAnswer: correctDisplay,
      explanation: q.explanation || '',
    });
  }

  const listeningTotal = Math.max(expectedListeningCount, listeningResults.length) || 1;
  const listeningPercent = Math.round((lCorrect * 100) / listeningTotal);
  const listeningPassed = listeningResults.length > 0 && listeningPercent >= LISTENING_PASS_PERCENT;

  // Grade speaking shadowing items (real STT when audioBase64 is provided!)
  const speakingMap = new Map(
    (Array.isArray(speakingItems) ? speakingItems : []).map((it) => [String(it.id), it])
  );
  const speakingToGrade =
    orderedSpeaking.length > 0
      ? orderedSpeaking
      : (Array.isArray(speakingItems) ? speakingItems : [])
          .map((it) => bankMap.get(String(it.id)))
          .filter((q) => q && q.skill === 'speaking');

  let lowestRank = 3;
  let speakingAnswered = 0;
  const speakingResults = [];

  for (const q of speakingToGrade) {
    const qid = String(q.id);
    const submitted = speakingMap.get(qid) || {};
    let resolvedTranscript = String(submitted.spokenText || '').trim();
    let sttNote = '';

    if (submitted.audioBase64 && String(submitted.audioBase64).length > 40) {
      speakingAnswered++;
      if (submitted.hasVoice === false) {
        resolvedTranscript = '';
        sttNote = 'Chưa nghe rõ giọng nói từ micro.';
      } else {
        try {
          const sttRes = await sttService.transcribeAudio({
            base64Data: submitted.audioBase64,
            mimeType: submitted.mimeType || 'audio/wav',
          });
          const rawText = String(sttRes?.transcript || '').trim();
          if (
            !rawText ||
            rawText.startsWith('[UNCLEAR]') ||
            rawText.startsWith('[NON_ENGLISH]') ||
            hasVietnameseDiacritics(rawText)
          ) {
            resolvedTranscript = '';
            sttNote = rawText.startsWith('[NON_ENGLISH]') || hasVietnameseDiacritics(rawText)
              ? 'Hệ thống nhận diện giọng nói không phải tiếng Anh.'
              : 'Chưa nhận diện được câu tiếng Anh rõ ràng.';
          } else {
            resolvedTranscript = rawText;
          }
        } catch (err) {
          sttNote = 'Không thể nhận diện âm thanh lúc này.';
        }
      }
    } else if (resolvedTranscript.length > 0) {
      speakingAnswered++;
    }

    const evalRes = evaluateSpeakingTier(q.text, resolvedTranscript);
    if ((TIER_RANK[evalRes.tier] || 1) < lowestRank) lowestRank = TIER_RANK[evalRes.tier] || 1;
    speakingResults.push({
      id: qid,
      text: q.text,
      textVi: q.textVi || '',
      spokenText: resolvedTranscript,
      note: sttNote,
      ...evalRes,
    });
  }

  const speakingPassedCount = speakingResults.filter((s) => s.tier !== 'practice').length;
  const speakingTier =
    speakingResults.length === 0
      ? 'practice'
      : lowestRank === 3
        ? 'clear'
        : lowestRank === 2
          ? 'almost'
          : 'practice';
  const speakingPassed =
    speakingResults.length >= Math.max(1, expectedSpeakingCount) && speakingTier !== 'practice';

  const isComplete =
    lAnswered >= Math.max(1, expectedListeningCount) &&
    speakingAnswered >= Math.max(1, expectedSpeakingCount);

  const challengePassed = listeningPassed && speakingPassed;
  let unlockedNextLessonId = null;
  let failMeta = null;

  await ensureLessonProgressRow(pool, userId, lesson.id, true);

  if (challengePassed) {
    await pool.query(
      `UPDATE student_pathway_lesson_progress
       SET challenge_passed = TRUE,
           is_passed = TRUE,
           listening_passed = TRUE,
           listening_best_percent = GREATEST(listening_best_percent, $3),
           speaking_passed = TRUE,
           speaking_best_tier = $4,
           needs_review = FALSE,
           stars = 3,
           completed_at = COALESCE(completed_at, NOW()),
           updated_at = NOW()
       WHERE user_id = $1 AND lesson_id = $2`,
      [userId, lesson.id, listeningPercent, speakingTier]
    );
    unlockedNextLessonId = await unlockNextLesson(pool, userId, lesson.topic_id, lesson.lesson_order, {
      isTemporary: false,
    });
  } else if (isComplete) {
    // Bộ đếm mở tạm chỉ đếm lượt làm đủ câu (bỏ dở không được tính)
    failMeta = await handleFailedAttempt(pool, userId, lesson);
  }

  const sections = {
    mcq: {
      ...sectionStats.mcq,
      percent:
        sectionStats.mcq.total > 0
          ? Math.round((sectionStats.mcq.correct * 100) / sectionStats.mcq.total)
          : 100,
    },
    fillBlank: {
      ...sectionStats.fillBlank,
      percent:
        sectionStats.fillBlank.total > 0
          ? Math.round((sectionStats.fillBlank.correct * 100) / sectionStats.fillBlank.total)
          : 100,
    },
    wordOrder: {
      ...sectionStats.wordOrder,
      percent:
        sectionStats.wordOrder.total > 0
          ? Math.round((sectionStats.wordOrder.correct * 100) / sectionStats.wordOrder.total)
          : 100,
    },
    shadowing: {
      label: 'Nói Shadowing',
      emoji: '🎙️',
      passedCount: speakingPassedCount,
      total: speakingResults.length,
      tier: speakingTier,
      tierLabel: TIER_LABELS[speakingTier],
      passed: speakingPassed,
    },
  };

  // Đóng lượt thi vượt thành completed
  if (openAttempt && openAttempt.status === 'in_progress') {
    await pool.query(
      `UPDATE attempts
       SET status = 'completed',
           submitted_at = NOW(),
           last_activity_at = NOW(),
           is_complete = $2,
           answered_count = $3,
           result = $4::jsonb
       WHERE id = $1`,
      [
        openAttempt.id,
        isComplete,
        lAnswered + speakingAnswered,
        JSON.stringify({
          correct: lCorrect + speakingPassedCount,
          total: listeningTotal + Math.max(expectedSpeakingCount, speakingResults.length),
          percent: listeningPercent,
          passed: challengePassed,
          sections,
        }),
      ]
    );
  }

  return {
    attemptId: openAttempt?.id || null,
    passed: challengePassed,
    isComplete,
    sections,
    listening: {
      correctCount: lCorrect,
      total: listeningTotal,
      percent: listeningPercent,
      passed: listeningPassed,
      results: listeningResults,
    },
    speaking: {
      tier: speakingTier,
      tierLabel: TIER_LABELS[speakingTier],
      passed: speakingPassed,
      results: speakingResults,
    },
    unlockedNextLessonId,
    failMeta,
  };
}

/**
 * Bài sửa ngắn 3-5 phút tạo từ chính lỗi sai của học viên ở giai đoạn chưa qua
 */
async function getStageRemediation(userId, stageId) {
  const pool = getPool();
  const stage = await getStageWithLesson(pool, stageId);

  const progRes = await pool.query(
    `SELECT * FROM student_pathway_stage_progress WHERE user_id = $1 AND stage_id = $2`,
    [userId, stageId]
  );
  const prog = progRes.rows[0];
  const listeningWrong = Array.isArray(prog?.listening_wrong_items_json)
    ? prog.listening_wrong_items_json
    : [];
  const speakingMissed = Array.isArray(prog?.speaking_missed_items_json)
    ? prog.speaking_missed_items_json
    : [];

  const totalErrors = listeningWrong.length + speakingMissed.length;
  const estimatedMinutes = totalErrors <= 2 ? 3 : totalErrors <= 4 ? 4 : 5;

  return {
    stageId: stage.id,
    stageTitle: stage.title_vi || stage.title,
    lessonTitle: stage.lesson_title_vi || stage.lesson_title,
    audioUrl: stage.audio_url,
    hasErrors: totalErrors > 0,
    estimatedMinutes,
    listeningItems: listeningWrong.map((w) => ({
      id: w.id,
      prompt: w.prompt,
      promptVi: w.promptVi || '',
      options: w.options || [],
      previousSelectedIndex: w.selectedIndex,
      errorRule: w.errorRule || 'Nghe lại từ khóa trọng tâm trong câu.',
    })),
    speakingItems: speakingMissed.map((m) => ({
      id: m.id,
      text: m.text,
      textVi: m.textVi || '',
      previousMissedWords: m.missedWords || [],
      previousTierLabel: m.tierLabel || 'Cần luyện',
    })),
  };
}

async function submitStageRemediation(userId, stageId, { listeningAnswers = {}, speakingItems = [] }) {
  const pool = getPool();
  const stage = await getStageWithLesson(pool, stageId);

  const progRes = await pool.query(
    `SELECT * FROM student_pathway_stage_progress WHERE user_id = $1 AND stage_id = $2`,
    [userId, stageId]
  );
  const prog = progRes.rows[0];
  if (!prog) {
    throw new AppError('Chưa có dữ liệu lỗi để sửa ở giai đoạn này.', 400, 'NO_REMEDIATION_DATA');
  }

  const prevWrongListening = Array.isArray(prog.listening_wrong_items_json)
    ? prog.listening_wrong_items_json
    : [];
  const prevMissedSpeaking = Array.isArray(prog.speaking_missed_items_json)
    ? prog.speaking_missed_items_json
    : [];

  const remainingWrongListening = [];
  let fixedListeningCount = 0;
  for (const item of prevWrongListening) {
    const selected = listeningAnswers[item.id] !== undefined ? Number(listeningAnswers[item.id]) : -1;
    if (selected === Number(item.correctIndex)) {
      fixedListeningCount++;
    } else {
      remainingWrongListening.push({ ...item, selectedIndex: selected });
    }
  }

  const speakingMap = new Map(
    (Array.isArray(speakingItems) ? speakingItems : []).map((x) => [String(x.id), String(x.spokenText || '')])
  );
  const remainingMissedSpeaking = [];
  let fixedSpeakingCount = 0;
  let bestFixedTier = prog.speaking_best_tier;
  const speakingResults = [];

  for (const item of prevMissedSpeaking) {
    const spokenText = speakingMap.get(String(item.id)) || '';
    const evalRes = evaluateSpeakingTier(item.text, spokenText);
    speakingResults.push({ id: item.id, ...evalRes });
    if (evalRes.passed) {
      fixedSpeakingCount++;
      bestFixedTier = pickHigherTier(bestFixedTier, evalRes.tier);
    } else {
      remainingMissedSpeaking.push({
        ...item,
        spokenText,
        tier: evalRes.tier,
        tierLabel: evalRes.tierLabel,
        missedWords: evalRes.missedWords,
      });
    }
  }

  const listeningCleared = remainingWrongListening.length === 0;
  const speakingCleared = remainingMissedSpeaking.length === 0;
  const allCleared = listeningCleared && speakingCleared;

  await pool.query(
    `UPDATE student_pathway_stage_progress
     SET listening_wrong_items_json = $3::jsonb,
         listening_status = CASE WHEN $4 AND prev_or_fixed THEN 'passed' ELSE listening_status END,
         listening_best_percent = CASE WHEN $4 AND listening_best_percent < 85 THEN 85 ELSE listening_best_percent END,
         speaking_missed_items_json = $5::jsonb,
         speaking_status = CASE WHEN $6 AND prev_sp_fixed THEN 'passed' ELSE speaking_status END,
         speaking_best_tier = COALESCE($7, speaking_best_tier),
         remediation_completed = $8,
         updated_at = NOW()
     FROM (
       SELECT (listening_attempts > 0) AS prev_or_fixed, (speaking_attempts > 0) AS prev_sp_fixed
       FROM student_pathway_stage_progress WHERE user_id = $1 AND stage_id = $2
     ) flags
     WHERE user_id = $1 AND stage_id = $2`,
    [
      userId,
      stageId,
      JSON.stringify(remainingWrongListening),
      listeningCleared && prevWrongListening.length > 0,
      JSON.stringify(remainingMissedSpeaking),
      speakingCleared && prevMissedSpeaking.length > 0,
      bestFixedTier,
      allCleared,
    ]
  );

  const lessonSync = await syncLessonCompletion(pool, userId, {
    id: stage.lesson_id,
    topic_id: stage.topic_id,
    lesson_order: stage.lesson_order,
  });

  return {
    allCleared,
    fixedListeningCount,
    remainingListeningCount: remainingWrongListening.length,
    fixedSpeakingCount,
    remainingSpeakingCount: remainingMissedSpeaking.length,
    speakingResults,
    lessonSync,
  };
}

async function getReviewList(userId) {
  const pool = getPool();
  const res = await pool.query(
    `SELECT p.lesson_id, p.failed_attempts, p.listening_best_percent, p.speaking_best_tier,
            p.temp_unlocked, p.needs_review, p.updated_at,
            l.title, l.title_vi, l.lesson_order, l.cefr_level, l.difficulty_label,
            t.id AS topic_id, t.title AS topic_title, t.title_vi AS topic_title_vi
     FROM student_pathway_lesson_progress p
     JOIN pathway_lessons l ON l.id = p.lesson_id
     JOIN topics t ON t.id = l.topic_id
     WHERE p.user_id = $1 AND p.needs_review = TRUE
     ORDER BY p.updated_at DESC`,
    [userId]
  );

  return res.rows.map((r) => ({
    lessonId: r.lesson_id,
    topicId: r.topic_id,
    topicTitle: r.topic_title,
    topicTitleVi: r.topic_title_vi,
    lessonOrder: r.lesson_order,
    title: r.title,
    titleVi: r.title_vi,
    cefrLevel: r.cefr_level,
    difficultyLabel: r.difficulty_label,
    failedAttempts: Number(r.failed_attempts || 0),
    listeningBestPercent: Number(r.listening_best_percent || 0),
    speakingBestTier: r.speaking_best_tier,
    speakingBestTierLabel: r.speaking_best_tier ? TIER_LABELS[r.speaking_best_tier] : null,
    updatedAt: r.updated_at,
  }));
}

async function syncStageExerciseResult(userId, stageId, { skill, percent, tier }) {
  const pool = getPool();
  const stage = await getStageWithLesson(pool, stageId);

  await ensureLessonProgressRow(pool, userId, stage.lesson_id, true);
  await ensureStageProgressRow(pool, userId, stage.lesson_id, stage.id);

  let passed = false;
  let resolvedTier = null;
  let failMeta = null;

  if (skill === 'listening') {
    const pct = Math.max(0, Math.min(100, Math.round(Number(percent || 0))));
    passed = pct >= LISTENING_PASS_PERCENT;
    await pool.query(
      `UPDATE student_pathway_stage_progress
       SET listening_status = CASE
             WHEN $3 THEN 'passed'
             WHEN listening_status = 'passed' THEN 'passed'
             ELSE 'needs_remediation'
           END,
           listening_best_percent = GREATEST(listening_best_percent, $4),
           listening_attempts = listening_attempts + 1,
           updated_at = NOW()
       WHERE user_id = $1 AND stage_id = $2`,
      [userId, stage.id, passed, pct]
    );
  } else {
    // Quy đổi kết quả nói sang 3 mức định tính: Rõ / Gần đúng / Cần luyện (không dùng % làm kết quả)
    if (tier && TIER_RANK[tier]) {
      resolvedTier = tier;
    } else {
      const pct = Number(percent || 0);
      resolvedTier = pct >= 85 ? 'clear' : pct >= 65 ? 'almost' : 'practice';
    }
    passed = resolvedTier !== 'practice';

    const curRes = await pool.query(
      `SELECT speaking_best_tier FROM student_pathway_stage_progress WHERE user_id = $1 AND stage_id = $2`,
      [userId, stage.id]
    );
    const nextBest = pickHigherTier(curRes.rows[0]?.speaking_best_tier, resolvedTier);

    await pool.query(
      `UPDATE student_pathway_stage_progress
       SET speaking_status = CASE
             WHEN $3 THEN 'passed'
             WHEN speaking_status = 'passed' THEN 'passed'
             ELSE 'needs_remediation'
           END,
           speaking_best_tier = $4,
           speaking_attempts = speaking_attempts + 1,
           updated_at = NOW()
       WHERE user_id = $1 AND stage_id = $2`,
      [userId, stage.id, passed, nextBest]
    );
  }

  if (!passed) {
    failMeta = await handleFailedAttempt(pool, userId, {
      id: stage.lesson_id,
      topic_id: stage.topic_id,
      lesson_order: stage.lesson_order,
    });
  }

  const lessonSync = await syncLessonCompletion(pool, userId, {
    id: stage.lesson_id,
    topic_id: stage.topic_id,
    lesson_order: stage.lesson_order,
  });

  return {
    skill,
    stageId: stage.id,
    passed,
    tier: resolvedTier,
    tierLabel: resolvedTier ? TIER_LABELS[resolvedTier] : null,
    failMeta,
    lessonSync,
  };
}

function inferChallengeExerciseType(q) {
  if (!q || typeof q !== 'object') return 'listening_mcq';
  const explicit = String(q.exerciseType || q.type || '').trim();
  if (
    ['listening_mcq', 'listening_fill_blank', 'listening_word_order', 'speaking_shadowing'].includes(
      explicit
    )
  ) {
    return explicit;
  }
  if (q.skill === 'speaking') return 'speaking_shadowing';
  return 'listening_mcq';
}

function summarizeChallengeBank(bank) {
  const safeBank = Array.isArray(bank) ? bank : [];
  const counts = {
    listening_mcq: 0,
    listening_fill_blank: 0,
    listening_word_order: 0,
    speaking_shadowing: 0,
  };
  for (const item of safeBank) {
    const t = inferChallengeExerciseType(item);
    if (counts[t] !== undefined) counts[t]++;
  }
  const listeningCount =
    counts.listening_mcq + counts.listening_fill_blank + counts.listening_word_order;
  const speakingCount = counts.speaking_shadowing;
  const isReady =
    counts.listening_mcq >= 2 &&
    counts.listening_fill_blank >= 2 &&
    counts.listening_word_order >= 2 &&
    counts.speaking_shadowing >= 2;

  return {
    counts,
    listeningCount,
    speakingCount,
    totalQuestions: safeBank.length,
    isReady,
  };
}

async function listTopicsWithChallengeSummaryAdmin() {
  const pool = getPool();
  const topicsRes = await pool.query(
    `SELECT id, sort_order, title, title_vi, category, cefr_level, status
     FROM topics
     ORDER BY sort_order ASC, created_at ASC`
  );
  const lessonsRes = await pool.query(
    `SELECT id, topic_id, lesson_order, title, title_vi, cefr_level, difficulty_label, status, question_bank_json
     FROM pathway_lessons
     ORDER BY lesson_order ASC`
  );

  const lessonsByTopic = new Map();
  for (const l of lessonsRes.rows) {
    const bank = Array.isArray(l.question_bank_json) ? l.question_bank_json : [];
    const summary = summarizeChallengeBank(bank);
    if (!lessonsByTopic.has(l.topic_id)) lessonsByTopic.set(l.topic_id, []);
    lessonsByTopic.get(l.topic_id).push({
      id: l.id,
      topicId: l.topic_id,
      lessonOrder: l.lesson_order,
      title: l.title,
      titleVi: l.title_vi,
      cefrLevel: l.cefr_level,
      difficultyLabel: l.difficulty_label,
      status: l.status,
      counts: summary.counts,
      listeningCount: summary.listeningCount,
      speakingCount: summary.speakingCount,
      totalQuestions: summary.totalQuestions,
      isReady: summary.isReady,
      questionBank: bank.map((item) => ({
        ...item,
        exerciseType: inferChallengeExerciseType(item),
      })),
    });
  }

  return topicsRes.rows.map((t) => {
    const lessons = lessonsByTopic.get(t.id) || [];
    const totalQuestions = lessons.reduce((acc, l) => acc + l.totalQuestions, 0);
    const readyLessons = lessons.filter((l) => l.isReady).length;
    return {
      id: t.id,
      sortOrder: t.sort_order,
      title: t.title,
      titleVi: t.title_vi,
      category: t.category,
      cefrLevel: t.cefr_level,
      status: t.status,
      lessonsCount: lessons.length,
      readyLessons,
      totalQuestions,
      lessons,
    };
  });
}

async function createPathwayLessonAdmin(topicId, payload = {}) {
  const pool = getPool();
  const topicRes = await pool.query(`SELECT id, cefr_level FROM topics WHERE id = $1`, [topicId]);
  if (topicRes.rows.length === 0) {
    throw new AppError('Không tìm thấy chủ đề.', 404, 'TOPIC_NOT_FOUND');
  }

  const maxOrderRes = await pool.query(
    `SELECT COALESCE(MAX(lesson_order), 0) AS max_order FROM pathway_lessons WHERE topic_id = $1`,
    [topicId]
  );
  const nextOrder = Number(maxOrderRes.rows[0]?.max_order || 0) + 1;

  const title = String(payload.title || `Lesson ${nextOrder}`).trim();
  const titleVi = String(payload.titleVi || `Bài ${nextOrder}`).trim();
  const difficultyLabel = String(payload.difficultyLabel || (nextOrder === 1 ? 'Dễ' : nextOrder === 2 ? 'Trung bình' : 'Vận dụng')).trim();
  const cefrLevel = String(payload.cefrLevel || topicRes.rows[0].cefr_level || 'A1').trim();
  const description = String(payload.description || '').trim();

  const insertRes = await pool.query(
    `INSERT INTO pathway_lessons (
       topic_id, lesson_order, title, title_vi, description, cefr_level, difficulty_label, status, question_bank_json
     ) VALUES ($1, $2, $3, $4, $5, $6, $7, 'published', '[]'::jsonb)
     RETURNING *`,
    [topicId, nextOrder, title, titleVi, description, cefrLevel, difficultyLabel]
  );
  const lesson = insertRes.rows[0];

  // Tạo sẵn 3 giai đoạn mặc định (Làm quen, Hiểu, Vận dụng)
  await pool.query(
    `INSERT INTO pathway_stages (lesson_id, stage_key, stage_order, title, title_vi, description)
     VALUES
       ($1, 'familiarize', 1, 'Familiarize', 'Làm quen', 'Nghe tổng quát, chọn hình và Shadowing cơ bản.'),
       ($1, 'understand', 2, 'Understand', 'Hiểu', 'Nghe trắc nghiệm, điền từ và Shadowing tốc độ chuẩn.'),
       ($1, 'apply', 3, 'Apply', 'Vận dụng', 'Nghe sắp xếp từ và đối thoại nhập vai A & B.')
     ON CONFLICT (lesson_id, stage_key) DO NOTHING`,
    [lesson.id]
  );

  return {
    id: lesson.id,
    topicId: lesson.topic_id,
    lessonOrder: lesson.lesson_order,
    title: lesson.title,
    titleVi: lesson.title_vi,
    cefrLevel: lesson.cefr_level,
    difficultyLabel: lesson.difficulty_label,
    status: lesson.status,
    listeningCount: 0,
    speakingCount: 0,
    totalQuestions: 0,
    isReady: false,
    questionBank: [],
  };
}

async function updateLessonChallengeBankAdmin(lessonId, questionBank) {
  const pool = getPool();
  if (!Array.isArray(questionBank)) {
    throw new AppError('Danh sách câu hỏi Thi vượt phải là một mảng.', 400, 'INVALID_QUESTION_BANK');
  }

  const normalized = questionBank.map((item, idx) => {
    const exerciseType = inferChallengeExerciseType(item);
    const skill = exerciseType === 'speaking_shadowing' ? 'speaking' : 'listening';
    const stage = ['familiarize', 'understand', 'apply'].includes(item.stage)
      ? item.stage
      : exerciseType === 'listening_word_order'
        ? 'apply'
        : exerciseType === 'speaking_shadowing'
          ? 'familiarize'
          : 'understand';
    const id = String(item.id || `qb_${Date.now()}_${idx + 1}`).trim();
    const audioUrl = String(item.audioUrl || '').trim();

    if (exerciseType === 'listening_mcq') {
      const options = Array.isArray(item.options)
        ? item.options.map((o) => String(o || '').trim()).slice(0, 4)
        : ['', '', '', ''];
      while (options.length < 4) options.push('');
      const correctIndex = Math.max(0, Math.min(3, Number(item.correctIndex || 0)));
      return {
        id,
        exerciseType: 'listening_mcq',
        skill: 'listening',
        stage,
        audioUrl,
        prompt: String(item.prompt || '').trim(),
        promptVi: String(item.promptVi || '').trim(),
        options,
        correctIndex,
        explanation: String(item.explanation || '').trim(),
      };
    }

    if (exerciseType === 'listening_fill_blank') {
      const variants = Array.isArray(item.acceptedVariants)
        ? item.acceptedVariants.map((v) => String(v || '').trim()).filter(Boolean)
        : String(item.acceptedVariants || '')
            .split(',')
            .map((v) => v.trim())
            .filter(Boolean);
      return {
        id,
        exerciseType: 'listening_fill_blank',
        skill: 'listening',
        stage,
        audioUrl,
        prompt: String(item.prompt || '').trim(),
        promptVi: String(item.promptVi || '').trim(),
        answer: String(item.answer || '').trim(),
        acceptedVariants: variants,
        explanation: String(item.explanation || '').trim(),
      };
    }

    if (exerciseType === 'listening_word_order') {
      const sentence = String(item.sentence || item.prompt || '').trim();
      const words = sentence.split(/\s+/).filter(Boolean);
      return {
        id,
        exerciseType: 'listening_word_order',
        skill: 'listening',
        stage,
        audioUrl,
        sentence,
        translation: String(item.translation || item.promptVi || '').trim(),
        words,
      };
    }

    return {
      id,
      exerciseType: 'speaking_shadowing',
      skill: 'speaking',
      stage,
      audioUrl,
      text: String(item.text || '').trim(),
      textVi: String(item.textVi || '').trim(),
      hint: String(item.hint || '').trim(),
    };
  });

  const res = await pool.query(
    `UPDATE pathway_lessons
     SET question_bank_json = $2::jsonb,
         updated_at = NOW()
     WHERE id = $1
     RETURNING id, topic_id, lesson_order, title, title_vi, cefr_level, difficulty_label, status, question_bank_json`,
    [lessonId, JSON.stringify(normalized)]
  );

  if (res.rows.length === 0) {
    throw new AppError('Không tìm thấy bài học lộ trình.', 404, 'LESSON_NOT_FOUND');
  }

  const l = res.rows[0];
  const bank = Array.isArray(l.question_bank_json) ? l.question_bank_json : [];
  const summary = summarizeChallengeBank(bank);

  return {
    id: l.id,
    topicId: l.topic_id,
    lessonOrder: l.lesson_order,
    title: l.title,
    titleVi: l.title_vi,
    cefrLevel: l.cefr_level,
    difficultyLabel: l.difficulty_label,
    status: l.status,
    counts: summary.counts,
    listeningCount: summary.listeningCount,
    speakingCount: summary.speakingCount,
    totalQuestions: summary.totalQuestions,
    isReady: summary.isReady,
    questionBank: bank,
  };
}

async function syncExerciseAttemptToPathway({ userId, topicId, exerciseType, skill, percent }) {
  if (!userId || !topicId) return null;
  const pool = getPool();

  // Tìm bài học đang mở gần nhất của chủ đề (hoặc bài 1 nếu chưa khởi tạo)
  const lessonsRes = await pool.query(
    `SELECT l.id, l.lesson_order, COALESCE(p.is_unlocked, FALSE) AS is_unlocked, COALESCE(p.is_passed, FALSE) AS is_passed
     FROM pathway_lessons l
     LEFT JOIN student_pathway_lesson_progress p
       ON p.lesson_id = l.id AND p.user_id = $1
     WHERE l.topic_id = $2 AND l.status = 'published'
     ORDER BY l.lesson_order ASC`,
    [userId, topicId]
  );
  if (lessonsRes.rows.length === 0) return null;

  const targetLesson =
    lessonsRes.rows.find((l) => (l.lesson_order === 1 || l.is_unlocked) && !l.is_passed) ||
    lessonsRes.rows.find((l) => l.lesson_order === 1 || l.is_unlocked) ||
    lessonsRes.rows[0];

  const stagesRes = await pool.query(
    `SELECT s.id, s.stage_key,
            COALESCE(sp.listening_status, 'not_started') AS listening_status,
            COALESCE(sp.speaking_status, 'not_started') AS speaking_status
     FROM pathway_stages s
     LEFT JOIN student_pathway_stage_progress sp
       ON sp.stage_id = s.id AND sp.user_id = $1
     WHERE s.lesson_id = $2
     ORDER BY s.stage_order ASC`,
    [userId, targetLesson.id]
  );
  if (stagesRes.rows.length === 0) return null;

  let targetStageKey = 'familiarize';
  const normType = String(exerciseType || '').toLowerCase();
  if (skill === 'listening') {
    if (normType === 'listening_mcq' || normType === 'listening_fill_blank') {
      targetStageKey = 'understand';
    } else if (normType === 'listening_word_order') {
      targetStageKey = 'apply';
    } else {
      targetStageKey = 'familiarize';
    }
  } else {
    if (normType === 'speaking_roleplay') {
      targetStageKey = 'apply';
    } else {
      const fam = stagesRes.rows.find((s) => s.stage_key === 'familiarize');
      targetStageKey = fam && fam.speaking_status === 'passed' ? 'understand' : 'familiarize';
    }
  }

  const stage =
    stagesRes.rows.find((s) => s.stage_key === targetStageKey) || stagesRes.rows[0];

  return syncStageExerciseResult(userId, stage.id, {
    skill: skill === 'speaking' ? 'speaking' : 'listening',
    percent: Number(percent || 0),
  });
}

module.exports = {
  evaluateSpeakingTier,
  getTopicPathway,
  getLessonDetail,
  submitStageListening,
  submitStageSpeaking,
  syncStageExerciseResult,
  syncExerciseAttemptToPathway,
  getChallengeExam,
  submitChallengeExam,
  getStageRemediation,
  submitStageRemediation,
  getReviewList,
  listTopicsWithChallengeSummaryAdmin,
  createPathwayLessonAdmin,
  updateLessonChallengeBankAdmin,
};
