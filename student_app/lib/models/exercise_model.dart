class ExerciseModel {
  final String id;
  final String topicId;
  final String title;
  final String type;
  final String instructions;
  final int level;
  final int order;
  final String? audioAssetId;
  final bool isDemo;
  final List<ExerciseQuestion> questions;
  final SpeakingConfig? speaking;

  ExerciseModel({
    required this.id,
    required this.topicId,
    required this.title,
    required this.type,
    required this.instructions,
    required this.level,
    required this.order,
    this.audioAssetId,
    required this.isDemo,
    this.questions = const [],
    this.speaking,
  });

  factory ExerciseModel.fromJson(Map<String, dynamic> json) {
    var rawQuestions = json['questions'];
    List<ExerciseQuestion> parsedQuestions = [];
    if (rawQuestions is List) {
      parsedQuestions = rawQuestions
          .whereType<Map<String, dynamic>>()
          .map((q) => ExerciseQuestion.fromJson(q))
          .toList();
    }

    return ExerciseModel(
      id: json['id'] ?? json['_id'] ?? '',
      topicId: json['topicId'] ?? '',
      title: json['title'] ?? '',
      type: json['type'] ?? 'listening_mcq',
      instructions: json['instructions'] ?? '',
      level: json['level'] is int ? json['level'] : int.tryParse(json['level']?.toString() ?? '1') ?? 1,
      order: json['order'] is int ? json['order'] : int.tryParse(json['order']?.toString() ?? '0') ?? 0,
      audioAssetId: json['audioAssetId'],
      isDemo: json['isDemo'] == true,
      questions: parsedQuestions,
      speaking: json['speaking'] is Map<String, dynamic>
          ? SpeakingConfig.fromJson(json['speaking'])
          : null,
    );
  }

  bool get isListening => type.startsWith('listening_');
  bool get isSpeaking => type.startsWith('speaking_');
}

class ExerciseQuestion {
  final String prompt;
  final List<String> options;

  ExerciseQuestion({
    required this.prompt,
    required this.options,
  });

  factory ExerciseQuestion.fromJson(Map<String, dynamic> json) {
    var rawOptions = json['options'];
    List<String> parsedOptions = [];
    if (rawOptions is List) {
      parsedOptions = rawOptions.map((e) => e.toString()).toList();
    }

    return ExerciseQuestion(
      prompt: json['prompt'] ?? '',
      options: parsedOptions,
    );
  }
}

class SpeakingConfig {
  final String targetText;
  final int maxSeconds;
  final String? contextVietnamese;

  SpeakingConfig({
    required this.targetText,
    required this.maxSeconds,
    this.contextVietnamese,
  });

  factory SpeakingConfig.fromJson(Map<String, dynamic> json) {
    return SpeakingConfig(
      targetText: json['targetText'] ?? '',
      maxSeconds: json['maxSeconds'] is int
          ? json['maxSeconds']
          : int.tryParse(json['maxSeconds']?.toString() ?? '30') ?? 30,
      contextVietnamese: json['contextVietnamese'],
    );
  }
}
