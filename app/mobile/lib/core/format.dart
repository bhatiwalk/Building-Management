/// Small text helpers used by every screen.
String money(num value) {
  final text = value.round().toString();
  if (text.length <= 3) return '₹$text';

  final last3 = text.substring(text.length - 3);
  var rest = text.substring(0, text.length - 3);
  final parts = <String>[];
  while (rest.length > 2) {
    parts.insert(0, rest.substring(rest.length - 2));
    rest = rest.substring(0, rest.length - 2);
  }
  if (rest.isNotEmpty) parts.insert(0, rest);
  return '₹${parts.join(',')},$last3';
}

String initials(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((part) => part.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
  return (parts.first.substring(0, 1) + parts.last.substring(0, 1)).toUpperCase();
}

String shortDate(String? value) {
  if (value == null || value.isEmpty) return '—';
  final text = value.length >= 10 ? value.substring(0, 10) : value;
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(text);
  if (match == null) return text;
  const months = <String>[
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  final month = int.tryParse(match.group(2) ?? '');
  if (month == null || month < 1 || month > 12) return text;
  return '${match.group(3)} ${months[month - 1]} ${match.group(1)}';
}

/// One clear line for pending rent. It shows the number of days only.
/// It does not show a date. It does not show a clock.
/// No rent due date set: "No due date set".
/// Before the due date: "Due in 5 days". On the due date: "Due today".
/// After the due date: "Overdue by 3 days".
/// Six or more days left: empty text, so nothing is shown.
String dueLine({
  required int? daysLeft,
  required int? daysOverdue,
  required bool overdue,
  bool hasDueDate = true,
}) {
  if (!hasDueDate) return 'No due date set';
  if (overdue) {
    final days = daysOverdue ?? 0;
    return 'Overdue by $days day${days == 1 ? '' : 's'}';
  }
  final days = daysLeft ?? 0;
  if (days <= 0) return 'Due today';
  if (days > 5) return '';
  return 'Due in $days day${days == 1 ? '' : 's'}';
}

String badgeKey(String? status) =>
    (status ?? '').toLowerCase().replaceAll(' ', '-');
