class AttemptModel {
  final String id;
  final String exerciseId;
  final String topicId;
  final String skill;
  final String type;
  final String submissionId;
  final String status;
  final AttemptResult result;
  final List<AttemptItemResult> itemResults;
  final AttemptSpeakingResult? speaking;
  final String? audioUrl;
  final DateTime submittedAt;

  AttemptModel({
    required this.id,
    required this.exerciseId,
    required this.topicId,
    required this.skill,
    required this.type,
    required this.submissionId,
    required this.status,
    required this.result,
    required this.itemResults,
    this.speaking,
    this.audioUrl,
    required this.submittedAt,
  });

  int get score => (speaking?.percent) ?? (result.percent);
  int get percent => score;
  bool get passed => score >= 60;

  factory AttemptModel.fromJson(Map<String, dynamic> rawJson) {
    final json = (rawJson['attempt'] is Map<String, dynamic>)
        ? rawJson['attempt'] as Map<String, dynamic>
        : rawJson;

    var rawItemResults = json['itemResults'];
    List<AttemptItemResult> parsedItemResults = [];
    if (rawItemResults is List) {
      parsedItemResults = rawItemResults
          .whereType<Map<String, dynamic>>()
          .map((item) => AttemptItemResult.fromJson(item))
          .toList();
    }

    return AttemptModel(
      id: json['id'] ?? '',
      exerciseId: json['exerciseId'] ?? '',
      topicId: json['topicId'] ?? '',
      skill: json['skill'] ?? 'listening',
      type: json['type'] ?? 'listening_mcq',
      submissionId: json['submissionId'] ?? '',
      status: json['status'] ?? 'completed',
      result: AttemptResult.fromJson(json['result'] ?? {}),
      itemResults: parsedItemResults,
      speaking: json['speaking'] is Map<String, dynamic>
          ? AttemptSpeakingResult.fromJson(json['speaking'])
          : null,
      audioUrl: json['audioUrl']?.toString() ?? json['result']?['audioUrl']?.toString() ?? json['speaking']?['audioUrl']?.toString(),
      submittedAt: json['submittedAt'] != null
          ? DateTime.tryParse(json['submittedAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}

class AttemptResult {
  final int? _correct;
  final int? _total;
  final int? _percent;

  int get correct => _correct ?? 0;
  int get total => _total ?? 0;
  int get percent => _percent ?? 0;

  AttemptResult({
    required int correct,
    required int total,
    required int percent,
  })  : _correct = correct,
        _total = total,
        _percent = percent;

  factory AttemptResult.fromJson(Map<String, dynamic> json) {
    return AttemptResult(
      correct: (json['correct'] as num?)?.toInt() ??
          int.tryParse(json['correct']?.toString() ?? '0') ??
          0,
      total: (json['total'] as num?)?.toInt() ??
          int.tryParse(json['total']?.toString() ?? '0') ??
          0,
      percent: (json['percent'] as num?)?.toInt() ??
          int.tryParse(json['percent']?.toString() ?? '0') ??
          0,
    );
  }
}

class AttemptItemResult {
  final String qid;
  final bool isCorrect;
  final String explanation;
  final String studentAnswer;
  final List<String> correctAnswers;

  AttemptItemResult({
    required this.qid,
    required this.isCorrect,
    required this.explanation,
    required this.studentAnswer,
    required this.correctAnswers,
  });

  factory AttemptItemResult.fromJson(Map<String, dynamic> json) {
    var rawAnswers = json['correctAnswers'];
    List<String> parsedAnswers = [];
    if (rawAnswers is List) {
      parsedAnswers = rawAnswers.map((a) => a.toString()).toList();
    }

    return AttemptItemResult(
      qid: json['qid'] ?? '',
      isCorrect: json['isCorrect'] == true,
      explanation: json['explanation'] ?? '',
      studentAnswer: json['studentAnswer'] ?? '',
      correctAnswers: parsedAnswers,
    );
  }
}

class AttemptSpeakingResult {
  final String? sttProvider;
  final String? sttStatus;
  final String? transcript;
  final int? _matchedWords;
  final int? _totalWords;
  final int? _percent;
  final List<String>? _missingWords;
  final List<String>? _matchedKeywords;
  final String? feedbackStatus;
  final String? feedbackText;
  final String? audioUrl;
  final int? _durationSec;

  int get matchedWords => _matchedWords ?? 0;
  int get totalWords => _totalWords ?? 0;
  int get percent => _percent ?? 0;
  List<String> get missingWords => _missingWords ?? const [];
  List<String> get matchedKeywords => _matchedKeywords ?? const [];
  int get durationSec => _durationSec ?? 0;

  AttemptSpeakingResult({
    this.sttProvider,
    this.sttStatus,
    this.transcript,
    int matchedWords = 0,
    int totalWords = 0,
    int percent = 0,
    List<String> missingWords = const [],
    List<String> matchedKeywords = const [],
    this.feedbackStatus,
    this.feedbackText,
    this.audioUrl,
    int durationSec = 0,
  })  : _matchedWords = matchedWords,
        _totalWords = totalWords,
        _percent = percent,
        _missingWords = missingWords,
        _matchedKeywords = matchedKeywords,
        _durationSec = durationSec;

  factory AttemptSpeakingResult.fromJson(Map<String, dynamic> json) {
    final sim = json['similarity'] is Map<String, dynamic> ? json['similarity'] : {};
    List<String> missing = [];
    if (sim['missingWords'] is List) {
      missing = (sim['missingWords'] as List).map((w) => w.toString()).toList();
    }
    List<String> matchedKws = [];
    final rawMatched = json['matchedKeywords'] ?? sim['matchedKeywords'];
    if (rawMatched is List) {
      matchedKws = rawMatched.map((w) => w.toString()).toList();
    }

    return AttemptSpeakingResult(
      sttProvider: json['sttProvider']?.toString(),
      sttStatus: json['sttStatus']?.toString(),
      transcript: json['transcript']?.toString(),
      matchedWords: (sim['matchedWords'] as num?)?.toInt() ?? 0,
      totalWords: (sim['totalWords'] as num?)?.toInt() ?? 0,
      percent: (sim['percent'] as num?)?.toInt() ?? (json['percent'] as num?)?.toInt() ?? 0,
      missingWords: missing,
      matchedKeywords: matchedKws,
      feedbackStatus: json['feedbackStatus']?.toString(),
      feedbackText: json['feedbackText']?.toString(),
      audioUrl: json['audioUrl']?.toString(),
      durationSec: (json['durationSec'] as num?)?.toInt() ?? 0,
    );
  }
}
