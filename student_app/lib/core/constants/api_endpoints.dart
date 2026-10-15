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

  // Attempt & Practice endpoints (M6)
  static String get listeningAttempt => '$baseUrl/attempts/listening';

  // History, Progress & Recommendations endpoints (M7)
  static String get attempts => '$baseUrl/attempts';
  static String attemptDetail(String id) => '$baseUrl/attempts/$id';
  static String get progressSummary => '$baseUrl/progress/summary';
  static String get nextRecommendation => '$baseUrl/recommendations/next';
}
