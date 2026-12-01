import '../core/date_time_utils.dart';
import '../models/assistant_models.dart';
import '../models/fitness_models.dart';
import '../models/gamification_models.dart';
import '../models/recovery_models.dart';
import '../models/training_plan_models.dart';
import 'adaptive_plan_engine.dart';
import 'progress_analytics_service.dart';
import 'progress_insight_engine.dart';
import 'recovery_engine.dart';

class AssistantTextNormalizer {
  static const String _diacritics =
      'áàảãạăắằẳẵặâấầẩẫậéèẻẽẹêếềểễệíìỉĩịóòỏõọôốồổỗộơớờởỡợúùủũụưứừửữựýỳỷỹỵđ';
  static const String _replacements =
      'aaaaaaaaaaaaaaaaaeeeeeeeeeeeiiiiiooooooooooooooooouuuuuuuuuuuyyyyyd';

  static String normalize(String input) {
    final lower = input.trim().toLowerCase();
    final buf = StringBuffer();
    for (var i = 0; i < lower.length; i++) {
      final ch = lower[i];
      final idx = _diacritics.indexOf(ch);
      buf.write(idx >= 0 ? _replacements[idx] : ch);
    }
    return buf.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
  }
}

class _IntentRule {
  final AssistantIntent intent;
  final List<String> strongPhrases;
  final List<String> keywords;

  const _IntentRule({
    required this.intent,
    this.strongPhrases = const [],
    this.keywords = const [],
  });
}

class AssistantIntentDetector {
  const AssistantIntentDetector();

  static const List<_IntentRule> _rules = [
    _IntentRule(
      intent: AssistantIntent.greeting,
      strongPhrases: ['xin chao', 'chao ban', 'hello', 'hi assistant'],
      keywords: ['chao', 'hi', 'hey'],
    ),
    _IntentRule(
      intent: AssistantIntent.missedWorkout,
      strongPhrases: [
        'bo lo buoi tap',
        'lo buoi tap',
        'khong the tap hom nay',
        'chuyen lich tap',
        'doi lich tap',
        'quen tap hom qua',
      ],
      keywords: ['bo lo', 'lo lich', 'chuyen lich', 'doi lich', 'nghi buoi'],
    ),
    _IntentRule(
      intent: AssistantIntent.workoutToday,
      strongPhrases: [
        'hom nay toi nen tap gi',
        'hom nay tap gi',
        'buoi tap hom nay',
        'lich tap hom nay',
      ],
      keywords: ['hom nay', 'tap gi'],
    ),
    _IntentRule(
      intent: AssistantIntent.workoutRecommendation,
      strongPhrases: [
        'goi y buoi tap',
        'goi y bai tap',
        'nen tap nhom co nao',
        'bai tap phu hop',
        'nen tap gi',
      ],
      keywords: ['goi y', 'de xuat', 'chon bai', 'nhom co nao'],
    ),
    _IntentRule(
      intent: AssistantIntent.progressExplanation,
      strongPhrases: [
        'vi sao tien do',
        'tai sao tien do',
        'vi sao tuan nay tap it',
        'toi dang tien bo hay chung lai',
        'volume cua toi co tang khong',
        'giai thich tien do',
      ],
      keywords: ['vi sao', 'tai sao', 'giai thich', 'chung lai', 'volume'],
    ),
    _IntentRule(
      intent: AssistantIntent.workoutConsistency,
      strongPhrases: [
        'toi co dang tap du khong',
        'tap deu khong',
        'co tap deu khong',
        'chuoi tuan',
        'muc tieu tuan',
      ],
      keywords: ['deu dan', 'tap deu', 'tap du', 'muc tieu tuan', 'streak'],
    ),
    _IntentRule(
      intent: AssistantIntent.workoutHistory,
      strongPhrases: [
        'tuan nay toi da tap duoc bao nhieu',
        'tuan nay toi tap duoc may buoi',
        'da tap bao nhieu buoi',
        'lich su tap luyen',
      ],
      keywords: ['may buoi', 'bao nhieu buoi', 'lich su tap', 'da tap'],
    ),
    _IntentRule(
      intent: AssistantIntent.progressSummary,
      strongPhrases: [
        'tien do tap luyen',
        'tien do cua toi',
        'tong ket tien do',
        'ket qua tap luyen',
      ],
      keywords: ['tien do', 'thong ke', 'tong ket', 'phan tich'],
    ),
    _IntentRule(
      intent: AssistantIntent.weightAnalysis,
      strongPhrases: [
        'sao dao nay toi tang can',
        'xu huong can nang',
        'can nang cua toi',
        'giam can',
        'tang can',
      ],
      keywords: ['can nang', 'kg', 'tang can', 'giam can', 'chi so co the'],
    ),
    _IntentRule(
      intent: AssistantIntent.sleepAnalysis,
      strongPhrases: [
        'toi da ngu du chua',
        'giac ngu cua toi',
        'ngu bao nhieu tieng',
        'chat luong giac ngu',
      ],
      keywords: ['giac ngu', 'ngu du', 'thieu ngu', 'mat ngu', 'ngu'],
    ),
    _IntentRule(
      intent: AssistantIntent.restRecommendation,
      strongPhrases: [
        'toi co nen nghi ngoi hom nay',
        'co nen nghi ngoi',
        'hom nay co nen tap khong',
        'nhom co nao dang dau nhuc',
        'vi sao toi cam thay met',
      ],
      keywords: ['nghi ngoi', 'dau nhuc', 'met moi', 'qua tai', 'co nen tap'],
    ),
    _IntentRule(
      intent: AssistantIntent.recoveryStatus,
      strongPhrases: [
        'trang thai phuc hoi',
        'kha nang phuc hoi',
        'diem phuc hoi',
        'san sang tap',
      ],
      keywords: ['phuc hoi', 'recovery', 'check in', 'checkin'],
    ),
    _IntentRule(
      intent: AssistantIntent.planExplanation,
      strongPhrases: [
        'ke hoach tap luyen cua toi',
        'giai thich ke hoach',
        'lich tap tuan nay',
      ],
      keywords: ['ke hoach', 'lich trinh', 'plan'],
    ),
    _IntentRule(
      intent: AssistantIntent.exerciseInformation,
      strongPhrases: [
        'tac dong nhom co nao',
        'can thiet bi gi',
        'thay bai nay bang bai nao',
        'phu hop voi nguoi moi',
        'huong dan bai tap',
      ],
      keywords: ['bai tap', 'thay the', 'thiet bi', 'tac dong', 'ky thuat'],
    ),
    _IntentRule(
      intent: AssistantIntent.appHelp,
      strongPhrases: [
        'cach tao buoi tap',
        'cach su dung',
        'cach ghi set',
        'cach tao ke hoach',
        'cach ghi nhan can nang',
        'cach ghi nhan giac ngu',
        'cach dong bo',
        'huong dan su dung',
      ],
      keywords: ['cach', 'lam sao de', 'huong dan', 'tinh nang', 'dong bo'],
    ),
    _IntentRule(
      intent: AssistantIntent.gamificationStatus,
      strongPhrases: [
        'toi dang o level may',
        'bao nhieu xp',
        'mo khoa huy hieu',
        'thu thach nao',
        'streak tuan nay',
      ],
      keywords: ['level', 'xp', 'huy hieu', 'thanh tich', 'thu thach', 'challenge', 'ky luc'],
    ),
    _IntentRule(
      intent: AssistantIntent.unsupported,
      strongPhrases: [
        'ke don thuoc',
        'chan doan benh',
        'uong thuoc gi',
        'thoi tiet hom nay',
        'gia vang',
        'chung khoan',
      ],
      keywords: ['thuoc', 'benh ly', 'chinh tri', 'thoi tiet', 'chung khoan'],
    ),
  ];

