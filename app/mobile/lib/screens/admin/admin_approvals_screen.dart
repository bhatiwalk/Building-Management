import 'package:material_ui/material_ui.dart';

import '../../core/api_exception.dart';
import '../../core/app_session.dart';
import '../../core/app_theme.dart';
import '../../core/format.dart';
import '../../core/guard.dart';
import 'admin_helpers.dart';

/// Payment Approvals: screenshots flat members uploaded, waiting for
/// the owner/admin to approve (or reject) the transaction.
class AdminApprovalsScreen extends StatefulWidget {
  const AdminApprovalsScreen({super.key});

  @override
  State<AdminApprovalsScreen> createState() => _AdminApprovalsScreenState();
}

class _AdminApprovalsScreenState extends State<AdminApprovalsScreen> {
  List<Map<String, dynamic>> _payments = const <Map<String, dynamic>>[];
  List<String> _methods = const <String>['Cash', 'Card', 'UPI'];
  final Map<String, String> _chosenMethods = <String, String>{};
  String _filterPeriod = '';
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
      final path = _filterPeriod.isEmpty
          ? '/api/admin/rent/approvals'
          : '/api/admin/rent/approvals?period=$_filterPeriod';
      final data = await AppSession.api.get(path, token: token);
      if (!mounted) return;
      final payments = ((data['payments'] as List?) ?? const <dynamic>[])
          .whereType<Map>()
          .map((row) => row.cast<String, dynamic>())
          .toList();
      final methods = data['methods'];
      setState(() {
        _payments = payments;
        if (methods is List && methods.isNotEmpty) {
          _methods = methods.map((m) => '$m').toList();
        }
        _chosenMethods.clear();
        for (final row in payments) {
          final submitted = row['method'] as String?;
          _chosenMethods['${row['id']}'] =
              submitted != null && submitted.isNotEmpty ? submitted : 'UPI';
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

  Future<void> _approve(Map<String, dynamic> row) async {
    final id = '${row['id']}';
    setState(() => _busy = true);
    try {
      final token = await requireToken(context);
      if (token == null) return;
      final data = await AppSession.api.put(
        '/api/admin/rent/$id',
        token: token,
        body: <String, dynamic>{
          'status': 'Paid',
          'method': _chosenMethods[id] ?? 'UPI',
        },
      );
      final next = (data['nextBill'] as Map?)?.cast<String, dynamic>();
      final nextDue = next?['dueDate'] as String?;
      _snack(nextDue != null
          ? 'Payment approved. Rent collected. Next month due $nextDue.'
          : 'Payment approved. Rent collected.');
      await _load();
    } on ApiException catch (error) {
      _snack(error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reject(Map<String, dynamic> row) async {
    setState(() => _busy = true);
    try {
      final token = await requireToken(context);
      if (token == null) return;
      await AppSession.api.put(
        '/api/admin/rent/${row['id']}',
        token: token,
        body: <String, dynamic>{'status': 'Pending'},
      );
      _snack('Payment rejected. The member can upload again.');
      await _load();
    } on ApiException catch (error) {
      _snack(error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _card(Map<String, dynamic> row) {
    final id = '${row['id']}';
    final screenshot = row['screenshotUrl'] as String?;
    final amount = (row['amount'] as num?)?.toInt() ?? 0;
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
                onTap: screenshot == null || screenshot.isEmpty
                    ? null
                    : () => showScreenshotDialog(context, screenshot),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: screenshot != null && screenshot.isNotEmpty
                      ? Image.network(
                          fullImageUrl(screenshot),
                          width: 64,
                          height: 64,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const SizedBox(
                            width: 64,
                            height: 64,
                            child: Icon(Icons.broken_image_rounded, color: AppColors.muted),
                          ),
                        )
                      : const SizedBox(
                          width: 64,
                          height: 64,
                          child: Icon(Icons.photo_rounded, color: AppColors.muted),
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Flat ${row['flatNumber'] ?? ''} · ${row['tenantName'] ?? '—'}',
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${periodLabel('${row['period'] ?? ''}')} · ${money(amount)}',
                      style: const TextStyle(fontSize: 12.5),
                    ),
                    Text(
                      'Submitted ${shortDate('${row['submittedAt'] ?? ''}')}${row['dueDate'] != null ? ' · Due ${shortDate('${row['dueDate']}')}' : ''}',
                      style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: _chosenMethods[id],
            decoration: const InputDecoration(labelText: 'Method', isDense: true),
            items: _methods
                .map((m) => DropdownMenuItem<String>(value: m, child: Text(m)))
                .toList(),
            onChanged: (value) {
              if (value != null) setState(() => _chosenMethods[id] = value);
            },
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Expanded(
                child: SizedBox(
                  height: 46,
                  child: OutlinedButton(
                    onPressed: _busy ? null : () => _reject(row),
                    child: const Text('Reject'),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 46,
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: AppColors.navy),
                    onPressed: _busy ? null : () => _approve(row),
                    child: const Text('Approve'),
                  ),
                ),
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
        title: const Text('Payment Approvals', style: TextStyle(fontSize: 16)),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            const Text(
              'Screenshots uploaded by flat members. Tap a screenshot to see it full size, then approve the transaction.',
              style: TextStyle(fontSize: 12.5, color: AppColors.muted),
            ),
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                if (_filterPeriod.isEmpty)
                  FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: AppColors.navy),
                    onPressed: () {},
                    child: const Text('All periods'),
                  )
                else
                  OutlinedButton(
                    onPressed: () {
                      setState(() => _filterPeriod = '');
                      _load();
                    },
                    child: const Text('All periods'),
                  ),
                const Spacer(),
                if (_filterPeriod.isEmpty)
                  TextButton.icon(
                    onPressed: () {
                      setState(() => _filterPeriod = currentPeriod());
                      _load();
                    },
                    icon: const Icon(Icons.calendar_month_rounded, size: 16),
                    label: const Text('Filter month'),
                  )
                else ...<Widget>[
                  IconButton(
                    icon: const Icon(Icons.chevron_left_rounded),
                    onPressed: () {
                      setState(() => _filterPeriod = shiftPeriod(_filterPeriod, -1));
                      _load();
                    },
                  ),
                  Text(
                    periodLabel(_filterPeriod),
                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right_rounded),
                    onPressed: () {
                      setState(() => _filterPeriod = shiftPeriod(_filterPeriod, 1));
                      _load();
                    },
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              Text(_error!, style: const TextStyle(color: AppColors.roseInk))
            else if (_payments.isEmpty)
              const Text(
                'No payments waiting for approval.',
                style: TextStyle(fontSize: 12.5, color: AppColors.muted),
              )
            else ...<Widget>[
              Text(
                '${_payments.length} payment(s) waiting',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              ..._payments.map(_card),
            ],
          ],
        ),
      ),
    );
  }
}
