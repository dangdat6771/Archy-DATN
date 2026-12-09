import 'exercise_model.dart';

class LessonModel {
  final String id;
  final String topicId;
  final String title;
  final String? titleVi;
  final String description;
  final String? learningObjectives;
  final String cefrLevel;
  final int order;
  final String? imageUrl;
  final String? audioUrl;
  final String? transcriptEn;
  final String? transcriptVi;
  final int? _exerciseCount;
  final List<ExerciseModel>? _exercises;
  final bool isUnlocked;
  final String? lockReason;

  List<ExerciseModel> get exercises => _exercises ?? const [];
  int get exerciseCount => _exerciseCount ?? exercises.length;

  LessonModel({
    required this.id,
    required this.topicId,
    required this.title,
    this.titleVi,
    this.description = '',
    this.learningObjectives,
    this.cefrLevel = 'A1',
    this.order = 1,
    this.imageUrl,
    this.audioUrl,
    this.transcriptEn,
    this.transcriptVi,
    int? exerciseCount,
    List<ExerciseModel> exercises = const [],
    this.isUnlocked = true,
    this.lockReason,
  })  : _exerciseCount = exerciseCount,
        _exercises = exercises;

  factory LessonModel.fromJson(Map<String, dynamic> json) {
    final rawExercises = json['exercises'];
    final parsedExercises = rawExercises is List
        ? rawExercises
            .whereType<Map<String, dynamic>>()
            .map((e) => ExerciseModel.fromJson(e))
            .toList()
        : <ExerciseModel>[];

    return LessonModel(
      id: json['id']?.toString() ?? '',
      topicId: json['topicId']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      titleVi: json['titleVi']?.toString(),
      description: json['description']?.toString() ?? '',
      learningObjectives: json['learningObjectives']?.toString(),
      cefrLevel: json['cefrLevel']?.toString() ?? 'A1',
      order: (json['order'] as num?)?.toInt() ??
          int.tryParse(json['order']?.toString() ?? '1') ??
          1,
      imageUrl: json['imageUrl']?.toString(),
      audioUrl: json['audioUrl']?.toString(),
      transcriptEn: json['transcriptEn']?.toString(),
      transcriptVi: json['transcriptVi']?.toString(),
      exerciseCount: (json['exerciseCount'] as num?)?.toInt() ??
          parsedExercises.length,
      exercises: parsedExercises,
      isUnlocked: json['isUnlocked'] != false,
      lockReason: json['lockReason']?.toString(),
    );
  }
}
