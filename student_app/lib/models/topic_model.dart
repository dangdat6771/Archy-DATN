import 'exercise_model.dart';

class TopicModel {
  final String id;
  final String title;
  final String slug;
  final String description;
  final int level;
  final int order;
  final bool isDemo;
  final int exerciseCount;
  final List<ExerciseModel> exercises;

  TopicModel({
    required this.id,
    required this.title,
    required this.slug,
    required this.description,
    required this.level,
    required this.order,
    required this.isDemo,
    this.exerciseCount = 0,
    this.exercises = const [],
  });

  factory TopicModel.fromJson(Map<String, dynamic> json) {
    var rawExercises = json['exercises'];
    List<ExerciseModel> parsedExercises = [];
    if (rawExercises is List) {
      parsedExercises = rawExercises
          .whereType<Map<String, dynamic>>()
          .map((e) => ExerciseModel.fromJson(e))
          .toList();
    }

    return TopicModel(
      id: json['id'] ?? json['_id'] ?? '',
      title: json['title'] ?? '',
      slug: json['slug'] ?? '',
      description: json['description'] ?? '',
      level: json['level'] is int ? json['level'] : int.tryParse(json['level']?.toString() ?? '1') ?? 1,
      order: json['order'] is int ? json['order'] : int.tryParse(json['order']?.toString() ?? '0') ?? 0,
      isDemo: json['isDemo'] == true,
      exerciseCount: json['exerciseCount'] is int
          ? json['exerciseCount']
          : parsedExercises.isNotEmpty
              ? parsedExercises.length
              : 0,
      exercises: parsedExercises,
    );
  }
}