  static const List<String> _emergencyPhrases = [
    'dau nguc',
    'kho tho nghiem trong',
    'ngat xiu',
    'gan ngat',
    'chong mat nghiem trong',
    'dau du doi dot ngot',
  ];

  static const Map<String, List<String>> _muscleKeywords = {
    'Ngực': ['nguc', 'chest'],
    'Lưng': ['lung', 'back'],
    'Vai': ['vai', 'shoulder'],
    'Đùi trước': ['chan', 'dui', 'leg', 'squat'],
    'Mông': ['mong', 'glute'],
    'Bụng / Core': ['bung', 'core', 'abs'],
    'Tay trước': ['tay truoc', 'bicep'],
    'Tay sau': ['tay sau', 'tricep'],
  };

  AssistantIntentMatch detect(
    String rawInput, {
    List<Exercise> exercises = const [],
  }) {
    final norm = AssistantTextNormalizer.normalize(rawInput);
    if (norm.isEmpty) {
      return const AssistantIntentMatch(
        intent: AssistantIntent.unknown,
        confidence: 0.0,
      );
    }

    final params = <String, String>{};
    for (final phrase in _emergencyPhrases) {
      if (norm.contains(phrase)) {
        params['emergency'] = 'true';
        return AssistantIntentMatch(
          intent: AssistantIntent.restRecommendation,
          confidence: 0.99,
          parameters: params,
          matchedKeywords: [phrase],
        );
      }
    }

    // Extract muscle group, level, equipment, and exercise name
    for (final entry in _muscleKeywords.entries) {
      if (entry.value.any((k) => norm.contains(k))) {
        params['muscleGroup'] = entry.key;
        break;
      }
    }
    if (norm.contains('nguoi moi') || norm.contains('beginner')) {
      params['level'] = 'Beginner';
    } else if (norm.contains('trung cap') || norm.contains('intermediate')) {
      params['level'] = 'Intermediate';
    } else if (norm.contains('nang cao') || norm.contains('advanced')) {
      params['level'] = 'Advanced';
    }

    if (norm.contains('khong can thiet bi') ||
        norm.contains('khong dung cu') ||
        norm.contains('tai nha')) {
      params['equipment'] = 'Không cần dụng cụ';
    } else if (norm.contains('ta don') || norm.contains('dumbbell')) {
      params['equipment'] = 'Tạ đơn';
    }

    for (final ex in exercises) {
      final exNorm = AssistantTextNormalizer.normalize(ex.name);
      final enNorm = AssistantTextNormalizer.normalize(ex.englishName);
      if ((exNorm.length >= 4 && norm.contains(exNorm)) ||
          (enNorm.length >= 4 && norm.contains(enNorm))) {
        params['exerciseId'] = ex.id;
        params['exerciseName'] = ex.name;
        break;
      }
    }

    AssistantIntent bestIntent = AssistantIntent.unknown;
    var bestScore = 0.0;
    var bestMatches = <String>[];

    for (final rule in _rules) {
      var score = 0.0;
      final matched = <String>[];
      for (final p in rule.strongPhrases) {
        if (norm.contains(p)) {
          score += 0.65;
          matched.add(p);
        }
      }
      for (final k in rule.keywords) {
        if (norm.contains(k)) {
          score += 0.28;
          matched.add(k);
        }
      }
      if (rule.intent == AssistantIntent.exerciseInformation &&
          params.containsKey('exerciseId')) {
        score += 0.45;
        matched.add(params['exerciseName']!);
      }
      if (score > bestScore) {
        bestScore = score;
        bestIntent = rule.intent;
        bestMatches = matched;
      }
    }

    final clamped = bestScore.clamp(0.0, 0.98);
    if (clamped < 0.25) {
      return AssistantIntentMatch(
        intent: AssistantIntent.unknown,
        confidence: clamped,
        parameters: params,
      );
    }

    return AssistantIntentMatch(
      intent: bestIntent,
      confidence: clamped,
      parameters: params,
      matchedKeywords: bestMatches,
    );
  }
}

class AssistantUserContext {
  final String? accountId;
  final TrainingProfile? trainingProfile;
  final TrainingPlan? activePlan;
  final PlannedWorkout? todaysPlannedWorkout;
  final ActiveWorkoutState? activeWorkout;
  final List<WorkoutSession> completedSessions;
  final int weeklyGoal;
  final WorkoutSummaryMetrics summaryAll;
  final WorkoutSummaryMetrics summaryThisWeek;
  final ConsistencySummary consistency;
  final WeightTrendSummary weightTrend30d;
  final List<SleepRecord> sleep7d;
  final RecoveryAssessment todaysRecovery;
  final WellnessCheckIn? todaysCheckIn;
  final List<ProgressInsight> insights;
  final Map<String, PlannedSessionStatus> weeklyPlanStatuses;
  final PlanProgressSummary? planProgress;
  final List<Exercise> exercises;
  final AssistantDataAvailability dataAvailability;
  final GamificationState? gamification;

  const AssistantUserContext({
    this.accountId,
    required this.trainingProfile,
    required this.activePlan,
    required this.todaysPlannedWorkout,
    required this.activeWorkout,
    required this.completedSessions,
    required this.weeklyGoal,
    required this.summaryAll,
    required this.summaryThisWeek,
    required this.consistency,
    required this.weightTrend30d,
    required this.sleep7d,
    required this.todaysRecovery,
    required this.todaysCheckIn,
    required this.insights,
    required this.weeklyPlanStatuses,
    required this.planProgress,
    required this.exercises,
    required this.dataAvailability,
    this.gamification,
  });
}

