import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../core/api_config.dart';
import '../core/api_exception.dart';
import '../core/app_session.dart';
import '../core/app_theme.dart';
import '../core/format.dart';
import '../core/guard.dart';
import '../models/complaint.dart';
import '../models/staff_summary.dart';
import '../widgets/notification_shade.dart';
import '../widgets/status_badge.dart';

/// The staff app (Option A — bottom nav): Home shows today's work,
/// then Work (complaints), Visitors, Light Bill and Tanker tabs.
class StaffScreen extends StatefulWidget {
  const StaffScreen({super.key});

  @override
  State<StaffScreen> createState() => _StaffScreenState();
}

class _StaffScreenState extends State<StaffScreen> {
  int _tab = 0;
  int _openComplaints = 0;
  int _visitorsInside = 0;
  int _lightPending = 0;
  int _notifUnread = 0;

  @override
  void initState() {
    super.initState();
    _loadCounts();
  }

  Future<void> _loadCounts() async {
    final token = await AppSession.store.readToken();
    if (token == null) return;
    try {
      final data = await AppSession.api.get('/api/caretaker/summary', token: token);
      final summary = StaffSummary.fromJson(data);
      if (mounted) {
        setState(() {
          _openComplaints = summary.openComplaints;
          _visitorsInside = summary.visitorsInside;
        });
      }
    } on ApiException catch (error) {
      if (mounted && error.statusCode == 401) goToLogin(context);
    }
    try {
      final data = await AppSession.api.get('/api/caretaker/light-bills', token: token);
      final rows = ((data['lightBills'] as List?) ?? const <dynamic>[])
          .whereType<Map>()
          .map((row) => row.cast<String, dynamic>());
      if (mounted) {
        setState(() {
          _lightPending = rows.where((row) => '${row['status']}' == 'Pending').length;
        });
      }
    } on ApiException catch (error) {
      if (mounted && error.statusCode == 401) goToLogin(context);
    }
    try {
      final data = await AppSession.api.get('/api/notifications', token: token);
      if (mounted) {
        setState(() => _notifUnread = (data['unreadCount'] as num?)?.toInt() ?? 0);
      }
    } on ApiException catch (error) {
      if (mounted && error.statusCode == 401) goToLogin(context);
    }
  }

  Future<void> _openNotifications() async {
    await showNotificationShade(context, onNavigate: (type) {
      final index = switch (type) {
        'complaint_created' || 'complaint_status' => 1,
        'lightbill_approved' || 'lightbill_rejected' || 'lightbill_submitted' => 3,
        _ => 0,
      };
      _goTab(index);
    });
    _loadCounts();
  }

  void _goTab(int index) {
    setState(() => _tab = index);
    if (index == 0) _loadCounts();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: IndexedStack(
        index: _tab,
        children: <Widget>[
          _TodayTab(
            onGoTab: _goTab,
            lightPending: _lightPending,
            unreadCount: _notifUnread,
            onShowNotifications: _openNotifications,
          ),
          const _ComplaintsTab(),
          const _VisitorsTab(),
          const _LightBillTab(),
          const _TankerTab(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: _goTab,
        destinations: <Widget>[
          const NavigationDestination(icon: Icon(Icons.home_rounded), label: 'Home'),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: _openComplaints > 0,
              label: Text('$_openComplaints'),
              child: const Icon(Icons.build_rounded),
            ),
            label: 'Work',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: _visitorsInside > 0,
              label: Text('$_visitorsInside'),
              child: const Icon(Icons.person_rounded),
            ),
            label: 'Visitors',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: _lightPending > 0,
              label: Text('$_lightPending'),
              child: const Icon(Icons.lightbulb_rounded),
            ),
            label: 'Light Bill',
          ),
          const NavigationDestination(icon: Icon(Icons.water_rounded), label: 'Tanker'),
        ],
      ),
    );
  }
}

/* ------------------------------- today ------------------------------- */

class _TodayTab extends StatefulWidget {
  const _TodayTab({
    required this.onGoTab,
    required this.lightPending,
    required this.unreadCount,
    required this.onShowNotifications,
  });

  final void Function(int index) onGoTab;
  final int lightPending;
  final int unreadCount;
  final VoidCallback onShowNotifications;

  @override
  State<_TodayTab> createState() => _TodayTabState();
}

