import 'package:fittrack_vn/main.dart';
import 'package:fittrack_vn/providers/fittrack_provider.dart';
import 'package:fittrack_vn/screens/app_shell.dart';
import 'package:fittrack_vn/services/api_service.dart';
import 'package:fittrack_vn/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('Ứng dụng hiển thị màn hình đăng nhập khi chưa đăng nhập',
      (WidgetTester tester) async {
    final auth = AuthService(ApiService());
    final fitTrack = FitTrackProvider();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: fitTrack),
          Provider.value(value: auth),
        ],
        child: const FitTrackApp(initiallyLoggedIn: false),
      ),
    );

    expect(find.text('FitTrack VN'), findsOneWidget);
    expect(find.byType(TextField), findsWidgets);
    expect(find.byIcon(Icons.add), findsNothing);
  });

  testWidgets('Nhấn loại hoạt động mở biểu mẫu với đúng loại tập',
      (WidgetTester tester) async {
    final fitTrack = FitTrackProvider();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: fitTrack,
        child: MaterialApp(home: AppShell(onLogout: () {})),
      ),
    );

    final runTile = find.text('Chạy bộ').first;
    await tester.ensureVisible(runTile);
    await tester.pumpAndSettle();
    await tester.tap(runTile);
    await tester.pumpAndSettle();

    expect(find.text('Ghi buổi tập'), findsOneWidget);
    expect(find.text('Chạy bộ'), findsOneWidget);
  });
}