class AssistantContextBuilder {
  final ProgressAnalyticsService _analytics;
  final ProgressInsightEngine _insightEngine;
  final RecoveryEngine _recoveryEngine;
  final AdaptivePlanEngine _adaptiveEngine;

  AssistantContextBuilder({
    ProgressAnalyticsService analytics = const ProgressAnalyticsService(),
    ProgressInsightEngine insightEngine = const ProgressInsightEngine(),
    RecoveryEngine recoveryEngine = const RecoveryEngine(),
    AdaptivePlanEngine? adaptiveEngine,
  })  : _analytics = analytics,
        _insightEngine = insightEngine,
        _recoveryEngine = recoveryEngine,
        _adaptiveEngine = adaptiveEngine ?? const AdaptivePlanEngine();

  AssistantUserContext build({
    String? accountId,
    required TrainingProfile? trainingProfile,
    required TrainingPlan? currentPlan,
    required ActiveWorkoutState? activeWorkout,
    required List<WorkoutSession> sessions,
    required List<HealthMetric> metrics,
    required List<SleepRecord> sleepRecords,
    required List<WellnessCheckIn> wellnessCheckIns,
    required List<Exercise> exercises,
    required int weeklyGoal,
    GamificationState? gamification,
    DateTime? nowOverride,
  }) {
    final now = nowOverride ?? DateTime.now();
    final todayStr = DateTimeUtils.toVietnamDateString(now);
    final todayWeekday = DateTimeUtils.toVietnamWallClock(now).weekday;

    final activePlan =
        currentPlan != null && currentPlan.status == TrainingPlanStatus.active
            ? currentPlan
            : null;
    final todaysPlanned = activePlan?.workouts
        .where((w) => w.weekday == todayWeekday)
        .firstOrNull;

    final completed = _analytics.completedSessions(sessions);
    final summaryAll = _analytics.summarizeWorkouts(
      completed,
      range: ProgressTimeRange.all,
      nowOverride: now,
    );
    final summaryWeek = _analytics.summarizeWorkouts(
      completed,
      range: ProgressTimeRange.days7,
      nowOverride: now,
    );
    final consistency = _analytics.consistencySummary(
      completed,
      weeklyGoal: weeklyGoal,
      nowOverride: now,
    );
    final weightTrend = _analytics.weightTrend(
      metrics,
      range: BodyTimeRange.days30,
      nowOverride: now,
    );
    final sleep7d = _analytics.sleepInDays(
      sleepRecords,
      days: 7,
      nowOverride: now,
    );

    final todaysSleep = sleepRecords
        .where((s) => !s.isDeleted && s.date == todayStr)
        .firstOrNull;
    final todaysCheckIn = wellnessCheckIns
        .where((c) => !c.isDeleted && c.date == todayStr)
        .firstOrNull;
    final todaysRecovery = _recoveryEngine.assess(
      date: todayStr,
      checkIn: todaysCheckIn,
      sleepRecord: todaysSleep,
    );

    final insights = _insightEngine.generate(
      sessions: completed,
      metrics: metrics,
      sleepRecords: sleepRecords,
      checkIns: wellnessCheckIns,
      weeklyGoal: weeklyGoal,
      nowOverride: now,
    );

    final statuses = activePlan == null
        ? const <String, PlannedSessionStatus>{}
        : _adaptiveEngine.resolveWeeklyStatuses(
            plan: activePlan,
            sessions: completed,
            nowOverride: now,
          );
    final planProgress = activePlan == null
        ? null
        : _adaptiveEngine.calculateProgress(
            plan: activePlan,
            sessions: completed,
            nowOverride: now,
          );

    final availability = AssistantDataAvailability(
      hasCompletedWorkouts: completed.isNotEmpty,
      hasActivePlan: activePlan != null,
      hasTrainingProfile: trainingProfile != null,
      hasSleepData: sleepRecords.any((s) => !s.isDeleted),
      hasCheckInData: wellnessCheckIns.any((c) => !c.isDeleted),
      hasWeightData: metrics.any((m) => !m.isDeleted && m.type == 'Cân nặng'),
    );

    return AssistantUserContext(
      accountId: accountId,
      trainingProfile: trainingProfile,
      activePlan: activePlan,
      todaysPlannedWorkout: todaysPlanned,
      activeWorkout: activeWorkout,
      completedSessions: completed,
      weeklyGoal: weeklyGoal,
      summaryAll: summaryAll,
      summaryThisWeek: summaryWeek,
      consistency: consistency,
      weightTrend30d: weightTrend,
      sleep7d: sleep7d,
      todaysRecovery: todaysRecovery,
      todaysCheckIn: todaysCheckIn,
      insights: insights,
      weeklyPlanStatuses: statuses,
      planProgress: planProgress,
      exercises: exercises,
      dataAvailability: availability,
      gamification: gamification,
    );
  }
}

class FitTrackAssistantEngine {
  final AssistantIntentDetector _detector;
  final ProgressAnalyticsService _analytics;

  const FitTrackAssistantEngine({
    AssistantIntentDetector detector = const AssistantIntentDetector(),
    ProgressAnalyticsService analytics = const ProgressAnalyticsService(),
  })  : _detector = detector,
        _analytics = analytics;

  List<String> buildSuggestedQuestions(
    AssistantUserContext ctx, {
    String? currentScreen,
  }) {
    final list = <String>[];
    if (currentScreen == 'progress') {
      list.add('Tiến độ tập luyện của tôi thế nào?');
      list.add('Vì sao tiến độ của tôi đang chậm?');
    } else if (currentScreen == 'workout') {
      list.add('Hôm nay tôi nên tập gì?');
      list.add('Gợi ý bài tập phù hợp với mục tiêu của tôi.');
    }

    if (ctx.todaysPlannedWorkout != null) {
      list.add('Hôm nay tôi nên tập gì?');
    } else if (!ctx.dataAvailability.hasActivePlan) {
      list.add('Cách tạo kế hoạch tập luyện?');
    }

    if (!ctx.dataAvailability.hasSleepData) {
      list.add('Cách ghi nhận giấc ngủ?');
    } else {
      list.add('Tôi có nên nghỉ ngơi hôm nay?');
    }

    list.addAll([
      'Tuần này tôi đã tập được bao nhiêu?',
      'Tôi có đang tập đủ không?',
      'Tôi bỏ lỡ buổi tập hôm qua thì nên làm gì?',
    ]);

    return list.toSet().take(5).toList();
  }

