import 'package:material_ui/material_ui.dart';

import '../../core/api_exception.dart';
import '../../core/app_session.dart';
import '../../core/app_theme.dart';
import '../../core/format.dart';
import '../../core/guard.dart';
import '../../widgets/status_badge.dart';
import 'admin_form.dart';

/// Owner complaints: all flat complaints, tap for full info (center
/// popup), change status, and register a new complaint.
class AdminComplaintsScreen extends StatefulWidget {
  const AdminComplaintsScreen({super.key, required this.options});

  final Map<String, dynamic> options;

  @override
  State<AdminComplaintsScreen> createState() => _AdminComplaintsScreenState();
}

class _AdminComplaintsScreenState extends State<AdminComplaintsScreen> {
  static const List<String> _statuses = <String>['Open', 'In Progress', 'Closed'];
  static const List<String> _categories = <String>[
    'Water', 'Electricity', 'Plumbing', 'Cleaning', 'Lift', 'Security', 'Noise', 'Other',
  ];
  static const List<String> _priorities = <String>['Low', 'Medium', 'High'];

  List<Map<String, dynamic>> _complaints = const <Map<String, dynamic>>[];
  String _statusFilter = 'All';

  List<Map<String, dynamic>> get _filtered {
    if (_statusFilter == 'All') return _complaints;
    return _complaints.where((row) => '${row['status'] ?? ''}' == _statusFilter).toList();
  }

  int _countOf(String status) =>
      _complaints.where((row) => '${row['status'] ?? ''}' == status).length;
  final Map<String, String> _statusChoice = <String, String>{};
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
      final data = await AppSession.api.get('/api/admin/complaints', token: token);
      if (!mounted) return;
      final complaints = ((data['complaints'] as List?) ?? const <dynamic>[])
          .whereType<Map>()
          .map((row) => row.cast<String, dynamic>())
          .toList();
      setState(() {
        _complaints = complaints;
        _statusChoice.clear();
        for (final row in complaints) {
          _statusChoice['${row['id']}'] = '${row['status'] ?? 'Open'}';
        }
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
    setState(() {
      _busy = true;
      _statusChoice['${row['id']}'] = status;
    });
    try {
      final token = await requireToken(context);
      if (token == null) return;
      await AppSession.api.put(
        '/api/admin/complaints/${row['id']}',
        token: token,
        body: <String, dynamic>{'status': status},
      );
      _snack('Status updated to $status');
      await _load();
    } on ApiException catch (error) {
      _snack(error.message);
      await _load();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _openDetail(Map<String, dynamic> row) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      '${row['category'] ?? 'Complaint'}',
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                    ),
                  ),
                  StatusBadge('${row['status'] ?? ''}'),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Flat ${row['flatNumber'] ?? ''}'
                '${row['tenantName'] != null ? ' · ${row['tenantName']}' : ''}',
                style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
              ),
              Text(
                'Priority ${row['priority'] ?? ''} · ${shortDate('${row['createdAt'] ?? ''}')}',
                style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
              ),
              const SizedBox(height: 12),
              const Text(
                'DESCRIPTION',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                  color: AppColors.muted,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${row['description'] ?? ''}',
                style: const TextStyle(fontSize: 14, height: 1.4),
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
      ),
    );
  }

  List<AdminOption> _flatOptions() {
    final raw = widget.options['flats'];
    final options = <AdminOption>[];
    if (raw is List) {
      for (final item in raw.whereType<Map>()) {
        final flat = item.cast<String, dynamic>();
        final number = '${flat['flatNumber'] ?? ''}';
        if (number.isNotEmpty) {
          final tenant = flat['tenantName'] as String?;
          options.add(AdminOption(number, tenant == null || tenant.isEmpty ? 'Flat $number' : 'Flat $number · $tenant'));
        }
      }
    }
    return options;
  }

  Future<void> _openCreate() async {
    final saved = await showAdminForm(
      context,
      title: 'New complaint',
      fields: <AdminField>[
        AdminField(
          key: 'flatNumber',
          label: 'Flat',
          type: AdminFieldType.select,
          required: true,
          options: _flatOptions(),
        ),
        const AdminField(key: 'tenantName', label: 'Tenant name (optional)'),
        AdminField(
          key: 'category',
          label: 'Category',
          type: AdminFieldType.select,
          options: _categories.map(AdminOption.ofString).toList(),
        ),
        AdminField(
          key: 'priority',
          label: 'Priority',
          type: AdminFieldType.select,
          options: _priorities.map(AdminOption.ofString).toList(),
        ),
        const AdminField(
          key: 'description',
          label: 'Description',
          type: AdminFieldType.multiline,
          required: true,
        ),
      ],
      submitLabel: 'Register complaint',
      onSubmit: (body) async {
        final token = await AppSession.store.readToken();
        if (token == null) throw ApiException('Please log in again.', statusCode: 401);
        await AppSession.api.post('/api/admin/complaints', token: token, body: body);
      },
    );
    if (saved == true && mounted) {
      _snack('Complaint registered');
      _load();
    }
  }

  Widget _card(Map<String, dynamic> row) {
    final id = '${row['id']}';
    return GestureDetector(
      onTap: () => _openDetail(row),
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
                    '${row['category'] ?? ''}',
                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                  ),
                ),
                StatusBadge('${row['status'] ?? ''}'),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              'Flat ${row['flatNumber'] ?? ''}'
              '${row['tenantName'] != null ? ' · ${row['tenantName']}' : ''}'
              ' · ${shortDate('${row['createdAt'] ?? ''}')}',
              style: const TextStyle(fontSize: 12, color: AppColors.muted),
            ),
            const SizedBox(height: 4),
            Text(
              '${row['description'] ?? ''}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
            ),
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                StatusBadge('${row['priority'] ?? ''}'),
                const SizedBox(width: 10),
                const Text('Status:', style: TextStyle(fontSize: 12, color: AppColors.muted)),
                const SizedBox(width: 8),
                SizedBox(
                  width: 150,
                  child: DropdownButtonFormField<String>(
                    initialValue: _statusChoice[id],
                    isDense: true,
                    decoration: const InputDecoration(isDense: true),
                    items: _statuses
                        .map((s) => DropdownMenuItem<String>(value: s, child: Text(s)))
                        .toList(),
                    onChanged: _busy ? null : (value) {
                      if (value != null && value != row['status']) {
                        _setStatus(row, value);
                      }
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        title: const Text('Complaints', style: TextStyle(fontSize: 16)),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded, size: 18),
        label: const Text('New Complaint'),
        onPressed: _busy ? null : _openCreate,
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            const Text(
              'Tap any complaint to see full information. Change status from the dropdown.',
              style: TextStyle(fontSize: 12.5, color: AppColors.muted),
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: <Widget>[
                  for (final status in <String>['All', ..._statuses]) ...<Widget>[
                    ChoiceChip(
                      label: Text(
                        status == 'All'
                            ? 'All (${_complaints.length})'
                            : '$status (${_countOf(status)})',
                      ),
                      selected: _statusFilter == status,
                      onSelected: (_) => setState(() => _statusFilter = status),
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              Text(_error!, style: const TextStyle(color: AppColors.roseInk))
            else if (_complaints.isEmpty)
              const Text(
                'No complaints yet.',
                style: TextStyle(fontSize: 12.5, color: AppColors.muted),
              )
            else if (_filtered.isEmpty)
              const Text(
                'No complaints with this status.',
                style: TextStyle(fontSize: 12.5, color: AppColors.muted),
              )
            else
              ..._filtered.map(_card),
          ],
        ),
      ),
    );
  }
}
