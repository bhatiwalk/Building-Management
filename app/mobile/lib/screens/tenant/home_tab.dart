import 'package:material_ui/material_ui.dart';

import '../../core/api_exception.dart';
import '../../core/app_session.dart';
import '../../core/app_theme.dart';
import '../../core/format.dart';
import '../../core/guard.dart';
import '../../models/notice.dart';
import '../../models/tenant_summary.dart';
import '../../widgets/status_badge.dart';
import '../../widgets/due_rent_card.dart';
import '../../widgets/payment_card.dart';
import '../../widgets/notification_shade.dart';

class HomeTab extends StatefulWidget {
  const HomeTab({super.key, required this.language, required this.onOpenTab});

  final String language;
  final ValueChanged<int> onOpenTab;

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  TenantSummary? _summary;
  List<Notice> _notices = const <Notice>[];
  int _unread = 0;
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
      final summary = await AppSession.api.get(
        '/api/tenant/summary',
        token: token,
      );
      final notices = await AppSession.api.get(
        '/api/tenant/notices',
        token: token,
      );

      if (!mounted) return;
      setState(() {
        _summary = TenantSummary.fromJson(summary);
        _notices = ((notices['notices'] as List?) ?? const <dynamic>[])
            .whereType<Map>()
            .map((row) => Notice.fromJson(row.cast<String, dynamic>()))
            .toList();
        _loading = false;
      });
      try {
        final notif = await AppSession.api.get(
          '/api/notifications',
          token: token,
        );
        if (!mounted) return;
        setState(() => _unread = (notif['unreadCount'] as num?)?.toInt() ?? 0);
      } on ApiException {
        // The badge is optional; the home content already loaded.
      }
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
    final summary = _summary;

