import '../models/recovery_models.dart';

class RecoveryEngine {
  const RecoveryEngine();

  RecoveryAssessment assess({
    required String date,
    WellnessCheckIn? checkIn,
    SleepRecord? sleepRecord,
  }) {
    // 1. Safety Override: red flags always take precedence before any scoring.
    if (checkIn != null && checkIn.redFlags.isNotEmpty) {
      final flagLabels = checkIn.redFlags.map((f) => f.label).join(', ');
      final hasEmergencyFlag = checkIn.redFlags.any((f) =>
          f == RedFlagSymptom.chestPain ||
          f == RedFlagSymptom.severeShortnessOfBreath ||
          f == RedFlagSymptom.fainting);

      final warning = hasEmergencyFlag
          ? 'Bạn đang ghi nhận dấu hiệu nghiêm trọng ($flagLabels). Hãy ngừng tập luyện ngay lập tức và tìm kiếm hỗ trợ y tế khẩn cấp.'
          : 'Bạn đang ghi nhận dấu hiệu cảnh báo ($flagLabels). Hãy ngừng tập luyện và tham khảo ý kiến chuyên gia y tế trước khi vận động lại.';

      return RecoveryAssessment(
        date: date,
        status: RecoveryStatus.safetyAlert,
        score: null,
        reasons: ['Ghi nhận dấu hiệu cảnh báo: $flagLabels.'],
        missingDataNotes: const [],
        safetyWarning: warning,
        recommendation: RecoveryRecommendation(
          title: 'Dừng tập luyện để đảm bảo an toàn',
          content: warning,
          reason: 'Phát hiện dấu hiệu cảnh báo trong check-in hôm nay.',
          priority: RecoveryPriority.critical,
          actionType: RecoveryActionType.stopAndSeekCare,
        ),
      );
    }

    // Merge sleep data from SleepRecord if check-in omits it.
    final sleepDuration = checkIn?.sleepDurationMinutes ?? sleepRecord?.durationMinutes;
    final sleepQuality = checkIn?.sleepQuality ?? sleepRecord?.quality;
    final fatigue = checkIn?.fatigue;
    final sorenessMap = checkIn?.muscleSoreness ?? const <String, int>{};
    final stress = checkIn?.stress;
    final perceived = checkIn?.perceivedRecovery;

    final missing = <String>[];
    if (fatigue == null) missing.add('Mức độ mệt mỏi');
    if (sleepDuration == null && sleepQuality == null) {
      missing.add('Thông tin giấc ngủ');
    }
    if (sorenessMap.isEmpty) missing.add('Đau nhức cơ (nếu có)');
    if (stress == null) missing.add('Mức độ căng thẳng');

    var weightedSum = 0.0;
    var totalWeight = 0.0;
    var factorCount = 0;
    final positiveReasons = <String>[];
    final negativeReasons = <String>[];

    // Fatigue (weight 30)
    if (fatigue != null) {
      factorCount++;
      const scoreMap = {1: 100.0, 2: 80.0, 3: 60.0, 4: 35.0, 5: 15.0};
      final s = scoreMap[fatigue.clamp(1, 5)] ?? 60.0;
      weightedSum += s * 30;
      totalWeight += 30;
      if (fatigue >= 4) {
        negativeReasons.add('Bạn tự đánh giá mức độ mệt mỏi khá cao ($fatigue/5).');
      } else if (fatigue <= 2) {
        positiveReasons.add('Mức độ mệt mỏi thấp ($fatigue/5).');
      }
    }

    // Sleep duration (weight 25)
    if (sleepDuration != null && sleepDuration > 0) {
      factorCount++;
      double s;
      if (sleepDuration >= 420) {
        s = 95.0;
        positiveReasons.add(
          'Thời lượng ngủ đạt ${(sleepDuration / 60).toStringAsFixed(1)} giờ.',
        );
      } else if (sleepDuration >= 360) {
        s = 72.0;
      } else if (sleepDuration >= 300) {
        s = 50.0;
        negativeReasons.add(
          'Thời lượng ngủ hơi ngắn (${(sleepDuration / 60).toStringAsFixed(1)} giờ).',
        );
      } else {
        s = 25.0;
        negativeReasons.add(
          'Thời lượng ngủ thấp (${(sleepDuration / 60).toStringAsFixed(1)} giờ).',
        );
      }
      weightedSum += s * 25;
      totalWeight += 25;
    }

    // Sleep quality (weight 15)
    if (sleepQuality != null) {
      factorCount++;
      final s = (sleepQuality.clamp(1, 5) * 20).toDouble();
      weightedSum += s * 15;
      totalWeight += 15;
      if (sleepQuality <= 2) {
        negativeReasons.add('Chất lượng giấc ngủ thấp ($sleepQuality/5).');
      } else if (sleepQuality >= 4) {
        positiveReasons.add('Chất lượng giấc ngủ tốt ($sleepQuality/5).');
      }
    }

    // Muscle soreness (weight 15, only when user explicitly reported soreness)
    if (sorenessMap.isNotEmpty) {
      factorCount++;
      final maxSoreness = sorenessMap.values.reduce((a, b) => a > b ? a : b);
      final soreMuscles = sorenessMap.entries
          .where((e) => e.value >= 5)
          .map((e) => '${e.key} (${e.value}/10)')
          .toList();

      double s;
      if (maxSoreness <= 2) {
        s = 90.0;
      } else if (maxSoreness <= 5) {
        s = 65.0;
      } else if (maxSoreness <= 7) {
        s = 40.0;
      } else {
        s = 20.0;
      }
      weightedSum += s * 15;
      totalWeight += 15;

      if (soreMuscles.isNotEmpty) {
        negativeReasons.add(
          'Còn đau nhức cơ ở: ${soreMuscles.join(', ')}.',
        );
      } else if (maxSoreness <= 2) {
        positiveReasons.add('Cơ bắp ít đau nhức.');
      }
    }

    // Stress (weight 10)
    if (stress != null) {
      factorCount++;
      const scoreMap = {1: 95.0, 2: 80.0, 3: 60.0, 4: 40.0, 5: 20.0};
      final s = scoreMap[stress.clamp(1, 5)] ?? 60.0;
      weightedSum += s * 10;
      totalWeight += 10;
      if (stress >= 4) {
        negativeReasons.add('Mức độ căng thẳng cao ($stress/5).');
      }
    }

    // Perceived recovery (weight 15)
    if (perceived != null) {
      factorCount++;
      final s = switch (perceived) {
        PerceivedRecoveryLevel.veryGood => 95.0,
        PerceivedRecoveryLevel.good => 80.0,
        PerceivedRecoveryLevel.normal => 60.0,
        PerceivedRecoveryLevel.poor => 35.0,
        PerceivedRecoveryLevel.veryPoor => 15.0,
      };
      weightedSum += s * 15;
      totalWeight += 15;
      if (perceived == PerceivedRecoveryLevel.poor ||
          perceived == PerceivedRecoveryLevel.veryPoor) {
        negativeReasons.add('Bạn cảm thấy mức độ phục hồi ${perceived.label.toLowerCase()}.');
      }
    }

    // Require at least 2 real data factors so missing data never looks falsely positive.
    if (factorCount < 2 || totalWeight <= 0) {
      return RecoveryAssessment(
        date: date,
        status: RecoveryStatus.insufficientData,
        score: null,
        reasons: const ['Chưa đủ dữ liệu để đánh giá khả năng phục hồi.'],
        missingDataNotes: missing,
        recommendation: const RecoveryRecommendation(
          title: 'Thực hiện check-in để đánh giá phục hồi',
          content:
              'Chưa đủ dữ liệu để đánh giá khả năng phục hồi. Hãy ghi nhận thêm mức độ mệt mỏi hoặc giấc ngủ của bạn.',
          reason: 'Thiếu dữ liệu check-in trong ngày.',
          priority: RecoveryPriority.low,
          actionType: RecoveryActionType.reviewTomorrow,
        ),
      );
    }

    final finalScore = (weightedSum / totalWeight).round().clamp(0, 100);
    final reasons = [
      ...negativeReasons,
      if (negativeReasons.isEmpty) ...positiveReasons,
    ];
    if (reasons.isEmpty) {
      reasons.add('Dựa trên các chỉ số bạn đã tự ghi nhận hôm nay.');
    }

    if (finalScore >= 72) {
      return RecoveryAssessment(
        date: date,
        status: RecoveryStatus.ready,
        score: finalScore,
        reasons: reasons,
        missingDataNotes: missing,
        recommendation: RecoveryRecommendation(
          title: 'Có thể tiếp tục kế hoạch tập luyện',
          content:
              'Các chỉ số tự ghi nhận cho thấy bạn đang phục hồi tương đối tốt. Vẫn hãy lắng nghe cảm nhận cơ thể trong lúc tập.',
          reason: reasons.join(' '),
          priority: RecoveryPriority.low,
          actionType: RecoveryActionType.continuePlanned,
        ),
      );
    }

    if (finalScore >= 45) {
      final hasSoreness = sorenessMap.values.any((v) => v >= 5);
      return RecoveryAssessment(
        date: date,
        status: RecoveryStatus.moderate,
        score: finalScore,
        reasons: reasons,
        missingDataNotes: missing,
        recommendation: RecoveryRecommendation(
          title: hasSoreness ? 'Cân nhắc giảm số hiệp' : 'Cân nhắc giảm cường độ',
          content:
              'Có dấu hiệu mệt mỏi hoặc phục hồi chưa hoàn toàn. Bạn có thể giảm cường độ hoặc số hiệp và theo dõi cảm nhận cơ thể.',
          reason: reasons.join(' '),
          priority: RecoveryPriority.medium,
          actionType: hasSoreness
              ? RecoveryActionType.reduceSets
              : RecoveryActionType.reduceIntensity,
        ),
      );
    }

    return RecoveryAssessment(
      date: date,
      status: RecoveryStatus.recoveryNeeded,
      score: finalScore,
      reasons: reasons,
      missingDataNotes: missing,
      recommendation: RecoveryRecommendation(
        title: 'Ưu tiên nghỉ ngơi hoặc vận động nhẹ',
        content:
            'Bạn đang có nhiều dấu hiệu mệt mỏi hoặc đau nhức. Cân nhắc nghỉ ngơi hôm nay hoặc chọn buổi giãn cơ/đi bộ nhẹ, không cố tập nặng.',
        reason: reasons.join(' '),
        priority: RecoveryPriority.high,
        actionType: RecoveryActionType.takeRestDay,
      ),
    );
  }
}