class _TodayTabState extends State<_TodayTab> {
  StaffSummary? _data;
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
      final data = await AppSession.api.get('/api/caretaker/summary', token: token);
      if (!mounted) return;
      setState(() {
        _data = StaffSummary.fromJson(data);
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
        _staffHeader(data),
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
                  Text(_error!, style: const TextStyle(color: AppColors.roseInk))
                else if (data != null) ...<Widget>[
                  _todaysWork(data),
                  const SizedBox(height: 16),
                  _section('WATER TANKER · ${data.periodLabel.toUpperCase()}'),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: <Widget>[
                        Text(
                          money(data.tankerAmount),
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                        ),
                        const Spacer(),
                        StatusBadge('${data.tankerCount} tankers'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  _section('RECENT COMPLAINTS'),
                  if (data.recentComplaints.isEmpty)
                    const Text('No complaints right now.',
                        style: TextStyle(fontSize: 12.5, color: AppColors.muted))
                  else
                    ...data.recentComplaints.map(_complaintCard),
                  const SizedBox(height: 16),
                  _section('NOTICES'),
                  if (data.notices.isEmpty)
                    const Text('No notices.', style: TextStyle(fontSize: 12.5, color: AppColors.muted))
                  else
                    ...data.notices.map(
                      (notice) => Container(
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
                            Text(notice.title,
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                            const SizedBox(height: 4),
                            Text(notice.content,
                                style: const TextStyle(fontSize: 12, color: AppColors.muted)),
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

  Widget _staffHeader(StaffSummary? data) {
    final name = data?.name.isNotEmpty == true ? data!.name : 'Staff';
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
                          Text(
                            data == null ? 'Staff' : '${data.role} · ${data.employmentType}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12, color: Color(0xFFB9C6E0)),
                          ),
                        ],
                      ),
                    ),
                    NotificationBell(
                      count: widget.unreadCount,
                      onPressed: widget.onShowNotifications,
                    ),
                    IconButton(
                      tooltip: 'Logout',
                      icon: const Icon(Icons.logout_rounded, color: Colors.white),
                      onPressed: () async {
                        await AppSession.store.clearSession();
                        if (mounted) goToLogin(context);
                      },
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
                        'Staff · Happy to help',
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Colors.white),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: <Widget>[
                    _glassStat(data == null ? '—' : '${data.openComplaints}', 'Open complaints'),
                    const SizedBox(width: 10),
                    _glassStat(data == null ? '—' : '${data.visitorsInside}', 'Visitors inside'),
                    const SizedBox(width: 10),
                    _glassStat(
                      data == null ? '—' : '${data.occupiedFlats}/${data.totalFlats}',
                      'Flats occupied',
                    ),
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

  Widget _todaysWork(StaffSummary data) {
    final hasWork =
        data.openComplaints > 0 || data.visitorsInside > 0 || widget.lightPending > 0;
    final firstOpen = data.recentComplaints
        .where((complaint) => complaint.status == 'Open')
        .firstOrNull;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _section("TODAY'S WORK"),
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
          if (data.openComplaints > 0)
            _taskCard(
              dot: const Color(0xFFC0392B),
              title: '${data.openComplaints} open complaint${data.openComplaints == 1 ? '' : 's'}',
              subtitle: firstOpen != null
                  ? 'Flat ${firstOpen.flatNumber} · ${firstOpen.category}'
                  : 'Tap to update status',
              onTap: () => widget.onGoTab(1),
            ),
          if (data.visitorsInside > 0)
            _taskCard(
              dot: const Color(0xFFD97706),
              title: '${data.visitorsInside} visitor${data.visitorsInside == 1 ? '' : 's'} inside',
              subtitle: 'Gate entries pending check-out',
              onTap: () => widget.onGoTab(2),
            ),
          if (widget.lightPending > 0)
            _taskCard(
              dot: const Color(0xFF7C3AED),
              title: '${widget.lightPending} light bill upload${widget.lightPending == 1 ? '' : 's'}',
              subtitle: 'Waiting for owner approval',
              onTap: () => widget.onGoTab(3),
            ),
        ],
      ],
    );
  }

  Widget _section(String title) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          title,
          style: const TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.6,
            color: AppColors.muted,
          ),
        ),
      );

  Widget _complaintCard(Complaint complaint) {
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
                  'Flat ${complaint.flatNumber} · ${complaint.category}',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
              ),
              StatusBadge(complaint.priority),
            ],
          ),
          const SizedBox(height: 4),
          Text(complaint.description,
              style: const TextStyle(fontSize: 12, color: AppColors.muted)),
          const SizedBox(height: 6),
          Row(
            children: <Widget>[
              StatusBadge(complaint.status),
              const SizedBox(width: 8),
              Text(shortDate(complaint.createdAt),
                  style: const TextStyle(fontSize: 11, color: Color(0xFF8B94A7))),
            ],
          ),
        ],
      ),
    );
  }
}