    return Column(
      children: <Widget>[
        _homeHeader(summary),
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
                  _errorCard(_error!)
                else if (summary != null) ...<Widget>[
                  _todaysWork(summary),
                  const SizedBox(height: 16),
                  _rentCard(summary),
                  const SizedBox(height: 16),
                  const Text(
                    'QUICK ACTIONS',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                      color: AppColors.muted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: <Widget>[
                      _quick(
                        Icons.receipt_long_rounded,
                        'Rent',
                        AppColors.greenBg,
                        AppColors.greenInk,
                        () => widget.onOpenTab(1),
                      ),
                      _quick(
                        Icons.build_rounded,
                        'Repair',
                        AppColors.roseBg,
                        AppColors.roseInk,
                        () => widget.onOpenTab(2),
                      ),
                      _quick(
                        Icons.campaign_rounded,
                        'Notices',
                        const Color(0xFFF3E8FF),
                        const Color(0xFF7C3AED),
                        () => widget.onOpenTab(3),
                      ),
                      _quick(
                        Icons.person_rounded,
                        'Profile',
                        AppColors.soft,
                        AppColors.navy,
                        () => widget.onOpenTab(4),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'LATEST NOTICE',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                      color: AppColors.muted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (_notices.isEmpty)
                    const Text(
                      'No notices yet.',
                      style: TextStyle(fontSize: 12.5, color: AppColors.muted),
                    )
                  else
                    _noticeCard(_notices.first),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _navigateByType(String type) {
    final index = switch (type) {
      'rent_due' || 'rent_approved' || 'rent_rejected' => 1,
      'complaint_status' => 2,
      'notice_created' => 3,
      'leaving_status' => 4,
      'vacant_flat' => 0,
      _ => 0,
    };
    widget.onOpenTab(index);
  }

  Widget _homeHeader(TenantSummary? summary) {
    final name = summary?.name.isNotEmpty == true ? summary!.name : 'Member';
    final rent = summary?.currentRent;
    final dueValue = rent == null
        ? '—'
        : rent.isPaid
        ? 'Paid'
        : rent.isAwaitingApproval
        ? 'Waiting'
        : rent.isOverdue
        ? '${rent.daysOverdue ?? 0}d over'
        : rent.daysLeft != null
        ? '${rent.daysLeft}d left'
        : rent.dueDate != null
        ? shortDate(rent.dueDate)
        : '—';
    final dueLabel = rent == null
        ? 'Due date'
        : rent.isPaid
        ? 'Rent status'
        : rent.isAwaitingApproval
        ? 'Approval'
        : rent.isOverdue
        ? 'Overdue'
        : 'Left to pay';

    return Container(
      decoration: const BoxDecoration(
        gradient: AppTheme.headerGradient,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: Stack(
        children: <Widget>[
          Positioned(
            top: -46,
            right: -30,
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.07),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 26, 20, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.25),
                        ),
                      ),
                      child: ClipOval(
                        child: Image.asset(
                          'assets/logo.png',
                          width: 54,
                          height: 54,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const Text(
                            'Welcome back',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: Color(0xFFB9C6E0),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                    NotificationBell(
                      count: _unread,
                      onPressed: () async {
                        await showNotificationShade(
                          context,
                          onNavigate: _navigateByType,
                        );
                        _load();
                      },
                    ),
                  ],
                ),
                if (summary != null) ...<Widget>[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'Flat ${summary.flat.flatNumber} · ${summary.flat.flatType}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: <Widget>[
                      _glassStat(
                        money(
                          summary.previousUnpaidTotal > 0
                              ? (summary.totalDueAmount ??
                                    (rent?.amount ?? 0) +
                                        summary.previousUnpaidTotal)
                              : (rent?.amount ?? 0),
                        ),
                        summary.previousUnpaidTotal > 0
                            ? 'Total due'
                            : 'Rent this month',
                      ),
                      const SizedBox(width: 10),
                      _glassStat(dueValue, dueLabel),
                      const SizedBox(width: 10),
                      _glassStat(
                        '${summary.openComplaints}',
                        'Open complaints',
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _glassStat(String value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.13),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 10.5, color: Color(0xFFB9C6E0)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _taskCard({
    required Color dot,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Row(
            children: <Widget>[
              Container(
                width: 11,
                height: 11,
                decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
            ],
          ),
        ),
      ),
    );
  }

  Widget _todaysWork(TenantSummary summary) {
    final rent = summary.currentRent;
    final latestNotice = _notices.isNotEmpty ? _notices.first : null;
    final hasWork = !rent.isPaid || latestNotice != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Text(
          "TODAY'S WORK",
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.6,
            color: AppColors.muted,
          ),
        ),
        const SizedBox(height: 10),
        if (!hasWork)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.greenBg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Row(
              children: <Widget>[
                Icon(Icons.check_circle_rounded, color: AppColors.greenInk),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'All clear — nothing pending right now.',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.greenInk,
                    ),
                  ),
                ),
              ],
            ),
          )
        else ...<Widget>[
          if (rent.isPaid)
            _taskCard(
              dot: const Color(0xFF2B6B57),
              title: 'Rent collected successfully',
              subtitle:
                  'Paid${rent.paidDate != null ? ' on ${shortDate(rent.paidDate)}' : ''}'
                  '${rent.method != null && rent.method!.isNotEmpty ? ' · ${rent.method}' : ''}',
              onTap: () => widget.onOpenTab(1),
            )
          else if (rent.isAwaitingApproval)
            _taskCard(
              dot: const Color(0xFFD97706),
              title: 'Payment submitted',
              subtitle: 'Waiting for approval · ${money(rent.amount)}',
              onTap: () => widget.onOpenTab(1),
            )
          else
            _taskCard(
              dot: rent.isOverdue
                  ? const Color(0xFFC0392B)
                  : const Color(0xFFD97706),
              title: rent.isOverdue
                  ? 'Rent overdue'
                  : rent.dueDate != null
                  ? 'Rent due ${shortDate(rent.dueDate)}'
                  : 'Rent pending',
              subtitle: '${money(rent.amount)} · Pay or upload screenshot',
              onTap: () => widget.onOpenTab(1),
            ),
          if (latestNotice != null)
            _taskCard(
              dot: const Color(0xFF7C3AED),
              title: 'New notice',
              subtitle: latestNotice.title,
              onTap: () => widget.onOpenTab(3),
            ),
        ],
      ],
    );
  }

  Widget _rentCard(TenantSummary summary) {
    final rent = summary.currentRent;
    final titleMonth = rent.month.isNotEmpty
        ? rent.month
        : summary.currentPeriodLabel;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'RENT FOR ${titleMonth.toUpperCase()}',
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  money(rent.amount),
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              StatusBadge(
                rent.isAwaitingApproval ? 'Awaiting approval' : rent.status,
              ),
            ],
          ),
          const SizedBox(height: 4),
          if (rent.isPaid)
            Text(
              'Rent collected${rent.paidDate != null ? ' on ${shortDate(rent.paidDate)}' : ''}',
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppColors.muted,
              ),
            )
          else if (rent.isAwaitingApproval)
            const Text(
              'Payment submitted · waiting for approval',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppColors.amberInk,
              ),
            ),
          if (summary.previousUnpaidTotal > 0) ...<Widget>[
            const SizedBox(height: 6),
            for (final prev in summary.previousUnpaid)
              Text(
                '+ Last month unpaid (${prev.month}): ${money(prev.amount)}',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.roseInk,
                ),
              ),
            Text(
              'Total to pay: ${money(summary.totalDueAmount ?? rent.amount + summary.previousUnpaidTotal)}',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
            ),
          ],
          DueRentCard(rent: rent),
          PaymentCard(
            rent: rent,
            paymentQrUrl: summary.paymentQrUrl,
            onPaid: _load,
          ),
        ],
      ),
    );
  }

  Widget _quick(
    IconData icon,
    String label,
    Color bg,
    Color fg,
    VoidCallback onTap,
  ) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: <Widget>[
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(icon, size: 18, color: fg),
                ),
                const SizedBox(height: 6),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Popup with the full notice information. Same as the Notices tab.
  void _openNotice(Notice notice) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        notice.title,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (notice.isPinned) const StatusBadge('Pinned'),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  shortDate(notice.date),
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
                const SizedBox(height: 14),
                Text(
                  notice.content,
                  style: const TextStyle(fontSize: 14, height: 1.45),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.navy,
                    ),
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    child: const Text('Close'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _noticeCard(Notice notice) {
    return GestureDetector(
      onTap: () => _openNotice(notice),
      child: Container(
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
                    notice.title,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (notice.isPinned) const StatusBadge('Pinned'),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              notice.content,
              style: const TextStyle(fontSize: 12, color: AppColors.muted),
            ),
            const SizedBox(height: 6),
            Text(
              shortDate(notice.date),
              style: const TextStyle(fontSize: 11, color: Color(0xFF8B94A7)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _errorCard(String message) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.roseBg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: <Widget>[
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12.5, color: AppColors.roseInk),
          ),
          TextButton(onPressed: _load, child: const Text('Try again')),
        ],
      ),
    );
  }
}
