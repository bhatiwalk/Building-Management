import 'package:material_ui/material_ui.dart';

import '../../core/api_exception.dart';
import '../../core/app_session.dart';
import '../../core/app_theme.dart';
import '../../core/format.dart';
import '../../core/guard.dart';
import '../../widgets/stat_tile.dart';
import '../../widgets/status_badge.dart';
import 'admin_form.dart';
import 'admin_helpers.dart';

/// One detail line on a resource card.
class AdminColumn {
  const AdminColumn(this.key, this.label, {this.money = false, this.date = false});

  final String key;
  final String label;
  final bool money;
  final bool date;
}

/// Setup for one simple panel module (list + create + edit + delete).
class AdminResourceConfig {
  const AdminResourceConfig({
    required this.title,
    required this.listPath,
    required this.rowsKey,
    required this.fields,
    required this.columns,
    required this.titleKey,
    this.subtitle = '',
    this.titlePrefix = '',
    this.createPath,
    this.updatePath,
    this.deletePath,
    this.statusKey,
    this.newLabel = 'Add',
    this.statusOf,
    this.periodFilter = false,
    this.moneyTotalKey,
    this.moneyTotalLabel,
    this.sumKey,
    this.sumLabel,
  });

  final String title;
  final String subtitle;
  final String listPath;
  final String rowsKey;
  final String? createPath;
  final String Function(String id)? updatePath;
  final String Function(String id)? deletePath;
  final List<AdminField> fields;
  final List<AdminColumn> columns;
  final String titleKey;
  final String titlePrefix;
  final String? statusKey;
  final String newLabel;

  /// Show a month selector and load that month (expenses).
  final bool periodFilter;

  /// Numeric column summed into a money stat card (e.g. monthly rent).
  final String? moneyTotalKey;
  final String? moneyTotalLabel;

  /// Derived status for badges/counts when the row has no status field
  /// (parking occupied/free, vendor active/inactive).
  final String Function(Map<String, dynamic> row)? statusOf;

  /// Numeric column summed into a plain stat card (e.g. tanker litres).
  final String? sumKey;
  final String? sumLabel;
}

/// Generic list screen used by the simple admin modules (flats, staff,
/// expenses, parking, vendors, water bills, tankers).
class AdminResourceScreen extends StatefulWidget {
  const AdminResourceScreen({super.key, required this.config});

  final AdminResourceConfig config;

  @override
  State<AdminResourceScreen> createState() => _AdminResourceScreenState();
}

class _AdminResourceScreenState extends State<AdminResourceScreen> {
  List<Map<String, dynamic>> _rows = const <Map<String, dynamic>>[];
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  String _period = currentPeriod();
  String? _error;
  bool _loading = true;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String get _listPath {
    final config = widget.config;
    return config.periodFilter ? '${config.listPath}?period=$_period' : config.listPath;
  }

  /// Same search as the web panel: match any field of the row.
  List<Map<String, dynamic>> get _filteredRows {
    final text = _query.trim().toLowerCase();
    if (text.isEmpty) return _rows;
    return _rows.where((row) {
      final haystack = row.values.map((value) => '$value').join(' ').toLowerCase();
      return haystack.contains(text);
    }).toList();
  }

  /// Count of rows per status value, like the panel stat cards.
  List<MapEntry<String, int>> configStatusCounts() {
    final counts = <String, int>{};
    for (final row in _rows) {
      final status = widget.config.statusOf?.call(row) ??
          (widget.config.statusKey == null ? null : row[widget.config.statusKey]);
      if (status is String && status.isNotEmpty) {
        counts[status] = (counts[status] ?? 0) + 1;
      }
    }
    return counts.entries.toList();
  }

  double _sumOf(String key) {
    var total = 0.0;
    for (final row in _rows) {
      final value = row[key];
      if (value is num) total += value.toDouble();
    }
    return total;
  }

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
      final data = await AppSession.api.get(_listPath, token: token);
      if (!mounted) return;
      setState(() {
        _rows = ((data[widget.config.rowsKey] as List?) ?? const <dynamic>[])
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

  Future<void> _openForm([Map<String, dynamic>? row]) async {
    final config = widget.config;
    final isEdit = row != null;
    final saved = await showAdminForm(
      context,
      title: isEdit ? 'Edit ${config.title.toLowerCase()}' : config.newLabel,
      fields: config.fields,
      initial: row,
      submitLabel: isEdit ? 'Save changes' : config.newLabel,
      onSubmit: (body) async {
        final token = await AppSession.store.readToken();
        if (token == null) throw ApiException('Please log in again.', statusCode: 401);
        if (isEdit) {
          await AppSession.api.put(config.updatePath!('${row['id']}'), token: token, body: body);
        } else {
          await AppSession.api.post(config.createPath!, token: token, body: body);
        }
      },
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(isEdit ? 'Saved' : 'Added')),
      );
      _load();
    }
  }

