import 'package:material_ui/material_ui.dart';

import '../../core/api_config.dart';
import '../../core/app_theme.dart';

/// "2026-12" -> "December 2026".
String periodLabel(String period) {
  const months = <String>[
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];
  final parts = period.split('-');
  if (parts.length != 2) return period;
  final month = int.tryParse(parts[1]) ?? 0;
  if (month < 1 || month > 12) return period;
  return '${months[month - 1]} ${parts[0]}';
}

String currentPeriod() {
  final now = DateTime.now();
  return '${now.year}-${now.month.toString().padLeft(2, '0')}';
}

/// "2026-12" shifted by delta months.
String shiftPeriod(String period, int delta) {
  final parts = period.split('-').map(int.tryParse).toList();
  final year = parts.isNotEmpty && parts[0] != null ? parts[0]! : DateTime.now().year;
  final month = parts.length > 1 && parts[1] != null ? parts[1]! : DateTime.now().month;
  final date = DateTime(year, month + delta, 1);
  return '${date.year}-${date.month.toString().padLeft(2, '0')}';
}

String fullImageUrl(String path) {
  if (path.startsWith('http://') || path.startsWith('https://')) return path;
  final base = ApiConfig.baseUrl;
  return path.startsWith('/') ? '$base$path' : '$base/$path';
}

/// Center popup with the full payment screenshot.
void showScreenshotDialog(BuildContext context, String screenshotUrl) {
  showDialog<void>(
    context: context,
    builder: (dialogContext) => Dialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const Text(
              'Payment screenshot',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            Flexible(
              child: SingleChildScrollView(
                child: Image.network(
                  fullImageUrl(screenshotUrl),
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const Text('Screenshot is not available.'),
                ),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.navy),
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Close'),
            ),
          ],
        ),
      ),
    ),
  );
}
