import 'package:flutter_test/flutter_test.dart';
import 'package:student_app/models/user_model.dart';
import 'package:student_app/models/topic_model.dart';
import 'package:student_app/models/exercise_model.dart';
import 'package:student_app/models/attempt_model.dart';
import 'package:student_app/models/progress_summary_model.dart';
import 'package:student_app/models/recommendation_model.dart';

void main() {
  group('Models & Data Integrity Tests (M5)', () {
    test('UserModel parse JSON chính xác và bảo toàn mustChangePassword', () {
      final json = {
        'id': 'user_123',
        'email': 'student@archy.edu.vn',
        'displayName': 'Nguyen Van A',
        'role': 'student',
        'status': 'active',
        'mustChangePassword': true,
      };

      final user = UserModel.fromJson(json);
      expect(user.id, 'user_123');
      expect(user.email, 'student@archy.edu.vn');
      expect(user.displayName, 'Nguyen Van A');
      expect(user.role, 'student');
      expect(user.mustChangePassword, true);
    });

    test('TopicModel parse JSON chính xác kèm nhãn isDemo và bài tập embedded', () {
      final json = {
        'id': 'topic_1',
        'title': 'Introducing Yourself',
        'titleVi': 'Giới thiệu bản thân',
        'slug': 'introducing-yourself',
        'category': 'daily_communication',
        'cefrLevel': 'A1',
        'description': 'Giúp sinh viên giới thiệu thông tin cá nhân',
        'learningObjectives': 'Tên, tuổi, quê quán, ngành học',
        'level': 1,
        'order': 1,
        'isDemo': true,
        'exercises': [
          {
            'id': 'ex_1',
            'topicId': 'topic_1',
            'title': 'Studio Basics',
            'type': 'listening_mcq',
            'instructions': 'Listen and choose',
            'level': 1,
            'order': 1,
            'isDemo': true,
            'questions': [
              {
                'prompt': 'Where is the studio located?',
                'options': ['First floor', 'Second floor', 'Basement'],
              }
            ],
          }
        ],
      };

      final topic = TopicModel.fromJson(json);
      expect(topic.title, 'Introducing Yourself');
      expect(topic.titleVi, 'Giới thiệu bản thân');
      expect(topic.slug, 'introducing-yourself');
      expect(topic.category, 'daily_communication');
      expect(topic.categoryName, 'Giao tiếp cơ bản');
      expect(topic.cefrLevel, 'A1');
      expect(topic.learningObjectives, 'Tên, tuổi, quê quán, ngành học');
      expect(topic.isDemo, true);
      expect(topic.exercises.length, 1);
      expect(topic.exercises.first.type, 'listening_mcq');
      expect(topic.exercises.first.isListening, true);
      expect(topic.exercises.first.questions.first.options.length, 3);
    });

    test('ExerciseModel dạng speaking_shadowing parse câu mẫu targetText chuẩn', () {
      final json = {
        'id': 'ex_speak_1',
        'topicId': 'topic_1',
        'title': 'Introducing Concept',
        'type': 'speaking_shadowing',
        'instructions': 'Shadow the architectural presentation',
        'level': 2,
        'order': 3,
        'isDemo': true,
        'speaking': {
          'targetText': 'This facade design optimizes natural daylight and ventilation.',
          'maxSeconds': 30,
          'contextVietnamese': 'Thiết kế mặt đứng này tối ưu hóa ánh sáng tự nhiên và thông gió.',
        },
      };

      final exercise = ExerciseModel.fromJson(json);
      expect(exercise.isSpeaking, true);
      expect(exercise.speaking, isNotNull);
      expect(exercise.speaking!.targetText, 'This facade design optimizes natural daylight and ventilation.');
      expect(exercise.speaking!.maxSeconds, 30);
    });

    test('ExerciseModel dạng listening parse đầy đủ transcriptEn và transcriptVi song ngữ', () {
      final json = {
        'id': 'ex_listen_1',
        'topicId': 'topic_1',
        'title': 'Facade Acoustic Analysis',
        'type': 'listening_mcq',
        'instructions': 'Listen carefully to the architect discussing insulation',
        'level': 1,
        'order': 1,
        'isDemo': false,
        'audioUrl': 'https://r2.archy.dev/audios/facade.mp3',
        'transcript': 'The double-glazed facade prevents external acoustic interference.',
        'transcriptEn': 'The double-glazed facade prevents external acoustic interference.',
        'transcriptVi': 'Mặt đứng kính hai lớp giúp ngăn chặn tiếng ồn từ môi trường bên ngoài.',
      };

      final exercise = ExerciseModel.fromJson(json);
      expect(exercise.isListening, true);
      expect(exercise.audioUrl, 'https://r2.archy.dev/audios/facade.mp3');
      expect(exercise.transcript, 'The double-glazed facade prevents external acoustic interference.');
      expect(exercise.transcriptEn, 'The double-glazed facade prevents external acoustic interference.');
      expect(exercise.transcriptVi, 'Mặt đứng kính hai lớp giúp ngăn chặn tiếng ồn từ môi trường bên ngoài.');
    });

    test('AttemptModel parse JSON chính xác kết quả chấm bài nghe và giải thích câu hỏi', () {
      final json = {
        'id': 'att_123',
        'exerciseId': 'ex_1',
        'topicId': 'top_1',
        'skill': 'listening',
        'type': 'listening_mcq',
        'submissionId': 'sub_abc',
        'status': 'completed',
        'result': {
          'correct': 2,
          'total': 2,
          'percent': 100,
        },
        'itemResults': [
          {
            'qid': 'q1',
            'isCorrect': true,
            'explanation': 'T-square is for technical drawings',
            'studentAnswer': 'T-square',
            'correctAnswers': ['T-square'],
          }
        ],
        'submittedAt': '2026-10-15T20:00:00.000Z',
      };

      final attempt = AttemptModel.fromJson(json);
      expect(attempt.id, 'att_123');
      expect(attempt.skill, 'listening');
      expect(attempt.result.percent, 100);
      expect(attempt.itemResults.length, 1);
      expect(attempt.itemResults.first.isCorrect, true);
      expect(attempt.itemResults.first.explanation, 'T-square is for technical drawings');
    });

    test('ProgressSummaryModel parse JSON thống kê thực tế và tính điểm trung bình chính xác (M7)', () {
      final json = {
        'totalCompleted': 2,
        'recent': [
          {
            'attemptId': 'att_1',
            'exerciseId': 'ex_1',
            'exerciseTitle': 'Studio Vocab',
            'topicId': 'top_1',
            'topicTitle': 'Architectural Studio',
            'type': 'listening_mcq',
            'percent': 80,
            'submittedAt': '2026-10-15T21:00:00.000Z',
          },
          {
            'attemptId': 'att_2',
            'exerciseId': 'ex_2',
            'exerciseTitle': 'Drafting Tools',
            'topicId': 'top_1',
            'topicTitle': 'Architectural Studio',
            'type': 'listening_fill_blank',
            'percent': 60,
            'submittedAt': '2026-10-15T21:10:00.000Z',
          },
        ],
        'byTopic': [
          {
            'topicId': 'top_1',
            'title': 'Architectural Studio',
            'completedExercises': 2,
            'totalPublishedExercises': 3,
            'averagePercent': 70,
          }
        ],
      };

      final summary = ProgressSummaryModel.fromJson(json);
      expect(summary.totalCompleted, 2);
      expect(summary.recent.length, 2);
      expect(summary.recent.first.percent, 80);
      expect(summary.overallAveragePercent, 70); // (80 + 60) / 2
      expect(summary.byTopic.length, 1);
      expect(summary.byTopic.first.completedExercises, 2);
      expect(summary.byTopic.first.completionRatio, closeTo(2 / 3, 0.01));
    });

    test('RecommendationModel parse JSON và sinh nhãn badge theo quy tắc (M7)', () {
      final json = {
        'exercise': {
          'id': 'rec_ex_1',
          'title': 'Advanced Structural Design',
          'topicId': 'top_2',
          'topicTitle': 'Building Materials',
          'type': 'listening_mcq',
          'level': 2,
          'order': 2,
        },
        'reasonCode': 'LEVEL_UP',
        'reasonText': 'Kết quả bài trước xuất sắc! Thử thách bài cấp độ cao hơn.',
      };

      final rec = RecommendationModel.fromJson(json);
      expect(rec.exercise, isNotNull);
      expect(rec.exercise!.title, 'Advanced Structural Design');
      expect(rec.reasonCode, 'LEVEL_UP');
      expect(rec.badgeLabel, 'Thử thách nâng cao');
    });
  });
}
