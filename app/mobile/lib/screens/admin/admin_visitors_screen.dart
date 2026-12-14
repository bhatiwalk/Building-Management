import 'package:material_ui/material_ui.dart';

import '../../core/api_exception.dart';
import '../../core/app_session.dart';
import '../../core/app_theme.dart';
import '../../core/format.dart';
import '../../core/guard.dart';
import '../../widgets/stat_tile.dart';
import 'admin_form.dart';

/// Visitors: who is inside, check-out, add and delete visitors.
class AdminVisitorsScreen extends StatefulWidget {
  const AdminVisitorsScreen({super.key, required this.options});

  final Map<String, dynamic> options;

  @override
  State<AdminVisitorsScreen> createState() => _AdminVisitorsScreenState();
}

class _AdminVisitorsScreenState extends State<AdminVisitorsScreen> {
  List<Map<String, dynamic>> _visitors = const <Map<String, dynamic>>[];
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
      final data = await AppSession.api.get('/api/admin/visitors', token: token);
      if (!mounted) return;
      setState(() {
        _visitors = ((data['visitors'] as List?) ?? const <dynamic>[])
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

  Future<void> _checkout(Map<String, dynamic> row) async {
    setState(() => _busy = true);
    try {
      final token = await requireToken(context);
      if (token == null) return;
      await AppSession.api.put(
        '/api/admin/visitors/${row['id']}/checkout',
        token: token,
        body: const <String, dynamic>{},
      );
      _snack('Visitor checked out');
      await _load();
    } on ApiException catch (error) {
      _snack(error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete(Map<String, dynamic> row) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete this visitor?'),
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
      await AppSession.api.delete('/api/admin/visitors/${row['id']}', token: token);
      _snack('Deleted');
      await _load();
    } on ApiException catch (error) {
      _snack(error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  List<AdminOption> _flatOptions() {
    final raw = widget.options['flats'];
    final options = <AdminOption>[const AdminOption('', 'No flat')];
    if (raw is List) {
      for (final item in raw.whereType<Map>()) {
        final flat = item.cast<String, dynamic>();
        final number = '${flat['flatNumber'] ?? ''}';
        if (number.isNotEmpty) options.add(AdminOption(number, 'Flat $number'));
      }
    }
    return options;
  }

  Future<void> _openCreate() async {
    final saved = await showAdminForm(
      context,
      title: 'Add visitor',
      fields: <AdminField>[
        const AdminField(key: 'name', label: 'Visitor name', required: true),
        const AdminField(key: 'phone', label: 'Phone'),
        AdminField(
          key: 'flatNumber',
          label: 'Flat',
          type: AdminFieldType.select,
          options: _flatOptions(),
        ),
        const AdminField(key: 'purpose', label: 'Purpose'),
        const AdminField(key: 'vehicleNumber', label: 'Vehicle number'),
        const AdminField(
          key: 'checkIn',
          label: 'Check-in time',
          hint: 'Optional, e.g. 10:30',
        ),
      ],
      submitLabel: 'Add Visitor',
      onSubmit: (body) async {
        final token = await AppSession.store.readToken();
        if (token == null) throw ApiException('Please log in again.', statusCode: 401);
        await AppSession.api.post('/api/admin/visitors', token: token, body: body);
      },
    );
    if (saved == true && mounted) {
      _snack('Visitor added');
      _load();
    }
  }

  Widget _detail(String label, dynamic value) {
    if (value == null || '$value'.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 100,
            child: Text(label, style: const TextStyle(fontSize: 11.5, color: AppColors.muted)),
          ),
          Expanded(child: Text('$value', style: const TextStyle(fontSize: 12.5))),
        ],
      ),
    );
  }

  Widget _card(Map<String, dynamic> row) {
    final inside = row['isInside'] == true;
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
            children: <Widget>[
              Expanded(
                child: Text(
                  '${row['name'] ?? ''}',
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                ),
              ),
              Text(
                inside ? 'Inside' : 'Checked out',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: inside ? AppColors.amberInk : AppColors.greenInk,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if ('${row['flatNumber'] ?? ''}'.isNotEmpty)
            _detail('Flat', 'Flat ${row['flatNumber']}'),
          _detail('Purpose', row['purpose']),
          _detail('Phone', row['phone']),
          _detail('Vehicle', row['vehicleNumber']),
          _detail('Check-in', row['checkIn']),
          if (!inside) _detail('Check-out', row['checkOut']),
          _detail('Date', row['checkIn'] != null ? shortDate('${row['checkIn']}') : null),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: <Widget>[
              if (inside)
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: AppColors.navy),
                  onPressed: _busy ? null : () => _checkout(row),
                  child: const Text('Check out'),
                ),
              IconButton(
                tooltip: 'Delete',
                icon: const Icon(Icons.delete_rounded, size: 18, color: AppColors.roseInk),
                onPressed: _busy ? null : () => _delete(row),
              ),
            ],
          ),
        ],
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
        title: const Text('Visitors', style: TextStyle(fontSize: 16)),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded, size: 18),
        label: const Text('Add Visitor'),
        onPressed: _busy ? null : _openCreate,
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            if (!_loading && _error == null && _visitors.isNotEmpty) ...<Widget>[
              Row(
                children: <Widget>[
                  Expanded(child: StatTile(label: 'Total visitors', value: '${_visitors.length}')),
                  const SizedBox(width: 10),
                  Expanded(
                    child: StatTile(
                      label: 'Inside',
                      value: '${_visitors.where((row) => row['isInside'] == true).length}',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
            ],
            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              Text(_error!, style: const TextStyle(color: AppColors.roseInk))
            else if (_visitors.isEmpty)
              const Text(
                'No visitors yet.',
                style: TextStyle(fontSize: 12.5, color: AppColors.muted),
              )
            else
              ..._visitors.map(_card),
          ],
        ),
      ),
    );
  }
}
