# GĐ4 – Data Foundation (`SleepRecord`, `WellnessCheckIn`, `HealthMetric`)

## 1. Models (`lib/models/recovery_models.dart`)
- **`SleepRecord`**: Lưu `id`, `accountId`, `date` (`YYYY-MM-DD` theo `Asia/Ho_Chi_Minh`), `bedTime` (UTC), `wakeTime` (UTC), `durationMinutes`, `quality` (`1..5`), `notes`, `createdAt`, `updatedAt`, `deletedAt`, `version`, `syncStatus`. Hỗ trợ tính thời lượng qua đêm.
- **`WellnessCheckIn`**: Lưu `id`, `accountId`, `date` (`YYYY-MM-DD`), `sleepDurationMinutes`, `sleepQuality`, `fatigue` (`1..5`), `muscleSoreness` (`Map<String, int>` `0..10`), `stress` (`1..5`), `mood`, `perceivedRecovery`, `redFlags` (`List<RedFlagSymptom>`), `notes`, `version`, `syncStatus`.
- **`HealthMetric` (GĐ1 mở rộng)**: Tái sử dụng `HealthMetricRepository` & `HealthMetric`, bổ sung Huyết áp tâm thu/tâm trương (`mmHg`), xóa có xác nhận và so sánh chênh lệch với lần ghi trước.

## 2. LocalStore & Repositories
- `LocalStore` lưu `fittrack_u_<accountId>_sleep_records` và `fittrack_u_<accountId>_wellness_checkins` theo account namespace.
- `SleepRepository` & `WellnessRepository` kiểm soát validation, soft-delete tombstone, và `upsertDailyCheckIn` đảm bảo **mỗi tài khoản chỉ có duy nhất 1 check-in mỗi ngày**.
- Đồng bộ qua `SyncRepository` và `SyncController` (`sleep_record`, `wellness_checkin`) với migration MySQL `2026_11_30_000004`.