  Future<void> _confirmDelete(Map<String, dynamic> row) async {
    final config = widget.config;
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete this record?'),
        content: const Text('This cannot be undone.'),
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
      await AppSession.api.delete(config.deletePath!('${row['id']}'), token: token);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Deleted')));
      _load();
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  String _formatValue(AdminColumn column, dynamic value) {
    if (value is bool) return value ? 'Yes' : 'No';
    if (column.money) {
      final amount = value is num ? value : num.tryParse('$value');
      return amount == null ? '$value' : money(amount);
    }
    if (column.date) return shortDate('$value');
    return '$value';
  }

  Widget _rowCard(Map<String, dynamic> row) {
    final config = widget.config;
    final title = '${config.titlePrefix}${row[config.titleKey] ?? ''}';
    final status = config.statusOf?.call(row) ??
        (config.statusKey == null ? null : row[config.statusKey]);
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
                  title,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                ),
              ),
              if (status is String && status.isNotEmpty) StatusBadge(status),
            ],
          ),
          const SizedBox(height: 6),
          for (final column in config.columns)
            if (row[column.key] != null && '${row[column.key]}'.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    SizedBox(
                      width: 110,
                      child: Text(
                        column.label,
                        style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        _formatValue(column, row[column.key]),
                        style: const TextStyle(fontSize: 12.5),
                      ),
                    ),
                  ],
                ),
              ),
          if (config.updatePath != null || config.deletePath != null) ...<Widget>[
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: <Widget>[
                if (config.updatePath != null)
                  TextButton.icon(
                    onPressed: () => _openForm(row),
                    icon: const Icon(Icons.edit_rounded, size: 16),
                    label: const Text('Edit'),
                  ),
                if (config.deletePath != null)
                  TextButton.icon(
                    onPressed: () => _confirmDelete(row),
                    icon: const Icon(Icons.delete_rounded, size: 16, color: AppColors.roseInk),
                    label: const Text('Delete', style: TextStyle(color: AppColors.roseInk)),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final config = widget.config;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        title: Text(config.title, style: const TextStyle(fontSize: 16)),
      ),
      floatingActionButton: config.createPath == null
          ? null
          : FloatingActionButton.extended(
              backgroundColor: AppColors.navy,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(config.newLabel),
              onPressed: () => _openForm(),
            ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            if (config.subtitle.isNotEmpty) ...<Widget>[
              Text(
                config.subtitle,
                style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
              ),
              const SizedBox(height: 12),
            ],
            if (config.periodFilter) ...<Widget>[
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
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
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
            ],
            if (!_loading && _error == null && _rows.isNotEmpty) ...<Widget>[
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: <Widget>[
                  SizedBox(
                    width: 130,
                    child: StatTile(label: config.title, value: '${_rows.length}'),
                  ),
                  if (config.moneyTotalKey != null)
                    SizedBox(
                      width: 170,
                      child: StatTile(
                        label: config.moneyTotalLabel ?? 'Total',
                        value: money(_sumOf(config.moneyTotalKey!)),
                      ),
                    ),
                  if (config.sumKey != null)
                    SizedBox(
                      width: 150,
                      child: StatTile(
                        label: config.sumLabel ?? 'Total',
                        value: '${_sumOf(config.sumKey!).round()}',
                      ),
                    ),
                  if (config.statusKey != null || config.statusOf != null)
                    ...configStatusCounts().map(
                      (entry) => SizedBox(
                        width: 120,
                        child: StatTile(label: entry.key, value: '${entry.value}'),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
            ],
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search ${config.title.toLowerCase()}...',
                prefixIcon: const Icon(Icons.search_rounded, size: 18),
                isDense: true,
              ),
              onChanged: (value) => setState(() => _query = value),
            ),
            if (!_loading && _error == null) ...<Widget>[
              const SizedBox(height: 8),
              Text(
                '${_filteredRows.length} of ${_rows.length}',
                style: const TextStyle(fontSize: 12, color: AppColors.muted),
              ),
              const SizedBox(height: 10),
            ],
            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              Text(_error!, style: const TextStyle(color: AppColors.roseInk))
            else if (_rows.isEmpty)
              const Text(
                'No records yet.',
                style: TextStyle(fontSize: 12.5, color: AppColors.muted),
              )
            else if (_filteredRows.isEmpty)
              const Text(
                'Nothing matches your search.',
                style: TextStyle(fontSize: 12.5, color: AppColors.muted),
              )
            else
              ..._filteredRows.map(_rowCard),
          ],
        ),
      ),
    );
  }
}
