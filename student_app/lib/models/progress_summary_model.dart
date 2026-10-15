class RecentAttemptItem {
  final String attemptId;
  final String exerciseId;
  final String exerciseTitle;
  final String topicId;
  final String topicTitle;
  final String type;
  final int percent;
  final DateTime? submittedAt;

  RecentAttemptItem({
    required this.attemptId,
    required this.exerciseId,
    required this.exerciseTitle,
    required this.topicId,
    required this.topicTitle,
    required this.type,
    required this.percent,
    this.submittedAt,
  });

  factory RecentAttemptItem.fromJson(Map<String, dynamic> json) {
    DateTime? parsedDate;
    if (json['submittedAt'] != null) {
      parsedDate = DateTime.tryParse(json['submittedAt'].toString());
    }

    return RecentAttemptItem(
      attemptId: json['attemptId']?.toString() ?? '',
      exerciseId: json['exerciseId']?.toString() ?? '',
      exerciseTitle: json['exerciseTitle']?.toString() ?? 'Bài tập',
      topicId: json['topicId']?.toString() ?? '',
      topicTitle: json['topicTitle']?.toString() ?? 'Chủ đề',
      type: json['type']?.toString() ?? 'listening_mcq',
      percent: (json['percent'] as num?)?.toInt() ?? 0,
      submittedAt: parsedDate,
    );
  }
}

class TopicProgressItem {
  final String topicId;
  final String title;
  final int completedExercises;
  final int totalPublishedExercises;
  final int averagePercent;

  TopicProgressItem({
    required this.topicId,
    required this.title,
    required this.completedExercises,
    required this.totalPublishedExercises,
    required this.averagePercent,
  });

  factory TopicProgressItem.fromJson(Map<String, dynamic> json) {
    return TopicProgressItem(
      topicId: json['topicId']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      completedExercises: (json['completedExercises'] as num?)?.toInt() ?? 0,
      totalPublishedExercises: (json['totalPublishedExercises'] as num?)?.toInt() ?? 0,
      averagePercent: (json['averagePercent'] as num?)?.toInt() ?? 0,
    );
  }

  double get completionRatio {
    if (totalPublishedExercises == 0) return 0.0;
    return (completedExercises / totalPublishedExercises).clamp(0.0, 1.0);
  }
}

class ProgressSummaryModel {
  final int totalCompleted;
  final List<RecentAttemptItem> recent;
  final List<TopicProgressItem> byTopic;

  ProgressSummaryModel({
    required this.totalCompleted,
    required this.recent,
    required this.byTopic,
  });

  factory ProgressSummaryModel.fromJson(Map<String, dynamic> json) {
    final recentList = (json['recent'] as List<dynamic>?)
            ?.map((e) => RecentAttemptItem.fromJson(e as Map<String, dynamic>))
            .toList() ??
        [];

    final byTopicList = (json['byTopic'] as List<dynamic>?)
            ?.map((e) => TopicProgressItem.fromJson(e as Map<String, dynamic>))
            .toList() ??
        [];

    return ProgressSummaryModel(
      totalCompleted: (json['totalCompleted'] as num?)?.toInt() ?? 0,
      recent: recentList,
      byTopic: byTopicList,
    );
  }

  int get overallAveragePercent {
    if (recent.isEmpty) return 0;
    final sum = recent.fold<int>(0, (acc, item) => acc + item.percent);
    return (sum / recent.length).round();
  }
}
