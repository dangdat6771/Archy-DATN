import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;

class ApiEndpoints {
  // Configurable base host
  // Android emulator uses 10.0.2.2 to access host machine's localhost
  // iOS simulator or desktop uses localhost
  static String get baseUrl {
    if (kIsWeb) {
      return 'http://localhost:3000/api/v1';
    }
    if (Platform.isAndroid) {
      return 'http://10.0.2.2:3000/api/v1';
    }
    return 'http://localhost:3000/api/v1';
  }

  // Auth endpoints
  static String get login => '$baseUrl/auth/login';
  static String get refresh => '$baseUrl/auth/refresh';
  static String get logout => '$baseUrl/auth/logout';
  static String get me => '$baseUrl/auth/me';
  static String get changePassword => '$baseUrl/auth/change-password';

  // Student Content endpoints (Only published content)
  static String get topics => '$baseUrl/topics';
  static String topicDetail(String id) => '$baseUrl/topics/$id';
  static String exerciseDetail(String id) => '$baseUrl/exercises/$id';
  static String audioStream(String id) => '$baseUrl/audio/$id';

  // Attempt & Practice endpoints (M6 & M8)
  static String get attemptStart => '$baseUrl/attempts/start';
  static String get attemptOpen => '$baseUrl/attempts/open';
  static String attemptAnswer(String attemptId, String qid) =>
      '$baseUrl/attempts/$attemptId/answers/$qid';
  static String attemptSync(String attemptId) => '$baseUrl/attempts/$attemptId/sync';
  static String attemptAbandon(String attemptId) => '$baseUrl/attempts/$attemptId/abandon';
  static String attemptSubmit(String attemptId) => '$baseUrl/attempts/$attemptId/submit';
  static String attemptSpeakingTakes(String attemptId) =>
      '$baseUrl/attempts/$attemptId/speaking-takes';
  static String get listeningAttempt => '$baseUrl/attempts/listening';
  static String get speakingAttempt => '$baseUrl/attempts/speaking';
  static String get aiQuota => '$baseUrl/ai/quota';
  static String get aiLookup => '$baseUrl/ai/lookup-term';
  static String get aiEvaluateSpeaking => '$baseUrl/ai/evaluate-speaking';
  static String get aiExplainMistake => '$baseUrl/ai/explain-mistake';
  static String get aiRoleplayTurn => '$baseUrl/ai/roleplay/turn';
  static String get aiRoleplayHint => '$baseUrl/ai/roleplay/hint';

  // Situational Speaking (Lecturer Human-in-the-Loop Grading)
  static String get situationalSubmit => '$baseUrl/situational/submit';
  static String situationalMy({String? exerciseId}) =>
      exerciseId != null && exerciseId.isNotEmpty
          ? '$baseUrl/situational/my?exerciseId=$exerciseId'
          : '$baseUrl/situational/my';

  // History, Progress & Recommendations endpoints (M7)
  static String get attempts => '$baseUrl/attempts';
  static String attemptDetail(String id) => '$baseUrl/attempts/$id';
  static String get progressSummary => '$baseUrl/progress/summary';
  static String get nextRecommendation => '$baseUrl/recommendations/next';

  // Learning Pathway endpoints (M20-M21)
  static String pathwayTopic(String topicId) => '$baseUrl/pathway/topics/$topicId';
  static String pathwayLesson(String lessonId) => '$baseUrl/pathway/lessons/$lessonId';
  static String pathwayStageListening(String stageId) => '$baseUrl/pathway/stages/$stageId/submit-listening';
  static String pathwayStageSpeaking(String stageId) => '$baseUrl/pathway/stages/$stageId/submit-speaking';
  static String pathwayStageSync(String stageId) => '$baseUrl/pathway/stages/$stageId/sync-exercise';
  static String pathwayChallenge(String lessonId) => '$baseUrl/pathway/lessons/$lessonId/challenge';
  static String pathwayChallengeSubmit(String lessonId) => '$baseUrl/pathway/lessons/$lessonId/challenge/submit';
  static String pathwayRemediation(String stageId) => '$baseUrl/pathway/stages/$stageId/remediation';
  static String pathwayRemediationSubmit(String stageId) => '$baseUrl/pathway/stages/$stageId/remediation/submit';
  static String get pathwayReviewList => '$baseUrl/pathway/review-list';

  // Student Feedback & Issue Reports
  static String get feedbackSubmit => '$baseUrl/feedback';
  static String get feedbackMy => '$baseUrl/feedback/my';
}
