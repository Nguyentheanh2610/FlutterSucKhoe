/// Utilities for consistent UTC storage and Asia/Ho_Chi_Minh display/boundaries.
class DateTimeUtils {
  static const Duration vietnamOffset = Duration(hours: 7);

  /// Converts a [DateTime] to a UTC ISO-8601 string for storage and API sync.
  static String toUtcIso(DateTime value) => value.toUtc().toIso8601String();

  /// Parses an ISO-8601 string safely into UTC [DateTime].
  static DateTime parseUtc(Object? raw, {DateTime? fallback}) {
    if (raw is DateTime) return raw.toUtc();
    if (raw is String && raw.trim().isNotEmpty) {
      final parsed = DateTime.tryParse(raw.trim());
      if (parsed != null) return parsed.toUtc();
    }
    return (fallback ?? DateTime.now()).toUtc();
  }

  /// Parses an optional ISO-8601 string safely into UTC [DateTime?].
  static DateTime? parseNullableUtc(Object? raw) {
    if (raw == null) return null;
    if (raw is DateTime) return raw.toUtc();
    if (raw is String && raw.trim().isNotEmpty) {
      return DateTime.tryParse(raw.trim())?.toUtc();
    }
    return null;
  }

  /// Returns wall-clock components in Asia/Ho_Chi_Minh (UTC+7) inside a UTC DateTime
  /// so day/week/month boundary calculations are independent of host timezone.
  static DateTime toVietnamWallClock(DateTime value) {
    return value.toUtc().add(vietnamOffset);
  }

  /// Start of the Vietnam day (00:00:00 UTC+7), returned as UTC [DateTime].
  static DateTime startOfVietnamDay(DateTime value) {
    final vn = toVietnamWallClock(value);
    return DateTime.utc(vn.year, vn.month, vn.day).subtract(vietnamOffset);
  }

  /// Start of the Vietnam week (Monday 00:00:00 UTC+7), returned as UTC [DateTime].
  static DateTime startOfVietnamWeek(DateTime value) {
    final vn = toVietnamWallClock(value);
    final monday = DateTime.utc(vn.year, vn.month, vn.day)
        .subtract(Duration(days: vn.weekday - 1));
    return monday.subtract(vietnamOffset);
  }

  /// Checks whether two timestamps fall on the same calendar day in Vietnam (UTC+7).
  static bool isSameVietnamDay(DateTime a, DateTime b) {
    final va = toVietnamWallClock(a);
    final vb = toVietnamWallClock(b);
    return va.year == vb.year && va.month == vb.month && va.day == vb.day;
  }

  /// Formats a [DateTime] as `YYYY-MM-DD` in Asia/Ho_Chi_Minh (UTC+7).
  static String toVietnamDateString(DateTime value) {
    final vn = toVietnamWallClock(value);
    final y = vn.year.toString().padLeft(4, '0');
    final m = vn.month.toString().padLeft(2, '0');
    final d = vn.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Parses either a `YYYY-MM-DD` date string (as start of Vietnam day in UTC)
  /// or a full ISO-8601 timestamp into UTC [DateTime].
  static DateTime parseVietnamDateOrUtc(Object? raw, {DateTime? fallback}) {
    if (raw is String) {
      final trimmed = raw.trim();
      final dateOnly = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(trimmed);
      if (dateOnly != null) {
        final y = int.parse(dateOnly.group(1)!);
        final m = int.parse(dateOnly.group(2)!);
        final d = int.parse(dateOnly.group(3)!);
        return DateTime.utc(y, m, d).subtract(vietnamOffset);
      }
    }
    return parseUtc(raw, fallback: fallback);
  }
}
