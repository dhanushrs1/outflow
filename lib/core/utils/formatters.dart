String formatRupees(int paise) {
  final absolute = paise.abs();
  final whole = (absolute ~/ 100).toString();
  final tail = whole.length > 3 ? whole.substring(whole.length - 3) : whole;
  var head = whole.length > 3 ? whole.substring(0, whole.length - 3) : '';
  final groups = <String>[];
  while (head.length > 2) {
    groups.insert(0, head.substring(head.length - 2));
    head = head.substring(0, head.length - 2);
  }
  if (head.isNotEmpty) groups.insert(0, head);
  final integer = [...groups, tail].join(',');
  return '${paise < 0 ? '−' : ''}₹$integer.${(absolute % 100).toString().padLeft(2, '0')}';
}

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];
const weekdayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
String formatDate(DateTime date) =>
    '${date.day} ${_months[date.month - 1]} ${date.year}';
String formatTime(DateTime date) =>
    '${date.hour % 12 == 0 ? 12 : date.hour % 12}:${date.minute.toString().padLeft(2, '0')} ${date.hour < 12 ? 'AM' : 'PM'}';

String monthLabel(DateTime date) => _months[date.month - 1];
