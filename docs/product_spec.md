# FITTRACK VN – Product & Technical Specification

## 1. Sitemap
- Onboarding
  - Giới thiệu ứng dụng
  - Thông tin cơ bản: tên, tuổi (tùy chọn), chiều cao, cân nặng
  - Mục tiêu: duy trì sức khỏe / tăng cơ / giảm mỡ / sức bền
  - Chọn cấp độ và số buổi mỗi tuần
  - Quyền thông báo (có thể bỏ qua)
- Trang chủ
  - Chào người dùng
  - Tiến độ mục tiêu tuần
  - Lối tắt bắt đầu tập
  - Buổi tập gần đây
- Tập luyện
  - Danh mục hoạt động
  - Danh sách bài tập
  - Chi tiết bài tập
  - Buổi tập đang diễn ra
    - Thêm bài tập / set
    - Sửa số lần, mức tạ, thời gian
    - Tạm dừng / tiếp tục
    - Kết thúc và lưu
- Lịch tập
  - Lịch tháng/tuần
  - Kế hoạch tập
  - Chi tiết ngày
  - Lịch sử
- Tiến bộ
  - Tổng buổi, tổng thời gian
  - Biểu đồ cân nặng và khối lượng tập
  - Thành tích, chuỗi ngày
- Hồ sơ sức khỏe
  - Thông tin cá nhân
  - Chỉ số tự ghi nhận
  - Lịch sử chỉ số
  - Cảnh báo an toàn, không chẩn đoán
- Thông báo
  - Nhắc lịch
  - Thành tích
  - Đồng bộ
- Cài đặt
  - Tài khoản
  - Đơn vị kg/lb, km/mi
  - Ngôn ngữ
  - Quyền riêng tư / xuất / xóa dữ liệu
  - Đồng bộ và trợ giúp

## 2. User flow
1. Mở app -> onboarding -> nhập thông tin -> chọn mục tiêu -> Home.
2. Home -> chọn hoạt động -> chọn bài tập -> bắt đầu -> ghi set -> tạm dừng/tiếp tục -> kết thúc -> lưu local -> cập nhật Tiến bộ.
3. Home -> Lịch tập -> chọn ngày -> xem kế hoạch -> bắt đầu buổi tập.
4. Hồ sơ -> thêm chỉ số -> xác thực giá trị -> lưu local -> hiển thị lịch sử.
5. Offline -> ghi buổi tập -> lưu local + trạng thái pending_sync -> có mạng -> gửi API -> server xác nhận -> đánh dấu synced.
6. Dấu hiệu bất thường do người dùng nhập -> hiển thị thông tin cảnh báo trung tính, không chẩn đoán -> khuyến nghị ngừng hoạt động nếu đang có triệu chứng và liên hệ chuyên gia y tế/cơ sở y tế phù hợp.

## 3. Wireframe text
### Onboarding
[Logo FitTrack VN]
[Tiêu đề: Bắt đầu hành trình khỏe mạnh]
[Mô tả ngắn]
[Nhập tên] [Chiều cao] [Cân nặng]
[Chọn mục tiêu dạng thẻ]
[Chọn cấp độ: Mới bắt đầu / Trung bình / Nâng cao]
[Chọn số buổi/tuần]
[Bỏ qua] [Tiếp tục]

### Home
[Chào buổi sáng, tên] [Avatar]
[Thẻ mục tiêu tuần: 2/3 buổi + progress]
[Thống kê: phút vận động | buổi tập]
[Bắt đầu nhanh: Gym | Tại nhà | Chạy | Đạp xe | HIIT | Mobility]
[Buổi tập gần đây]
[Bottom nav: Home | Tập | Lịch | Tiến bộ | Cá nhân]

### Buổi tập đang diễn ra
[Đang tập – tên buổi]
[Đồng hồ thời gian] [Tạm dừng]
[Danh sách bài tập]
  [Tên bài] [Set 1: kg / reps / hoàn thành]
  [+ Thêm set] [+ Thêm bài]
[Ghi chú]
[Kết thúc buổi tập]
[Dialog xác nhận lưu]