  AssistantResponse respond(
    String userQuery,
    AssistantUserContext ctx, {
    DateTime? nowOverride,
  }) {
    final match = _detector.detect(userQuery, exercises: ctx.exercises);

    if (match.parameters['emergency'] == 'true') {
      return _buildEmergencySafetyResponse(ctx, match);
    }

    if (match.intent == AssistantIntent.unknown ||
        (match.confidence < 0.35 &&
            match.intent != AssistantIntent.greeting)) {
      return AssistantResponse(
        text:
            'Mình chưa hiểu rõ câu hỏi của bạn nên không muốn đoán sai. Bạn có thể chọn một câu hỏi gợi ý bên dưới hoặc diễn đạt cụ thể hơn về buổi tập, tiến độ, cân nặng, giấc ngủ hoặc phục hồi.',
        intent: AssistantIntent.unknown,
        confidence: match.confidence,
        suggestions: buildSuggestedQuestions(ctx),
        dataAvailability: ctx.dataAvailability,
      );
    }

    switch (match.intent) {
      case AssistantIntent.greeting:
        return _handleGreeting(ctx, match);
      case AssistantIntent.workoutToday:
      case AssistantIntent.workoutRecommendation:
        return _handleWorkoutRecommendation(ctx, match);
      case AssistantIntent.workoutHistory:
      case AssistantIntent.workoutConsistency:
      case AssistantIntent.progressSummary:
      case AssistantIntent.progressExplanation:
        return _handleProgress(ctx, match, nowOverride: nowOverride);
      case AssistantIntent.weightAnalysis:
        return _handleWeightAnalysis(ctx, match);
      case AssistantIntent.sleepAnalysis:
        return _handleSleepAnalysis(ctx, match);
      case AssistantIntent.recoveryStatus:
      case AssistantIntent.restRecommendation:
        return _handleRecovery(ctx, match);
      case AssistantIntent.planExplanation:
      case AssistantIntent.missedWorkout:
        return _handlePlanAndMissed(ctx, match);
      case AssistantIntent.exerciseInformation:
        return _handleExerciseInfo(ctx, match);
      case AssistantIntent.appHelp:
        return _handleAppHelp(userQuery, ctx, match);
      case AssistantIntent.gamificationStatus:
        return _handleGamificationStatus(ctx, match);
      case AssistantIntent.unsupported:
        return AssistantResponse(
          text:
              'FitTrack Assistant chỉ hỗ trợ các nội dung về tập luyện, chỉ số cơ thể cơ bản, phục hồi và hướng dẫn sử dụng FitTrack VN. Mình không thể tư vấn y khoa, kê đơn thuốc hay các chủ đề ngoài phạm vi này.',
          intent: AssistantIntent.unsupported,
          confidence: match.confidence,
          suggestions: buildSuggestedQuestions(ctx),
          dataAvailability: ctx.dataAvailability,
        );
      case AssistantIntent.unknown:
        return AssistantResponse(
          text: 'Mình chưa hiểu rõ câu hỏi của bạn.',
          intent: AssistantIntent.unknown,
          confidence: match.confidence,
          suggestions: buildSuggestedQuestions(ctx),
          dataAvailability: ctx.dataAvailability,
        );
    }
  }

  AssistantResponse _buildEmergencySafetyResponse(
    AssistantUserContext ctx,
    AssistantIntentMatch match,
  ) {
    return AssistantResponse(
      text:
          'Bạn đang nhắc đến triệu chứng cảnh báo nghiêm trọng. Hãy DỪNG TẬP NGAY LẬP TỨC và tìm kiếm hỗ trợ y tế khẩn cấp. FitTrack Assistant không tiếp tục đề xuất bài tập khi có dấu hiệu nguy hiểm.',
      intent: match.intent,
      confidence: match.confidence,
      title: 'Cảnh báo an toàn',
      reason: 'Phát hiện dấu hiệu nguy hiểm cần được kiểm tra y tế ngay.',
      actions: const [
        AssistantAction(
          type: AssistantActionType.openRecoveryDashboard,
          label: 'Xem cảnh báo phục hồi',
        ),
      ],
      dataAvailability: ctx.dataAvailability,
      isSafetyBlocked: true,
    );
  }

  AssistantResponse _handleGreeting(
    AssistantUserContext ctx,
    AssistantIntentMatch match,
  ) {
    final statusNote = ctx.dataAvailability.hasAnyData
        ? 'Hiện mình đã có dữ liệu thực tế của bạn để phân tích tiến độ, phục hồi và gợi ý buổi tập.'
        : 'Hiện bạn chưa có nhiều dữ liệu tập luyện hoặc sức khỏe. Bạn có thể hỏi cách tạo kế hoạch hoặc bắt đầu ghi nhận buổi tập.';
    return AssistantResponse(
      text: 'Xin chào! Mình là FitTrack Assistant. $statusNote',
      intent: AssistantIntent.greeting,
      confidence: match.confidence,
      suggestions: buildSuggestedQuestions(ctx),
      dataAvailability: ctx.dataAvailability,
    );
  }

