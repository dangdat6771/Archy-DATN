import 'package:flutter/foundation.dart';
import '../api/api_client.dart';
import '../constants/api_endpoints.dart';

class AiQuotaBucket {
  final int used;
  final int limit;
  final int remaining;

  const AiQuotaBucket({
    required this.used,
    required this.limit,
    required this.remaining,
  });

  factory AiQuotaBucket.fromJson(Map<String, dynamic>? json, int defaultLimit) {
    if (json == null) {
      return AiQuotaBucket(used: 0, limit: defaultLimit, remaining: defaultLimit);
    }
    return AiQuotaBucket(
      used: (json['used'] as num?)?.toInt() ?? 0,
      limit: (json['limit'] as num?)?.toInt() ?? defaultLimit,
      remaining: (json['remaining'] as num?)?.toInt() ?? defaultLimit,
    );
  }
}

class AiDailyQuota {
  final bool geminiConfigured;
  final AiQuotaBucket roleplaySessions;
  final AiQuotaBucket vocabLookups;
  final AiQuotaBucket mistakeExplains;
  final AiQuotaBucket speakingEvals;
  final AiQuotaBucket roleplayHints;

  const AiDailyQuota({
    required this.geminiConfigured,
    required this.roleplaySessions,
    required this.vocabLookups,
    required this.mistakeExplains,
    required this.speakingEvals,
    required this.roleplayHints,
  });

  factory AiDailyQuota.fromJson(Map<String, dynamic> json) {
    return AiDailyQuota(
      geminiConfigured: json['geminiConfigured'] == true,
      roleplaySessions: AiQuotaBucket.fromJson(
        json['roleplaySessions'] as Map<String, dynamic>?,
        2,
      ),
      vocabLookups: AiQuotaBucket.fromJson(
        json['vocabLookups'] as Map<String, dynamic>?,
        20,
      ),
      mistakeExplains: AiQuotaBucket.fromJson(
        json['mistakeExplains'] as Map<String, dynamic>?,
        15,
      ),
      speakingEvals: AiQuotaBucket.fromJson(
        json['speakingEvals'] as Map<String, dynamic>?,
        10,
      ),
      roleplayHints: AiQuotaBucket.fromJson(
        json['roleplayHints'] as Map<String, dynamic>?,
        10,
      ),
    );
  }
}

class AiVocabResult {
  final String term;
  final String ipa;
  final String partOfSpeech;
  final String meaningVi;
  final String contextMeaningVi;
  final String exampleEn;
  final String exampleVi;
  final String memoryTip;
  final String source; // ai | cache | lesson_vocab | fallback
  final bool cached;
  final AiQuotaBucket? quota;

  const AiVocabResult({
    required this.term,
    required this.ipa,
    required this.partOfSpeech,
    required this.meaningVi,
    required this.contextMeaningVi,
    required this.exampleEn,
    required this.exampleVi,
    required this.memoryTip,
    required this.source,
    required this.cached,
    this.quota,
  });

  factory AiVocabResult.fromJson(Map<String, dynamic> json) {
    return AiVocabResult(
      term: json['term']?.toString() ?? '',
      ipa: json['ipa']?.toString() ?? '',
      partOfSpeech: json['partOfSpeech']?.toString() ?? '',
      meaningVi: json['meaningVi']?.toString() ?? '',
      contextMeaningVi: json['contextMeaningVi']?.toString() ?? '',
      exampleEn: json['exampleEn']?.toString() ?? '',
      exampleVi: json['exampleVi']?.toString() ?? '',
      memoryTip: json['memoryTip']?.toString() ?? '',
      source: json['source']?.toString() ?? 'ai',
      cached: json['cached'] == true,
      quota: json['quota'] is Map<String, dynamic>
          ? AiQuotaBucket.fromJson(json['quota'] as Map<String, dynamic>, 20)
          : null,
    );
  }
}

class AiMistakeExplanation {
  final String whyWrongVi;
  final String listeningTipVi;
  final String keyPhraseEn;
  final String keyPhraseVi;
  final String source;
  final bool quotaExceeded;
  final AiQuotaBucket? quota;

  const AiMistakeExplanation({
    required this.whyWrongVi,
    required this.listeningTipVi,
    required this.keyPhraseEn,
    required this.keyPhraseVi,
    required this.source,
    required this.quotaExceeded,
    this.quota,
  });

  factory AiMistakeExplanation.fromJson(Map<String, dynamic> json) {
    return AiMistakeExplanation(
      whyWrongVi: json['whyWrongVi']?.toString() ?? '',
      listeningTipVi: json['listeningTipVi']?.toString() ?? '',
      keyPhraseEn: json['keyPhraseEn']?.toString() ?? '',
      keyPhraseVi: json['keyPhraseVi']?.toString() ?? '',
      source: json['source']?.toString() ?? 'fallback',
      quotaExceeded: json['quotaExceeded'] == true,
      quota: json['quota'] is Map<String, dynamic>
          ? AiQuotaBucket.fromJson(json['quota'] as Map<String, dynamic>, 15)
          : null,
    );
  }
}

