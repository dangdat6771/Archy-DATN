const Attempt = require('../attempts/attempt.model');
const Topic = require('../topics/topic.model');
const Exercise = require('../exercises/exercise.model');

// Configuration constants strictly conforming to API.md §6
const LOW_SCORE = 60;
const HIGH_SCORE = 85;
const WINDOW = 10;

/**
 * Determine the next recommended exercise based on student performance
 * Strictly deterministic rule-based algorithm (API.md §6)
 */
async function getNextRecommendation(userId) {
  // 1. Fetch published topics and exercises sorted deterministically
  const publishedTopics = await Topic.find({ status: 'published' })
    .sort({ order: 1, _id: 1 })
    .lean();

  if (publishedTopics.length === 0) {
    return {
      exercise: null,
      reasonCode: 'NO_CONTENT',
      reasonText: 'Chưa có nội dung học tập nào được công bố.',
    };
  }

  const topicMap = new Map();
  const topicOrderMap = new Map();
  publishedTopics.forEach((t, idx) => {
    topicMap.set(t._id.toString(), t);
    topicOrderMap.set(t._id.toString(), idx);
  });

  const publishedTopicIds = publishedTopics.map((t) => t._id);

  const publishedExercises = await Exercise.find({
    topicId: { $in: publishedTopicIds },
    status: 'published',
  })
    .sort({ level: 1, order: 1, _id: 1 })
    .lean();

  if (publishedExercises.length === 0) {
    return {
      exercise: null,
      reasonCode: 'NO_CONTENT',
      reasonText: 'Chưa có nội dung học tập nào được công bố.',
    };
  }

  // Sort exercises deterministically according to (topic.order, exercise.level, exercise.order)
  publishedExercises.sort((a, b) => {
    const topicOrderA = topicOrderMap.get(a.topicId.toString()) ?? 999;
    const topicOrderB = topicOrderMap.get(b.topicId.toString()) ?? 999;
    if (topicOrderA !== topicOrderB) return topicOrderA - topicOrderB;
    if (a.level !== b.level) return a.level - b.level;
    return a.order - b.order;
  });

  // 2. Fetch completed attempts of student
  const completedAttempts = await Attempt.find({
    userId,
    status: 'completed',
  })
    .sort({ submittedAt: -1 })
    .lean();

  const practicedExerciseIds = new Set(
    completedAttempts.map((a) => a.exerciseId.toString())
  );

  // Helper to format exercise response
  const formatExercise = (ex) => ({
    id: ex._id.toString(),
    title: ex.title,
    topicId: ex.topicId.toString(),
    topicTitle: topicMap.get(ex.topicId.toString())?.title || '',
    type: ex.type,
    level: ex.level,
    order: ex.order,
  });

  // --- RULE 1: START (No attempts yet) ---
  if (completedAttempts.length === 0) {
    return {
      exercise: formatExercise(publishedExercises[0]),
      reasonCode: 'START',
      reasonText: 'Bắt đầu hành trình học tập với bài luyện tập đầu tiên.',
    };
  }

  // --- RULE 2: REVIEW_TOPIC ---
  // In last WINDOW listening attempts, topic with average score < LOW_SCORE (60)
  const listeningAttempts = completedAttempts
    .filter((a) => a.skill === 'listening' && typeof a.result?.percent === 'number')
    .slice(0, WINDOW);

  if (listeningAttempts.length > 0) {
    // Group listening attempts by topicId
    const topicScoreMap = new Map();
    for (const att of listeningAttempts) {
      const tid = att.topicId.toString();
      if (!topicScoreMap.has(tid)) {
        topicScoreMap.set(tid, []);
      }
      topicScoreMap.get(tid).push(att);
    }

    // Find topics with average < LOW_SCORE
    const lowTopics = [];
    for (const [tid, atts] of topicScoreMap.entries()) {
      const sum = atts.reduce((acc, a) => acc + (a.result?.percent || 0), 0);
      const avg = Math.round(sum / atts.length);
      if (avg < LOW_SCORE) {
        lowTopics.push({
          topicId: tid,
          avgScore: avg,
          attempts: atts,
          lastSubmittedAt: atts[0].submittedAt,
        });
      }
    }

    if (lowTopics.length > 0) {
      // Pick the lowest score topic (if equal, most recently practiced)
      lowTopics.sort((a, b) => {
        if (a.avgScore !== b.avgScore) return a.avgScore - b.avgScore;
        return new Date(b.lastSubmittedAt) - new Date(a.lastSubmittedAt);
      });

      const targetLowTopic = lowTopics[0];
      const targetTopicObj = topicMap.get(targetLowTopic.topicId);

      // Find highest level of listening exercises student practiced in this topic
      const practicedInTopic = targetLowTopic.attempts;
      const practicedExerciseDetails = publishedExercises.filter((ex) =>
        practicedInTopic.some((att) => att.exerciseId.toString() === ex._id.toString())
      );
      const maxLevelDone = practicedExerciseDetails.reduce(
        (max, ex) => Math.max(max, ex.level || 1),
        1
      );

      // Find unpracticed listening exercise in this topic with level <= maxLevelDone
      const unpracticedListening = publishedExercises.find(
        (ex) =>
          ex.topicId.toString() === targetLowTopic.topicId &&
          ex.type.startsWith('listening_') &&
          ex.level <= maxLevelDone &&
          !practicedExerciseIds.has(ex._id.toString())
      );

      if (unpracticedListening) {
        return {
          exercise: formatExercise(unpracticedListening),
          reasonCode: 'REVIEW_TOPIC',
          reasonText: `Chủ đề "${targetTopicObj?.title || ''}" có điểm nghe trung bình ${targetLowTopic.avgScore}% (dưới ${LOW_SCORE}%). Hãy làm bài này để củng cố kiến thức.`,
        };
      }

      // If all listening exercises in topic are done, pick the least recently practiced listening exercise in topic
      const listeningInTopic = publishedExercises.filter(
        (ex) =>
          ex.topicId.toString() === targetLowTopic.topicId &&
          ex.type.startsWith('listening_')
      );

      if (listeningInTopic.length > 0) {
        // Map exercise to its most recent attempt date
        const exLastAttemptMap = new Map();
        for (const att of completedAttempts) {
          const eid = att.exerciseId.toString();
          if (!exLastAttemptMap.has(eid)) {
            exLastAttemptMap.set(eid, att.submittedAt);
          }
        }

        listeningInTopic.sort((a, b) => {
          const dateA = new Date(exLastAttemptMap.get(a._id.toString()) || 0);
          const dateB = new Date(exLastAttemptMap.get(b._id.toString()) || 0);
          return dateA - dateB; // oldest practiced first
        });

        return {
          exercise: formatExercise(listeningInTopic[0]),
          reasonCode: 'REVIEW_TOPIC',
          reasonText: `Chủ đề "${targetTopicObj?.title || ''}" có điểm nghe trung bình ${targetLowTopic.avgScore}% (dưới ${LOW_SCORE}%). Hãy luyện lại bài này để nâng cao phản xạ.`,
        };
      }
    }
  }

  // --- RULE 3: LEVEL_UP ---
  // Most recent completed attempt has percent >= HIGH_SCORE (85)
  const lastAttempt = completedAttempts[0];
  const lastPercent = lastAttempt.result?.percent ?? 0;

  if (lastPercent >= HIGH_SCORE) {
    const lastExercise = publishedExercises.find(
      (ex) => ex._id.toString() === lastAttempt.exerciseId.toString()
    );
    const currentTopicId = lastAttempt.topicId.toString();
    const currentLevel = lastExercise?.level || 1;

    // Look for unpracticed exercise in the SAME topic with higher level (level = currentLevel + 1)
    const nextLevelExerciseInTopic = publishedExercises.find(
      (ex) =>
        ex.topicId.toString() === currentTopicId &&
        ex.level > currentLevel &&
        !practicedExerciseIds.has(ex._id.toString())
    );

    if (nextLevelExerciseInTopic) {
      return {
        exercise: formatExercise(nextLevelExerciseInTopic),
        reasonCode: 'LEVEL_UP',
        reasonText: `Kết quả bài trước xuất sắc (${lastPercent}%)! Tiếp tục thử thách với bài học cấp độ cao hơn.`,
      };
    }

    // If none in same topic, look for next unpracticed exercise in general deterministic order
    const nextUnpracticed = publishedExercises.find(
      (ex) => !practicedExerciseIds.has(ex._id.toString())
    );

    if (nextUnpracticed) {
      return {
        exercise: formatExercise(nextUnpracticed),
        reasonCode: 'LEVEL_UP',
        reasonText: `Kết quả bài trước xuất sắc (${lastPercent}%)! Khám phá bài học tiếp theo theo lộ trình.`,
      };
    }
  }

  // --- RULE 4: CONTINUE ---
  // Next unpracticed exercise in general order
  const nextGeneralUnpracticed = publishedExercises.find(
    (ex) => !practicedExerciseIds.has(ex._id.toString())
  );

  if (nextGeneralUnpracticed) {
    return {
      exercise: formatExercise(nextGeneralUnpracticed),
      reasonCode: 'CONTINUE',
      reasonText: 'Tiếp tục tiến trình: Khám phá bài học tiếp theo theo lộ trình.',
    };
  }

  // --- RULE 5: PRACTICE_AGAIN ---
  // All exercises practiced: pick least recently practiced exercise
  const exerciseLastAttemptMap = new Map();
  for (const att of completedAttempts) {
    const eid = att.exerciseId.toString();
    if (!exerciseLastAttemptMap.has(eid)) {
      exerciseLastAttemptMap.set(eid, att.submittedAt);
    }
  }

  const allExercisesSortedByOldest = [...publishedExercises].sort((a, b) => {
    const dateA = new Date(exerciseLastAttemptMap.get(a._id.toString()) || 0);
    const dateB = new Date(exerciseLastAttemptMap.get(b._id.toString()) || 0);
    return dateA - dateB;
  });

  return {
    exercise: formatExercise(allExercisesSortedByOldest[0]),
    reasonCode: 'PRACTICE_AGAIN',
    reasonText: 'Bạn đã hoàn thành tất cả các bài học hiện có! Hãy luyện lại bài này để duy trì phản xạ.',
  };
}

module.exports = {
  getNextRecommendation,
  LOW_SCORE,
  HIGH_SCORE,
  WINDOW,
};
