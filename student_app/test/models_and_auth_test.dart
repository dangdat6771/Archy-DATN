import 'package:flutter_test/flutter_test.dart';
import 'package:student_app/models/user_model.dart';
import 'package:student_app/models/topic_model.dart';
import 'package:student_app/models/exercise_model.dart';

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
        'slug': 'introducing-yourself',
        'description': 'Mô tả xưởng thiết kế',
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
      expect(topic.slug, 'introducing-yourself');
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
  });
}