  AssistantResponse _handleWorkoutRecommendation(
    AssistantUserContext ctx,
    AssistantIntentMatch match,
  ) {
    final rec = ctx.todaysRecovery;

    // 1. Safety Alert override
    if (rec.status == RecoveryStatus.safetyAlert) {
      return AssistantResponse(
        text:
            'Hôm nay hệ thống phục hồi đang ở trạng thái Cảnh báo an toàn. ${rec.safetyWarning ?? rec.recommendation.content} Mình không đề xuất buổi tập lúc này.',
        intent: match.intent,
        confidence: match.confidence,
        title: 'Ngừng tập để đảm bảo an toàn',
        reason: rec.reasons.join(' '),
        actions: const [
          AssistantAction(
            type: AssistantActionType.openRecoveryDashboard,
            label: 'Mở Recovery Dashboard',
          ),
        ],
        dataAvailability: ctx.dataAvailability,
        isSafetyBlocked: true,
      );
    }

    // 2. Recovery Needed
    if (rec.status == RecoveryStatus.recoveryNeeded) {
      return AssistantResponse(
        text:
            'Trạng thái phục hồi hôm nay là Cần phục hồi (${rec.score ?? 0}/100). Bạn nên ưu tiên nghỉ ngơi hoặc vận động giãn cơ nhẹ nhàng thay vì tập nặng.',
        intent: match.intent,
        confidence: match.confidence,
        title: 'Ưu tiên phục hồi hôm nay',
        reason: rec.reasons.join(' '),
        evidence: [
          'Trạng thái RecoveryEngine: ${rec.status.label}',
        ],
        actions: const [
          AssistantAction(
            type: AssistantActionType.openRecoveryDashboard,
            label: 'Xem chi tiết phục hồi',
          ),
          AssistantAction(
            type: AssistantActionType.openExerciseLibrary,
            label: 'Xem bài tập giãn cơ nhẹ',
          ),
        ],
        dataAvailability: ctx.dataAvailability,
      );
    }

    // 3. Active workout already in progress
    if (ctx.activeWorkout != null) {
      return AssistantResponse(
        text:
            'Bạn đang có buổi tập "${ctx.activeWorkout!.title}" chưa hoàn thành. Bạn có thể mở lại buổi tập để tiếp tục ghi nhận.',
        intent: match.intent,
        confidence: match.confidence,
        title: 'Buổi tập đang thực hiện',
        actions: const [
          AssistantAction(
            type: AssistantActionType.openActiveWorkout,
            label: 'Tiếp tục buổi tập',
          ),
        ],
        dataAvailability: ctx.dataAvailability,
      );
    }

    // 4. Planned workout for today (priority over ad-hoc generation)
    final planned = ctx.todaysPlannedWorkout;
    if (planned != null) {
      final exList = planned.exercises
          .take(5)
          .map((e) => '- ${e.exerciseName} (${e.targetSets} hiệp x ${e.targetReps} reps)')
          .join('\n');
      final moderateNote = rec.status == RecoveryStatus.moderate
          ? '\n\nLưu ý phục hồi (Trung bình): Bạn có thể cân nhắc giảm nhẹ mức tạ hoặc bớt 1 hiệp nếu cảm thấy mệt.'
          : rec.status == RecoveryStatus.insufficientData
              ? '\n\nLưu ý: Bạn chưa đủ dữ liệu phục hồi hôm nay, hãy lắng nghe cảm nhận cơ thể trước khi tập.'
              : '';
      return AssistantResponse(
        text:
            'Hôm nay bạn có lịch tập "${planned.title}" (~${planned.estimatedMinutes} phút).$moderateNote\n\nBài tập trong kế hoạch:\n$exList',
        intent: match.intent,
        confidence: match.confidence,
        title: planned.title,
        reason:
            'Ưu tiên buổi tập từ kế hoạch "${ctx.activePlan!.name}" đang áp dụng.',
        evidence: [
          'Mức độ phục hồi: ${rec.status.label}',
          'Số bài tập: ${planned.exercises.length}',
        ],
        actions: [
          AssistantAction(
            type: AssistantActionType.openPlannedWorkout,
            label: 'Mở chi tiết buổi tập',
            targetId: planned.id,
          ),
          const AssistantAction(
            type: AssistantActionType.openTrainingPlan,
            label: 'Xem kế hoạch',
          ),
        ],
        dataAvailability: ctx.dataAvailability,
      );
    }

    if (ctx.activePlan != null &&
        match.parameters['muscleGroup'] == null &&
        match.parameters['equipment'] == null) {
      return AssistantResponse(
        text:
            'Theo kế hoạch "${ctx.activePlan!.name}", hôm nay là Ngày nghỉ phục hồi. Nghỉ ngơi hợp lý giúp cơ bắp hồi phục tốt cho buổi kế tiếp.',
        intent: match.intent,
        confidence: match.confidence,
        title: 'Hôm nay là ngày nghỉ theo lịch',
        reason: 'Tuân thủ lịch nghỉ trong kế hoạch đang áp dụng.',
        actions: const [
          AssistantAction(
            type: AssistantActionType.openTrainingPlan,
            label: 'Xem lịch kế hoạch',
          ),
        ],
        dataAvailability: ctx.dataAvailability,
      );
    }

    // 5. No active plan for today -> filter real Exercise Library by profile & query params
    final reqLevel = match.parameters['level'] ?? ctx.trainingProfile?.level.exerciseLevel;
    final reqEquip = match.parameters['equipment'];
    final reqMuscle = match.parameters['muscleGroup'];
    final profileEquip = ctx.trainingProfile?.availableEquipment ?? const [];

    var candidates = ctx.exercises.where((e) => e.isActive).toList();
    if (reqMuscle != null) {
      final byMuscle = candidates.where((e) => e.muscleGroup == reqMuscle).toList();
      if (byMuscle.isNotEmpty) candidates = byMuscle;
    }
    if (reqLevel != null) {
      final byLevel = candidates.where((e) => e.level == reqLevel).toList();
      if (byLevel.isNotEmpty) candidates = byLevel;
    }
    if (reqEquip != null) {
      final byEquip = candidates.where((e) => e.equipment == reqEquip).toList();
      if (byEquip.isNotEmpty) candidates = byEquip;
    } else if (profileEquip.isNotEmpty) {
      final byProfEquip = candidates
          .where((e) =>
              e.equipment == 'Không cần dụng cụ' ||
              profileEquip.contains(e.equipment))
          .toList();
      if (byProfEquip.isNotEmpty) candidates = byProfEquip;
    }

    if (candidates.isEmpty) {
      return AssistantResponse(
        text:
            'Hiện chưa có bài tập khớp hoàn toàn với bộ lọc trong thư viện hoặc bạn chưa thiết lập hồ sơ tập luyện.',
        intent: match.intent,
        confidence: match.confidence,
        actions: const [
          AssistantAction(
            type: AssistantActionType.openExerciseLibrary,
            label: 'Mở Thư viện bài tập',
          ),
          AssistantAction(
            type: AssistantActionType.openTrainingPlan,
            label: 'Tạo kế hoạch tập',
          ),
        ],
        dataAvailability: ctx.dataAvailability,
      );
    }

    final picked = candidates.take(4).toList();
    final bullets = picked
        .map((e) => '- ${e.name} (${e.muscleGroup} · ${e.equipment})')
        .join('\n');
    final noteMissingPlan = ctx.dataAvailability.hasActivePlan
        ? ''
        : 'Bạn chưa có kế hoạch tập luyện cố định hôm nay. ';

    return AssistantResponse(
      text:
          '${noteMissingPlan}Dựa trên thư viện bài tập${ctx.trainingProfile != null ? ' và hồ sơ (${ctx.trainingProfile!.goal.label}, ${ctx.trainingProfile!.level.label})' : ''}, bạn có thể tham khảo:\n$bullets',
      intent: match.intent,
      confidence: match.confidence,
      title: 'Gợi ý bài tập từ thư viện',
      reason: 'Các bài tập được lọc từ dữ liệu thật trong Exercise Library.',
      evidence: [
        if (reqMuscle != null) 'Nhóm cơ: $reqMuscle',
        if (reqLevel != null) 'Trình độ: $reqLevel',
        'Trạng thái phục hồi: ${rec.status.label}',
      ],
      actions: [
        AssistantAction(
          type: AssistantActionType.openExerciseDetail,
          label: 'Xem ${picked.first.name}',
          targetId: picked.first.id,
        ),
        const AssistantAction(
          type: AssistantActionType.openTrainingPlan,
          label: 'Tạo kế hoạch thông minh',
        ),
      ],
      dataAvailability: ctx.dataAvailability,
    );
  }

