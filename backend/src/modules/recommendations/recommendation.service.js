const { repositories } = require('../../database/repositories');

const LOW_SCORE = 60;
const HIGH_SCORE = 80;
const WINDOW = 5;

async function getNextRecommendation(userId) {
  const [attempts, publishedTopics, publishedExercises] = await Promise.all([
    repositories.attempts.listForRecommendation(userId),
    repositories.topics.listPublished(),
    repositories.exercises.listPublished(),
  ]);

  const practiceExercises = publishedExercises.filter((e) => e.category === 'practice');
  const poolExercises = practiceExercises.length > 0 ? practiceExercises : publishedExercises;

  if (poolExercises.length === 0) {
    return {
      recommendation: null,
      reason: 'Hiện chưa có bài học nào được công bố.',
    };
  }

  // Nếu có bài làm gần đây dưới 60%, gợi ý luyện lại bài đó
  const recentLow = attempts.slice(0, WINDOW).find((a) => (Number(a.result?.percent) || 0) < LOW_SCORE);
  if (recentLow) {
    const ex = poolExercises.find((e) => String(e.id) === String(recentLow.exerciseId));
    if (ex) {
      const topic = publishedTopics.find((t) => String(t.id) === String(ex.topicId));
      return {
        exercise: ex,
        topic: topic || null,
        reason: `Bạn đạt ${recentLow.result?.percent || 0}% ở bài này gần đây — hãy nghe và luyện lại để nắm chắc ý chính nhé!`,
        type: 'retry_low_score',
      };
    }
  }

  // Gợi ý bài chưa hoàn thành đầu tiên
  const completedIds = new Set(attempts.map((a) => String(a.exerciseId)));
  const nextUnfinished = poolExercises.find((e) => !completedIds.has(String(e.id))) || poolExercises[0];
  const topic = publishedTopics.find((t) => String(t.id) === String(nextUnfinished.topicId));

  return {
    exercise: nextUnfinished,
    topic: topic || null,
    reason: topic
      ? `Bắt đầu chủ đề "${topic.titleVi || topic.title}" với bài Nghe hiểu tổng quát.`
      : 'Bài học đề xuất tiếp theo trong lộ trình của bạn.',
    type: 'next_in_roadmap',
  };
}

module.exports = {
  getNextRecommendation,
  LOW_SCORE,
  HIGH_SCORE,
  WINDOW,
};
