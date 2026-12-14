import 'package:material_ui/material_ui.dart';

import '../../core/api_exception.dart';
import '../../core/app_session.dart';
import '../../core/app_theme.dart';
import '../../core/format.dart';
import '../../core/guard.dart';
import '../../models/complaint.dart';
import '../../widgets/app_header.dart';
import '../../widgets/status_badge.dart';

class ComplaintsTab extends StatefulWidget {
  const ComplaintsTab({super.key});

  @override
  State<ComplaintsTab> createState() => _ComplaintsTabState();
}

class _ComplaintsTabState extends State<ComplaintsTab> {
  static const List<String> _categories = <String>[
    'Plumbing', 'Electrical', 'Lift', 'Parking', 'Noise', 'Internet', 'Other',
  ];
  static const List<String> _priorities = <String>['Low', 'Medium', 'High'];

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
      final data = await AppSession.api.get('/api/tenant/complaints', token: token);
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

  Future<void> _openForm() async {
    final category = ValueNotifier<String>('Other');
    final priority = ValueNotifier<String>('Medium');
    final description = TextEditingController();
    final messenger = ScaffoldMessenger.of(context);
    String? error;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 18,
                right: 18,
                top: 18,
                bottom: MediaQuery.of(context).viewInsets.bottom + 18,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text(
                    'New complaint',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: category.value,
                          decoration: const InputDecoration(labelText: 'Category'),
                          items: _categories
                              .map((item) => DropdownMenuItem<String>(value: item, child: Text(item)))
                              .toList(),
                          onChanged: (value) => category.value = value ?? 'Other',
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: priority.value,
                          decoration: const InputDecoration(labelText: 'Priority'),
                          items: _priorities
                              .map((item) => DropdownMenuItem<String>(value: item, child: Text(item)))
                              .toList(),
                          onChanged: (value) => priority.value = value ?? 'Medium',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: description,
                    minLines: 3,
                    maxLines: 5,
                    decoration: const InputDecoration(
                      labelText: 'What is the problem?',
                      alignLabelWithHint: true,
                    ),
                  ),
                  if (error != null) ...<Widget>[
                    const SizedBox(height: 8),
                    Text(error!, style: const TextStyle(fontSize: 12, color: AppColors.roseInk)),
                  ],
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: AppColors.navy),
                      onPressed: () async {
                        if (description.text.trim().length < 5) {
                          setSheetState(() => error = 'Write at least 5 characters');
                          return;
                        }

                        final token = await AppSession.store.readToken();
                        if (token == null) return;

                        try {
                          await AppSession.api.post(
                            '/api/tenant/complaints',
                            token: token,
                            body: <String, dynamic>{
                              'category': category.value,
                              'priority': priority.value,
                              'description': description.text.trim(),
                            },
                          );
                          if (sheetContext.mounted) Navigator.of(sheetContext).pop();
                          messenger.showSnackBar(
                            const SnackBar(content: Text('Complaint sent')),
                          );
                          await _load();
                        } on ApiException catch (apiError) {
                          setSheetState(() => error = apiError.message);
                        }
                      },
                      child: const Text('Send complaint'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    description.dispose();
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 90,
            child: Text(
              label.toUpperCase(),
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.6,
                color: AppColors.muted,
              ),
            ),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  /// Popup with the full complaint information.
  void _openComplaint(Complaint complaint) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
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
                        complaint.category,
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                      ),
                    ),
                    StatusBadge(complaint.status),
                  ],
                ),
                const SizedBox(height: 14),
                if (complaint.flatNumber.isNotEmpty)
                  _detailRow('Flat', 'Flat ${complaint.flatNumber}'),
                _detailRow('Priority', complaint.priority),
                _detailRow('Date', shortDate(complaint.createdAt)),
                const Text(
                  'DESCRIPTION',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  complaint.description,
                  style: const TextStyle(fontSize: 14, height: 1.4),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: AppColors.navy),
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

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        const AppHeader(greeting: 'Repairs and problems', name: 'My complaints', showAvatar: false),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: <Widget>[
                SizedBox(
                  height: 46,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: AppColors.navy),
                    onPressed: _openForm,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('New complaint'),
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
                else if (_complaints.isEmpty)
                  const Text(
                    'No complaints yet. Use "New complaint" to send one.',
                    style: TextStyle(fontSize: 12.5, color: AppColors.muted),
                  )
                else
                  ..._complaints.map(
                    (complaint) => GestureDetector(
                      onTap: () => _openComplaint(complaint),
                      child: Container(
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
                                  complaint.category,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              StatusBadge(complaint.status),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            complaint.description,
                            style: const TextStyle(fontSize: 12, color: AppColors.muted),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: <Widget>[
                              StatusBadge(complaint.priority),
                              const SizedBox(width: 8),
                              Text(
                                shortDate(complaint.createdAt),
                                style: const TextStyle(fontSize: 11, color: Color(0xFF8B94A7)),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
