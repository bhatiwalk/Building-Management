import 'package:material_ui/material_ui.dart';

import '../../core/api_exception.dart';
import '../../core/app_session.dart';
import '../../core/app_theme.dart';
import '../../core/format.dart';
import '../../core/guard.dart';
import '../../widgets/status_badge.dart';
import 'admin_form.dart';

/// Notice Board: create and delete building notices.
class AdminNoticesScreen extends StatefulWidget {
  const AdminNoticesScreen({super.key});

  @override
  State<AdminNoticesScreen> createState() => _AdminNoticesScreenState();
}

class _AdminNoticesScreenState extends State<AdminNoticesScreen> {
  List<Map<String, dynamic>> _notices = const <Map<String, dynamic>>[];
  String? _error;
  bool _loading = true;
  bool _busy = false;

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
      final data = await AppSession.api.get('/api/admin/notices', token: token);
      if (!mounted) return;
      setState(() {
        _notices = ((data['notices'] as List?) ?? const <dynamic>[])
            .whereType<Map>()
            .map((row) => row.cast<String, dynamic>())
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

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _delete(Map<String, dynamic> row) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete this notice?'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete', style: TextStyle(color: AppColors.roseInk)),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    try {
      final token = await requireToken(context);
      if (token == null) return;
      await AppSession.api.delete('/api/admin/notices/${row['id']}', token: token);
      _snack('Notice deleted');
      await _load();
    } on ApiException catch (error) {
      _snack(error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openCreate() async {
    final saved = await showAdminForm(
      context,
      title: 'New notice',
      fields: const <AdminField>[
        AdminField(key: 'title', label: 'Title', required: true),
        AdminField(key: 'content', label: 'Notice text', type: AdminFieldType.multiline, required: true),
        AdminField(key: 'isPinned', label: 'Pinned at top', type: AdminFieldType.checkbox),
      ],
      submitLabel: 'Publish notice',
      onSubmit: (body) async {
        final token = await AppSession.store.readToken();
        if (token == null) throw ApiException('Please log in again.', statusCode: 401);
        await AppSession.api.post('/api/admin/notices', token: token, body: body);
      },
    );
    if (saved == true && mounted) {
      _snack('Notice published');
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        title: const Text('Notice Board', style: TextStyle(fontSize: 16)),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded, size: 18),
        label: const Text('New Notice'),
        onPressed: _busy ? null : _openCreate,
      ),
      body: RefreshIndicator(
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
              const Text(
                'No notices yet.',
                style: TextStyle(fontSize: 12.5, color: AppColors.muted),
              )
            else
              ..._notices.map(
                (row) => Container(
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
                              '${row['title'] ?? ''}',
                              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                            ),
                          ),
                          if (row['isPinned'] == true) const StatusBadge('Pinned'),
                          IconButton(
                            tooltip: 'Delete',
                            icon: const Icon(Icons.delete_rounded, size: 18, color: AppColors.roseInk),
                            onPressed: _busy ? null : () => _delete(row),
                          ),
                        ],
                      ),
                      Text(
                        '${row['content'] ?? ''}',
                        style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        shortDate('${row['date'] ?? ''}'),
                        style: const TextStyle(fontSize: 11, color: Color(0xFF8B94A7)),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
