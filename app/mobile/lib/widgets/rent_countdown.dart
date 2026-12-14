import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';
import '../core/format.dart';
import '../models/tenant_summary.dart';

/// Rent day line. It shows the number of days only.
/// It does not show a date. It does not show a clock.
///
/// Before the due date it says "Due in X days" (only when 5 or fewer days are left).
/// After the due date it says "Overdue by X days".
class RentCountdown extends StatelessWidget {
  const RentCountdown({super.key, required this.rent});

  final RentStatus rent;

  static DateTime? _dateOnly(String? value) {
    if (value == null || value.length < 10) return null;
    final parts = value.substring(0, 10).split('-');
    if (parts.length != 3) return null;
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final day = int.tryParse(parts[2]);
    if (year == null || month == null || day == null) return null;
    return DateTime(year, month, day);
  }

  @override
  Widget build(BuildContext context) {
    if (rent.isPaid) return const SizedBox.shrink();

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = _dateOnly(rent.dueDate) ?? _dateOnly(rent.dueAt);
    if (due == null) {
      return const Text(
        'No due date set',
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: AppColors.muted,
        ),
      );
    }

    final diff = due.difference(today).inDays;
    final overdue = rent.isOverdue || diff < 0;
    final days = diff.abs();

    // Six or more days left: show nothing.
    if (!overdue && days > 5) return const SizedBox.shrink();

    return Text(
      dueLine(
        daysLeft: overdue ? 0 : days,
        daysOverdue: overdue ? days : 0,
        overdue: overdue,
      ),
      style: TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
        color: overdue ? AppColors.roseInk : AppColors.amberInk,
      ),
    );
  }
}
