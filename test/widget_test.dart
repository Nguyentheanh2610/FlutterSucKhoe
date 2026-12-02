import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:fittrack_vn/data/local_store.dart';
import 'package:fittrack_vn/main.dart';
import 'package:fittrack_vn/providers/fittrack_provider.dart';
import 'package:fittrack_vn/repositories/sync_repository.dart';
import 'package:fittrack_vn/screens/app_shell.dart';
import 'package:fittrack_vn/screens/home_screen.dart';
import 'package:fittrack_vn/screens/profile_screen.dart';
import 'package:fittrack_vn/services/api_service.dart';
import 'package:fittrack_vn/services/auth_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

    final runTile = find.descendant(
      of: find.byType(HomeScreen),
      matching: find.text('Chạy bộ'),
    );
    await tester.scrollUntilVisible(
      runTile,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(runTile);
    await tester.pumpAndSettle();
    await tester.tap(runTile);
    await tester.pumpAndSettle();

    expect(find.text('Ghi buổi tập'), findsOneWidget);
    expect(find.text('Chạy bộ'), findsOneWidget);
  });

  testWidgets('Thêm cân nặng ở ProfileScreen không gây lỗi _dependents.isEmpty',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = LocalStore();
    final api = ApiService();
    final syncRepo = SyncRepository(
      store: store,
      api: api,
      checkConnectivity: () async => [ConnectivityResult.none],
    );
    final fitTrack = FitTrackProvider(
      store: store,
      apiService: api,
      syncRepository: syncRepo,
    );
    await fitTrack.load(accountId: 'user_1', listenConnectivity: false);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: fitTrack,
        child: MaterialApp(home: Scaffold(body: ProfileScreen(onLogout: () {}))),
      ),
    );

    final addBtn = find.byIcon(Icons.add_circle_outline).first;
    await tester.scrollUntilVisible(addBtn, 200);
    await tester.tap(addBtn);
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField), '65');
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();

    expect(fitTrack.latestWeight, 65.0);
    expect(find.textContaining('Cân nặng: 65.0 kg'), findsOneWidget);
  });
}
