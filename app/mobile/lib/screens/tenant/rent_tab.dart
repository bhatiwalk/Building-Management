import 'package:material_ui/material_ui.dart';

import '../../core/api_exception.dart';
import '../../core/app_session.dart';
import '../../core/app_theme.dart';
import '../../core/format.dart';
import '../../core/guard.dart';
import '../../models/rent_year.dart';
import '../../widgets/app_header.dart';
import '../../widgets/stat_tile.dart';
import '../../widgets/status_badge.dart';
import '../../widgets/payment_card.dart';
import '../../widgets/due_rent_card.dart';

class RentTab extends StatefulWidget {
  const RentTab({super.key});

  @override
  State<RentTab> createState() => _RentTabState();
}

class _RentTabState extends State<RentTab> {
  final int _thisYear = DateTime.now().year;
  late int _year = _thisYear;
  RentYear? _data;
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
      final data = await AppSession.api.get(
        '/api/tenant/rent?year=$_year',
        token: token,
      );
      if (!mounted) return;
      setState(() {
        _data = RentYear.fromJson(data);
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

  @override
  Widget build(BuildContext context) {
    final data = _data;

    return Column(
      children: <Widget>[
        AppHeader(
          greeting: 'My rent',
          name: data == null ? '—' : 'Flat ${data.flatNumber}',
          showAvatar: false,
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const Text(
                      'YEAR',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                        color: AppColors.muted,
                      ),
                    ),
                    const Spacer(),
                    DropdownButton<int>(
                      value: _year,
                      underline: const SizedBox.shrink(),
                      items: <int>[_thisYear, _thisYear - 1, _thisYear - 2]
                          .map(
                            (year) => DropdownMenuItem<int>(
                              value: year,
                              child: Text('$year'),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() => _year = value);
                        _load();
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_error != null)
                  Text(
                    _error!,
                    style: const TextStyle(color: AppColors.roseInk),
                  )
                else if (data != null) ...<Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: StatTile(label: 'Paid', value: money(data.paid)),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: StatTile(
                          label: 'Pending',
                          value: money(data.pending),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      children: <Widget>[
                        _row('Monthly rent', money(data.monthlyRent)),
                        const SizedBox(height: 8),
                        _row('Security deposit', money(data.securityDeposit)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'PAYMENTS',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                      color: AppColors.muted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (data.payments.isEmpty)
                    const Text(
                      'No rent records for this year.',
                      style: TextStyle(fontSize: 12.5, color: AppColors.muted),
                    )
                  else
                    ...data.payments.map(
                      (payment) => Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                Expanded(
                                  child: Text(
                                    payment.month,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                StatusBadge(
                                  payment.isAwaitingApproval
                                      ? 'Awaiting approval'
                                      : payment.status,
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: <Widget>[
                                Text(
                                  money(payment.amount),
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.muted,
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  payment.isPaid
                                      ? 'Rent collected${payment.paidDate != null ? ' · ${shortDate(payment.paidDate)}' : ''}'
                                      : payment.isAwaitingApproval
                                      ? 'Payment submitted · waiting for approval'
                                      : dueLine(
                                          daysLeft: payment.daysLeft,
                                          daysOverdue: payment.daysOverdue,
                                          overdue: payment.isOverdue,
                                          hasDueDate: (payment.dueDate ?? '')
                                              .isNotEmpty,
                                        ),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFF8B94A7),
                                  ),
                                ),
                              ],
                            ),
                            if (!payment.isPaid &&
                                !payment.isAwaitingApproval &&
                                dueLine(
                                  daysLeft: payment.daysLeft,
                                  daysOverdue: payment.daysOverdue,
                                  overdue: payment.isOverdue,
                                  hasDueDate:
                                      (payment.dueDate ?? '').isNotEmpty,
                                ).isNotEmpty) ...<Widget>[
                              const SizedBox(height: 6),
                              Text(
                                dueLine(
                                  daysLeft: payment.daysLeft,
                                  daysOverdue: payment.daysOverdue,
                                  overdue: payment.isOverdue,
                                  hasDueDate:
                                      (payment.dueDate ?? '').isNotEmpty,
                                ),
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: payment.isOverdue
                                      ? AppColors.roseInk
                                      : AppColors.amberInk,
                                ),
                              ),
                              DueRentCard(rent: payment),
                            ],
                            if (!payment.isPaid)
                              PaymentCard(
                                rent: payment,
                                paymentQrUrl: data.paymentQrUrl,
                                onPaid: _load,
                              ),
                          ],
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _row(String label, String value) {
    return Row(
      children: <Widget>[
        Text(
          label,
          style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
        ),
        const Spacer(),
        Text(
          value,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}
