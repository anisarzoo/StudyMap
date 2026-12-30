/// DST-safe local calendar date helpers.
///
/// Timestamps may be persisted in UTC (`DateTime.now().toUtc()`). These
/// helpers always convert to local wall-clock time before computing calendar
/// days, and avoid `Duration(days: n)` across DST transitions.
DateTime nowUtc() => DateTime.now().toUtc();

DateTime startOfLocalDay(DateTime date) {
  final local = date.toLocal();
  return DateTime(local.year, local.month, local.day);
}

DateTime endOfLocalDay(DateTime date) {
  final local = date.toLocal();
  return DateTime(local.year, local.month, local.day, 23, 59, 59, 999);
}

DateTime addCalendarDays(DateTime date, int days) {
  final local = date.toLocal();
  return DateTime(
    local.year,
    local.month,
    local.day + days,
    local.hour,
    local.minute,
    local.second,
    local.millisecond,
    local.microsecond,
  );
}

int calendarDaysBetween(DateTime from, DateTime to) {
  final aLocal = from.toLocal();
  final bLocal = to.toLocal();
  final a = DateTime.utc(aLocal.year, aLocal.month, aLocal.day);
  final b = DateTime.utc(bLocal.year, bLocal.month, bLocal.day);
  return b.difference(a).inDays;
}

bool isSameCalendarDay(DateTime a, DateTime b) {
  final al = a.toLocal();
  final bl = b.toLocal();
  return al.year == bl.year && al.month == bl.month && al.day == bl.day;
}
