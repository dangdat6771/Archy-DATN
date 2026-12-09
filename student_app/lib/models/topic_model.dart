import 'exercise_model.dart';
import 'lesson_model.dart';

class TopicModel {
  final String id;
  final String title;
  final String? titleVi;
  final String slug;
  final String description;
  final String category;
  final String cefrLevel;
  final String? imageUrl;
  final String? learningObjectives;
  final int? _level;
  final int? _order;
  final bool isDemo;
  final int? _lessonCount;
  final int? _exerciseCount;
  final List<LessonModel>? _lessons;
  final List<ExerciseModel> exercises;

  int get level => _level ?? 1;
  int get order => _order ?? 1;
  List<LessonModel> get lessons => _lessons ?? const [];
  int get lessonCount => _lessonCount ?? lessons.length;
  int get exerciseCount => _exerciseCount ?? exercises.length;

  TopicModel({
    required this.id,
    required this.title,
    this.titleVi,
    required this.slug,
    required this.description,
    this.category = 'daily_communication',
    this.cefrLevel = 'A1',
    this.imageUrl,
    this.learningObjectives,
    required int level,
    required int order,
    required this.isDemo,
    int? lessonCount,
    int exerciseCount = 0,
    List<LessonModel> lessons = const [],
    this.exercises = const [],
  })  : _level = level,
        _order = order,
        _lessonCount = lessonCount,
        _exerciseCount = exerciseCount,
        _lessons = lessons;

  String get categoryName {
    switch (category) {
      case 'university_life':
        return 'Môi trường đại học';
      case 'architecture_intro':
        return 'Kiến trúc nhập môn';
      case 'daily_communication':
      default:
        return 'Giao tiếp cơ bản';
    }
  }

  factory TopicModel.fromJson(Map<String, dynamic> json) {
    var rawExercises = json['exercises'];
    List<ExerciseModel> parsedExercises = [];
    if (rawExercises is List) {
      parsedExercises = rawExercises
          .whereType<Map<String, dynamic>>()
          .map((e) => ExerciseModel.fromJson(e))
          .toList();
    }

    var rawLessons = json['lessons'];
    List<LessonModel> parsedLessons = [];
    if (rawLessons is List) {
      parsedLessons = rawLessons
          .whereType<Map<String, dynamic>>()
          .map((l) => LessonModel.fromJson(l))
          .toList();
    }

    return TopicModel(
      id: json['id'] ?? '',
      title: json['title'] ?? '',
      titleVi: json['titleVi']?.toString(),
      slug: json['slug'] ?? '',
      description: json['description'] ?? '',
      category: json['category']?.toString() ?? 'daily_communication',
      cefrLevel: json['cefrLevel']?.toString() ?? (json['level'] == 2 ? 'A2' : (json['level'] == 3 ? 'B1' : 'A1')),
      imageUrl: json['imageUrl']?.toString(),
      learningObjectives: json['learningObjectives']?.toString(),
      level: (json['level'] as num?)?.toInt() ?? int.tryParse(json['level']?.toString() ?? '1') ?? 1,
      order: (json['order'] as num?)?.toInt() ?? int.tryParse(json['order']?.toString() ?? '0') ?? 0,
      isDemo: json['isDemo'] == true,
      lessonCount: (json['lessonCount'] as num?)?.toInt() ?? parsedLessons.length,
      exerciseCount: (json['exerciseCount'] as num?)?.toInt() ??
          (parsedExercises.isNotEmpty ? parsedExercises.length : 0),
      lessons: parsedLessons,
      exercises: parsedExercises,
    );
  }
}
