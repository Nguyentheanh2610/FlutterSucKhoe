# GĐ6 – Intent Detection (`g6_1_intent_detection.md`)

## 1. Chuẩn hóa văn bản (`AssistantTextNormalizer`)
- Chuyển chữ thường, loại bỏ khoảng trắng thừa, bỏ dấu tiếng Việt đầy đủ để hỗ trợ cả câu hỏi có dấu và không dấu.

## 2. Các Intent được hỗ trợ (`AssistantIntent`)
- `greeting`, `workoutRecommendation`, `workoutToday`, `workoutHistory`, `workoutConsistency`, `progressSummary`, `progressExplanation`, `weightAnalysis`, `sleepAnalysis`, `recoveryStatus`, `restRecommendation`, `planExplanation`, `missedWorkout`, `exerciseInformation`, `appHelp`, `unsupported`, `unknown`.

## 3. Chấm điểm & Confidence (`AssistantIntentDetector`)
- Sử dụng bảng quy tắc từ khóa & cụm từ có trọng số (`strongPhrases`: +0.65, `keywords`: +0.28, khớp tên bài tập trong `ExerciseSeedData.exercises`: +0.45), chuẩn hóa trong `[0.0, 0.98]`.
- Trích xuất tham số: `muscleGroup`, `level` (`Beginner`/`Intermediate`/`Advanced`), `equipment`, `exerciseId`/`exerciseName`, và cờ `emergency` cho triệu chứng nguy hiểm.
- Khi `confidence < 0.35` (hoặc `< 0.25` thành `unknown`), trả về thông báo trung thực chưa hiểu rõ và gợi ý các câu hỏi phù hợp.
