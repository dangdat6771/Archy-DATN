import 'package:flutter_test/flutter_test.dart';
import 'package:student_app/main.dart';

void main() {
  testWidgets('ArchyApp khởi động hiển thị màn hình khởi tạo', (WidgetTester tester) async {
    await tester.pumpWidget(const ArchyApp());

    // Xác nhận app khởi tạo với tiêu đề và thông điệp khởi động
    expect(find.text('Đang khởi động Archy...'), findsOneWidget);
  });
}
