import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:fittrack_vn/data/local_store.dart';
import 'package:fittrack_vn/models/training_plan_models.dart';
import 'package:fittrack_vn/providers/fittrack_provider.dart';
import 'package:fittrack_vn/repositories/sync_repository.dart';
import 'package:fittrack_vn/screens/calendar_screen.dart';
import 'package:fittrack_vn/screens/home_screen.dart';
import 'package:fittrack_vn/screens/profile_screen.dart';
import 'package:fittrack_vn/screens/progress_screen.dart';
import 'package:fittrack_vn/services/api_service.dart';
import 'package:fittrack_vn/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<FitTrackProvider> _createTestProvider() async {
  SharedPreferences.setMockInitialValues({});
  final store = LocalStore();
  final api = ApiService();
  final syncRepo = SyncRepository(
    store: store,
    api: api,
    checkConnectivity: () async => [ConnectivityResult.none],
  );
  final p = FitTrackProvider(
    store: store,
    apiService: api,
    syncRepository: syncRepo,
  );
  await p.load(accountId: 'user_1', listenConnectivity: false);
  return p;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('HomeScreen hiển thị đúng CTA tạo kế hoạch và responsive ở màn hình hẹp 360px',
      (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final p = await _createTestProvider();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: p,
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(body: HomeScreen(onStartWorkout: (_) {})),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Thiết lập lịch tập cá nhân hóa'), findsOneWidget);
    expect(find.text('Tạo kế hoạch ngay'), findsOneWidget);
  });

  testWidgets('ProfileScreen hiển thị Hồ sơ cơ thể gọn, Huyết áp tổng hợp & cập nhật Chiều cao không tạo bản ghi trùng',
      (tester) async {
    final p = await _createTestProvider();
    await p.addMetric('Chiều cao', 170, 'cm');
    await p.addMetric('Huyết áp tâm thu', 120, 'mmHg');
    await p.addMetric('Huyết áp tâm trương', 80, 'mmHg');

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: p,
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(body: ProfileScreen(onLogout: () {})),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Hồ sơ cơ thể'), findsOneWidget);
    expect(find.text('Chiều cao: 170.0 cm'), findsOneWidget);
    expect(find.text('Huyết áp: 120 / 80 mmHg'), findsOneWidget);

    // Chỉnh sửa chiều cao phải cập nhật bản ghi hiện có thay vì tạo mới
    await tester.tap(find.byTooltip('Chỉnh sửa chiều cao'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '172');
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();

    final heights = p.metrics.where((m) => m.type == 'Chiều cao').toList();
    expect(heights.length, 1);
    expect(heights.first.value, 172.0);
  });

  testWidgets('CalendarScreen hiển thị thanh 7 ngày tuần và ProgressScreen chuyển đổi 4 section',
      (tester) async {
    final p = await _createTestProvider();
    await p.generateAndActivatePlan(
      profile: TrainingProfile(
        id: '',
        goal: TrainingGoal.generalFitness,
        level: TrainingLevel.beginner,
        daysPerWeek: 3,
        sessionDurationMinutes: 30,
        availableEquipment: const ['Không cần dụng cụ'],
        availableWeekdays: const [1, 3, 5],
      ),
    );

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: p,
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(body: CalendarScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Lịch tuần này'), findsOneWidget);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: p,
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(body: ProgressScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Nhận xét từ dữ liệu của bạn'), findsOneWidget);

    await tester.tap(find.text('Tập luyện'));
    await tester.pumpAndSettle();
    expect(find.text('Tổng volume tạ'), findsOneWidget);

    await tester.tap(find.text('Phục hồi'));
    await tester.pumpAndSettle();
    expect(find.text('Giấc ngủ TB 7 ngày'), findsOneWidget);
  });
}
