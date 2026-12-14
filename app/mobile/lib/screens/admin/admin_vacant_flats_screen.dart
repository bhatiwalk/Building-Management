import 'package:material_ui/material_ui.dart';

import '../../core/api_exception.dart';
import '../../core/app_session.dart';
import '../../core/app_theme.dart';
import '../../core/format.dart';
import '../../core/guard.dart';
import '../../widgets/stat_tile.dart';

/// Vacant Flats (owner/admin only): which flats are empty, and a
/// Notify button that broadcasts the flat to staff and members.
class AdminVacantFlatsScreen extends StatefulWidget {
  const AdminVacantFlatsScreen({super.key});

  @override
  State<AdminVacantFlatsScreen> createState() => _AdminVacantFlatsScreenState();
}

class _AdminVacantFlatsScreenState extends State<AdminVacantFlatsScreen> {
  List<Map<String, dynamic>> _flats = const <Map<String, dynamic>>[];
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
      final data = await AppSession.api.get('/api/admin/flats', token: token);
      if (!mounted) return;
      final flats = ((data['flats'] as List?) ?? const <dynamic>[])
          .whereType<Map>()
          .map((row) => row.cast<String, dynamic>())
          .where((row) => '${row['status'] ?? ''}' == 'Vacant')
          .toList();
      setState(() {
        _flats = flats;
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

  Future<void> _notify(Map<String, dynamic> row) async {
    setState(() => _busy = true);
    try {
      final token = await requireToken(context);
      if (token == null) return;
      await AppSession.api.post(
        '/api/admin/flats/${row['id']}/notify-vacant',
        token: token,
        body: const <String, dynamic>{},
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Staff and flat members notified')),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _busy = false);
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
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFFE0F2F1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.door_front_door_rounded,
                  color: Color(0xFF0F766E),
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Flat ${row['flatNumber'] ?? ''}',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                ),
              ),
              const Text(
                'Vacant',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F766E),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _detail('Type', row['flatType']),
          _detail(
            'Rent',
            row['monthlyRent'] != null ? money(((row['monthlyRent'] as num?)?.toInt()) ?? 0) : null,
          ),
          _detail(
            'Deposit',
            row['securityDeposit'] != null
                ? money(((row['securityDeposit'] as num?)?.toInt()) ?? 0)
                : null,
          ),
          _detail('Due date', row['dueDate'] != null ? shortDate('${row['dueDate']}') : null),
          _detail('Members', row['members']),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: AppColors.navy),
              onPressed: _busy ? null : () => _notify(row),
              icon: const Icon(Icons.notifications_active_rounded, size: 17),
              label: const Text('Notify staff & members'),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final potential = _flats.fold<int>(
      0,
      (sum, row) => sum + (((row['monthlyRent'] as num?)?.toInt()) ?? 0),
    );
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        title: const Text('Vacant Flats', style: TextStyle(fontSize: 16)),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            const Text(
              'Flats available for rent. Only owner and admin can see this. '
              'Notify sends the flat to staff and flat members.',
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
              Row(
                children: <Widget>[
                  Expanded(child: StatTile(label: 'Vacant flats', value: '${_flats.length}')),
                  const SizedBox(width: 10),
                  Expanded(child: StatTile(label: 'Potential rent', value: money(potential))),
                ],
              ),
              const SizedBox(height: 14),
              if (_flats.isEmpty)
                const Text(
                  'No vacant flats right now.',
                  style: TextStyle(fontSize: 12.5, color: AppColors.muted),
                )
              else
                ..._flats.map(_card),
            ],
          ],
        ),
      ),
    );
  }
}
