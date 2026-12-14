import 'package:material_ui/material_ui.dart';

import '../../core/api_exception.dart';
import '../../core/app_session.dart';
import '../../core/app_theme.dart';
import '../../core/format.dart';
import '../../core/guard.dart';
import '../../models/notice.dart';
import '../../widgets/app_header.dart';
import '../../widgets/status_badge.dart';

class NoticesTab extends StatefulWidget {
  const NoticesTab({super.key});

  @override
  State<NoticesTab> createState() => _NoticesTabState();
}

class _NoticesTabState extends State<NoticesTab> {
  List<Notice> _notices = const <Notice>[];
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final token = await requireToken(context);
    if (token == null) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final data = await AppSession.api.get('/api/tenant/notices', token: token);
      if (!mounted) return;
      setState(() {
        _notices = ((data['notices'] as List?) ?? const <dynamic>[])
            .whereType<Map>()
            .map((row) => Notice.fromJson(row.cast<String, dynamic>()))
            .toList();
        _loading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      if (error.statusCode == 401) {
        goToLogin(context);
        return;
      }
      setState(() {
        _error = error.message;
        _loading = false;
      });
    }
  }

  /// Popup with the full notice information.
  void _openNotice(Notice notice) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        notice.title,
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                      ),
                    ),
                    if (notice.isPinned) const StatusBadge('Pinned'),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  shortDate(notice.date),
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
                const SizedBox(height: 14),
                Text(
                  notice.content,
                  style: const TextStyle(fontSize: 14, height: 1.45),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: AppColors.navy),
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    child: const Text('Close'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        const AppHeader(greeting: 'Building notices', name: 'Notices', showAvatar: false),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: <Widget>[
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_error != null)
                  Text(_error!, style: const TextStyle(color: AppColors.roseInk))
                else if (_notices.isEmpty)
                  const Text('No notices yet.', style: TextStyle(fontSize: 12.5, color: AppColors.muted))
                else
                  ..._notices.map(
                    (notice) => GestureDetector(
                      onTap: () => _openNotice(notice),
                      child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: Text(
                                  notice.title,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              if (notice.isPinned) const StatusBadge('Pinned'),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            notice.content,
                            style: const TextStyle(fontSize: 12, color: AppColors.muted),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            shortDate(notice.date),
                            style: const TextStyle(fontSize: 11, color: Color(0xFF8B94A7)),
                          ),
                        ],
                      ),
                    ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