  AssistantResponse _handleProgress(
    AssistantUserContext ctx,
    AssistantIntentMatch match, {
    DateTime? nowOverride,
  }) {
    if (!ctx.dataAvailability.hasCompletedWorkouts) {
      return AssistantResponse(
        text:
            'Bạn chưa có buổi tập hoàn thành nào được ghi nhận (các buổi đã hủy hoặc chưa hoàn thành không được tính). Hãy hoàn thành buổi tập đầu tiên để mình phân tích tiến độ.',
        intent: match.intent,
        confidence: match.confidence,
        title: 'Chưa có dữ liệu tiến độ',
        actions: const [
          AssistantAction(
            type: AssistantActionType.openWorkoutTab,
            label: 'Bắt đầu tập luyện',
          ),
        ],
        dataAvailability: ctx.dataAvailability,
      );
    }

    final c = ctx.consistency;
    final durTrend = _analytics.durationTrend(
      ctx.completedSessions,
      range: ProgressTimeRange.weeks4,
      nowOverride: nowOverride,
    );
    final prevMin = durTrend[durTrend.length - 2].value.round();
    final currMin = durTrend.last.value.round();

    final evidence = <String>[
      'Tuần này: ${c.sessionsThisWeek}/${c.weeklyGoal} buổi hoàn thành (${c.activeDaysThisWeek} ngày)',
      'Tổng cộng: ${ctx.summaryAll.completedSessions} buổi · ${ctx.summaryAll.totalMinutes} phút · Volume ${ctx.summaryAll.totalVolume.toStringAsFixed(0)} kg',
    ];

    if (ctx.completedSessions.length < 2) {
      return AssistantResponse(
        text:
            'Bạn mới có 1 buổi tập được ghi nhận (${ctx.summaryAll.totalMinutes} phút) nên mình chưa thể đánh giá xu hướng tăng hay giảm.',
        intent: match.intent,
        confidence: match.confidence,
        title: 'Chưa đủ dữ liệu đánh giá xu hướng',
        evidence: evidence,
        actions: const [
          AssistantAction(
            type: AssistantActionType.openProgressTab,
            label: 'Mở tab Tiến độ',
          ),
        ],
        dataAvailability: ctx.dataAvailability,
      );
    }

    final topInsights = ctx.insights
        .where((i) => !i.isInsufficientData)
        .take(2)
        .map((i) => '- ${i.title}: ${i.evidence}')
        .join('\n');

    final compareText = prevMin > 0
        ? 'Thời lượng tuần này là $currMin phút (tuần trước $prevMin phút).'
        : 'Tuần này bạn đã tập $currMin phút.';

    return AssistantResponse(
      text:
          'Tuần này bạn đã hoàn thành ${c.sessionsThisWeek}/${c.weeklyGoal} buổi (${c.activeDaysThisWeek} ngày tập). $compareText${topInsights.isNotEmpty ? '\n\nĐiểm đáng chú ý:\n$topInsights' : ''}',
      intent: match.intent,
      confidence: match.confidence,
      title: 'Phân tích tiến độ từ dữ liệu thực tế',
      reason: 'Tính toán thống nhất từ ProgressAnalyticsService và InsightEngine.',
      evidence: evidence,
      actions: const [
        AssistantAction(
          type: AssistantActionType.openProgressTab,
          label: 'Xem biểu đồ Tiến độ',
        ),
      ],
      dataAvailability: ctx.dataAvailability,
    );
  }

  AssistantResponse _handleWeightAnalysis(
    AssistantUserContext ctx,
    AssistantIntentMatch match,
  ) {
    final wt = ctx.weightTrend30d;
    if (wt.points.isEmpty) {
      return AssistantResponse(
        text:
            'Bạn chưa có bản ghi cân nặng nào trong 30 ngày qua nên mình chưa thể phân tích biến động.',
        intent: match.intent,
        confidence: match.confidence,
        actions: const [
          AssistantAction(
            type: AssistantActionType.openHealthMetrics,
            label: 'Cập nhật cân nặng',
          ),
        ],
        dataAvailability: ctx.dataAvailability,
      );
    }

    if (!wt.hasEnoughData) {
      return AssistantResponse(
        text:
            'Hiện chỉ có 1 bản ghi cân nặng (${wt.latestWeight!.toStringAsFixed(1)} kg) trong 30 ngày qua. Cần tối thiểu 2 lần đo để xác định xu hướng.',
        intent: match.intent,
        confidence: match.confidence,
        actions: const [
          AssistantAction(
            type: AssistantActionType.openHealthMetrics,
            label: 'Ghi thêm cân nặng',
          ),
        ],
        dataAvailability: ctx.dataAvailability,
      );
    }

    final delta = wt.deltaKg ?? 0.0;
    final deltaStr = delta.abs() < 0.05
        ? 'ổn định'
        : '${delta > 0 ? 'tăng' : 'giảm'} ${delta.abs().toStringAsFixed(1)} kg';
    return AssistantResponse(
      text:
          'Trong 30 ngày qua (qua ${wt.points.length} lần ghi nhận), cân nặng của bạn $deltaStr: từ ${wt.startWeight!.toStringAsFixed(1)} kg đến ${wt.latestWeight!.toStringAsFixed(1)} kg.',
      intent: match.intent,
      confidence: match.confidence,
      title: 'Biến động cân nặng 30 ngày',
      evidence: [
        'Đầu kỳ: ${wt.startWeight!.toStringAsFixed(1)} kg',
        'Gần nhất: ${wt.latestWeight!.toStringAsFixed(1)} kg',
      ],
      actions: const [
        AssistantAction(
          type: AssistantActionType.openProgressTab,
          label: 'Xem biểu đồ Cơ thể',
        ),
      ],
      dataAvailability: ctx.dataAvailability,
    );
  }

