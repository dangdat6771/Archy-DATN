const { repositories } = require('../../database/repositories');

function formatDateKey(dateObj) {
  const y = dateObj.getFullYear();
  const m = String(dateObj.getMonth() + 1).padStart(2, '0');
  const d = String(dateObj.getDate()).padStart(2, '0');
  return `${y}-${m}-${d}`;
}

function buildWeeklyActivity(attempts) {
  const now = new Date();
  const dayOfWeek = (now.getDay() + 6) % 7; // Monday = 0, ..., Sunday = 6
  const monday = new Date(now.getFullYear(), now.getMonth(), now.getDate() - dayOfWeek);
  const todayKey = formatDateKey(now);
  const dayLabels = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];

  const countsByDate = {};
  for (const a of attempts) {
    if (!a.submittedAt) continue;
    const dt = new Date(a.submittedAt);
    if (Number.isNaN(dt.getTime())) continue;
    const key = formatDateKey(dt);
    countsByDate[key] = (countsByDate[key] || 0) + 1;
  }

  let weeklyCompleted = 0;
  const weeklyActivity = dayLabels.map((label, idx) => {
    const dt = new Date(monday.getFullYear(), monday.getMonth(), monday.getDate() + idx);
    const fullDate = formatDateKey(dt);
    const completedCount = countsByDate[fullDate] || 0;
    weeklyCompleted += completedCount;
    return {
      dayLabel: label,
      fullDate,
      isDone: completedCount > 0,
      isToday: fullDate === todayKey,
      completedCount,
    };
  });

  return { weeklyCompleted, weeklyActivity };
}

function mapRecentAttempt(a) {
  const percent = Number(a.result?.percent) || 0;
  return {
    id: a.id,
    attemptId: a.id,
    exerciseId: a.exerciseId,
    exerciseTitle: a.exerciseTitle || 'Bài luyện tập',
    topicId: a.topicId,
    topicTitle: a.topicTitle || 'Chủ đề',
    skill: a.skill || (String(a.type || '').startsWith('speaking') ? 'speaking' : 'listening'),
    type: a.type || 'listening_general',
    percent,
    correct: Number(a.result?.correct) || 0,
    total: Number(a.result?.total) || 0,
    transcript: a.transcript || '',
    audioUrl: a.audioUrl || a.result?.audioUrl || null,
    submittedAt: a.submittedAt,
  };
}

async function getProgressSummary(userId) {
  const [attempts, publishedTopics, publishedExercises] = await Promise.all([
    repositories.attempts.listForProgress(userId),
    repositories.topics.listPublished(),
    repositories.exercises.listPublished(),
  ]);

  const practiceExercises = publishedExercises.filter((e) => e.category === 'practice');
  const effectiveExercises = practiceExercises.length > 0 ? practiceExercises : publishedExercises;

  const completedExerciseIds = new Set(attempts.map((a) => String(a.exerciseId)));
  const totalScore = attempts.reduce((acc, a) => acc + (Number(a.result?.percent) || 0), 0);
  const averagePercent = attempts.length > 0 ? Math.round(totalScore / attempts.length) : 0;

  const listeningAttempts = attempts.filter(
    (a) => a.skill === 'listening' || String(a.type || '').startsWith('listening')
  );
  const speakingAttempts = attempts.filter(
    (a) => a.skill === 'speaking' || String(a.type || '').startsWith('speaking')
  );

  const listeningAvg = listeningAttempts.length > 0
    ? Math.round(
        listeningAttempts.reduce((acc, a) => acc + (Number(a.result?.percent) || 0), 0) /
          listeningAttempts.length
      )
    : 0;
  const speakingAvg = speakingAttempts.length > 0
    ? Math.round(
        speakingAttempts.reduce((acc, a) => acc + (Number(a.result?.percent) || 0), 0) /
          speakingAttempts.length
      )
    : 0;

  const byTopic = publishedTopics.map((topic) => {
    const topicExs = effectiveExercises.filter((e) => String(e.topicId) === String(topic.id));
    const topicAttempts = attempts.filter((a) => String(a.topicId) === String(topic.id));
    const completedInTopic = new Set(topicAttempts.map((a) => String(a.exerciseId))).size;
    const topicAvg = topicAttempts.length > 0
      ? Math.round(
          topicAttempts.reduce((acc, a) => acc + (Number(a.result?.percent) || 0), 0) /
            topicAttempts.length
        )
      : 0;

    return {
      topicId: topic.id,
      title: topic.title,
      titleVi: topic.titleVi || '',
      order: topic.order || 1,
      cefrLevel: topic.cefrLevel || 'A1',
      totalExercises: topicExs.length,
      totalPublishedExercises: topicExs.length,
      completedExercises: completedInTopic,
      attemptsCount: topicAttempts.length,
      averagePercent: topicAvg,
    };
  });

  const { weeklyCompleted, weeklyActivity } = buildWeeklyActivity(attempts);
  const recent = attempts.slice(0, 30).map(mapRecentAttempt);

  // Breakdown theo từng dạng bài tập (8 phương pháp)
  const methodTypes = [
    'listening_general',
    'listening_mcq',
    'listening_fill_blank',
    'listening_word_order',
    'listening_image_choice',
    'speaking_shadowing',
    'speaking_roleplay',
    'speaking_situational',
  ];
  const byMethod = methodTypes.map((mType) => {
    const mAttempts = attempts.filter((a) => a.type === mType);
    const mAvg = mAttempts.length > 0
      ? Math.round(
          mAttempts.reduce((acc, a) => acc + (Number(a.result?.percent) || 0), 0) /
            mAttempts.length
        )
      : 0;
    return {
      type: mType,
      attempts: mAttempts.length,
      completedExercises: new Set(mAttempts.map((a) => String(a.exerciseId))).size,
      averagePercent: mAvg,
    };
  });

  const listeningExercises = effectiveExercises.filter(
    (e) => e.skill === 'listening' || String(e.type || '').startsWith('listening_')
  );
  const speakingExercises = effectiveExercises.filter(
    (e) => e.skill === 'speaking' || String(e.type || '').startsWith('speaking_')
  );
  const totalListeningPublished = listeningExercises.length;
  const totalSpeakingPublished = speakingExercises.length;
  const listeningMethodCount = new Set(
    listeningExercises.map((e) => String(e.type || '').trim()).filter(Boolean)
  ).size;
  const speakingMethodCount = new Set(
    speakingExercises.map((e) => String(e.type || '').trim()).filter(Boolean)
  ).size;

  return {
    totalCompleted: completedExerciseIds.size,
    totalAttempts: attempts.length,
    totalPublishedExercises: effectiveExercises.length,
    averagePercent,
    weeklyCompleted,
    weeklyActivity,
    overall: {
      totalAttempts: attempts.length,
      completedExercises: completedExerciseIds.size,
      totalPublishedExercises: effectiveExercises.length,
      averagePercent,
    },
    bySkill: {
      listening: {
        attempts: listeningAttempts.length,
        completedExercises: new Set(listeningAttempts.map((a) => String(a.exerciseId))).size,
        totalExercises: totalListeningPublished,
        methodCount: listeningMethodCount,
        averagePercent: listeningAvg,
      },
      speaking: {
        attempts: speakingAttempts.length,
        completedExercises: new Set(speakingAttempts.map((a) => String(a.exerciseId))).size,
        totalExercises: totalSpeakingPublished,
        methodCount: speakingMethodCount,
        averagePercent: speakingAvg,
      },
    },
    byMethod,
    byTopic,
    recent,
    recentAttempts: recent,
  };
}

module.exports = {
  getProgressSummary,
};
