const Attempt = require('../attempts/attempt.model');
const Topic = require('../topics/topic.model');
const Exercise = require('../exercises/exercise.model');

/**
 * Calculate dynamic student progress summary from actual attempts in MongoDB
 * (No hardcoded streak/XP, fully synced with attempt deletions)
 */
async function getProgressSummary(userId) {
  // 1. Get all published topics
  const publishedTopics = await Topic.find({ status: 'published' })
    .sort({ order: 1, _id: 1 })
    .lean();

  const publishedTopicIds = publishedTopics.map((t) => t._id);

  // 2. Count published exercises per topic
  const exercisesPerTopic = await Exercise.aggregate([
    {
      $match: {
        topicId: { $in: publishedTopicIds },
        status: 'published',
      },
    },
    {
      $group: {
        _id: '$topicId',
        count: { $sum: 1 },
      },
    },
  ]);

  const exerciseCountMap = new Map();
  for (const item of exercisesPerTopic) {
    exerciseCountMap.set(String(item._id), item.count);
  }

  // 3. Get all completed attempts of user
  const userAttempts = await Attempt.find({
    userId,
    status: 'completed',
  })
    .sort({ submittedAt: -1 })
    .populate('exerciseId', 'title type')
    .populate('topicId', 'title')
    .lean();

  const totalCompleted = userAttempts.length;

  // 4. Map recent attempts (max 10)
  const recent = userAttempts.slice(0, 10).map((att) => ({
    attemptId: att._id.toString(),
    exerciseId: att.exerciseId?._id ? att.exerciseId._id.toString() : (att.exerciseId ? att.exerciseId.toString() : ''),
    exerciseTitle: att.exerciseId?.title || 'Bài tập',
    topicId: att.topicId?._id ? att.topicId._id.toString() : (att.topicId ? att.topicId.toString() : ''),
    topicTitle: att.topicId?.title || 'Chủ đề',
    type: att.type,
    percent: typeof att.result?.percent === 'number' ? att.result.percent : 0,
    submittedAt: att.submittedAt,
  }));

  // 5. Aggregate progress by topic
  const topicAttemptsMap = new Map();
  for (const att of userAttempts) {
    const tid = String(att.topicId?._id || att.topicId);
    if (!topicAttemptsMap.has(tid)) {
      topicAttemptsMap.set(tid, []);
    }
    topicAttemptsMap.get(tid).push(att);
  }

  const byTopic = publishedTopics.map((topic) => {
    const tid = topic._id.toString();
    const attempts = topicAttemptsMap.get(tid) || [];
    const totalPublishedExercises = exerciseCountMap.get(tid) || 0;

    // Distinct completed exercises
    const distinctExercises = new Set(
      attempts.map((a) => String(a.exerciseId?._id || a.exerciseId))
    );
    const completedExercises = distinctExercises.size;

    // Average percent score
    let averagePercent = 0;
    if (attempts.length > 0) {
      const sum = attempts.reduce((acc, a) => acc + (a.result?.percent || 0), 0);
      averagePercent = Math.round(sum / attempts.length);
    }

    return {
      topicId: tid,
      title: topic.title,
      completedExercises,
      totalPublishedExercises,
      averagePercent,
    };
  });

  return {
    totalCompleted,
    recent,
    byTopic,
  };
}

module.exports = {
  getProgressSummary,
};
