const List<String> _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec', //
];

String _two(int value) => value.toString().padLeft(2, '0');

/// `09 Dec 2026, 14:32:05`
String formatTimestamp(DateTime time) =>
    '${_two(time.day)} ${_months[time.month - 1]} ${time.year}, ${formatClock(time)}';

/// `14:32:05`
String formatClock(DateTime time) => '${_two(time.hour)}:${_two(time.minute)}:${_two(time.second)}';

/// `09 Dec`
String formatDay(DateTime time) => '${_two(time.day)} ${_months[time.month - 1]}';