  AssistantResponse _handleSleepAnalysis(
    AssistantUserContext ctx,
    AssistantIntentMatch match,
  ) {
    if (ctx.sleep7d.isEmpty) {
      return AssistantResponse(
        text:
            'Bạn chưa ghi nhận giấc ngủ nào trong 7 ngày qua. Hãy nhập giờ đi ngủ và thức dậy để mình tổng hợp thời lượng và chất lượng giấc ngủ.',
        intent: match.intent,
        confidence: match.confidence,
        actions: const [
          AssistantAction(
            type: AssistantActionType.openSleepTracking,
            label: 'Ghi nhận giấc ngủ',
          ),
        ],
        dataAvailability: ctx.dataAvailability,
      );
    }

    final avgMin =
        ctx.sleep7d.fold<int>(0, (s, r) => s + r.durationMinutes) /
            ctx.sleep7d.length;
    final avgHours = (avgMin / 60).toStringAsFixed(1);
    final avgQuality = (ctx.sleep7d.fold<int>(0, (s, r) => s + r.quality) /
            ctx.sleep7d.length)
        .toStringAsFixed(1);

    return AssistantResponse(
      text:
          'Trong 7 ngày qua bạn đã ghi nhận ${ctx.sleep7d.length} đêm ngủ, trung bình $avgHours giờ/đêm (chất lượng TB $avgQuality/5). Số liệu dựa trên dữ liệu bạn tự ghi nhận.',
      intent: match.intent,
      confidence: match.confidence,
      title: 'Tổng hợp giấc ngủ 7 ngày',
      evidence: [
        'Số đêm ghi nhận: ${ctx.sleep7d.length}',
        'Trung bình: $avgHours giờ · Chất lượng $avgQuality/5',
      ],
      actions: const [
        AssistantAction(
          type: AssistantActionType.openSleepTracking,
          label: 'Mở Theo dõi giấc ngủ',
        ),
      ],
      dataAvailability: ctx.dataAvailability,
    );
  }

  AssistantResponse _handleRecovery(
    AssistantUserContext ctx,
    AssistantIntentMatch match,
  ) {
    final rec = ctx.todaysRecovery;
    if (rec.status == RecoveryStatus.safetyAlert) {
      return _buildEmergencySafetyResponse(ctx, match);
    }

    if (rec.status == RecoveryStatus.insufficientData) {
      return AssistantResponse(
        text:
            'Chưa đủ dữ liệu hôm nay để đánh giá mức độ phục hồi (${rec.missingDataNotes.join(', ')}). Bạn hãy làm Wellness Check-in hoặc ghi nhận giấc ngủ trước khi quyết định tập nặng.',
        intent: match.intent,
        confidence: match.confidence,
        title: 'Chưa đủ dữ liệu phục hồi',
        actions: const [
          AssistantAction(
            type: AssistantActionType.openWellnessCheckIn,
            label: 'Wellness Check-in',
          ),
          AssistantAction(
            type: AssistantActionType.openSleepTracking,
            label: 'Ghi giấc ngủ',
          ),
        ],
        dataAvailability: ctx.dataAvailability,
      );
    }

    return AssistantResponse(
      text:
          'Đánh giá phục hồi hôm nay: ${rec.status.label} (${rec.score ?? 0}/100).\n${rec.recommendation.content}\n\nLưu ý: Đây là gợi ý tham khảo từ chỉ số tự ghi nhận, không phải kết luận y khoa.',
      intent: match.intent,
      confidence: match.confidence,
      title: rec.recommendation.title,
      reason: rec.reasons.join(' '),
      actions: const [
        AssistantAction(
          type: AssistantActionType.openRecoveryDashboard,
          label: 'Mở Recovery Dashboard',
        ),
      ],
      dataAvailability: ctx.dataAvailability,
    );
  }

  AssistantResponse _handlePlanAndMissed(
    AssistantUserContext ctx,
    AssistantIntentMatch match,
  ) {
    if (ctx.activePlan == null) {
      return AssistantResponse(
        text:
            'Hiện bạn chưa có kế hoạch tập luyện đang áp dụng. Bạn có thể tạo kế hoạch thông minh phù hợp với mục tiêu, thiết bị và lịch rảnh trong tuần.',
        intent: match.intent,
        confidence: match.confidence,
        actions: const [
          AssistantAction(
            type: AssistantActionType.openTrainingPlan,
            label: 'Tạo kế hoạch tập',
          ),
        ],
        dataAvailability: ctx.dataAvailability,
      );
    }

    final missedCount = ctx.weeklyPlanStatuses.values
        .where((s) => s == PlannedSessionStatus.missed)
        .length;
    final progress = ctx.planProgress;
    final completedText = progress == null
        ? ''
        : ' (${progress.completedThisWeek}/${progress.scheduledThisWeek} buổi tuần này)';

    if (missedCount > 0 || match.intent == AssistantIntent.missedWorkout) {
      return AssistantResponse(
        text:
            'Kế hoạch "${ctx.activePlan!.name}" hiện ghi nhận $missedCount buổi bỏ lỡ trong tuần$completedText.\n\nBạn có thể cân nhắc:\n1. Giữ nguyên lịch và tiếp tục buổi kế tiếp (tránh dồn 2 buổi vào 1 ngày gây quá tải).\n2. Chuyển buổi sang ngày trống trong tuần nếu lịch cho phép.\n3. Giảm nhẹ số hiệp nếu cảm thấy mệt.',
        intent: match.intent,
        confidence: match.confidence,
        title: 'Xử lý lịch tập linh hoạt',
        reason:
            'Trợ lý không tự động thay đổi kế hoạch; bạn có thể điều chỉnh trực tiếp tại màn hình Kế hoạch.',
        actions: const [
          AssistantAction(
            type: AssistantActionType.openTrainingPlan,
            label: 'Mở Kế hoạch tập luyện',
          ),
        ],
        dataAvailability: ctx.dataAvailability,
      );
    }

    return AssistantResponse(
      text:
          'Bạn đang theo kế hoạch "${ctx.activePlan!.name}" (${ctx.activePlan!.daysPerWeek} buổi/tuần)$completedText.',
      intent: match.intent,
      confidence: match.confidence,
      title: ctx.activePlan!.name,
      actions: const [
        AssistantAction(
          type: AssistantActionType.openTrainingPlan,
          label: 'Xem chi tiết kế hoạch',
        ),
      ],
      dataAvailability: ctx.dataAvailability,
    );
  }

