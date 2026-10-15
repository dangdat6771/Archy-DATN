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
    required this.submittedAt,
  });

  factory AttemptModel.fromJson(Map<String, dynamic> json) {
    var rawItemResults = json['itemResults'];
    List<AttemptItemResult> parsedItemResults = [];
    if (rawItemResults is List) {
      parsedItemResults = rawItemResults
          .whereType<Map<String, dynamic>>()
          .map((item) => AttemptItemResult.fromJson(item))
          .toList();
    }

    return AttemptModel(
      id: json['id'] ?? json['_id'] ?? '',
      exerciseId: json['exerciseId'] ?? '',
      topicId: json['topicId'] ?? '',
      skill: json['skill'] ?? 'listening',
      type: json['type'] ?? 'listening_mcq',
      submissionId: json['submissionId'] ?? '',
      status: json['status'] ?? 'completed',
      result: AttemptResult.fromJson(json['result'] ?? {}),
      itemResults: parsedItemResults,
      submittedAt: json['submittedAt'] != null
          ? DateTime.tryParse(json['submittedAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}

class AttemptResult {
  final int correct;
  final int total;
  final int percent;

  AttemptResult({
    required this.correct,
    required this.total,
    required this.percent,
  });

  factory AttemptResult.fromJson(Map<String, dynamic> json) {
    return AttemptResult(
      correct: json['correct'] is int ? json['correct'] : int.tryParse(json['correct']?.toString() ?? '0') ?? 0,
      total: json['total'] is int ? json['total'] : int.tryParse(json['total']?.toString() ?? '0') ?? 0,
      percent: json['percent'] is int ? json['percent'] : int.tryParse(json['percent']?.toString() ?? '0') ?? 0,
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
