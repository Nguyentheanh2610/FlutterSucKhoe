# Báo cáo Kiểm thử GĐ3 (Test Report)

Ngày chạy: 2026-11-30

## 1. Flutter Static Analysis (`flutter analyze`)
- Kết quả: **PASS** — `No issues found! (ran in 11.7s)`

## 2. Flutter Tests (`flutter test`)
- Kết quả: **PASS** — **23/23 tests passed** (`All tests passed!`).
  - `test/g3_smart_plan_test.dart`: 5 tests (TrainingProfile/TrainingPlan serialization & account isolation, SmartPlanGenerator lọc thiết bị/thời lượng/split 4 ngày Upper-Lower, Plan Management archive plan cũ & bắt đầu/hoàn thành buổi tập từ kế hoạch khi offline, AdaptivePlanEngine phát hiện missed workout & áp dụng giảm ngày tập).
  - `test/g2_workout_engine_test.dart`: 3 tests (Exercise Library, Workout Builder/Templates/Active Workout, Volume rules).
  - `test/local_store_test.dart`: 3 tests (Migration v1→v2, account isolation, JSON lỗi).
  - `test/models_test.dart`: 4 tests (Models & `DateTimeUtils`).
  - `test/sync_and_repository_test.dart`: 6 tests (Local-first, account isolation, concurrent queue, 401/422, conflict-safe merge & tombstone, chiều tải Laravel về Flutter).
  - `test/widget_test.dart`: 2 tests (Regression UI Auth & Home -> Workout).

## 3. Laravel Feature Tests (`C:\php84\php.exe artisan test`)
- Kết quả: **PASS** — **11/11 tests passed (77 assertions, 1451ms)**.
  - Bao gồm test mới `test_sync_supports_training_profile_and_training_plan_with_isolation` kiểm chứng đồng bộ 2 chiều `training_profile` & `training_plan`, idempotency, `GET /api/training-profile`, `GET /api/training-plans` và user isolation.

## 4. Phần chưa chạy trong phiên này
- Kiểm thử thủ công trực tiếp trên Chrome / Android Emulator nối tới MySQL server thật (chú ý cần chạy `C:\php84\php.exe artisan migrate` trước khi test với MySQL).