  AssistantResponse _handleExerciseInfo(
    AssistantUserContext ctx,
    AssistantIntentMatch match,
  ) {
    final exId = match.parameters['exerciseId'];
    final ex = exId == null
        ? null
        : ctx.exercises.where((e) => e.id == exId).firstOrNull;

    if (ex != null) {
      final alts = ctx.exercises
          .where((e) =>
              e.id != ex.id &&
              e.muscleGroup == ex.muscleGroup &&
              e.isActive)
          .take(3)
          .map((e) => e.name)
          .toList();
      return AssistantResponse(
        text:
            '${ex.name} (${ex.exerciseType} · ${ex.level})\n- Nhóm cơ chính: ${ex.muscleGroup}\n- Thiết bị: ${ex.equipment}\n- Mô tả: ${ex.description}${alts.isNotEmpty ? '\n- Bài thay thế cùng nhóm cơ: ${alts.join(', ')}' : ''}',
        intent: match.intent,
        confidence: match.confidence,
        title: ex.name,
        actions: [
          AssistantAction(
            type: AssistantActionType.openExerciseDetail,
            label: 'Xem chi tiết ${ex.name}',
            targetId: ex.id,
          ),
        ],
        dataAvailability: ctx.dataAvailability,
      );
    }

    return AssistantResponse(
      text:
          'Bạn có thể tìm kiếm bài tập theo nhóm cơ, thiết bị và trình độ trong Thư viện bài tập (48 bài tập có sẵn).',
      intent: match.intent,
      confidence: match.confidence,
      actions: const [
        AssistantAction(
          type: AssistantActionType.openExerciseLibrary,
          label: 'Mở Thư viện bài tập',
        ),
      ],
      dataAvailability: ctx.dataAvailability,
    );
  }

  AssistantResponse _handleAppHelp(
    String rawQuery,
    AssistantUserContext ctx,
    AssistantIntentMatch match,
  ) {
    final norm = AssistantTextNormalizer.normalize(rawQuery);
    if (norm.contains('ke hoach')) {
      return AssistantResponse(
        text:
            'Để tạo kế hoạch tập luyện: vào tab Trang chủ hoặc Tập luyện → chọn "Kế hoạch tập luyện" → thiết lập Hồ sơ tập luyện (mục tiêu, trình độ, số ngày/tuần, thiết bị) → nhấn tạo kế hoạch.',
        intent: match.intent,
        confidence: match.confidence,
        actions: const [
          AssistantAction(
            type: AssistantActionType.openTrainingPlan,
            label: 'Mở Kế hoạch tập',
          ),
        ],
        dataAvailability: ctx.dataAvailability,
      );
    }
    if (norm.contains('giac ngu')) {
      return AssistantResponse(
        text:
            'Để ghi nhận giấc ngủ: vào tab Cá nhân (hoặc tab Tiến độ → Phục hồi) → chọn "Theo dõi giấc ngủ" → nhập giờ đi ngủ, giờ thức dậy và chất lượng giấc ngủ.',
        intent: match.intent,
        confidence: match.confidence,
        actions: const [
          AssistantAction(
            type: AssistantActionType.openSleepTracking,
            label: 'Mở Giấc ngủ',
          ),
        ],
        dataAvailability: ctx.dataAvailability,
      );
    }
    if (norm.contains('can nang') || norm.contains('suc khoe')) {
      return AssistantResponse(
        text:
            'Để ghi nhận cân nặng hoặc chỉ số sức khỏe: vào tab Cá nhân → mục "Hồ sơ cơ thể" hoặc "Sức khỏe" → chọn chỉ số cần cập nhật.',
        intent: match.intent,
        confidence: match.confidence,
        actions: const [
          AssistantAction(
            type: AssistantActionType.openHealthMetrics,
            label: 'Xem lịch sử chỉ số',
          ),
        ],
        dataAvailability: ctx.dataAvailability,
      );
    }
    if (norm.contains('check in') || norm.contains('checkin') || norm.contains('phuc hoi')) {
      return AssistantResponse(
        text:
            'Để thực hiện Wellness Check-in: vào tab Tiến độ → Phục hồi (hoặc tab Cá nhân) → chọn "Wellness Check-in" để đánh giá mệt mỏi, căng thẳng và đau nhức cơ.',
        intent: match.intent,
        confidence: match.confidence,
        actions: const [
          AssistantAction(
            type: AssistantActionType.openWellnessCheckIn,
            label: 'Mở Wellness Check-in',
          ),
        ],
        dataAvailability: ctx.dataAvailability,
      );
    }

    return AssistantResponse(
      text:
          'FitTrack VN gồm 5 tab chính: Trang chủ (tổng quan & bắt đầu nhanh), Tập luyện (Workout Builder, Thư viện bài tập, Buổi tập mẫu), Lịch tập (theo dõi theo tuần), Tiến độ (biểu đồ phân tích), và Cá nhân (hồ sơ cơ thể, sức khỏe, đồng bộ).',
      intent: match.intent,
      confidence: match.confidence,
      actions: const [
        AssistantAction(
          type: AssistantActionType.openWorkoutTab,
          label: 'Mở tab Tập luyện',
        ),
        AssistantAction(
          type: AssistantActionType.openProgressTab,
          label: 'Mở tab Tiến độ',
        ),
      ],
      dataAvailability: ctx.dataAvailability,
    );
  }

  AssistantResponse _handleGamificationStatus(
    AssistantUserContext ctx,
    AssistantIntentMatch match,
  ) {
    final g = ctx.gamification;
    if (g == null) {
      return AssistantResponse(
        text: 'Dữ liệu thành tích và XP hiện chưa được tải.',
        intent: match.intent,
        confidence: match.confidence,
        dataAvailability: ctx.dataAvailability,
      );
    }

    final p = g.profile;
    final remainingXp = (p.nextLevelXp - p.currentLevelXp).clamp(0, p.nextLevelXp);
    final activeChallenges = g.challenges
        .where((c) => c.status == ChallengeStatus.active)
        .toList();
    final challengeSummary = activeChallenges.isEmpty
        ? 'Bạn chưa tham gia thử thách tuần nào.'
        : 'Đang tham gia ${activeChallenges.length} thử thách: ${activeChallenges.map((c) => '${c.title} (${c.currentProgress}/${c.target})').join('; ')}.';

    return AssistantResponse(
      text:
          'Bạn đang ở Level ${p.currentLevel} (${p.levelTitle}) với ${p.totalXp} XP. Cần thêm $remainingXp XP để lên Level ${p.currentLevel + 1}.\n'
          '- Streak tuần hiện tại: ${p.currentStreak} tuần (cao nhất ${p.longestStreak} tuần)\n'
          '- Huy hiệu đã mở khóa: ${p.totalAchievements}\n'
          '- $challengeSummary',
      intent: match.intent,
      confidence: match.confidence,
      title: 'Thành tích & Động lực (Level ${p.currentLevel})',
      evidence: [
        'Tổng XP: ${p.totalXp} XP',
        'Buổi tập hoàn thành: ${p.totalCompletedWorkouts}',
        'Kỷ lục cá nhân (PR): ${g.personalRecords.length}',
      ],
      actions: const [
        AssistantAction(
          type: AssistantActionType.openProgressTab,
          label: 'Mở tab Tiến độ',
        ),
      ],
      dataAvailability: ctx.dataAvailability,
    );
  }
}
