import 'package:material_ui/material_ui.dart';

import '../../core/api_exception.dart';
import '../../core/app_session.dart';
import '../../core/app_theme.dart';
import '../../core/format.dart';
import '../../core/guard.dart';
import '../../widgets/stat_tile.dart';
import '../../widgets/status_badge.dart';

/// Owner dashboard: building totals from GET /api/admin/summary.
class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  Map<String, dynamic> _data = const <String, dynamic>{};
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
      final data = await AppSession.api.get('/api/admin/summary', token: token);
      if (!mounted) return;
      setState(() {
        _data = data;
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

  Future<void> _pendingAct(String id, {required bool approve}) async {
    if (!approve) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Reject this new account request?'),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Reject', style: TextStyle(color: AppColors.roseInk)),
            ),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }
    try {
      final token = await requireToken(context);
      if (token == null) return;
      await AppSession.api.post(
        '/api/admin/users/$id/${approve ? 'approve' : 'reject'}',
        token: token,
        body: const <String, dynamic>{},
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(approve ? 'New account approved' : 'Account request rejected'),
        ),
      );
      _load();
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Map<String, dynamic> _map(String key) =>
      (_data[key] as Map?)?.cast<String, dynamic>() ?? const <String, dynamic>{};

  String _num(dynamic value) => '${(value as num?)?.toInt() ?? 0}';
  String _moneyOf(dynamic value) => money((value as num?)?.toInt() ?? 0);

  Widget _row2(String labelA, String valueA, String labelB, String valueB) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: <Widget>[
          Expanded(child: StatTile(label: labelA, value: valueA)),
          const SizedBox(width: 10),
          Expanded(child: StatTile(label: labelB, value: valueB)),
        ],
      ),
    );
  }

  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 10),
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.6,
          color: AppColors.muted,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final flats = _map('flats');
    final rent = _map('rent');
    final overdue = _map('overdueRent');
    final complaints = _map('complaints');
    final people = _map('people');
    final tankers = _map('tankersThisMonth');
    final rentStatus = ((_data['rentStatus'] as List?) ?? const <dynamic>[])
        .whereType<Map>()
        .map((row) => row.cast<String, dynamic>())
        .toList();
    final pendingRequests = ((_data['pendingRequests'] as List?) ?? const <dynamic>[])
        .whereType<Map>()
        .map((row) => row.cast<String, dynamic>())
        .toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        title: const Text('Dashboard', style: TextStyle(fontSize: 16)),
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
            else ...<Widget>[
              _sectionTitle('Flats'),
              _row2('Total flats', _num(flats['total']), 'Occupied', _num(flats['occupied'])),
              _row2('Vacant', _num(flats['vacant']), 'Pending requests', _num(people['pending'])),
              _sectionTitle('Rent — this month'),
              _row2('Collected', _moneyOf(rent['collected']), 'Pending', _moneyOf(rent['pending'])),
              _row2(
                'Paid flats',
                '${_num(rent['paidCount'])} / ${_num(rent['total'])}',
                'Overdue',
                '${_moneyOf(overdue['amount'])} (${_num(overdue['count'])})',
              ),
              _sectionTitle('Building'),
              _row2('Complaints', _num(complaints['total']), 'Open complaints', _num(complaints['open'])),
              _row2('In progress', _num(complaints['inProgress']), 'Visitors today', _num(_data['visitorsToday'])),
              _row2('Water expense', _moneyOf(_data['waterExpense']), 'Tankers this month', _num(tankers['count'])),
              _row2('Total deposit', _moneyOf(_data['totalDeposit']), 'Net income', _moneyOf(_data['netIncome'])),
              _row2('Deposits (tenants)', _num(_data['depositTenantCount']), 'Notices', _num(_data['notices'])),
              _sectionTitle('People'),
              _row2('Flat members', _num(people['tenants']), 'Owners', _num(people['owners'])),
              _row2('Staff logins', _num(people['caretakers']), 'Staff', _num(people['staff'])),
              if (pendingRequests.isNotEmpty) ...<Widget>[
                _sectionTitle('New account requests — waiting for approval'),
                ...pendingRequests.map(
                  (row) => Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                '${row['fullName'] ?? row['name'] ?? '—'}',
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                              ),
                            ),
                            StatusBadge('${row['status'] ?? 'Pending'}'),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${row['email'] ?? '—'}'
                          '${row['flatNumber'] != null ? ' · Flat ${row['flatNumber']}' : ''}',
                          style: const TextStyle(fontSize: 12, color: AppColors.muted),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: <Widget>[
                            FilledButton(
                              style: FilledButton.styleFrom(backgroundColor: AppColors.navy),
                              onPressed: () => _pendingAct('${row['id']}', approve: true),
                              child: const Text('Approve'),
                            ),
                            const SizedBox(width: 8),
                            OutlinedButton(
                              onPressed: () => _pendingAct('${row['id']}', approve: false),
                              child: const Text('Reject'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              _sectionTitle('Flats rent status'),
              if (rentStatus.isEmpty)
                const Text(
                  'No flats yet.',
                  style: TextStyle(fontSize: 12.5, color: AppColors.muted),
                )
              else
                ...rentStatus.map(
                  (row) => Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            'Flat ${row['flatNumber'] ?? ''} · ${row['tenantName'] ?? 'Vacant'}',
                            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                          ),
                        ),
                        Text(
                          _moneyOf(row['amount']),
                          style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
                        ),
                        const SizedBox(width: 8),
                        StatusBadge('${row['status'] ?? 'Vacant'}'),
                      ],
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
