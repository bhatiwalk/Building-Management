import 'package:material_ui/material_ui.dart';

import '../../core/api_exception.dart';
import '../../core/app_session.dart';
import '../../core/app_theme.dart';
import '../../core/guard.dart';
import '../../widgets/stat_tile.dart';
import '../../widgets/status_badge.dart';
import 'admin_form.dart';

/// Users & Access: every login, pending approvals, create and edit.
class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key, required this.options});

  final Map<String, dynamic> options;

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  List<Map<String, dynamic>> _users = const <Map<String, dynamic>>[];
  List<Map<String, dynamic>> _pending = const <Map<String, dynamic>>[];
  Map<String, dynamic> _stats = const <String, dynamic>{};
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
      final data = await AppSession.api.get('/api/admin/users', token: token);
      if (!mounted) return;
      List<Map<String, dynamic>> rows(dynamic value) => ((value as List?) ?? const <dynamic>[])
          .whereType<Map>()
          .map((row) => row.cast<String, dynamic>())
          .toList();
      setState(() {
        _users = rows(data['users']);
        _pending = rows(data['pending']);
        _stats = (data['stats'] as Map?)?.cast<String, dynamic>() ?? const <String, dynamic>{};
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

  Future<void> _act(String path, String okMessage) async {
    setState(() => _busy = true);
    try {
      final token = await requireToken(context);
      if (token == null) return;
      await AppSession.api.post(path, token: token, body: const <String, dynamic>{});
      _snack(okMessage);
      await _load();
    } on ApiException catch (error) {
      _snack(error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _confirm(String title, String action) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(action, style: const TextStyle(color: AppColors.roseInk)),
          ),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _delete(Map<String, dynamic> row) async {
    if (!await _confirm('Delete this login?', 'Delete') || !mounted) return;
    setState(() => _busy = true);
    try {
      final token = await requireToken(context);
      if (token == null) return;
      await AppSession.api.delete('/api/admin/users/${row['id']}', token: token);
      _snack('Login deleted');
      await _load();
    } on ApiException catch (error) {
      _snack(error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  List<AdminOption> _roleOptions() {
    final raw = widget.options['userRoles'];
    if (raw is List && raw.isNotEmpty) {
      return raw.whereType<Map>().map((item) {
        final map = item.cast<String, dynamic>();
        return AdminOption('${map['value']}', '${map['label'] ?? map['value']}');
      }).toList();
    }
    return const <AdminOption>[
      AdminOption('tenant', 'Tenant'),
      AdminOption('caretaker', 'Staff'),
      AdminOption('owner', 'Owner'),
      AdminOption('admin', 'Admin'),
    ];
  }

  List<AdminOption> _flatOptions() {
    final raw = widget.options['flats'];
    final options = <AdminOption>[const AdminOption('', 'No flat')];
    if (raw is List) {
      for (final item in raw.whereType<Map>()) {
        final flat = item.cast<String, dynamic>();
        final number = '${flat['flatNumber'] ?? ''}';
        if (number.isNotEmpty) {
          options.add(AdminOption(number, 'Flat $number'));
        }
      }
    }
    return options;
  }

  List<AdminField> _fields({required bool isEdit}) {
    final statusRaw = widget.options['peopleStatus'];
    final statuses = statusRaw is List && statusRaw.isNotEmpty
        ? statusRaw.map((s) => '$s').toList()
        : const <String>['Active', 'Pending', 'Blocked'];
    final staffRaw = widget.options['staffRoles'];
    final staffRoles = staffRaw is List && staffRaw.isNotEmpty
        ? staffRaw.map((s) => '$s').toList()
        : const <String>['Watchman', 'Cleaner', 'Plumber', 'Electrician', 'Manager', 'Gardener', 'Other'];
    return <AdminField>[
      const AdminField(key: 'fullName', label: 'Full name', required: true),
      const AdminField(key: 'email', label: 'Email', required: true),
      const AdminField(key: 'phone', label: 'Phone'),
      AdminField(
        key: 'role',
        label: 'Role',
        type: AdminFieldType.select,
        options: _roleOptions(),
      ),
      AdminField(
        key: 'status',
        label: 'Status',
        type: AdminFieldType.select,
        options: statuses.map(AdminOption.ofString).toList(),
      ),
      AdminField(
        key: 'flatNumber',
        label: 'Flat (flat member only)',
        type: AdminFieldType.select,
        options: _flatOptions(),
      ),
      AdminField(
        key: 'staffRole',
        label: 'Staff role (staff only)',
        type: AdminFieldType.select,
        options: <AdminOption>[
          const AdminOption('', 'None'),
          ...staffRoles.map(AdminOption.ofString),
        ],
      ),
      AdminField(
        key: 'password',
        label: 'Password',
        type: AdminFieldType.password,
        required: !isEdit,
        hint: isEdit ? 'Leave empty to keep the old password.' : '8 characters or more.',
      ),
      const AdminField(key: 'joinDate', label: 'Join date', type: AdminFieldType.date),
      const AdminField(key: 'checkInDate', label: 'Check-in date (tenant)', type: AdminFieldType.date),
      const AdminField(key: 'leaseEndDate', label: 'Lease end date (tenant)', type: AdminFieldType.date),
      const AdminField(key: 'address', label: 'Address'),
      const AdminField(key: 'aadharNumber', label: 'Aadhaar number'),
      const AdminField(key: 'emergencyContact', label: 'Emergency contact'),
      const AdminField(key: 'members', label: 'Family members'),
      const AdminField(key: 'notes', label: 'Notes', type: AdminFieldType.multiline),
    ];
  }

  Future<void> _openForm([Map<String, dynamic>? row]) async {
    final isEdit = row != null;
    final saved = await showAdminForm(
      context,
      title: isEdit ? 'Edit login' : 'New login',
      fields: _fields(isEdit: isEdit),
      initial: row,
      submitLabel: isEdit ? 'Save changes' : 'Create login',
      onSubmit: (body) async {
        final token = await AppSession.store.readToken();
        if (token == null) throw ApiException('Please log in again.', statusCode: 401);
        if (body['password'] == null) body.remove('password');
        if (isEdit) {
          await AppSession.api.put('/api/admin/users/${row['id']}', token: token, body: body);
        } else {
          await AppSession.api.post('/api/admin/users', token: token, body: body);
        }
      },
    );
    if (saved == true && mounted) {
      _snack(isEdit ? 'Saved' : 'Login created');
      _load();
    }
  }

  Widget _userCard(Map<String, dynamic> row, {required bool pending}) {
    final name = '${row['fullName'] ?? ''}';
    final roleLabel = '${row['roleLabel'] ?? row['role'] ?? ''}';
    final status = '${row['status'] ?? ''}';
    final detail = <String>[
      if ('${row['email'] ?? ''}'.isNotEmpty) '${row['email']}',
      if ('${row['workLabel'] ?? ''}'.isNotEmpty) '${row['workLabel']}',
      if ('${row['phone'] ?? ''}'.isNotEmpty) '${row['phone']}',
    ].join(' · ');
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
                  name,
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                ),
              ),
              if (status.isNotEmpty) StatusBadge(status),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            '$roleLabel${detail.isNotEmpty ? ' · $detail' : ''}',
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
          const SizedBox(height: 6),
          if (pending)
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: <Widget>[
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: AppColors.navy),
                  onPressed: _busy
                      ? null
                      : () => _act('/api/admin/users/${row['id']}/approve', 'Login approved'),
                  child: const Text('Approve'),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: _busy
                      ? null
                      : () async {
                          if (await _confirm('Reject this login request?', 'Reject')) {
                            _act('/api/admin/users/${row['id']}/reject', 'Login rejected');
                          }
                        },
                  child: const Text('Reject'),
                ),
              ],
            )
          else
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: <Widget>[
                TextButton.icon(
                  onPressed: _busy ? null : () => _openForm(row),
                  icon: const Icon(Icons.edit_rounded, size: 16),
                  label: const Text('Edit'),
                ),
                TextButton.icon(
                  onPressed: _busy
                      ? null
                      : () => _act(
                            '/api/admin/users/${row['id']}/toggle',
                            status == 'Blocked' ? 'Login unblocked' : 'Login blocked',
                          ),
                  icon: Icon(
                    status == 'Blocked' ? Icons.lock_open_rounded : Icons.lock_rounded,
                    size: 16,
                  ),
                  label: Text(status == 'Blocked' ? 'Unblock' : 'Block'),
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

  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 10),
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
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        title: const Text('Users & Access', style: TextStyle(fontSize: 16)),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded, size: 18),
        label: const Text('New Login'),
        onPressed: _busy ? null : () => _openForm(),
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
              Row(
                children: <Widget>[
                  Expanded(child: StatTile(label: 'Admins', value: '${_stats['admins'] ?? 0}')),
                  const SizedBox(width: 10),
                  Expanded(
                    child: StatTile(
                      label: 'Owner logins',
                      value: '${_users.where((row) => row['role'] == 'owner').length}',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: StatTile(label: 'Staff logins', value: '${_stats['staffLogins'] ?? 0}')),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Expanded(child: StatTile(label: 'Members', value: '${_stats['tenantLogins'] ?? 0}')),
                  const SizedBox(width: 10),
                  Expanded(child: StatTile(label: 'Pending', value: '${_stats['pending'] ?? _pending.length}')),
                  const SizedBox(width: 10),
                  Expanded(child: StatTile(label: 'Blocked', value: '${_stats['blocked'] ?? 0}')),
                ],
              ),
              const SizedBox(height: 10),
              StatTile(label: 'Total logins', value: '${_users.length}'),
              _sectionTitle('Pending approvals (${_pending.length})'),
              if (_pending.isEmpty)
                const Text(
                  'No pending login requests.',
                  style: TextStyle(fontSize: 12.5, color: AppColors.muted),
                )
              else
                ..._pending.map((row) => _userCard(row, pending: true)),
              _sectionTitle('All logins (${_users.length})'),
              if (_users.isEmpty)
                const Text(
                  'No logins yet.',
                  style: TextStyle(fontSize: 12.5, color: AppColors.muted),
                )
              else
                ..._users.map((row) => _userCard(row, pending: false)),
            ],
          ],
        ),
      ),
    );
  }
}