### Lịch tập
[Tháng/năm] [< >]
[Calendar grid]
[Ngày đã có lịch / đã hoàn thành]
[Danh sách kế hoạch trong ngày]
[+ Tạo kế hoạch]

### Tiến bộ
[Khoảng thời gian: 7 ngày | 30 ngày | 90 ngày]
[Thẻ: buổi tập | tổng phút | streak]
[Biểu đồ cân nặng]
[Biểu đồ thời lượng/khối lượng tập]
[Thành tích gần đây]

### Hồ sơ sức khỏe
[Thông tin cá nhân]
[Thẻ chỉ số: cân nặng | chiều cao | nhịp tim nghỉ | giấc ngủ]
[+ Ghi chỉ số]
[Danh sách lịch sử]
[Thông báo: dữ liệu không thay thế tư vấn y tế]

### Cài đặt
[Tài khoản]
[Đơn vị đo]
[Ngôn ngữ: Tiếng Việt]
[Nhắc lịch tập]
[Đồng bộ dữ liệu]
[Quyền riêng tư]
[Xuất dữ liệu] [Xóa dữ liệu]

## 4. Data model
### User
- id: UUID
- fullName: string
- email: string?
- birthDate: date?
- sex: enum? (tùy chọn, không bắt buộc)
- heightCm: decimal?
- createdAt, updatedAt: datetime
- syncStatus: local | pending | synced

### Goal
- id, userId
- type: maintain | muscle | fat_loss | endurance | custom
- targetValue: decimal?
- unit: string?
- frequencyPerWeek: integer
- startDate, endDate?
- isActive: boolean

### Exercise
- id, name, category, muscleGroup
- equipment: string?
- instructions: text
- difficulty: beginner | intermediate | advanced
- mediaUrl: string?
- isCustom: boolean

### WorkoutPlan
- id, userId, title, category
- scheduledAt: datetime
- estimatedMinutes: integer
- exerciseIds: UUID[]
- notes: text?
- status: planned | completed | skipped

### WorkoutSession
- id, userId, planId?
- title, category
- startedAt, endedAt?
- durationSeconds
- notes?
- syncStatus: pending | synced | failed

### SetLog
- id, sessionId, exerciseId
- setNumber, reps, weightKg
- durationSeconds?, distanceMeters?
- perceivedEffort? (1..10)
- completedAt

### HealthMetric
- id, userId
- type: weight | height | resting_heart_rate | sleep | body_fat
- value, unit
- recordedAt
- source: manual | device
- syncStatus

### Achievement
- id, userId, code, title, description
- unlockedAt, metadata JSON

### Notification
- id, userId, type, title, body
- scheduledAt?, sentAt?, readAt?
- channel: local | push
- status: scheduled | sent | read | cancelled

## 5. REST API đề xuất
Base URL: `/api/v1`; JSON; xác thực Bearer token.

| Method | Endpoint | Mục đích |
|---|---|---|
| POST | /auth/register | Đăng ký |
| POST | /auth/login | Đăng nhập |
| POST | /auth/logout | Đăng xuất |
| GET/PATCH | /me | Hồ sơ |
| GET/POST | /goals | Danh sách / tạo mục tiêu |
| PATCH/DELETE | /goals/{id} | Sửa / xóa mục tiêu |
| GET | /exercises?category=gym | Tra cứu bài tập |
| GET/POST | /workout-plans | Lịch tập |
| PATCH/DELETE | /workout-plans/{id} | Sửa / xóa kế hoạch |
| GET/POST | /workout-sessions | Lịch sử / tạo buổi tập |
| GET | /workout-sessions/{id} | Chi tiết buổi tập |
| POST | /workout-sessions/{id}/sets | Thêm set |
| POST | /health-metrics | Ghi chỉ số |
| GET | /health-metrics?type=weight | Lịch sử chỉ số |
| GET | /achievements | Thành tích |
| GET/PATCH | /notifications | Thông báo |
| POST | /sync/batch | Đồng bộ dữ liệu offline |

