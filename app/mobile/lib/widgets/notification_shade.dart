import 'package:material_ui/material_ui.dart';

import '../core/api_exception.dart';
import '../core/app_session.dart';
import '../core/app_theme.dart';
import '../core/format.dart';
import '../models/notification.dart';

/// Bell button with an unread-count badge, used in every home header.
class NotificationBell extends StatelessWidget {
  const NotificationBell({super.key, required this.count, required this.onPressed});

  final int count;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        IconButton(
          tooltip: 'Notifications',
          icon: const Icon(Icons.notifications_rounded, color: Colors.white),
          onPressed: onPressed,
        ),
        if (count > 0)
          Positioned(
            top: 2,
            right: 2,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: const Color(0xFFD97706),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '$count',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Opens the notification shade: a tall bottom sheet listing this
/// user's notifications. Tapping one marks it read and navigates by
/// [onNavigate] with the notification type.
Future<void> showNotificationShade(
  BuildContext context, {
  required void Function(String type) onNavigate,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _NotificationShadeSheet(onNavigate: onNavigate),
  );
}

class _NotificationShadeSheet extends StatefulWidget {
  const _NotificationShadeSheet({required this.onNavigate});

  final void Function(String type) onNavigate;

  @override
  State<_NotificationShadeSheet> createState() => _NotificationShadeSheetState();
}

class _NotificationShadeSheetState extends State<_NotificationShadeSheet> {
  List<NotificationItem> _items = const <NotificationItem>[];
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final token = await AppSession.store.readToken();
    if (token == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await AppSession.api.get('/api/notifications', token: token);
      if (!mounted) return;
      setState(() {
        _items = ((data['notifications'] as List?) ?? const <dynamic>[])
            .whereType<Map>()
            .map((row) => NotificationItem.fromJson(row.cast<String, dynamic>()))
            .toList();
        _loading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    }
  }

  Future<void> _markAllRead() async {
    final token = await AppSession.store.readToken();
    if (token == null) return;
    try {
      await AppSession.api.post(
        '/api/notifications/read-all',
        token: token,
        body: const <String, dynamic>{},
      );
      if (!mounted) return;
      setState(() {
        _items = _items
            .map(
              (item) => NotificationItem(
                id: item.id,
                type: item.type,
                title: item.title,
                body: item.body,
                isRead: true,
                createdAt: item.createdAt,
              ),
            )
            .toList();
      });
    } on ApiException {
      // The list still reads fine without the server update.
    }
  }

  Future<void> _open(NotificationItem item) async {
    final navigator = Navigator.of(context);
    final token = await AppSession.store.readToken();
    if (token != null && item.id != null) {
      try {
        await AppSession.api.post(
          '/api/notifications/${item.id}/read',
          token: token,
          body: const <String, dynamic>{},
        );
      } on ApiException {
        // Navigation matters more than the read mark.
      }
    }
    navigator.pop();
    widget.onNavigate(item.type);
  }

  @override
  Widget build(BuildContext context) {
    final unread = _items.where((item) => !item.isRead).length;
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.88,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 10, 6),
            child: Row(
              children: <Widget>[
                const Icon(Icons.notifications_rounded, color: AppColors.navy),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Notifications',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                ),
                if (unread > 0)
                  TextButton(
                    onPressed: _markAllRead,
                    child: const Text('Mark all read'),
                  ),
                IconButton(
                  tooltip: 'Close',
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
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
                  else if (_items.isEmpty)
                    const Text(
                      'No notifications yet.',
                      style: TextStyle(fontSize: 12.5, color: AppColors.muted),
                    )
                  else
                    ..._items.map(
                      (item) => Container(
                        margin: const EdgeInsets.only(bottom: 9),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => _open(item),
                          child: Padding(
                            padding: const EdgeInsets.all(13),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Container(
                                  width: 10,
                                  height: 10,
                                  margin: const EdgeInsets.only(top: 5),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: item.isRead
                                        ? AppColors.border
                                        : const Color(0xFFD97706),
                                  ),
                                ),
                                const SizedBox(width: 11),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(
                                        item.title,
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight:
                                              item.isRead ? FontWeight.w600 : FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        item.body,
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          height: 1.4,
                                          color: AppColors.muted,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        shortDate(item.createdAt),
                                        style: const TextStyle(fontSize: 11, color: AppColors.muted),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(
                                  Icons.chevron_right_rounded,
                                  color: AppColors.muted,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
