import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api_exception.dart';
import '../../core/app_session.dart';
import '../../core/app_theme.dart';
import '../../core/format.dart';
import '../../core/guard.dart';
import '../../widgets/stat_tile.dart';
import '../../widgets/status_badge.dart';
import 'admin_helpers.dart';

/// Rent Collection in the mobile panel: bills, collect/approve with
/// Cash/Card/UPI, screenshot view, undo, delete and the payment QR.
class AdminRentScreen extends StatefulWidget {
  const AdminRentScreen({super.key});

  @override
  State<AdminRentScreen> createState() => _AdminRentScreenState();
}

class _AdminRentScreenState extends State<AdminRentScreen> {
  String _period = currentPeriod();
  List<Map<String, dynamic>> _payments = const <Map<String, dynamic>>[];
  Map<String, dynamic> _totals = const <String, dynamic>{};
  Map<String, dynamic> _overdue = const <String, dynamic>{};
  List<String> _methods = const <String>['Cash', 'Card', 'UPI'];
  String? _qrUrl;
  String? _qr2Url;
  List<Map<String, dynamic>> _leaving = const <Map<String, dynamic>>[];
  final Map<String, String> _chosenMethods = <String, String>{};
  final Map<String, String> _chosenQrSlots = <String, String>{};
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
      final data = await AppSession.api.get(
        '/api/admin/rent?period=$_period',
        token: token,
      );
      if (!mounted) return;
      final payments = ((data['payments'] as List?) ?? const <dynamic>[])
          .whereType<Map>()
          .map((row) => row.cast<String, dynamic>())
          .toList();
      setState(() {
        _payments = payments;
        _totals =
            (data['totals'] as Map?)?.cast<String, dynamic>() ??
            const <String, dynamic>{};
        _overdue =
            (data['overdue'] as Map?)?.cast<String, dynamic>() ??
            const <String, dynamic>{};
        final methods = data['methods'];
        if (methods is List && methods.isNotEmpty) {
          _methods = methods.map((m) => '$m').toList();
        }
        _qrUrl = data['paymentQrUrl'] as String?;
        _qr2Url = data['paymentQr2Url'] as String?;
        _chosenMethods.clear();
        _chosenQrSlots.clear();
        for (final row in payments) {
          final id = '${row['id']}';
          final awaiting =
              row['submittedAt'] != null && row['status'] != 'Paid';
          final submitted = row['method'] as String?;
          _chosenMethods[id] =
              awaiting && submitted != null && submitted.isNotEmpty
              ? submitted
              : 'Cash';
          _chosenQrSlots['${row['flatNumber'] ?? ''}'] =
              '${row['paymentQrSlot'] ?? ''}';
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

    // Leaving requests sit on this same page in the web panel too.
    try {
      final leavingData = await AppSession.api.get(
        '/api/admin/leaving',
        token: token,
      );
      if (!mounted) return;
      setState(() {
        _leaving = ((leavingData['leaving'] as List?) ?? const <dynamic>[])
            .whereType<Map>()
            .map((row) => row.cast<String, dynamic>())
            .toList();
      });
    } on ApiException {
      // The rent list above still shows without the leaving section.
    }
  }

  Future<void> _setLeavingStatus(
    Map<String, dynamic> row,
    String status,
  ) async {
    setState(() => _busy = true);
    try {
      final token = await requireToken(context);
      if (token == null) return;
      await AppSession.api.put(
        '/api/admin/leaving/${row['id']}',
        token: token,
        body: <String, dynamic>{'status': status},
      );
      _snack(
        status == 'Approved'
            ? 'Leaving request approved'
            : 'Leaving request rejected',
      );
      await _load();
    } on ApiException catch (error) {
      _snack(error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _leavingCard(Map<String, dynamic> row) {
    final status = '${row['status'] ?? ''}';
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
                  'Flat ${row['flatNumber'] ?? ''} · ${row['tenantName'] ?? '—'}',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              StatusBadge(status),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Leaving ${shortDate('${row['leavingDate'] ?? ''}')}'
            '${row['phone'] != null ? ' · ${row['phone']}' : ''}',
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
          if ('${row['reason'] ?? ''}'.isNotEmpty) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              '${row['reason']}',
              style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
            ),
          ],
          if (status == 'Pending') ...<Widget>[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: <Widget>[
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.navy,
                  ),
                  onPressed: _busy
                      ? null
                      : () => _setLeavingStatus(row, 'Approved'),
                  child: const Text('Approve'),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: _busy
                      ? null
                      : () => _setLeavingStatus(row, 'Rejected'),
                  child: const Text('Reject'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _generate() async {
    setState(() => _busy = true);
    try {
      final token = await requireToken(context);
      if (token == null) return;
      final data = await AppSession.api.post(
        '/api/admin/rent/generate',
        token: token,
        body: <String, dynamic>{'period': _period},
      );
      _snack(
        '${data['created'] ?? 0} bill(s) created for ${periodLabel(_period)}',
      );
      await _load();
    } on ApiException catch (error) {
      _snack(error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _markPaid(
    Map<String, dynamic> row, {
    required bool approval,
  }) async {
    final id = '${row['id']}';
    final method = _chosenMethods[id] ?? 'Cash';
    setState(() => _busy = true);
    try {
      final token = await requireToken(context);
      if (token == null) return;
      final data = await AppSession.api.put(
        '/api/admin/rent/$id',
        token: token,
        body: <String, dynamic>{'status': 'Paid', 'method': method},
      );
      final next = (data['nextBill'] as Map?)?.cast<String, dynamic>();
      final nextDue = next?['dueDate'] as String?;
      _snack(
        approval
            ? (nextDue != null
                  ? 'Payment approved. Rent collected. Next month due $nextDue.'
                  : 'Payment approved. Rent collected.')
            : (nextDue != null
                  ? 'Rent marked paid. Next month due $nextDue.'
                  : 'Rent marked paid'),
      );
      await _load();
    } on ApiException catch (error) {
      _snack(error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _undo(Map<String, dynamic> row) async {
    setState(() => _busy = true);
    try {
      final token = await requireToken(context);
      if (token == null) return;
      await AppSession.api.put(
        '/api/admin/rent/${row['id']}',
        token: token,
        body: <String, dynamic>{'status': 'Pending'},
      );
      _snack('Changed to pending');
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
        title: const Text('Delete this bill?'),
        content: const Text('This rent record will be removed.'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(
              'Delete',
              style: TextStyle(color: AppColors.roseInk),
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
      await AppSession.api.delete('/api/admin/rent/${row['id']}', token: token);
      _snack('Deleted');
      await _load();
    } on ApiException catch (error) {
      _snack(error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _setQrSlot(String flatNumber, String slot) async {
    setState(() => _busy = true);
    try {
      final token = await requireToken(context);
      if (token == null) return;
      await AppSession.api.put(
        '/api/admin/payment-qr-assignments',
        token: token,
        body: <String, dynamic>{
          'flatNumber': flatNumber,
          'paymentQrSlot': slot,
        },
      );
      _snack(
        slot.isEmpty
            ? 'Flat $flatNumber back to Auto (half-half)'
            : 'Flat $flatNumber will see QR $slot',
      );
      await _load();
    } on ApiException catch (error) {
      _snack(error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _setQrMode(String mode) async {
    setState(() => _busy = true);
    try {
      final token = await requireToken(context);
      if (token == null) return;
      await AppSession.api.put(
        '/api/admin/payment-qr-assignments',
        token: token,
        body: <String, dynamic>{'mode': mode},
      );
      _snack(
        mode == 'half'
            ? 'Flats split half-half: first half QR 1, rest QR 2'
            : 'All flats back to Auto (half-half)',
      );
      await _load();
    } on ApiException catch (error) {
      _snack(error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _uploadQr(int slot) async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 800,
      imageQuality: 85,
    );
    if (picked == null || !mounted) return;
    final bytes = await picked.readAsBytes();
    if (!mounted) return;
    setState(() => _busy = true);
    try {
      final token = await requireToken(context);
      if (token == null) return;
      await AppSession.api.postImage(
        '/api/admin/payment-qr?slot=$slot',
        bytes: Uint8List.fromList(bytes),
        contentType: picked.mimeType ?? 'image/png',
        method: 'UPI',
        token: token,
      );
      _snack('QR $slot uploaded');
      await _load();
    } on ApiException catch (error) {
      _snack(error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _qrCard(int slot, String? url) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: <Widget>[
          if (url != null && url.isNotEmpty)
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                fullImageUrl(url),
                width: 64,
                height: 64,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const SizedBox(
                  width: 64,
                  height: 64,
                  child: Icon(Icons.qr_code_rounded, color: AppColors.muted),
                ),
              ),
            )
          else
            const Icon(Icons.qr_code_rounded, size: 40, color: AppColors.muted),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Payment QR $slot (UPI)',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  url != null && url.isNotEmpty
                      ? 'Shown to flats assigned QR $slot.'
                      : 'No QR uploaded yet.',
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ],
            ),
          ),
          OutlinedButton(
            onPressed: _busy ? null : () => _uploadQr(slot),
            child: const Text('Upload'),
          ),
        ],
      ),
    );
  }

  Widget _billCard(Map<String, dynamic> row) {
    final id = '${row['id']}';
    final status = '${row['status'] ?? ''}';
    final awaiting = row['submittedAt'] != null && status != 'Paid';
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
            children: <Widget>[
              Expanded(
                child: Text(
                  'Flat ${row['flatNumber'] ?? ''} · ${row['tenantName'] ?? '—'}',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              StatusBadge(awaiting ? 'Awaiting approval' : status),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${money(amount)} · Due ${row['dueDate'] != null ? shortDate('${row['dueDate']}') : 'No due date set'}',
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
          if (row['paidDate'] != null ||
              (row['receiptNo'] as String?)?.isNotEmpty == true)
            Text(
              '${row['paidDate'] != null ? 'Paid ${shortDate('${row['paidDate']}')}' : ''}'
              '${row['receiptNo'] != null ? ' · Receipt ${row['receiptNo']}' : ''}',
              style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
            ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: _chosenQrSlots['${row['flatNumber'] ?? ''}'] ?? '',
            decoration: InputDecoration(
              labelText:
                  'Member QR (${row['paymentQrLabel'] ?? ''}${(row['paymentQrSlot'] ?? '') == '' ? ', Auto' : ''})',
              isDense: true,
            ),
            items: const <DropdownMenuItem<String>>[
              DropdownMenuItem<String>(
                value: '',
                child: Text('Auto (half-half)'),
              ),
              DropdownMenuItem<String>(value: '1', child: Text('QR 1')),
              DropdownMenuItem<String>(value: '2', child: Text('QR 2')),
            ],
            onChanged: _busy
                ? null
                : (value) {
                    if (value != null) {
                      setState(
                        () => _chosenQrSlots['${row['flatNumber'] ?? ''}'] =
                            value,
                      );
                      _setQrSlot('${row['flatNumber'] ?? ''}', value);
                    }
                  },
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              if (screenshot != null && screenshot.isNotEmpty) ...<Widget>[
                InkWell(
                  onTap: () => showScreenshotDialog(context, screenshot),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      fullImageUrl(screenshot),
                      width: 52,
                      height: 52,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const SizedBox(
                        width: 52,
                        height: 52,
                        child: Icon(
                          Icons.broken_image_rounded,
                          color: AppColors.muted,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              if (status == 'Paid') ...<Widget>[
                Text(
                  '${row['method'] ?? ''}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                OutlinedButton(
                  onPressed: _busy ? null : () => _undo(row),
                  child: const Text('Undo'),
                ),
              ] else ...<Widget>[
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _chosenMethods[id],
                    decoration: const InputDecoration(
                      labelText: 'Method',
                      isDense: true,
                    ),
                    items: _methods
                        .map(
                          (m) => DropdownMenuItem<String>(
                            value: m,
                            child: Text(m),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _chosenMethods[id] = value);
                      }
                    },
                  ),
                ),
                const SizedBox(width: 10),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.navy,
                  ),
                  onPressed: _busy
                      ? null
                      : () => _markPaid(row, approval: awaiting),
                  child: Text(awaiting ? 'Approve' : 'Collect'),
                ),
              ],
              IconButton(
                tooltip: 'Delete',
                icon: const Icon(
                  Icons.delete_rounded,
                  size: 18,
                  color: AppColors.roseInk,
                ),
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
    final collected = (_totals['collected'] as num?)?.toInt() ?? 0;
    final pending = (_totals['pending'] as num?)?.toInt() ?? 0;
    final paidCount = (_totals['paidCount'] as num?)?.toInt() ?? 0;
    final total = (_totals['total'] as num?)?.toInt() ?? 0;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        title: const Text('Rent Collection', style: TextStyle(fontSize: 16)),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            Row(
              children: <Widget>[
                IconButton(
                  icon: const Icon(Icons.chevron_left_rounded),
                  onPressed: () {
                    setState(() => _period = shiftPeriod(_period, -1));
                    _load();
                  },
                ),
                Expanded(
                  child: Text(
                    periodLabel(_period),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right_rounded),
                  onPressed: () {
                    setState(() => _period = shiftPeriod(_period, 1));
                    _load();
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: <Widget>[
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.navy,
                  ),
                  onPressed: _busy ? null : _generate,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Generate bills'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: StatTile(
                    label: 'Collected ($paidCount/$total)',
                    value: money(collected),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: StatTile(
                    label: 'Overdue (${_overdue['count'] ?? 0})',
                    value: money((_overdue['amount'] as num?)?.toInt() ?? 0),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: StatTile(label: 'Pending', value: money(pending)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'Payment QR (UPI) - 2 QRs. You decide per flat which QR its member sees below. Auto splits active flats half QR 1, half QR 2.',
              style: TextStyle(fontSize: 12, color: AppColors.muted),
            ),
            const SizedBox(height: 8),
            _qrCard(1, _qrUrl),
            const SizedBox(height: 10),
            _qrCard(2, _qr2Url),
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton(
                    onPressed: _busy ? null : () => _setQrMode('half'),
                    child: const Text('Split half-half'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    onPressed: _busy ? null : () => _setQrMode('auto'),
                    child: const Text('Auto for all'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              Text(_error!, style: const TextStyle(color: AppColors.roseInk))
            else if (_payments.isEmpty)
              const Text(
                'No bills for this month. Tap + to generate bills. '
                'Next month\'s bill is created automatically when a payment is collected.',
                style: TextStyle(fontSize: 12.5, color: AppColors.muted),
              )
            else
              ..._payments.map(_billCard),
            const SizedBox(height: 10),
            const Text(
              'LEAVING FLAT REQUESTS',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.6,
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 2),
            const Text(
              'Requests from the tenant app.',
              style: TextStyle(fontSize: 12, color: AppColors.muted),
            ),
            const SizedBox(height: 10),
            if (_leaving.isEmpty)
              const Text(
                'No leaving requests.',
                style: TextStyle(fontSize: 12.5, color: AppColors.muted),
              )
            else
              ..._leaving.map(_leavingCard),
          ],
        ),
      ),
    );
  }
}
