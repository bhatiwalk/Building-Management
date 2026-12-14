import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';

/// Small pill with English and मराठी.
class LanguageSwitch extends StatelessWidget {
  const LanguageSwitch({
    super.key,
    required this.language,
    required this.onChanged,
  });

  final String language;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _item('en', 'English'),
          _item('mr', 'मराठी'),
        ],
      ),
    );
  }

  Widget _item(String code, String label) {
    final selected = language == code;
    return GestureDetector(
      onTap: () => onChanged(code),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? AppColors.navy : const Color(0xFFDBE4F5),
          ),
        ),
      ),
    );
  }
}