class AiRoleplayRubric {
  final int task;
  final int vocab;
  final int grammar;

  const AiRoleplayRubric({
    required this.task,
    required this.vocab,
    required this.grammar,
  });

  factory AiRoleplayRubric.fromJson(Map<String, dynamic>? json, int fallback) {
    if (json == null) {
      return AiRoleplayRubric(task: fallback, vocab: fallback, grammar: fallback);
    }
    return AiRoleplayRubric(
      task: (json['task'] as num?)?.toInt() ?? fallback,
      vocab: (json['vocab'] as num?)?.toInt() ?? fallback,
      grammar: (json['grammar'] as num?)?.toInt() ?? fallback,
    );
  }

  Map<String, dynamic> toJson() => {
        'task': task,
        'vocab': vocab,
        'grammar': grammar,
      };
}

class AiRoleplayTurnResult {
  final String sessionId;
  final String mode; // 'ai' | 'scripted'
  final bool rejected;
  final bool offTopic;
  final String? rejectionReason;
  final String? fallbackNotice;
  final String studentTranscript;
  final int score;
  final AiRoleplayRubric rubric;
  final List<String> completedMissionIds;
  final List<String> usedKeywords;
  final String grammarFix;
  final String naturalAlternative;
  final String feedbackVi;
  final String aiReplyEn;
  final String aiReplyVi;
  final bool isConversationDone;
  final int turnsUsed;
  final int maxTurns;
  final AiQuotaBucket? quota;

  const AiRoleplayTurnResult({
    required this.sessionId,
    required this.mode,
    this.rejected = false,
    this.offTopic = false,
    this.rejectionReason,
    this.fallbackNotice,
    this.studentTranscript = '',
    required this.score,
    required this.rubric,
    this.completedMissionIds = const [],
    this.usedKeywords = const [],
    required this.grammarFix,
    required this.naturalAlternative,
    required this.feedbackVi,
    required this.aiReplyEn,
    required this.aiReplyVi,
    required this.isConversationDone,
    this.turnsUsed = 0,
    this.maxTurns = 5,
    this.quota,
  });

  bool get isAiMode => mode == 'ai';

