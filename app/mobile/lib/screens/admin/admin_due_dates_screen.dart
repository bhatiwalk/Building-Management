import 'package:material_ui/material_ui.dart';

import '../../core/api_exception.dart';
import '../../core/app_session.dart';
import '../../core/app_theme.dart';
import '../../core/format.dart';
import '../../core/guard.dart';

/// Rent Due Dates: pick each flat's due date, then save all at once.
/// The day of the date is used for every month (same as the panel).
class AdminDueDatesScreen extends StatefulWidget {
  const AdminDueDatesScreen({super.key});

  @override
  State<AdminDueDatesScreen> createState() => _AdminDueDatesScreenState();
}

class _AdminDueDatesScreenState extends State<AdminDueDatesScreen> {
  List<Map<String, dynamic>> _flats = const <Map<String, dynamic>>[];
  final Map<String, String?> _dueDates = <String, String?>{};
  String? _error;
  bool _loading = true;
  bool _saving = false;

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
          .toList();
      setState(() {
        _flats = flats;
        _dueDates.clear();
        for (final flat in flats) {
          final due = flat['dueDate'] as String?;
          _dueDates['${flat['flatNumber']}'] = due != null && due.isNotEmpty ? due : null;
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

  Future<void> _pickDate(String flatNumber) async {
    final current = _dueDates[flatNumber];
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.tryParse(current ?? '') ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _dueDates[flatNumber] =
          '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
    });
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final token = await requireToken(context);
      if (token == null) return;
      await AppSession.api.put(
        '/api/admin/rent-due-dates',
        token: token,
        body: <String, dynamic>{
          'dueDates': _flats
              .map(
                (flat) => <String, dynamic>{
                  'flatNumber': '${flat['flatNumber']}',
                  'dueDate': _dueDates['${flat['flatNumber']}'],
                },
              )
              .toList(),
        },
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Due dates saved')),
      );
      await _load();
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        title: const Text('Rent Due Dates', style: TextStyle(fontSize: 16)),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            height: 50,
            child: FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.navy),
              onPressed: _saving || _loading ? null : _save,
              child: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Save due dates'),
            ),
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            const Text(
              'The day of each date is used for every month. Empty means no due date in the app.',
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
            else if (_flats.isEmpty)
              const Text(
                'No flats yet.',
                style: TextStyle(fontSize: 12.5, color: AppColors.muted),
              )
            else
              ..._flats.map((flat) {
                final flatNumber = '${flat['flatNumber']}';
                final due = _dueDates[flatNumber];
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Flat $flatNumber',
                              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                            ),
                            Text(
                              '${flat['tenantName'] ?? 'Vacant'}',
                              style: const TextStyle(fontSize: 12, color: AppColors.muted),
                            ),
                          ],
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => _pickDate(flatNumber),
                        icon: const Icon(Icons.calendar_month_rounded, size: 16),
                        label: Text(due != null ? shortDate(due) : 'Not set'),
                      ),
                      if (due != null)
                        IconButton(
                          tooltip: 'Clear date',
                          icon: const Icon(Icons.close_rounded, size: 18),
                          onPressed: () => setState(() => _dueDates[flatNumber] = null),
                        ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
