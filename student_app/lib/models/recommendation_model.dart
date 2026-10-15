class RecommendedExercise {
  final String id;
  final String title;
  final String topicId;
  final String topicTitle;
  final String type;
  final int level;
  final int order;

  RecommendedExercise({
    required this.id,
    required this.title,
    required this.topicId,
    required this.topicTitle,
    required this.type,
    required this.level,
    required this.order,
  });

  factory RecommendedExercise.fromJson(Map<String, dynamic> json) {
    return RecommendedExercise(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Bài luyện tập',
      topicId: json['topicId']?.toString() ?? '',
      topicTitle: json['topicTitle']?.toString() ?? '',
      type: json['type']?.toString() ?? 'listening_mcq',
      level: (json['level'] as num?)?.toInt() ?? 1,
      order: (json['order'] as num?)?.toInt() ?? 1,
    );
  }
}

class RecommendationModel {
  final RecommendedExercise? exercise;
  final String reasonCode;
  final String reasonText;

  RecommendationModel({
    this.exercise,
    required this.reasonCode,
    required this.reasonText,
  });

  factory RecommendationModel.fromJson(Map<String, dynamic> json) {
    return RecommendationModel(
      exercise: json['exercise'] != null
          ? RecommendedExercise.fromJson(json['exercise'] as Map<String, dynamic>)
          : null,
      reasonCode: json['reasonCode']?.toString() ?? 'NO_CONTENT',
      reasonText: json['reasonText']?.toString() ?? '',
    );
  }

  String get badgeLabel {
    switch (reasonCode) {
      case 'START':
        return 'Bắt đầu học';
      case 'REVIEW_TOPIC':
        return 'Củng cố kiến thức';
      case 'LEVEL_UP':
        return 'Thử thách nâng cao';
      case 'CONTINUE':
        return 'Lộ trình tiếp theo';
      case 'PRACTICE_AGAIN':
        return 'Duy trì phản xạ';
      case 'NO_CONTENT':
      default:
        return 'Chưa có bài mới';
    }
  }
}
