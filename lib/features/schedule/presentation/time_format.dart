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