Ví dụ tạo buổi tập:
```json
{
  "client_id": "local-uuid",
  "title": "Buổi tập thân trên",
  "category": "gym",
  "started_at": "2026-11-10T07:00:00+07:00",
  "ended_at": "2026-11-10T07:48:00+07:00",
  "duration_seconds": 2880,
  "sets": [
    {"exercise_id": "push-up", "set_number": 1, "reps": 12, "weight_kg": 0}
  ]
}
```
Quy tắc sync: client_id duy nhất để idempotency; server trả mapping local_id/server_id; dùng updated_at + version để xử lý xung đột; không ghi đè dữ liệu mới hơn một cách âm thầm.

GraphQL thay thế (nếu chọn):
- Query: me, goals, exercises, workoutPlans, workoutSessions, healthMetrics, achievements, notifications
- Mutation: register, login, updateProfile, createGoal, createWorkoutPlan, startWorkout, addSet, finishWorkout, recordHealthMetric, markNotificationRead, syncOfflineBatch
- Subscription: workoutPlanReminder, achievementUnlocked, syncStatusChanged

## 6. Cấu trúc Flutter đề xuất
```text
lib/
  app/
    app.dart
    router.dart
    theme.dart
  core/
    constants/
    errors/
    network/
    storage/
    sync/
    utils/
  features/
    onboarding/
      data/ domain/ presentation/
    auth/
      data/ domain/ presentation/
    home/
      data/ domain/ presentation/
    workouts/
      data/ domain/ presentation/
    calendar/
      data/ domain/ presentation/
    progress/
      data/ domain/ presentation/
    health/
      data/ domain/ presentation/
    achievements/
      data/ domain/ presentation/
    notifications/
      data/ domain/ presentation/
    settings/
      data/ domain/ presentation/
  shared/
    models/ widgets/
  main.dart
```
State management: Riverpod (AsyncNotifier/Notifier) cho state; repository pattern để UI không phụ thuộc trực tiếp SQLite/API; Drift/SQLite làm local source of truth; Dio cho REST; connectivity_plus chỉ dùng để phát hiện kết nối, không dùng làm điều kiện cho phép ghi dữ liệu. Một SyncWorker xử lý hàng đợi pending theo retry/backoff.

## 7. User stories
US01: Là người dùng mới, tôi muốn xem onboarding và thiết lập mục tiêu để cá nhân hóa trải nghiệm.
US02: Là người dùng, tôi muốn đăng ký/đăng nhập để bảo vệ và đồng bộ dữ liệu.
US03: Là người dùng, tôi muốn xem tổng quan tuần để biết tiến độ tập luyện.
US04: Là người tập, tôi muốn tìm bài tập theo loại hình để chọn hoạt động phù hợp.
US05: Là người tập, tôi muốn bắt đầu và tạm dừng buổi tập để theo dõi thời gian chính xác.
US06: Là người tập gym, tôi muốn ghi số set, mức tạ và số lần lặp để theo dõi khối lượng tập.
US07: Là người chạy bộ/đạp xe, tôi muốn ghi thời gian và quãng đường để theo dõi thành tích.
US08: Là người dùng, tôi muốn lưu buổi tập offline để không mất dữ liệu khi mất mạng.
US09: Là người dùng, tôi muốn xem lịch tập theo ngày/tuần để chủ động sắp xếp.
US10: Là người dùng, tôi muốn xem biểu đồ tiến bộ để đánh giá thói quen.
US11: Là người dùng, tôi muốn ghi cân nặng và chỉ số sức khỏe để theo dõi thay đổi.
US12: Là người dùng, tôi muốn nhận nhắc lịch tập để duy trì thói quen.
US13: Là người dùng, tôi muốn xem thành tích để có thêm động lực.
US14: Là người dùng, tôi muốn chỉnh sửa hồ sơ và đơn vị đo để phù hợp nhu cầu.
US15: Là người dùng, tôi muốn đồng bộ dữ liệu khi có mạng để dùng trên nhiều thiết bị.
US16: Là người dùng, tôi muốn xuất/xóa dữ liệu để kiểm soát quyền riêng tư.
US17: Là người dùng, tôi muốn nhận cảnh báo an toàn trung tính khi nhập dữ liệu bất thường để biết khi nào cần hỏi chuyên gia.