/* ----------------------------- complaints ----------------------------- */

class _ComplaintsTab extends StatefulWidget {
  const _ComplaintsTab();

  @override
  State<_ComplaintsTab> createState() => _ComplaintsTabState();
}

class _ComplaintsTabState extends State<_ComplaintsTab> {
  List<Complaint> _complaints = const <Complaint>[];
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
      final data = await AppSession.api.get('/api/caretaker/complaints', token: token);
      if (!mounted) return;
      setState(() {
        _complaints = ((data['complaints'] as List?) ?? const <dynamic>[])
            .whereType<Map>()
            .map((row) => Complaint.fromJson(row.cast<String, dynamic>()))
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

  Future<void> _setStatus(Complaint complaint, String status) async {
    final token = await AppSession.store.readToken();
    if (token == null) return;

    try {
      await AppSession.api.put(
        '/api/caretaker/complaints/${complaint.id}',
        token: token,
        body: <String, dynamic>{'status': status},
      );
      await _load();
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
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
          else if (_complaints.isEmpty)
            const Text('No complaints.', style: TextStyle(fontSize: 12.5, color: AppColors.muted))
          else
            ..._complaints.map(
              (complaint) => Container(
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
                            'Flat ${complaint.flatNumber} · ${complaint.category}',
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                          ),
                        ),
                        StatusBadge(complaint.priority),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(complaint.description,
                        style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: complaint.status,
                      decoration: const InputDecoration(labelText: 'Status', isDense: true),
                      items: const <String>['Open', 'In Progress', 'Closed']
                          .map((status) => DropdownMenuItem<String>(value: status, child: Text(status)))
                          .toList(),
                      onChanged: (value) {
                        if (value != null) _setStatus(complaint, value);
                      },
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/* ------------------------------ visitors ------------------------------ */

class _VisitorsTab extends StatefulWidget {
  const _VisitorsTab();

  @override
  State<_VisitorsTab> createState() => _VisitorsTabState();
}

class _VisitorsTabState extends State<_VisitorsTab> {
  List<Map<String, dynamic>> _visitors = const <Map<String, dynamic>>[];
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
      final data = await AppSession.api.get('/api/caretaker/visitors', token: token);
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

  Future<void> _add() async {
    final name = TextEditingController();
    final phone = TextEditingController();
    final flat = TextEditingController();
    final purpose = TextEditingController();
    final messenger = ScaffoldMessenger.of(context);

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('New visitor'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextField(controller: name, decoration: const InputDecoration(labelText: 'Name')),
              TextField(controller: phone, decoration: const InputDecoration(labelText: 'Phone')),
              TextField(controller: flat, decoration: const InputDecoration(labelText: 'Flat')),
              TextField(controller: purpose, decoration: const InputDecoration(labelText: 'Purpose')),
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              if (name.text.trim().isEmpty) return;
              final token = await AppSession.store.readToken();
              if (token == null) return;
              try {
                await AppSession.api.post(
                  '/api/caretaker/visitors',
                  token: token,
                  body: <String, dynamic>{
                    'name': name.text.trim(),
                    'phone': phone.text.trim(),
                    'flatNumber': flat.text.trim(),
                    'purpose': purpose.text.trim(),
                  },
                );
                if (dialogContext.mounted) Navigator.of(dialogContext).pop();
                messenger.showSnackBar(const SnackBar(content: Text('Visitor added')));
                await _load();
              } on ApiException catch (error) {
                messenger.showSnackBar(SnackBar(content: Text(error.message)));
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );

    name.dispose();
    phone.dispose();
    flat.dispose();
    purpose.dispose();
  }

  Future<void> _checkout(String id) async {
    final token = await AppSession.store.readToken();
    if (token == null) return;
    try {
      await AppSession.api.put('/api/caretaker/visitors/$id/checkout', token: token);
      await _load();
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          SizedBox(
            height: 46,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: AppColors.navy),
              onPressed: _add,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Add visitor'),
            ),
          ),
          const SizedBox(height: 14),
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null)
            Text(_error!, style: const TextStyle(color: AppColors.roseInk))
          else if (_visitors.isEmpty)
            const Text('No visitors today.', style: TextStyle(fontSize: 12.5, color: AppColors.muted))
          else
            ..._visitors.take(40).map(
                  (visitor) => Container(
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
                                '${visitor['name']}',
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                              ),
                            ),
                            StatusBadge(visitor['isInside'] == true ? 'Inside' : 'Out'),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${visitor['purpose'] ?? 'Visit'}'
                          '${visitor['flatNumber'] != null ? ' · Flat ${visitor['flatNumber']}' : ''}',
                          style: const TextStyle(fontSize: 12, color: AppColors.muted),
                        ),
                        if (visitor['isInside'] == true) ...<Widget>[
                          const SizedBox(height: 8),
                          SizedBox(
                            height: 38,
                            child: OutlinedButton(
                              onPressed: () => _checkout('${visitor['id']}'),
                              child: const Text('Check out'),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
        ],
      ),
    );
  }
}

/* ------------------------------- tanker ------------------------------- */

class _TankerTab extends StatefulWidget {
  const _TankerTab();

  @override
  State<_TankerTab> createState() => _TankerTabState();
}

class _TankerTabState extends State<_TankerTab> {
  List<Map<String, dynamic>> _tankers = const <Map<String, dynamic>>[];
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
      final data = await AppSession.api.get('/api/caretaker/tankers', token: token);
      if (!mounted) return;
      setState(() {
        _tankers = ((data['tankers'] as List?) ?? const <dynamic>[])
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

  Future<void> _add() async {
    final size = TextEditingController(text: '10000');
    final supplier = TextEditingController();
    final amount = TextEditingController();
    final messenger = ScaffoldMessenger.of(context);

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('New tanker'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextField(
                controller: size,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Size (litres)'),
              ),
              TextField(controller: supplier, decoration: const InputDecoration(labelText: 'Supplier')),
              TextField(
                controller: amount,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Amount (₹)'),
              ),
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              final token = await AppSession.store.readToken();
              if (token == null) return;
              try {
                await AppSession.api.post(
                  '/api/caretaker/tankers',
                  token: token,
                  body: <String, dynamic>{
                    'tankerSize': int.tryParse(size.text) ?? 0,
                    'supplierName': supplier.text.trim(),
                    'amount': int.tryParse(amount.text) ?? 0,
                    'paymentStatus': 'Pending',
                  },
                );
                if (dialogContext.mounted) Navigator.of(dialogContext).pop();
                messenger.showSnackBar(const SnackBar(content: Text('Tanker added')));
                await _load();
              } on ApiException catch (error) {
                messenger.showSnackBar(SnackBar(content: Text(error.message)));
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );

    size.dispose();
    supplier.dispose();
    amount.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          SizedBox(
            height: 46,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: AppColors.navy),
              onPressed: _add,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Add tanker'),
            ),
          ),
          const SizedBox(height: 14),
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null)
            Text(_error!, style: const TextStyle(color: AppColors.roseInk))
          else if (_tankers.isEmpty)
            const Text('No tanker entries.', style: TextStyle(fontSize: 12.5, color: AppColors.muted))
          else
            ..._tankers.map(
              (tanker) => Container(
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
                            '${tanker['entryDate']} · ${tanker['tankerSize']} L',
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                          ),
                        ),
                        StatusBadge('${tanker['paymentStatus']}'),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${tanker['supplierName'] ?? '—'} · ${money((tanker['amount'] as num?)?.toInt() ?? 0)}',
                      style: const TextStyle(fontSize: 12, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/* ----------------------------- light bill ----------------------------- */

class _LightBillTab extends StatefulWidget {
  const _LightBillTab();

  @override
  State<_LightBillTab> createState() => _LightBillTabState();
}

class _LightBillTabState extends State<_LightBillTab> {
  List<Map<String, dynamic>> _rows = const <Map<String, dynamic>>[];
  final TextEditingController _note = TextEditingController();
  Uint8List? _bytes;
  String _contentType = 'image/png';
  String? _fileName;
  String? _error;
  String? _message;
  bool _loading = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  String _fullImageUrl(String path) {
    if (path.startsWith('http://') || path.startsWith('https://')) return path;
    final base = ApiConfig.baseUrl;
    return path.startsWith('/') ? '$base$path' : '$base/$path';
  }

  Future<void> _load() async {
    final token = await requireToken(context);
    if (token == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await AppSession.api.get('/api/caretaker/light-bills', token: token);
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

  Future<void> _pick(ImageSource source) async {
    final picked = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1600,
      imageQuality: 80,
    );
    if (picked == null || !mounted) return;
    final bytes = await picked.readAsBytes();
    if (!mounted) return;
    setState(() {
      _bytes = bytes;
      _fileName = picked.name;
      _contentType = picked.mimeType ?? 'image/png';
      _message = null;
    });
  }

  Future<void> _upload() async {
    if (_bytes == null) {
      setState(() => _message = 'Take a photo with Camera or pick from Gallery first.');
      return;
    }
    final token = await requireToken(context);
    if (token == null) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final note = Uri.encodeQueryComponent(_note.text.trim());
      await AppSession.api.postImage(
        '/api/caretaker/light-bill?note=$note',
        bytes: _bytes!,
        contentType: _contentType,
        method: 'UPI',
        token: token,
      );
      if (!mounted) return;
      setState(() {
        _busy = false;
        _bytes = null;
        _fileName = null;
        _note.clear();
        _message = 'Light bill uploaded. Waiting for approval.';
      });
      await _load();
    } on ApiException catch (error) {
      if (!mounted) return;
      if (error.statusCode == 401) {
        goToLogin(context);
        return;
      }
      setState(() {
        _busy = false;
        _message = error.message;
      });
    }
  }

  Future<void> _delete(Map<String, dynamic> row) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete this upload?'),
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
    try {
      final token = await requireToken(context);
      if (token == null) return;
      await AppSession.api.delete('/api/caretaker/light-bills/${row['id']}', token: token);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Deleted')));
      await _load();
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  void _view(Map<String, dynamic> row) {
    final path = row['imageUrl'] as String?;
    if (path == null || path.isEmpty) return;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const Text(
                'Light bill photo',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: SingleChildScrollView(
                  child: Image.network(
                    _fullImageUrl(path),
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => const Text('Photo is not available.'),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: AppColors.navy),
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Close'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _rowCard(Map<String, dynamic> row) {
    final status = '${row['status'] ?? ''}';
    final imageUrl = row['imageUrl'] as String?;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          InkWell(
            onTap: () => _view(row),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: imageUrl != null && imageUrl.isNotEmpty
                  ? Image.network(
                      _fullImageUrl(imageUrl),
                      width: 56,
                      height: 56,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const SizedBox(
                        width: 56,
                        height: 56,
                        child: Icon(Icons.broken_image_rounded, color: AppColors.muted),
                      ),
                    )
                  : const SizedBox(
                      width: 56,
                      height: 56,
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
                        shortDate('${row['createdAt'] ?? ''}'),
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                      ),
                    ),
                    StatusBadge(status),
                  ],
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
          if (status == 'Pending')
            IconButton(
              tooltip: 'Delete',
              icon: const Icon(Icons.delete_rounded, size: 18, color: AppColors.roseInk),
              onPressed: _busy ? null : () => _delete(row),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  'Upload light bill photo',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                const Text(
                  'The owner/admin will approve it from the Light Bills module.',
                  style: TextStyle(fontSize: 12, color: AppColors.muted),
                ),
                const SizedBox(height: 12),
                if (_bytes != null) ...<Widget>[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.memory(
                      _bytes!,
                      height: 170,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(height: 6),
                  if (_fileName != null)
                    Text(
                      _fileName!,
                      style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
                    ),
                  const SizedBox(height: 10),
                ],
                TextField(
                  controller: _note,
                  decoration: const InputDecoration(
                    labelText: 'Note (optional)',
                    hintText: 'e.g. December bill',
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _busy ? null : () => _pick(ImageSource.camera),
                        icon: const Icon(Icons.photo_camera_rounded, size: 18),
                        label: const Text('Camera'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _busy ? null : () => _pick(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library_rounded, size: 18),
                        label: const Text('Gallery'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: AppColors.navy),
                    onPressed: _busy ? null : _upload,
                    child: _busy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Upload Light Bill'),
                  ),
                ),
                if (_message != null) ...<Widget>[
                  const SizedBox(height: 10),
                  Text(
                    _message!,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: _bytes == null && _message!.contains('uploaded')
                          ? AppColors.greenInk
                          : AppColors.roseInk,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'MY UPLOADS',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 10),
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null)
            Text(_error!, style: const TextStyle(color: AppColors.roseInk))
          else if (_rows.isEmpty)
            const Text(
              'No light bill photos uploaded yet.',
              style: TextStyle(fontSize: 12.5, color: AppColors.muted),
            )
          else
            ..._rows.map(_rowCard),
        ],
      ),
    );
  }
}
