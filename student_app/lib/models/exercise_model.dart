import '../core/constants/api_endpoints.dart';

class ExerciseModel {
  final String id;
  final String topicId;
  final String? lessonId;
  final String title;
  final String? titleVi;
  final String type;
  final String instructions;
  final int level;
  final int order;
  final String? audioAssetId;
  final String? audioUrl;
  final String? imageUrl;
  final String? transcript;
  final String? transcriptEn;
  final String? transcriptVi;
  final bool isDemo;
  final List<ExerciseQuestion> questions;
  final SpeakingConfig? speaking;

  ExerciseModel({
    required this.id,
    required this.topicId,
    this.lessonId,
    required this.title,
    this.titleVi,
    required this.type,
    required this.instructions,
    required this.level,
    required this.order,
    this.audioAssetId,
    this.audioUrl,
    this.imageUrl,
    this.transcript,
    this.transcriptEn,
    this.transcriptVi,
    required this.isDemo,
    this.questions = const [],
    this.speaking,
  });

  static String? _resolveMediaUrl(String? rawUrl) {
    if (rawUrl == null || rawUrl.trim().isEmpty) return null;
    var trimmed = rawUrl.trim();
    final r2Match = RegExp(r'r2\.cloudflarestorage\.com/(.+)$').firstMatch(trimmed);
    if (r2Match != null) {
      trimmed = '/api/v1/uploads/file/${r2Match.group(1)}';
    }
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    if (trimmed.startsWith('/api/v1')) {
      final host = ApiEndpoints.baseUrl.replaceFirst(RegExp(r'/api/v1/?$'), '');
      return '$host$trimmed';
    }
    if (trimmed.startsWith('/')) {
      return '${ApiEndpoints.baseUrl}$trimmed';
    }
    return trimmed;
  }