## 8. Acceptance criteria – 10 user stories ưu tiên
### US01 Onboarding
- Given lần đầu mở app, when onboarding xuất hiện, then người dùng có thể bỏ qua hoặc hoàn thành.
- Mục tiêu và số buổi/tuần được lưu cục bộ.
- Không bắt buộc cung cấp thông tin nhạy cảm.

### US02 Tài khoản
- Email hợp lệ, mật khẩu đạt chính sách tối thiểu.
- Thông báo lỗi không tiết lộ tài khoản có tồn tại hay không.
- Token lưu an toàn bằng secure storage ở bản production.

### US03 Tổng quan
- Hiển thị số buổi tuần hiện tại, mục tiêu tuần, tổng phút.
- Số liệu được tính từ session đã lưu, không cần mạng.
- Trạng thái rỗng có hướng dẫn bắt đầu.

### US04 Tìm bài tập
- Lọc được tối thiểu 6 nhóm hoạt động.
- Tìm kiếm không phân biệt chữ hoa/thường và dấu tiếng Việt.
- Chi tiết bài tập có hướng dẫn và lưu ý an toàn.

### US05 Điều khiển buổi tập
- Bắt đầu tạo session có startedAt.
- Tạm dừng không cộng thời gian tạm dừng.
- Kết thúc yêu cầu xác nhận trước khi lưu.

### US06 Ghi set
- Nhập reps và mức tạ; kiểm tra không âm.
- Có thể thêm/sửa/xóa set trước khi kết thúc.
- Dữ liệu hiển thị lại chính xác khi mở lịch sử.

### US08 Offline-first
- Bật chế độ máy bay vẫn tạo và lưu session được.
- Đóng/mở app không làm mất session đã lưu.
- Session chưa đồng bộ được đánh dấu pending.
- Đồng bộ retry không tạo bản ghi trùng (idempotency key).

### US09 Lịch
- Có thể xem lịch theo ngày/tuần/tháng.
- Ngày có buổi tập được đánh dấu.
- Chọn ngày hiển thị đúng kế hoạch và lịch sử.

### US10 Tiến bộ
- Lọc được 7/30/90 ngày.
- Biểu đồ chỉ lấy dữ liệu trong khoảng chọn.
- Không đủ dữ liệu thì hiển thị empty state.

### US11 Hồ sơ sức khỏe
- Người dùng tự nhập, sửa, xóa chỉ số.
- Có đơn vị và thời điểm ghi nhận.
- Dữ liệu bất thường chỉ kích hoạt thông báo an toàn, không kết luận bệnh.
- Hiển thị khuyến nghị tham khảo chuyên gia y tế khi có dấu hiệu đáng lo ngại.

## 9. MVP 8 tuần
Sprint 1 (Tuần 1): khảo sát, persona, user flow, wireframe, design system, database schema.
Sprint 2 (Tuần 2): khởi tạo Flutter, navigation, onboarding, hồ sơ cơ bản, local storage.
Sprint 3 (Tuần 3-4): danh mục bài tập, tạo kế hoạch, màn hình buổi tập, set log, offline save.
Sprint 4 (Tuần 5): lịch tập, lịch sử, thống kê tiến bộ và chỉ số sức khỏe.
Sprint 5 (Tuần 6): Laravel API, MySQL, auth, sync queue, xử lý xung đột cơ bản.
Sprint 6 (Tuần 7): thông báo, accessibility, bảo mật dữ liệu, kiểm thử chức năng và offline.
Sprint 7 (Tuần 8): sửa lỗi, kiểm thử thiết bị thật, tối ưu, tài liệu hướng dẫn, đóng gói demo.

## 10. An toàn và quyền riêng tư
- Không đưa ra chẩn đoán, dự đoán bệnh hoặc khuyến nghị điều trị.
- Ngưỡng cảnh báo phải được chuyên gia y tế thẩm định trước khi dùng trong sản phẩm thật.
- Cho phép bỏ qua các chỉ số nhạy cảm; xin quyền rõ ràng nếu đọc dữ liệu từ thiết bị.
- Mã hóa dữ liệu nhạy cảm và token; hỗ trợ xuất/xóa dữ liệu.
- Không chia sẻ dữ liệu sức khỏe cho bên thứ ba khi chưa có sự đồng ý rõ ràng.
