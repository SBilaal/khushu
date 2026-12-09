const _weekdays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];
const _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

/// 24-hour `HH:mm` from a wall-clock reading.
String formatClock(DateTime wall) =>
    '${wall.hour.toString().padLeft(2, '0')}:'
    '${wall.minute.toString().padLeft(2, '0')}';

/// `HH:mm:ss`, used when the user chose exact times.
String formatClockWithSeconds(DateTime wall) =>
    '${formatClock(wall)}:${wall.second.toString().padLeft(2, '0')}';

/// For example `Tue 17 Nov`.
String formatShortDate(int year, int month, int day) {
  final weekday = DateTime.utc(year, month, day).weekday;
  return '${_weekdays[weekday - 1].substring(0, 3)} $day '
      '${_months[month - 1].substring(0, 3)}';
}

/// For example `Sunday · 15 November`, the date line above Today's greeting.
String formatDayLine(int year, int month, int day) {
  final weekday = DateTime.utc(year, month, day).weekday;
  return '${_weekdays[weekday - 1]} · $day ${_months[month - 1]}';
}

/// For example `Saturday 14 November`, a day without its year.
String formatDayDate(int year, int month, int day) {
  final weekday = DateTime.utc(year, month, day).weekday;
  return '${_weekdays[weekday - 1]} $day ${_months[month - 1]}';
}

/// For example `2 hours 17 minutes`, `1 hour` or `less than a minute`.
String formatSpan(Duration span) {
  final hours = span.inHours;
  final minutes = span.inMinutes.remainder(60);
  if (hours == 0 && minutes == 0) return 'less than a minute';
  String unit(int n, String one) => '$n $one${n == 1 ? '' : 's'}';
  return [
    if (hours > 0) unit(hours, 'hour'),
    if (minutes > 0) unit(minutes, 'minute'),
  ].join(' ');
}

/// For example `7 – 13 December`, or `30 November – 6 December` across
/// months. Years are left out; ranges here are at most a week.
String formatDayRange(
  ({int year, int month, int day}) start,
  ({int year, int month, int day}) end,
) => start.month == end.month
    ? '${start.day} – ${end.day} ${_months[end.month - 1]}'
    : '${start.day} ${_months[start.month - 1]} – '
          '${end.day} ${_months[end.month - 1]}';

/// For example `December 2026`.
String formatMonthYear(int year, int month) => '${_months[month - 1]} $year';

/// For example `Sunday 15 November 2026`.
String formatLongDate(int year, int month, int day) {
  final weekday = DateTime.utc(year, month, day).weekday;
  return '${_weekdays[weekday - 1]} $day ${_months[month - 1]} $year';
}

/// For example `+3 min`, `−2 min` or `No offset`.
String formatOffset(int minutes) => switch (minutes) {
  0 => 'No offset',
  > 0 => '+$minutes min',
  _ => '−${-minutes} min',
};
