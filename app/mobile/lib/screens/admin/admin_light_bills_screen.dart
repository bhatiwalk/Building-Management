import 'package:material_ui/material_ui.dart';

import '../../core/api_exception.dart';
import '../../core/app_session.dart';
import '../../core/app_theme.dart';
import '../../core/format.dart';
import '../../core/guard.dart';
import '../../widgets/status_badge.dart';
import 'admin_helpers.dart';

/// Light Bills: electricity bill photos uploaded by staff. The owner
/// checks the photo and approves (or rejects) it — same as the panel.
class AdminLightBillsScreen extends StatefulWidget {
  const AdminLightBillsScreen({super.key});

  @override
  State<AdminLightBillsScreen> createState() => _AdminLightBillsScreenState();
}

class _AdminLightBillsScreenState extends State<AdminLightBillsScreen> {
  List<Map<String, dynamic>> _rows = const <Map<String, dynamic>>[];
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
      final data = await AppSession.api.get('/api/admin/light-bills', token: token);
      if (!mounted) return;
      setState(() {
        _rows = ((data['lightBills'] as List?) ?? const <dynamic>[])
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

  Future<void> _setStatus(Map<String, dynamic> row, String status) async {
    setState(() => _busy = true);
    try {
      final token = await requireToken(context);
      if (token == null) return;
      await AppSession.api.put(
        '/api/admin/light-bills/${row['id']}',
        token: token,
        body: <String, dynamic>{'status': status},
      );
      _snack(status == 'Approved' ? 'Light bill approved' : 'Changed back to waiting');
      await _load();
    } on ApiException catch (error) {
      _snack(error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete(Map<String, dynamic> row, {required bool rejected}) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(rejected ? 'Reject this light bill?' : 'Delete this light bill?'),
        content: Text(rejected
            ? 'The photo will be removed so staff can upload again.'
            : 'This photo will be removed.'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              rejected ? 'Reject' : 'Delete',
              style: const TextStyle(color: AppColors.roseInk),
            ),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    try {
      final token = await requireToken(context);
      if (token == null) return;
      await AppSession.api.delete('/api/admin/light-bills/${row['id']}', token: token);
      _snack(rejected ? 'Light bill rejected' : 'Deleted');
      await _load();
    } on ApiException catch (error) {
      _snack(error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _card(Map<String, dynamic> row) {
    final imageUrl = row['imageUrl'] as String?;
    final status = '${row['status'] ?? ''}';
    final pending = status == 'Pending';
    return Container(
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              InkWell(
                onTap: imageUrl == null || imageUrl.isEmpty
                    ? null
                    : () => showScreenshotDialog(context, imageUrl),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: imageUrl != null && imageUrl.isNotEmpty
                      ? Image.network(
                          fullImageUrl(imageUrl),
                          width: 60,
                          height: 60,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const SizedBox(
                            width: 60,
                            height: 60,
                            child: Icon(Icons.broken_image_rounded, color: AppColors.muted),
                          ),
                        )
                      : const SizedBox(
                          width: 60,
                          height: 60,
                          child: Icon(Icons.lightbulb_rounded, color: AppColors.muted),
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            '${row['staffName'] ?? 'Staff'}',
                            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                          ),
                        ),
                        StatusBadge(status),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      shortDate('${row['createdAt'] ?? ''}'),
                      style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
                    ),
                    if ('${row['note'] ?? ''}'.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 3),
                      Text(
                        '${row['note']}',
                        style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
                      ),
                    ],
                    const SizedBox(height: 2),
                    const Text(
                      'Tap photo to see full size',
                      style: TextStyle(fontSize: 10.5, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: <Widget>[
              if (pending) ...<Widget>[
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: AppColors.navy),
                  onPressed: _busy ? null : () => _setStatus(row, 'Approved'),
                  child: const Text('Approve'),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: _busy ? null : () => _delete(row, rejected: true),
                  child: const Text('Reject'),
                ),
              ] else ...<Widget>[
                OutlinedButton(
                  onPressed: _busy ? null : () => _setStatus(row, 'Pending'),
                  child: const Text('Undo'),
                ),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: 'Delete',
                  icon: const Icon(Icons.delete_rounded, size: 18, color: AppColors.roseInk),
                  onPressed: _busy ? null : () => _delete(row, rejected: false),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pendingCount = _rows.where((row) => row['status'] == 'Pending').length;
    final approvedCount = _rows.length - pendingCount;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        title: const Text('Light Bills', style: TextStyle(fontSize: 16)),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            const Text(
              'Electricity bill photos uploaded by staff. Tap a photo to see it full size, then approve.',
              style: TextStyle(fontSize: 12.5, color: AppColors.muted),
            ),
            const SizedBox(height: 12),
            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              Text(_error!, style: const TextStyle(color: AppColors.roseInk))
            else ...<Widget>[
              Text(
                '$pendingCount waiting · $approvedCount approved',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              if (_rows.isEmpty)
                const Text(
                  'No light bill photos uploaded by staff yet.',
                  style: TextStyle(fontSize: 12.5, color: AppColors.muted),
                )
              else
                ..._rows.map(_card),
            ],
          ],
        ),
      ),
    );
  }
}
