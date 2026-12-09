import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:student_app/models/progress_summary_model.dart';
import 'package:student_app/providers/progress_provider.dart';
import 'package:student_app/screens/progress/progress_screen.dart';

class FakeProgressProvider extends ProgressProvider {
  ProgressSummaryModel? mockSummary;
  bool mockLoading = false;
  String? mockError;

  @override
  ProgressSummaryModel? get summary => mockSummary;

  @override
  bool get isLoading => mockLoading;

  @override
  String? get errorMessage => mockError;

  @override
  Future<void> loadDashboard() async {}
}

void main() {
  testWidgets('ProgressScreen shows loading spinner when loading and summary is null', (tester) async {
    final fakeProvider = FakeProgressProvider()..mockLoading = true;

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<ProgressProvider>.value(value: fakeProvider),
        ],
        child: const MaterialApp(
          home: ProgressScreen(),
        ),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('ProgressScreen shows error state when error and summary is null', (tester) async {
    final fakeProvider = FakeProgressProvider()..mockError = 'Lỗi kết nối máy chủ';

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<ProgressProvider>.value(value: fakeProvider),
        ],
        child: const MaterialApp(
          home: ProgressScreen(),
        ),
      ),
    );

    expect(find.text('Lỗi kết nối máy chủ'), findsOneWidget);
    expect(find.text('Thử lại'), findsOneWidget);
  });

  testWidgets('ProgressScreen shows empty state when totalCompleted is 0', (tester) async {
    final fakeProvider = FakeProgressProvider()
      ..mockSummary = ProgressSummaryModel.fromJson({
        'totalCompleted': 0,
        'overallAveragePercent': 0,
        'byTopic': [],
        'recent': [],
        'weeklyActivity': [],
      });

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<ProgressProvider>.value(value: fakeProvider),
        ],
        child: const MaterialApp(
          home: ProgressScreen(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Hành trình bắt đầu từ đây!'), findsOneWidget);
    expect(find.text('Bắt đầu bài đầu tiên'), findsOneWidget);
  });

  testWidgets('ProgressScreen renders full dashboard when student has completed lessons', (tester) async {
    final fakeProvider = FakeProgressProvider()
      ..mockSummary = ProgressSummaryModel.fromJson({
        'totalCompleted': 3,
        'overallAveragePercent': 85,
        'byTopic': [
          {
            'topicId': 'topic_01',
            'title': 'Daily Routines in Studio',
            'completedExercises': 3,
            'totalExercises': 5,
            'completionRatio': 0.6,
            'averagePercent': 85,
          }
        ],
        'recent': [
          {
            'attemptId': 'att_01',
            'exerciseId': 'ex_01',
            'exerciseTitle': 'Studio Dialogue',
            'type': 'listening_choice',
            'percent': 90,
            'completedAt': DateTime.now().toIso8601String(),
          },
          {
            'attemptId': 'att_02',
            'exerciseId': 'ex_02',
            'exerciseTitle': 'Expressing Ideas',
            'type': 'speaking_shadowing',
            'percent': 80,
            'completedAt': DateTime.now().toIso8601String(),
          }
        ],
        'weeklyActivity': [
          {'dayLabel': 'T2', 'completedCount': 0, 'isToday': false},
          {'dayLabel': 'T3', 'completedCount': 1, 'isToday': false},
          {'dayLabel': 'T4', 'completedCount': 2, 'isToday': true},
        ],
      });

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<ProgressProvider>.value(value: fakeProvider),
        ],
        child: const MaterialApp(
          home: ProgressScreen(),
        ),
      ),
    );
    await tester.pump();

    // Verify header
    expect(find.text('Tiến độ của bạn'), findsOneWidget);
    expect(find.text('Mỗi bài nhỏ đều được tính 💪'), findsOneWidget);

    // Verify stats
    expect(find.text('3'), findsOneWidget);
    expect(find.text('Bài hoàn thành'), findsOneWidget);
    expect(find.text('85%'), findsWidgets); // Overall average & topic average
    expect(find.text('Điểm trung bình'), findsOneWidget);

    // Verify chart
    expect(find.text('Số bài theo ngày'), findsOneWidget);
    expect(find.text('7 ngày qua'), findsOneWidget);

    // Verify listening & speaking breakdown
    expect(find.text('Nghe'), findsOneWidget);
    expect(find.text('90%'), findsOneWidget);
    expect(find.text('Nói'), findsOneWidget);
    expect(find.text('80%'), findsOneWidget);

    // Verify topic progress row
    expect(find.text('Daily Routines in Studio'), findsOneWidget);

    // Verify history action
    expect(find.text('Xem lịch sử luyện tập'), findsOneWidget);
  });
}
