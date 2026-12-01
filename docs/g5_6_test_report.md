# GĐ5 – Báo cáo Kiểm thử (`g5_6_test_report.md`)

## 1. Kết quả chạy kiểm thử sau lần chỉnh sửa cuối cùng
- **`flutter analyze`**: **PASS** (`Command exited with code 0`, `No issues found! (ran in 11.7s)`).
- **`flutter test`**: **PASS** (`Command exited with code 0`, **43/43 tests passed**).

## 2. Chi tiết 20 hạng mục kiểm thử GĐ5 (`test/g5_progress_intelligence_test.dart`)
- Hạng mục 1–4: Lọc buổi tập `completed`, loại trừ `cancelled`, `incomplete`, `deleted` — PASS.
- Hạng mục 5 & 17: Tần suất 7 ngày (`T2..CN`) chuẩn timezone `Asia/Ho_Chi_Minh` (UTC+7) — PASS.
- Hạng mục 6–7: Thời lượng tập theo tuần và so sánh tuần này vs tuần trước (bao gồm bằng nhau) — PASS.
- Hạng mục 8: Phân bổ loại hình tập luyện, không hiển thị nhóm `0%` — PASS.
- Hạng mục 9–13: Volume loại trừ Cardio & Bodyweight không tạ; tính Sets/Reps & Muscle Group Frequency — PASS.
- Hạng mục 14–16: Weight trend, không tạo xu hướng từ 1 điểm, xử lý dữ liệu thiếu — PASS.
- Hạng mục 18: Cô lập dữ liệu giữa các tài khoản trong `LocalStore` & `WorkoutRepository` — PASS.
- Hạng mục 19: Bộ lọc thời gian (`7 ngày`, `4 tuần`, `3 tháng`, `Tất cả`) — PASS.
- Hạng mục 20: Regression `ProgressScreen` 4 section, bộ lọc thời gian và responsive ở chiều rộng `360px` — PASS.

## 3. Regression các giai đoạn trước
- Toàn bộ test GĐ1–GĐ4 và UI/UX Redesign (`g2_workout_engine_test.dart`, `g3_acceptance_checklist_test.dart`, `g3_smart_plan_test.dart`, `g4_recovery_test.dart`, `local_store_test.dart`, `models_test.dart`, `sync_and_repository_test.dart`, `uiux_redesign_test.dart`, `widget_test.dart`) đều PASS.
