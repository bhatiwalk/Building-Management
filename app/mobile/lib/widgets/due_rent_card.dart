import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';
import '../core/format.dart';
import '../models/tenant_summary.dart';

/// One line only for pending rent: "Due in 5 days". Nothing when 6 or more days are left.
/// Overdue rent: "Overdue by 2 days".
/// It is hidden when rent is paid.
class DueRentCard extends StatelessWidget {
  const DueRentCard({super.key, required this.rent});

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
    if (rent.isPaid || rent.isAwaitingApproval) return const SizedBox.shrink();

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = _dateOnly(rent.dueDate) ?? _dateOnly(rent.dueAt);

    // No rent due date set in the admin panel: one grey line.
    if (due == null) {
      return const Padding(
        padding: EdgeInsets.only(top: 8),
        child: Text(
          'No due date set',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.muted),
        ),
      );
    }

    final diff = due.difference(today).inDays;
    final overdue = rent.isOverdue || diff < 0;
    final days = diff.abs();

    // Six or more days left: show nothing.
    if (!overdue && days > 5) return const SizedBox.shrink();
    final ink = overdue ? AppColors.roseInk : AppColors.amberInk;

    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: overdue ? AppColors.roseBg : AppColors.amberBg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        dueLine(
          daysLeft: overdue ? 0 : days,
          daysOverdue: overdue ? days : 0,
          overdue: overdue,
        ),
        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: ink),
      ),
    );
  }
}
