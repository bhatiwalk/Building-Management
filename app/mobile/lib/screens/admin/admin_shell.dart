import 'package:material_ui/material_ui.dart';

import '../../core/api_exception.dart';
import '../../core/app_session.dart';
import '../../core/app_theme.dart';
import '../../core/format.dart';
import '../../core/guard.dart';
import '../../models/tenant_user.dart';
import '../../widgets/notification_shade.dart';
import 'admin_approvals_screen.dart';
import 'admin_complaints_screen.dart';
import 'admin_dashboard_screen.dart';
import 'admin_light_bills_screen.dart';
import 'admin_due_dates_screen.dart';
import 'admin_notices_screen.dart';
import 'admin_reports_screen.dart';
import 'admin_rent_screen.dart';
import 'admin_resource_screen.dart';
import 'admin_resources.dart';
import 'admin_users_screen.dart';
import 'admin_vacant_flats_screen.dart';
import 'admin_visitors_screen.dart';

/// One module entry used by the More tab list.
class _Module {
  const _Module(this.icon, this.label, this.subtitle, this.bg, this.fg, this.screen);

  final IconData icon;
  final String label;
  final String subtitle;
  final Color bg;
  final Color fg;
  final Widget screen;
}

/// Owner home in the mobile app (Option C — bottom nav style):
/// Home shows today's important work, Rent and Approve are direct
/// tabs, and More lists every admin panel module. All modules use the
/// same /api/admin APIs as the web panel with full owner access.
class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  TenantUser? _user;
  Map<String, dynamic> _options = const <String, dynamic>{};
  int _tab = 0;

  String _rentCollected = '—';
  String _flatsPaid = '—';
  String _overdueAmount = '—';
  int _openComplaints = 0;
  int _highPriority = 0;
  int _approvalsCount = 0;
  int _lightBillPending = 0;
  int _notifUnread = 0;
  int _leavingPending = 0;
  int _pendingAccounts = 0;
  int _overdueCount = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final user = await AppSession.store.readUser();
    if (mounted) setState(() => _user = user);

    final token = await AppSession.store.readToken();
    if (token == null) return;

    Future<Map<String, dynamic>?> fetch(String path) async {
      try {
        return await AppSession.api.get(path, token: token);
      } on ApiException catch (error) {
        if (mounted && error.statusCode == 401) goToLogin(context);
        return null;
      }
    }

    final options = await fetch('/api/admin/options');
    if (options != null && mounted) setState(() => _options = options);

    final summary = await fetch('/api/admin/summary');
    if (summary != null && mounted) {
      final rent = (summary['rent'] as Map?)?.cast<String, dynamic>() ?? const <String, dynamic>{};
      final complaints =
          (summary['complaints'] as Map?)?.cast<String, dynamic>() ?? const <String, dynamic>{};
      final people = (summary['people'] as Map?)?.cast<String, dynamic>() ?? const <String, dynamic>{};
      final overdue =
          (summary['overdueRent'] as Map?)?.cast<String, dynamic>() ?? const <String, dynamic>{};
      setState(() {
        _rentCollected = money(((rent['collected'] as num?)?.toInt()) ?? 0);
        _flatsPaid = '${(rent['paidCount'] as num?)?.toInt() ?? 0} / ${(rent['total'] as num?)?.toInt() ?? 0}';
        _openComplaints = (complaints['open'] as num?)?.toInt() ?? 0;
        _pendingAccounts = (people['pending'] as num?)?.toInt() ?? 0;
        _overdueCount = (overdue['count'] as num?)?.toInt() ?? 0;
        _overdueAmount = money(((overdue['amount'] as num?)?.toInt()) ?? 0);
      });
    }

    final approvals = await fetch('/api/admin/rent/approvals');
    final complaintsData = await fetch('/api/admin/complaints');
    final leavingData = await fetch('/api/admin/leaving');
    if (!mounted) return;

    var highPriority = 0;
    final complaints = ((complaintsData?['complaints'] as List?) ?? const <dynamic>[])
        .whereType<Map>()
        .map((row) => row.cast<String, dynamic>());
    for (final row in complaints) {
      if ('${row['status']}' == 'Open' && '${row['priority']}' == 'High') {
        highPriority++;
      }
    }
    final leaving = ((leavingData?['leaving'] as List?) ?? const <dynamic>[])
        .whereType<Map>()
        .map((row) => row.cast<String, dynamic>());

    final lightBills = await fetch('/api/admin/light-bills');
    if (!mounted) return;
    setState(() {
      _approvalsCount = (approvals?['count'] as num?)?.toInt() ?? 0;
      _highPriority = highPriority;
      _leavingPending = leaving.where((row) => '${row['status']}' == 'Pending').length;
      _lightBillPending = (lightBills?['pending'] as num?)?.toInt() ?? 0;
    });
    final notifData = await fetch('/api/notifications');
    if (!mounted) return;
    setState(() => _notifUnread = (notifData?['unreadCount'] as num?)?.toInt() ?? 0);
  }

  Future<void> _openNotifications() async {
    await showNotificationShade(context, onNavigate: (type) {
      switch (type) {
        case 'rent_submitted':
          _goTab(2);
        case 'lightbill_submitted':
          _open(const AdminLightBillsScreen());
        case 'complaint_created':
          _open(AdminComplaintsScreen(options: _options));
        case 'leaving_submitted':
          _goTab(1);
        case 'notice_created':
          _open(const AdminNoticesScreen());
        default:
          _goTab(0);
      }
    });
    _load();
  }

  Future<void> _logout() async {
    await AppSession.store.clearSession();
    if (mounted) goToLogin(context);
  }

  void _open(Widget screen) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  void _goTab(int index) => setState(() => _tab = index);

  Widget _header() {
    final user = _user;
    final name = user?.fullName.isNotEmpty == true ? user!.fullName : 'Owner';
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
          Positioned(
            top: 50,
            right: 46,
            child: Container(
              width: 66,
              height: 66,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.06),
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
                        border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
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
                            style: TextStyle(fontSize: 11.5, color: Color(0xFFB9C6E0)),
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
                          if (user != null && user.email.isNotEmpty)
                            Text(
                              user.email,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12, color: Color(0xFFB9C6E0)),
                            ),
                        ],
                      ),
                    ),
                    NotificationBell(
                      count: _notifUnread,
                      onPressed: _openNotifications,
                    ),
                    IconButton(
                      tooltip: 'Logout',
                      icon: const Icon(Icons.logout_rounded, color: Colors.white),
                      onPressed: _logout,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(Icons.verified_rounded, size: 13, color: Colors.white),
                      SizedBox(width: 6),
                      Text(
                        'Building owner · Full admin access',
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Colors.white),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: <Widget>[
                    _glassStat(_rentCollected, 'Rent collected'),
                    const SizedBox(width: 10),
                    _glassStat('$_openComplaints', 'Open complaints'),
                    const SizedBox(width: 10),
                    _glassStat('$_approvalsCount', 'Awaiting approval'),
                  ],
                ),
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
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Colors.white),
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

  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 10),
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
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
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

  Widget _monthStat(String value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _homeTab() {
    final options = _options;
    final hasWork = _approvalsCount > 0 ||
        _lightBillPending > 0 ||
        _openComplaints > 0 ||
        _leavingPending > 0 ||
        _pendingAccounts > 0 ||
        _overdueCount > 0;

    return Column(
      children: <Widget>[
        _header(),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
              children: <Widget>[
                _sectionTitle("Today's important work"),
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
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.greenInk),
                          ),
                        ),
                      ],
                    ),
                  )
                else ...<Widget>[
                  if (_approvalsCount > 0)
                    _taskCard(
                      dot: const Color(0xFFD97706),
                      title: '$_approvalsCount payment approval${_approvalsCount == 1 ? '' : 's'}',
                      subtitle: 'Screenshots waiting for your approval',
                      onTap: () => _goTab(2),
                    ),
                  if (_lightBillPending > 0)
                    _taskCard(
                      dot: const Color(0xFFB45309),
                      title: '$_lightBillPending light bill${_lightBillPending == 1 ? '' : 's'}',
                      subtitle: 'Staff uploaded electricity bill photos',
                      onTap: () => _open(const AdminLightBillsScreen()),
                    ),
                  if (_openComplaints > 0)
                    _taskCard(
                      dot: const Color(0xFFC0392B),
                      title: '$_openComplaints open complaint${_openComplaints == 1 ? '' : 's'}',
                      subtitle: _highPriority > 0
                          ? '$_highPriority high priority'
                          : 'Tap to view and update status',
                      onTap: () => _open(AdminComplaintsScreen(options: options)),
                    ),
                  if (_leavingPending > 0)
                    _taskCard(
                      dot: const Color(0xFF7C3AED),
                      title: '$_leavingPending leaving request${_leavingPending == 1 ? '' : 's'}',
                      subtitle: 'Flat member leaving requests',
                      onTap: () => _goTab(1),
                    ),
                  if (_pendingAccounts > 0)
                    _taskCard(
                      dot: const Color(0xFF1A56DB),
                      title: '$_pendingAccounts new account request${_pendingAccounts == 1 ? '' : 's'}',
                      subtitle: 'Approve or reject new logins',
                      onTap: () => _open(AdminUsersScreen(options: options)),
                    ),
                  if (_overdueCount > 0)
                    _taskCard(
                      dot: const Color(0xFFC0392B),
                      title: '$_overdueCount flat${_overdueCount == 1 ? '' : 's'} overdue',
                      subtitle: '$_overdueAmount overdue rent',
                      onTap: () => _goTab(1),
                    ),
                ],
                _sectionTitle('This month'),
                Row(
                  children: <Widget>[
                    _monthStat(_rentCollected, 'Rent collected'),
                    const SizedBox(width: 10),
                    _monthStat(_flatsPaid, 'Flats paid'),
                    const SizedBox(width: 10),
                    _monthStat(_overdueAmount, 'Overdue'),
                  ],
                ),
                _sectionTitle('Quick access'),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: _quickButton(
                        Icons.payments_rounded,
                        'Rent',
                        AppColors.greenBg,
                        AppColors.greenInk,
                        () => _goTab(1),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _quickButton(
                        Icons.verified_rounded,
                        'Approve',
                        AppColors.amberBg,
                        AppColors.amberInk,
                        () => _goTab(2),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _quickButton(
                        Icons.apps_rounded,
                        'All modules',
                        AppColors.soft,
                        AppColors.navy,
                        () => _goTab(3),
                      ),
                    ),
                  ],
                ),
                _sectionTitle('All modules'),
                GridView.count(
                  crossAxisCount: 3,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 0.75,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  children: _modules().map((module) => _moduleGridTile(module)).toList(),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _quickButton(IconData icon, String label, Color bg, Color fg, VoidCallback onTap) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Column(
            children: <Widget>[
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
                child: Icon(icon, color: fg, size: 19),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Compact module card for the home grid (3 per row).
  Widget _moduleGridTile(_Module module) {
    final badgeCount = module.label == 'Payment Approvals'
        ? _approvalsCount
        : module.label == 'Light Bills'
            ? _lightBillPending
            : 0;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.navy.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _open(module.screen),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Stack(
            children: <Widget>[
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: module.bg,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(module.icon, color: module.fg, size: 18),
                  ),
                  const Spacer(),
                  Text(
                    module.label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, height: 1.15),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    module.subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 9.5, height: 1.25, color: AppColors.muted),
                  ),
                ],
              ),
              if (badgeCount > 0)
                Positioned(
                  top: 0,
                  right: 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFFD97706),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$badgeCount new',
                      style: const TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tabBar(String title) {
    return Container(
      width: double.infinity,
      color: AppColors.navy,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Text(
        title,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white),
      ),
    );
  }

  Widget _moreTab(List<_Module> modules) {
    return Column(
      children: <Widget>[
        _tabBar('All modules'),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: modules.length,
              itemBuilder: (context, index) {
                final module = modules[index];
                return Container(
                  margin: const EdgeInsets.only(bottom: 9),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => _open(module.screen),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: <Widget>[
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: module.bg,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(module.icon, color: module.fg, size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  module.label,
                                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  module.subtitle,
                                  style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
                                ),
                              ],
                            ),
                          ),
                          if ((module.label == 'Payment Approvals' && _approvalsCount > 0) ||
                              (module.label == 'Light Bills' && _lightBillPending > 0)) ...<Widget>[
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: const Color(0xFFD97706),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                module.label == 'Light Bills'
                                    ? '$_lightBillPending'
                                    : '$_approvalsCount',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                          ],
                          const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  List<_Module> _modules() {
    final options = _options;
    const blueBg = Color(0xFFE8F0FE);
    const blueInk = Color(0xFF1A56DB);
    const tealBg = Color(0xFFE0F2F1);
    const tealInk = Color(0xFF0F766E);
    const purpleBg = Color(0xFFF3E8FF);
    const purpleInk = Color(0xFF7C3AED);
    const orangeBg = Color(0xFFFFF1E6);
    const orangeInk = Color(0xFFC2410C);
    return <_Module>[
      _Module(Icons.dashboard_rounded, 'Dashboard', 'Building overview and totals', AppColors.soft, AppColors.navy2, const AdminDashboardScreen()),
      _Module(Icons.apartment_rounded, 'Flats', 'Flats, tenants and rent', blueBg, blueInk, AdminResourceScreen(config: flatConfig(options))),
      _Module(Icons.payments_rounded, 'Rent Collection', 'Bills, collect, due dates and QR', AppColors.greenBg, AppColors.greenInk, const AdminRentScreen()),
      _Module(Icons.verified_rounded, 'Payment Approvals', 'Approve payment screenshots', AppColors.amberBg, AppColors.amberInk, const AdminApprovalsScreen()),
      _Module(Icons.lightbulb_rounded, 'Light Bills', 'Staff light bill photos', AppColors.amberBg, AppColors.amberInk, const AdminLightBillsScreen()),
      _Module(Icons.door_front_door_rounded, 'Vacant Flats', 'Empty flats + notify everyone', tealBg, tealInk, const AdminVacantFlatsScreen()),
      _Module(Icons.badge_rounded, 'Staff', 'Staff, salaries and logins', AppColors.roseBg, AppColors.roseInk, AdminResourceScreen(config: staffConfig(options))),
      _Module(Icons.water_drop_rounded, 'Water Bills', 'Monthly water bills', tealBg, tealInk, AdminResourceScreen(config: waterBillConfig())),
      _Module(Icons.water_rounded, 'Water Tankers', 'Tanker purchases', const Color(0xFFE6F7FF), const Color(0xFF0369A1), AdminResourceScreen(config: tankerConfig())),
      _Module(Icons.build_rounded, 'Complaints', 'Repair requests and status', AppColors.roseBg, AppColors.roseInk, AdminComplaintsScreen(options: options)),
      _Module(Icons.receipt_long_rounded, 'Expenses', 'Building expenses', AppColors.amberBg, AppColors.amberInk, AdminResourceScreen(config: expenseConfig(options))),
      _Module(Icons.local_parking_rounded, 'Parking', 'Slots and vehicles', AppColors.soft, AppColors.navy, AdminResourceScreen(config: parkingResource())),
      _Module(Icons.person_add_rounded, 'Visitors', 'Check-in, check-out, entries', orangeBg, orangeInk, AdminVisitorsScreen(options: options)),
      _Module(Icons.store_rounded, 'Vendors', 'Suppliers and contracts', blueBg, blueInk, AdminResourceScreen(config: vendorConfig())),
      _Module(Icons.calendar_month_rounded, 'Rent Due Dates', 'Set due date of each flat', purpleBg, purpleInk, const AdminDueDatesScreen()),
      _Module(Icons.campaign_rounded, 'Notice Board', 'Notices for flat members', purpleBg, purpleInk, const AdminNoticesScreen()),
      _Module(Icons.bar_chart_rounded, 'Monthly Report', 'Income, expenses, balance', AppColors.greenBg, AppColors.greenInk, const AdminReportsScreen()),
      _Module(Icons.lock_rounded, 'Users & Access', 'Logins, approvals, blocking', AppColors.soft, AppColors.navy, AdminUsersScreen(options: options)),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final modules = _modules();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: IndexedStack(
        index: _tab,
        children: <Widget>[
          _homeTab(),
          const AdminRentScreen(),
          const AdminApprovalsScreen(),
          _moreTab(modules),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: _goTab,
        destinations: <Widget>[
          const NavigationDestination(icon: Icon(Icons.home_rounded), label: 'Home'),
          const NavigationDestination(icon: Icon(Icons.payments_rounded), label: 'Rent'),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: _approvalsCount > 0,
              label: Text('$_approvalsCount'),
              child: const Icon(Icons.verified_rounded),
            ),
            label: 'Approve',
          ),
          const NavigationDestination(icon: Icon(Icons.apps_rounded), label: 'More'),
        ],
      ),
    );
  }
}
