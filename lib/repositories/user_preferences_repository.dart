import '../data/local_store.dart';

class UserPreferencesData {
  final int weeklyGoal;
  final List<int> plannedWeekdays;
  final String userName;
  final bool reminderEnabled;

  const UserPreferencesData({
    required this.weeklyGoal,
    required this.plannedWeekdays,
    required this.userName,
    required this.reminderEnabled,
  });
}

class UserPreferencesRepository {
  final LocalStore _store;

  UserPreferencesRepository({LocalStore? store})
      : _store = store ?? LocalStore();

  Future<UserPreferencesData> load({String? accountId}) async {
    final weeklyGoal = await _store.getWeeklyGoal(accountId: accountId);
    final plannedWeekdays =
        await _store.getPlannedWeekdays(accountId: accountId);
    final userName = await _store.getUserName(accountId: accountId);
    final reminderEnabled =
        await _store.getReminderEnabled(accountId: accountId);
    return UserPreferencesData(
      weeklyGoal: weeklyGoal,
      plannedWeekdays: plannedWeekdays,
      userName: userName,
      reminderEnabled: reminderEnabled,
    );
  }

  Future<void> saveWeeklyGoal(int value, {String? accountId}) =>
      _store.saveWeeklyGoal(value, accountId: accountId);

  Future<void> savePlannedWeekdays(List<int> days, {String? accountId}) =>
      _store.savePlannedWeekdays(days, accountId: accountId);

  Future<void> saveUserName(String value, {String? accountId}) =>
      _store.saveUserName(value, accountId: accountId);

  Future<void> setReminderEnabled(bool value, {String? accountId}) =>
      _store.setReminderEnabled(value, accountId: accountId);
}