  factory ExerciseModel.fromJson(Map<String, dynamic> json) {
    var rawQuestions = json['questions'];
    List<ExerciseQuestion> parsedQuestions = [];
    if (rawQuestions is List) {
      parsedQuestions = rawQuestions
          .whereType<Map<String, dynamic>>()
          .map((q) => ExerciseQuestion.fromJson(q))
          .toList();
    }

    final rawTranscript = json['transcript']?.toString();
    final rawTranscriptEn = json['transcriptEn']?.toString();
    final rawTranscriptVi = json['transcriptVi']?.toString();

    return ExerciseModel(
      id: json['id'] ?? '',
      topicId: json['topicId']?.toString() ?? '',
      lessonId: json['lessonId']?.toString(),
      title: json['title'] ?? '',
      titleVi: json['titleVi']?.toString(),
      type: json['type'] ?? 'listening_general',
      instructions: json['instructions'] ?? '',
      level: json['level'] is int ? json['level'] : int.tryParse(json['level']?.toString() ?? '1') ?? 1,
      order: json['order'] is int ? json['order'] : int.tryParse(json['order']?.toString() ?? '0') ?? 0,
      audioAssetId: json['audioAssetId']?.toString(),
      audioUrl: _resolveMediaUrl(json['audioUrl']?.toString()),
      imageUrl: _resolveMediaUrl(json['imageUrl']?.toString()),
      transcript: rawTranscript ?? rawTranscriptEn,
      transcriptEn: rawTranscriptEn ?? rawTranscript,
      transcriptVi: rawTranscriptVi,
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

class ExerciseImageOption {
  final String id;
  final String label;
  final String labelVi;
  final String imageUrl;

  const ExerciseImageOption({
    required this.id,
    required this.label,
    this.labelVi = '',
    required this.imageUrl,
  });

  factory ExerciseImageOption.fromDynamic(dynamic raw, int index) {
    final fallbackLetter = String.fromCharCode(65 + index); // A, B, C, D
    if (raw is Map) {
      final id = (raw['id'] ?? fallbackLetter).toString().trim().toUpperCase();
      final label = (raw['label'] ?? raw['en'] ?? raw['text'] ?? 'Option $id').toString().trim();
      final labelVi = (raw['labelVi'] ?? raw['vi'] ?? raw['translation'] ?? '').toString().trim();
      final rawImg = (raw['imageUrl'] ?? raw['image'] ?? raw['url'] ?? '').toString().trim();
      return ExerciseImageOption(
        id: id.isNotEmpty ? id : fallbackLetter,
        label: label,
        labelVi: labelVi,
        imageUrl: ExerciseModel._resolveMediaUrl(rawImg) ?? rawImg,
      );
    }
    final str = raw?.toString().trim() ?? '';
    return ExerciseImageOption(
      id: fallbackLetter,
      label: 'Option $fallbackLetter',
      labelVi: 'Hình $fallbackLetter',
      imageUrl: ExerciseModel._resolveMediaUrl(str) ?? str,
    );
  }
}

class ExerciseQuestion {
  final String qid;
  final String prompt;
  final String? promptVi;
  final String? questionText;
  final String? audioUrl;
  final String? correctOptionId;
  final List<String> options;
  final List<String> optionsVi;
  final List<ExerciseImageOption> imageOptions;
  final List<String> correctAnswers;
  final List<String>? _acceptedVariants;
  final String explanation;

  List<String> get acceptedVariants => _acceptedVariants ?? const [];

  ExerciseQuestion({
    required this.qid,
    required this.prompt,
    this.promptVi,
    this.questionText,
    this.audioUrl,
    this.correctOptionId,
    required this.options,
    this.optionsVi = const [],
    this.imageOptions = const [],
    this.correctAnswers = const [],
    List<String> acceptedVariants = const [],
    this.explanation = '',
  }) : _acceptedVariants = acceptedVariants;

  String getOptionEn(int index) {
    if (index >= 0 && index < options.length) return options[index];
    return '';
  }

  String getOptionVi(int index) {
    if (index >= 0 && index < optionsVi.length && optionsVi[index].isNotEmpty) {
      return optionsVi[index];
    }
    return '';
  }

  factory ExerciseQuestion.fromJson(Map<String, dynamic> json) {
    var rawOptions = json['options'];
    List<String> parsedOptions = [];
    List<String> parsedOptionsVi = [];
    List<ExerciseImageOption> parsedImageOptions = [];
    if (rawOptions is List) {
      for (int i = 0; i < rawOptions.length; i++) {
        final e = rawOptions[i];
        parsedImageOptions.add(ExerciseImageOption.fromDynamic(e, i));
        if (e is Map) {
          parsedOptions.add(
            (e['label'] ?? e['en'] ?? e['text'] ?? e['prompt'] ?? e['id'] ?? e.toString()).toString(),
          );
          parsedOptionsVi.add((e['labelVi'] ?? e['vi'] ?? e['translation'] ?? '').toString());
        } else {
          parsedOptions.add(e.toString());
          parsedOptionsVi.add('');
        }
      }
    }

    var rawCorrect = json['correctAnswers'];
    List<String> parsedCorrect = [];
    if (rawCorrect is List) {
      parsedCorrect = rawCorrect.map((e) => e.toString()).toList();
    } else if (json['correctAnswer'] != null) {
      parsedCorrect = [json['correctAnswer'].toString()];
    }

    final rawCorrectOptId = json['correctOptionId']?.toString().trim().toUpperCase();
    if (rawCorrectOptId != null && rawCorrectOptId.isNotEmpty && !parsedCorrect.contains(rawCorrectOptId)) {
      parsedCorrect.insert(0, rawCorrectOptId);
    }

    var rawVariants = json['acceptedVariants'];
    List<String> parsedVariants = [];
    if (rawVariants is List) {
      parsedVariants = rawVariants
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList();
    } else if (rawVariants is String && rawVariants.trim().isNotEmpty) {
      parsedVariants = rawVariants
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }

    return ExerciseQuestion(
      qid: json['qid']?.toString() ?? json['id']?.toString() ?? '',
      prompt: json['prompt']?.toString() ?? '',
      promptVi: json['promptVi']?.toString(),
      questionText: json['questionText']?.toString(),
      audioUrl: ExerciseModel._resolveMediaUrl(json['audioUrl']?.toString()),
      correctOptionId: rawCorrectOptId,
      options: parsedOptions,
      optionsVi: parsedOptionsVi,
      imageOptions: parsedImageOptions,
      correctAnswers: parsedCorrect,
      acceptedVariants: parsedVariants,
      explanation: json['explanation']?.toString() ?? '',
    );
  }
}

class SpeakingSentence {
  final int sentenceIndex;
  final String text;
  final String translation;
  final String hint;
  final int maxSeconds;

  SpeakingSentence({
    required this.sentenceIndex,
    required this.text,
    this.translation = '',
    this.hint = '',
    this.maxSeconds = 15,
  });

  factory SpeakingSentence.fromJson(Map<String, dynamic> json) {
    return SpeakingSentence(
      sentenceIndex: json['sentenceIndex'] is int ? json['sentenceIndex'] : int.tryParse(json['sentenceIndex']?.toString() ?? '1') ?? 1,
      text: json['text']?.toString() ?? '',
      translation: json['translation']?.toString() ?? '',
      hint: json['hint']?.toString() ?? '',
      maxSeconds: json['maxSeconds'] is int ? json['maxSeconds'] : int.tryParse(json['maxSeconds']?.toString() ?? '15') ?? 15,
    );
  }
}

class RoleplayTurn {
  final int turnIndex;
  final String role;
  final String speaker;
  final String question;
  final String line;
  final String translation;
  final String audioUrl;
  final String englishPrefix;
  final String vietnameseRest;
  final String hint;
  final String suggestedAnswer;
  final List<String> keywords;
  final int maxSeconds;

  RoleplayTurn({
    required this.turnIndex,
    this.role = 'interviewer',
    this.speaker = 'Bên A • Giảng viên',
    this.question = '',
    this.line = '',
    this.translation = '',
    this.audioUrl = '',
    this.englishPrefix = '',
    this.vietnameseRest = '',
    this.hint = '',
    this.suggestedAnswer = '',
    this.keywords = const [],
    this.maxSeconds = 30,
  });

  factory RoleplayTurn.fromJson(Map<String, dynamic> json) {
    List<String> parsedKw = [];
    if (json['keywords'] is List) {
      parsedKw = (json['keywords'] as List).map((k) => k.toString()).where((k) => k.isNotEmpty).toList();
    } else if (json['keywordsText'] is String && (json['keywordsText'] as String).trim().isNotEmpty) {
      parsedKw = (json['keywordsText'] as String)
          .split(',')
          .map((k) => k.trim())
          .where((k) => k.isNotEmpty)
          .toList();
    }
    final suggested = json['suggestedAnswer']?.toString() ?? '';
    String parsedPrefix = json['englishPrefix']?.toString().trim() ?? '';
    String parsedViRest = json['vietnameseRest']?.toString().trim() ?? '';
    final rawHint = json['hint']?.toString().trim() ?? '';

    if (parsedPrefix.isEmpty && suggested.isNotEmpty) {
      final words = suggested.split(RegExp(r'\s+'));
      parsedPrefix = words.take(words.length >= 2 ? 2 : 1).join(' ');
    }
    if (parsedViRest.isEmpty && rawHint.isNotEmpty) {
      final bracketMatch = RegExp(r'\[(.+)\]').firstMatch(rawHint);
      if (bracketMatch != null) {
        parsedViRest = bracketMatch.group(1)?.trim() ?? rawHint;
      } else {
        parsedViRest = rawHint;
      }
    }

    return RoleplayTurn(
      turnIndex: json['turnIndex'] is int ? json['turnIndex'] : int.tryParse(json['turnIndex']?.toString() ?? '1') ?? 1,
      role: json['role']?.toString() ?? 'interviewer',
      speaker: json['speaker']?.toString() ?? 'Bên A • Giảng viên',
      question: json['question']?.toString() ?? json['line']?.toString() ?? '',
      line: json['line']?.toString() ?? json['question']?.toString() ?? '',
      translation: json['translation']?.toString() ?? '',
      audioUrl: json['audioUrl']?.toString() ?? '',
      englishPrefix: parsedPrefix,
      vietnameseRest: parsedViRest,
      hint: rawHint,
      suggestedAnswer: suggested,
      keywords: parsedKw,
      maxSeconds: json['maxSeconds'] is int ? json['maxSeconds'] : int.tryParse(json['maxSeconds']?.toString() ?? '30') ?? 30,
    );
  }
}

class SpeakingConfig {
  final String targetText;
  final int maxSeconds;
  final String? contextVietnamese;
  final String? promptQuestion;
  final String? suggestedAnswer;
  final String? scenario;
  final List<String> keywords;
  final List<String> sentenceFrames;
  final List<SpeakingSentence> sentences;
  final List<RoleplayTurn> roleplayTurns;

  SpeakingConfig({
    required this.targetText,
    required this.maxSeconds,
    this.contextVietnamese,
    this.promptQuestion,
    this.suggestedAnswer,
    this.scenario,
    this.keywords = const [],
    this.sentenceFrames = const [],
    this.sentences = const [],
    this.roleplayTurns = const [],
  });

  factory SpeakingConfig.fromJson(Map<String, dynamic> json) {
    List<SpeakingSentence> parsedSentences = [];
    if (json['sentences'] is List) {
      parsedSentences = (json['sentences'] as List)
          .whereType<Map<String, dynamic>>()
          .map((s) => SpeakingSentence.fromJson(s))
          .toList();
    }

    List<RoleplayTurn> parsedTurns = [];
    if (json['roleplayTurns'] is List) {
      parsedTurns = (json['roleplayTurns'] as List)
          .whereType<Map<String, dynamic>>()
          .map((t) => RoleplayTurn.fromJson(t))
          .toList();
    }

    List<String> parsedKeywords = [];
    if (json['keywords'] is List) {
      parsedKeywords = (json['keywords'] as List).map((k) => k.toString()).toList();
    }

    List<String> parsedFrames = [];
    if (json['sentenceFrames'] is List) {
      parsedFrames = (json['sentenceFrames'] as List)
          .map((f) => f.toString().trim())
          .where((f) => f.isNotEmpty)
          .toList();
    }

    return SpeakingConfig(
      targetText: json['targetText'] ?? '',
      maxSeconds: json['maxSeconds'] is int
          ? json['maxSeconds']
          : int.tryParse(json['maxSeconds']?.toString() ?? '30') ?? 30,
      contextVietnamese: json['contextVietnamese'],
      promptQuestion: json['promptQuestion'],
      suggestedAnswer: json['suggestedAnswer'],
      scenario: json['scenario'],
      keywords: parsedKeywords,
      sentenceFrames: parsedFrames,
      sentences: parsedSentences,
      roleplayTurns: parsedTurns,
    );
  }
}
