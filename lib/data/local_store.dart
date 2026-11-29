import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/fitness_models.dart';

class LocalStore {
  static const _sessionsKey = 'fittrack_sessions_v1';
  static const _metricsKey = 'fittrack_metrics_v1';
  static const _goalKey = 'fittrack_weekly_goal_v1';
  static const _nameKey = 'fittrack_user_name_v1';
  static const _pendingKey = 'fittrack_pending_sync_v1';
  static const _reminderKey = 'fittrack_reminder_enabled_v1';
  static const _plannedDaysKey = 'fittrack_planned_weekdays_v1';

  Future<List<WorkoutSession>> getSessions() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_sessionsKey);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List;
    return list
        .map((e) => WorkoutSession.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<void> saveSessions(List<WorkoutSession> sessions) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _sessionsKey, jsonEncode(sessions.map((e) => e.toJson()).toList()));
  }

  Future<List<HealthMetric>> getMetrics() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_metricsKey);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List;
    return list
        .map((e) => HealthMetric.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<void> saveMetrics(List<HealthMetric> metrics) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _metricsKey, jsonEncode(metrics.map((e) => e.toJson()).toList()));
  }

  Future<int> getWeeklyGoal() async =>
      (await SharedPreferences.getInstance()).getInt(_goalKey) ?? 3;
  Future<void> saveWeeklyGoal(int value) async {
    await (await SharedPreferences.getInstance()).setInt(_goalKey, value);
  }

  Future<List<int>> getPlannedWeekdays() async {
    final values =
        (await SharedPreferences.getInstance()).getStringList(_plannedDaysKey);
    return values?.map(int.parse).toList() ?? [1, 3, 5];
  }

  Future<void> savePlannedWeekdays(List<int> days) async {
    await (await SharedPreferences.getInstance()).setStringList(
        _plannedDaysKey, days.map((day) => day.toString()).toList());
  }

  Future<String> getUserName() async =>
      (await SharedPreferences.getInstance()).getString(_nameKey) ?? 'Bạn';
  Future<void> saveUserName(String value) async {
    await (await SharedPreferences.getInstance()).setString(_nameKey, value);
  }

  Future<List<Map<String, dynamic>>> getPendingSync() async {
    final raw = (await SharedPreferences.getInstance()).getString(_pendingKey);
    if (raw == null) return [];
    return (jsonDecode(raw) as List)
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Future<void> savePendingSync(List<Map<String, dynamic>> items) async {
    await (await SharedPreferences.getInstance())
        .setString(_pendingKey, jsonEncode(items));
  }

  Future<bool> getReminderEnabled() async =>
      (await SharedPreferences.getInstance()).getBool(_reminderKey) ?? false;
  Future<void> setReminderEnabled(bool value) async {
    await (await SharedPreferences.getInstance()).setBool(_reminderKey, value);
  }
}
