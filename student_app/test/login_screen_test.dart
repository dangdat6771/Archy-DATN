import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:student_app/core/theme/app_theme.dart';
import 'package:student_app/providers/auth_provider.dart';
import 'package:student_app/screens/auth/login_screen.dart';

void main() {
  testWidgets('LoginScreen hiển thị linh vật Archy với hoạt họa và không ném lỗi', (WidgetTester tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>(
            create: (_) => AuthProvider(),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const LoginScreen(),
        ),
      ),
    );

    // Xác nhận tiêu đề và nhãn xuất hiện
    expect(find.text('Hello, Architect! 👋'), findsOneWidget);
    expect(find.text('Luyện nghe – nói tiếng Anh tự tin trong studio và trên giảng đường.'), findsOneWidget);
    expect(find.text('Email sinh viên'), findsOneWidget);
    expect(find.text('Mật khẩu'), findsOneWidget);

    // Xác nhận Image asset cho mascot được render
    final imageFinder = find.byType(Image);
    expect(imageFinder, findsWidgets);

    // Kiểm tra hoạt họa chạy mượt qua các frame (chu kỳ 2200ms)
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 1100));
    await tester.pump(const Duration(milliseconds: 2200));

    // Không có exception nào xảy ra trong suốt chu kỳ hoạt họa
    expect(tester.takeException(), isNull);
  });
}
