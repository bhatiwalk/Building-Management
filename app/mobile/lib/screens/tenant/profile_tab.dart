import 'package:material_ui/material_ui.dart';

import '../../core/api_exception.dart';
import '../../core/app_session.dart';
import '../../core/app_theme.dart';
import '../../core/format.dart';
import '../../core/guard.dart';
import '../../models/tenant_summary.dart';
import '../../widgets/app_header.dart';
import '../../widgets/leaving_card.dart';

class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  Map<String, dynamic>? _tenant;
  TenantFlat? _flat;
  LeavingRequest? _leaving;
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
      final data = await AppSession.api.get('/api/tenant/profile', token: token);
      if (!mounted) return;
      setState(() {
        _tenant = (data['tenant'] as Map?)?.cast<String, dynamic>();
        _flat = TenantFlat.fromJson(
          (data['flat'] as Map?)?.cast<String, dynamic>() ?? <String, dynamic>{},
        );
        final leaving = (data['leaving'] as Map?)?.cast<String, dynamic>();
        _leaving = leaving == null ? null : LeavingRequest.fromJson(leaving);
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

  Future<void> _logout() async {
    await AppSession.store.clearSession();
    if (!mounted) return;
    goToLogin(context);
  }

  @override
  Widget build(BuildContext context) {
    final tenant = _tenant;
    final flat = _flat;

    return Column(
      children: <Widget>[
        AppHeader(
          greeting: 'My profile',
          name: tenant == null ? '—' : '${tenant['name'] ?? ''}',
          pill: flat == null ? null : 'Flat ${flat.flatNumber} · ${flat.flatType}',
        ),
        Expanded(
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
              else if (tenant != null && flat != null) ...<Widget>[
                _card('LOGIN', <Widget>[
                  _row('Name', '${tenant['name'] ?? '—'}'),
                  _row('Email', '${tenant['email'] ?? '—'}'),
                  _row('Phone', '${tenant['phone'] ?? '—'}'),
                ]),
                const SizedBox(height: 12),
                _card('FLAT', <Widget>[
                  _row('Flat', flat.flatNumber),
                  _row('Type', flat.flatType),
                  _row('Family members', flat.members ?? '—'),
                  _row('Monthly rent', money(flat.monthlyRent)),
                  _row('Deposit', money(flat.securityDeposit)),
                  _row('Check-in', shortDate(flat.checkInDate)),
                  _row('Lease end', shortDate(flat.leaseEndDate)),
                  _row('Emergency contact', flat.emergencyContact ?? '—'),
                ]),
                const SizedBox(height: 12),
                LeavingCard(
                  flatNumber: flat.flatNumber,
                  existing: _leaving,
                  phone: '${tenant['phone'] ?? ''}',
                ),
                const SizedBox(height: 14),
                const Text(
                  'To change your details, contact the building owner. Help line 7888162473',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11.5, color: AppColors.muted),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 48,
                  child: OutlinedButton(
                    onPressed: _logout,
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.border),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                    ),
                    child: const Text(
                      'Logout',
                      style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _card(String title, List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            child: Text(label, style: const TextStyle(fontSize: 12.5, color: AppColors.muted)),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