  factory AiRoleplayTurnResult.fromJson(Map<String, dynamic> json) {
    final quotaMap = json['quota'] as Map<String, dynamic>?;
    final sc = (json['score'] as num?)?.toInt() ?? 0;
    return AiRoleplayTurnResult(
      sessionId: json['sessionId']?.toString() ?? '',
      mode: json['mode']?.toString() ?? 'scripted',
      rejected: json['rejected'] == true,
      offTopic: json['offTopic'] == true,
      rejectionReason: json['rejectionReason']?.toString(),
      fallbackNotice: json['fallbackNotice']?.toString(),
      studentTranscript: json['studentTranscript']?.toString() ?? '',
      score: sc,
      rubric: AiRoleplayRubric.fromJson(
        json['rubric'] as Map<String, dynamic>?,
        sc,
      ),
      completedMissionIds: (json['completedMissionIds'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      usedKeywords: (json['usedKeywords'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      grammarFix: json['grammarFix']?.toString() ?? '',
      naturalAlternative: json['naturalAlternative']?.toString() ?? '',
      feedbackVi: json['feedbackVi']?.toString() ?? '',
      aiReplyEn: json['aiReplyEn']?.toString() ?? '',
      aiReplyVi: json['aiReplyVi']?.toString() ?? '',
      isConversationDone: json['isConversationDone'] == true,
      turnsUsed: (quotaMap?['turnsUsed'] as num?)?.toInt() ?? 0,
      maxTurns: (quotaMap?['maxTurns'] as num?)?.toInt() ?? 5,
      quota: quotaMap != null ? AiQuotaBucket.fromJson(quotaMap, 2) : null,
    );
  }
}

class AiRoleplayHintResult {
  final String simpleEn;
  final String simpleVi;
  final String naturalEn;
  final String naturalVi;
  final String source;

  const AiRoleplayHintResult({
    required this.simpleEn,
    required this.simpleVi,
    required this.naturalEn,
    required this.naturalVi,
    required this.source,
  });

  factory AiRoleplayHintResult.fromJson(Map<String, dynamic> json) {
    return AiRoleplayHintResult(
      simpleEn: json['simpleEn']?.toString() ?? '',
      simpleVi: json['simpleVi']?.toString() ?? '',
      naturalEn: json['naturalEn']?.toString() ?? '',
      naturalVi: json['naturalVi']?.toString() ?? '',
      source: json['source']?.toString() ?? 'fallback',
    );
  }
}

class AiStudentService {
  static final AiStudentService instance = AiStudentService._();
  AiStudentService._();

  final ApiClient _api = ApiClient();

  Future<AiDailyQuota?> getQuota() async {
    try {
      final res = await _api.get(ApiEndpoints.aiQuota);
      if (res is Map<String, dynamic> && res['data'] is Map<String, dynamic>) {
        return AiDailyQuota.fromJson(res['data'] as Map<String, dynamic>);
      }
    } catch (e) {
      debugPrint('[AiStudentService] getQuota error: $e');
    }
    return null;
  }

  Future<AiVocabResult?> lookupTerm({
    required String term,
    String? contextSentence,
    String? topicTitle,
    String? lessonTitle,
  }) async {
    try {
      final res = await _api.post(
        ApiEndpoints.aiLookup,
        body: {
          'term': term,
          if (contextSentence != null && contextSentence.isNotEmpty)
            'contextSentence': contextSentence,
          if (topicTitle != null && topicTitle.isNotEmpty)
            'topicTitle': topicTitle,
          if (lessonTitle != null && lessonTitle.isNotEmpty)
            'lessonTitle': lessonTitle,
        },
      );
      if (res is Map<String, dynamic> && res['data'] is Map<String, dynamic>) {
        return AiVocabResult.fromJson(res['data'] as Map<String, dynamic>);
      }
    } catch (e) {
      debugPrint('[AiStudentService] lookupTerm error: $e');
    }
    return null;
  }

  Future<AiMistakeExplanation?> explainMistake({
    required String questionText,
    required String studentAnswer,
    required String correctAnswer,
    List<String>? options,
    String? transcript,
    String? staticExplanation,
    String? exerciseType,
  }) async {
    try {
      final res = await _api.post(
        ApiEndpoints.aiExplainMistake,
        body: {
          'questionText': questionText,
          'studentAnswer': studentAnswer,
          'correctAnswer': correctAnswer,
          if (options != null && options.isNotEmpty) 'options': options,
          if (transcript != null && transcript.isNotEmpty)
            'transcript': transcript,
          if (staticExplanation != null && staticExplanation.isNotEmpty)
            'staticExplanation': staticExplanation,
          if (exerciseType != null && exerciseType.isNotEmpty)
            'exerciseType': exerciseType,
        },
      );
      if (res is Map<String, dynamic> && res['data'] is Map<String, dynamic>) {
        return AiMistakeExplanation.fromJson(res['data'] as Map<String, dynamic>);
      }
    } catch (e) {
      debugPrint('[AiStudentService] explainMistake error: $e');
    }
    return null;
  }

  Future<AiRoleplayTurnResult?> roleplayTurn({
    String? exerciseId,
    required String sessionId,
    required int turnIndex,
    String studentMessage = '',
    String? audioBase64,
    String? mimeType,
    bool? hasVoice,
    required List<Map<String, String>> history,
    List<Map<String, dynamic>> scriptTurns = const [],
    List<Map<String, String>> missions = const [],
    List<String> targetKeywords = const [],
    String? topicTitle,
    String? scenario,
    String? personaName,
  }) async {
    try {
      final res = await _api.post(
        ApiEndpoints.aiRoleplayTurn,
        body: {
          if (exerciseId != null && exerciseId.isNotEmpty)
            'exerciseId': exerciseId,
          'sessionId': sessionId,
          'turnIndex': turnIndex,
          if (studentMessage.isNotEmpty) 'studentMessage': studentMessage,
          if (audioBase64 != null && audioBase64.isNotEmpty)
            'audioBase64': audioBase64,
          if (mimeType != null && mimeType.isNotEmpty) 'mimeType': mimeType,
          if (hasVoice != null) 'hasVoice': hasVoice,
          'history': history,
          if (scriptTurns.isNotEmpty) 'scriptTurns': scriptTurns,
          if (missions.isNotEmpty) 'missions': missions,
          if (targetKeywords.isNotEmpty) 'targetKeywords': targetKeywords,
          if (topicTitle != null && topicTitle.isNotEmpty)
            'topicTitle': topicTitle,
          if (scenario != null && scenario.isNotEmpty) 'scenario': scenario,
          if (personaName != null && personaName.isNotEmpty)
            'personaName': personaName,
        },
      );
      if (res is Map<String, dynamic> && res['data'] is Map<String, dynamic>) {
        return AiRoleplayTurnResult.fromJson(res['data'] as Map<String, dynamic>);
      }
    } catch (e) {
      debugPrint('[AiStudentService] roleplayTurn error: $e');
    }
    return null;
  }

  Future<AiRoleplayHintResult?> roleplayHint({
    String? topicTitle,
    required String aiLastMessage,
    String? expectedSample,
  }) async {
    try {
      final res = await _api.post(
        ApiEndpoints.aiRoleplayHint,
        body: {
          if (topicTitle != null && topicTitle.isNotEmpty)
            'topicTitle': topicTitle,
          'aiLastMessage': aiLastMessage,
          if (expectedSample != null && expectedSample.isNotEmpty)
            'expectedSample': expectedSample,
        },
      );
      if (res is Map<String, dynamic> && res['data'] is Map<String, dynamic>) {
        return AiRoleplayHintResult.fromJson(res['data'] as Map<String, dynamic>);
      }
    } catch (e) {
      debugPrint('[AiStudentService] roleplayHint error: $e');
    }
    return null;
  }
}
