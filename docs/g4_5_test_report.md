# Báo cáo Kiểm thử GĐ4 (Test Report)

Ngày chạy: 2026-12-01

## 1. Flutter Static Analysis (`flutter analyze`)
- Kết quả: **PASS** — `No issues found! (ran in 14.6s)`

## 2. Flutter Tests (`flutter test`)
- Kết quả: **PASS** — **30/30 tests passed** (`All tests passed!`).
  - `test/g4_recovery_test.dart`: 6 tests (Sleep qua đêm & validation, Wellness 1 check-in/ngày & account isolation, RecoveryEngine Red Flag override, Insufficient data, Ready/Moderate/RecoveryNeeded, Provider integration & không tự sửa TrainingPlan).
  - Các bộ test GĐ1–GĐ3 (`g3_acceptance_checklist_test.dart`, `g3_smart_plan_test.dart`, `g2_workout_engine_test.dart`, `local_store_test.dart`, `models_test.dart`, `sync_and_repository_test.dart`, `widget_test.dart`): toàn bộ PASS, không regression.

## 3. Laravel Migration & Feature Tests (`C:\php84\php.exe`)
- `artisan migrate --force` trên MySQL `fittrack_vn`: **PASS** (`2026_11_30_000004_create_sleep_records_and_wellness_checkins_tables .. 779.60ms DONE`, **10/10** migrations `[Ran]`).
- `artisan test`: **PASS** — **12/12 tests passed (93 assertions, 1716ms)**, bao gồm `test_sync_supports_sleep_record_and_wellness_checkin_with_isolation`.
