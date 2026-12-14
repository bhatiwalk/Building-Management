import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';

/// Small coloured label for a status word.
class StatusBadge extends StatelessWidget {
  const StatusBadge(this.status, {super.key});

  final String status;

  @override
  Widget build(BuildContext context) {
    final key = status.toLowerCase();
    Color background = const Color(0xFFEEF1F7);
    Color ink = const Color(0xFF44506B);

    if (key == 'paid' || key == 'closed' || key == 'active') {
      background = AppColors.greenBg;
      ink = AppColors.greenInk;
    } else if (key == 'pending' || key == 'open' || key == 'medium' || key == 'awaiting approval') {
      background = AppColors.amberBg;
      ink = AppColors.amberInk;
    } else if (key == 'overdue' || key == 'high' || key == 'blocked') {
      background = AppColors.roseBg;
      ink = AppColors.roseInk;
    } else if (key == 'in progress') {
      background = AppColors.soft;
      ink = AppColors.navy2;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        status,
        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: ink),
      ),
    );
  }
}
