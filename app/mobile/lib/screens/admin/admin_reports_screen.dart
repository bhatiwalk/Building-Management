import 'package:material_ui/material_ui.dart';

import '../../core/api_exception.dart';
import '../../core/app_session.dart';
import '../../core/app_theme.dart';
import '../../core/format.dart';
import '../../core/guard.dart';
import '../../widgets/stat_tile.dart';
import 'admin_helpers.dart';

/// Monthly Report: yearly rent collection and this month's income,
/// expenses and net balance. Same numbers as the panel report.
class AdminReportsScreen extends StatefulWidget {
  const AdminReportsScreen({super.key});

  @override
  State<AdminReportsScreen> createState() => _AdminReportsScreenState();
}

class _AdminReportsScreenState extends State<AdminReportsScreen> {
  int _year = DateTime.now().year;
  String _period = currentPeriod();
  Map<String, dynamic> _data = const <String, dynamic>{};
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
        '/api/admin/reports?year=$_year&period=$_period',
        token: token,
      );
      if (!mounted) return;
      setState(() {
        _data = data;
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

  String _moneyOf(Map<String, dynamic> map, String key) =>
      money(((map[key] as num?)?.toInt()) ?? 0);

  Widget _line(String label, String value, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
              color: bold ? AppColors.navy : AppColors.muted,
            ),
          ),
        ],
      ),
    );
  }

  /// Line graph: rent collected vs pending, month by month.
  Widget _chartCard(List<Map<String, dynamic>> months) {
    var maxValue = 1.0;
    final collected = <double>[];
    final pending = <double>[];
    final labels = <String>[];
    for (final month in months) {
      final c = ((month['collected'] as num?)?.toDouble()) ?? 0;
      final p = ((month['pending'] as num?)?.toDouble()) ?? 0;
      collected.add(c);
      pending.add(p);
      final label = '${month['label'] ?? ''}';
      labels.add(label.length >= 3 ? label.substring(0, 3) : label);
      if (c > maxValue) maxValue = c;
      if (p > maxValue) maxValue = p;
    }

    return _card(
      'Rent collected vs pending — $_year',
      <Widget>[
        Row(
          children: <Widget>[
            Container(
              width: 10,
              height: 10,
              decoration: const BoxDecoration(color: AppColors.greenInk, shape: BoxShape.circle),
            ),
            const SizedBox(width: 5),
            const Text('Collected', style: TextStyle(fontSize: 11.5, color: AppColors.muted)),
            const SizedBox(width: 14),
            Container(
              width: 16,
              height: 3,
              decoration: BoxDecoration(
                color: const Color(0xFFD97706),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 5),
            const Text('Pending', style: TextStyle(fontSize: 11.5, color: AppColors.muted)),
          ],
        ),
        const SizedBox(height: 14),
        if (months.isEmpty || maxValue <= 1)
          const Text(
            'No rent data for this year.',
            style: TextStyle(fontSize: 12.5, color: AppColors.muted),
          )
        else
          SizedBox(
            height: 190,
            child: CustomPaint(
              painter: _RentLinePainter(
                collected: collected,
                pending: pending,
                labels: labels,
                maxValue: maxValue,
              ),
            ),
          ),
      ],
    );
  }

  Widget _card(String title, List<Widget> children) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            title,
            style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final income = (_data['income'] as Map?)?.cast<String, dynamic>() ?? const <String, dynamic>{};
    final expenses = (_data['expenses'] as Map?)?.cast<String, dynamic>() ?? const <String, dynamic>{};
    final rent = _data['rent'] as Map?;
    final months = ((_data['months'] as List?) ?? const <dynamic>[])
        .whereType<Map>()
        .map((row) => row.cast<String, dynamic>())
        .toList();
    final period = '${_data['period'] ?? currentPeriod()}';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        title: const Text('Monthly Report', style: TextStyle(fontSize: 16)),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            Row(
              children: <Widget>[
                const Text(
                  'Year',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 140,
                  child: DropdownButtonFormField<int>(
                    initialValue: _year,
                    decoration: const InputDecoration(isDense: true),
                    items: const <int>[2024, 2025, 2026, 2027, 2028]
                        .map((year) => DropdownMenuItem<int>(value: year, child: Text('$year')))
                        .toList(),
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() => _year = value);
                      _load();
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: <Widget>[
                const Text(
                  'Month',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.chevron_left_rounded),
                  onPressed: () {
                    setState(() => _period = shiftPeriod(_period, -1));
                    _load();
                  },
                ),
                Text(
                  periodLabel(_period),
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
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
            const SizedBox(height: 14),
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
                  Expanded(
                    child: StatTile(
                      label: 'Rent collected ($_year)',
                      value: rent == null ? '₹0' : _moneyOf(rent.cast<String, dynamic>(), 'collected'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: StatTile(
                      label: 'Rent pending ($_year)',
                      value: rent == null ? '₹0' : _moneyOf(rent.cast<String, dynamic>(), 'pending'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Expanded(child: StatTile(label: 'Total income', value: _moneyOf(income, 'totalIncome'))),
                  const SizedBox(width: 10),
                  Expanded(child: StatTile(label: 'Total expense', value: _moneyOf(expenses, 'totalExpense'))),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Expanded(child: StatTile(label: 'Net balance', value: _moneyOf(_data, 'netBalance'))),
                  const SizedBox(width: 10),
                  Expanded(
                    child: StatTile(
                      label: 'Overdue rent',
                      value: _moneyOf(
                        ((_data['pendingAlert'] as Map?)?.cast<String, dynamic>() ??
                            const <String, dynamic>{}),
                        'overdueRent',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _chartCard(months),
              _card(
                'This month — ${periodLabel(period)}',
                <Widget>[
                  _line('Rent billed', _moneyOf(income, 'rentBilled')),
                  _line('Rent collected', _moneyOf(income, 'rentCollected')),
                  _line('New deposits', _moneyOf(income, 'securityDepositNew')),
                  _line('Total income', _moneyOf(income, 'totalIncome'), bold: true),
                  const SizedBox(height: 4),
                  _line('Staff salary', _moneyOf(expenses, 'staffSalary')),
                  _line('Water', _moneyOf(expenses, 'water')),
                  _line('Electricity', _moneyOf(expenses, 'electricity')),
                  _line('Maintenance', _moneyOf(expenses, 'maintenance')),
                  _line('Cleaning', _moneyOf(expenses, 'cleaning')),
                  _line('Other', _moneyOf(expenses, 'other')),
                  _line('Total expense', _moneyOf(expenses, 'totalExpense'), bold: true),
                  const SizedBox(height: 4),
                  _line('Net balance', _moneyOf(_data, 'netBalance'), bold: true),
                ],
              ),
              _card(
                'Month by month — $_year',
                months.isEmpty
                    ? <Widget>[
                        const Text('No data for this year.',
                            style: TextStyle(fontSize: 12.5, color: AppColors.muted)),
                      ]
                    : months
                        .map(
                          (month) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Row(
                                  children: <Widget>[
                                    Expanded(
                                      child: Text(
                                        '${month['label'] ?? ''}',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '${month['paidCount'] ?? 0} / ${month['total'] ?? 0} paid',
                                      style: const TextStyle(fontSize: 12, color: AppColors.muted),
                                    ),
                                  ],
                                ),
                                Text(
                                  'Collected ${money(((month['collected'] as num?)?.toInt()) ?? 0)} · '
                                  'Pending ${money(((month['pending'] as num?)?.toInt()) ?? 0)}',
                                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                                ),
                              ],
                            ),
                          ),
                        )
                        .toList(),
              ),
              _card(
                'Pending alerts',
                <Widget>[
                  _line(
                    'Overdue rent',
                    _moneyOf(
                      ((_data['pendingAlert'] as Map?)?.cast<String, dynamic>() ??
                          const <String, dynamic>{}),
                      'overdueRent',
                    ),
                  ),
                  _line(
                    'Water tanker pending',
                    _moneyOf(
                      ((_data['pendingAlert'] as Map?)?.cast<String, dynamic>() ??
                          const <String, dynamic>{}),
                      'waterTankerPending',
                    ),
                  ),
                  _line(
                    'Staff salary pending',
                    _moneyOf(
                      ((_data['pendingAlert'] as Map?)?.cast<String, dynamic>() ??
                          const <String, dynamic>{}),
                      'staffSalaryPending',
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Two lines (collected / pending) over the 12 months, with dots,
/// a soft fill under the collected line and month labels below.
class _RentLinePainter extends CustomPainter {
  _RentLinePainter({
    required this.collected,
    required this.pending,
    required this.labels,
    required this.maxValue,
  });

  final List<double> collected;
  final List<double> pending;
  final List<String> labels;
  final double maxValue;

  static const Color _pendingColor = Color(0xFFD97706);

  @override
  void paint(Canvas canvas, Size size) {
    const top = 12.0;
    const bottomPad = 28.0;
    final chartHeight = size.height - top - bottomPad;
    final baseY = top + chartHeight;

    double xFor(int i) {
      if (labels.length <= 1) return size.width / 2;
      return 14 + i * (size.width - 28) / (labels.length - 1);
    }

    double yFor(double value) => baseY - (value / maxValue) * chartHeight;

    final gridPaint = Paint()
      ..color = AppColors.border
      ..strokeWidth = 1;
    for (var g = 0; g <= 3; g++) {
      final y = top + chartHeight * g / 3;
      canvas.drawLine(Offset(8, y), Offset(size.width - 8, y), gridPaint);
    }

    Path linePath(List<double> values) {
      final path = Path();
      for (var i = 0; i < values.length; i++) {
        final point = Offset(xFor(i), yFor(values[i]));
        if (i == 0) {
          path.moveTo(point.dx, point.dy);
        } else {
          path.lineTo(point.dx, point.dy);
        }
      }
      return path;
    }

    if (collected.isNotEmpty) {
      final area = Path()..addPath(linePath(collected), Offset.zero);
      area
        ..lineTo(xFor(collected.length - 1), baseY)
        ..lineTo(xFor(0), baseY)
        ..close();
      canvas.drawPath(
        area,
        Paint()
          ..color = AppColors.greenInk.withValues(alpha: 0.12)
          ..style = PaintingStyle.fill,
      );
    }

    Paint linePaint(Color color) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    if (pending.isNotEmpty) canvas.drawPath(linePath(pending), linePaint(_pendingColor));
    if (collected.isNotEmpty) canvas.drawPath(linePath(collected), linePaint(AppColors.greenInk));

    for (var i = 0; i < labels.length; i++) {
      final x = xFor(i);
      canvas.drawCircle(
        Offset(x, yFor(collected[i])),
        3.5,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.fill,
      );
      canvas.drawCircle(
        Offset(x, yFor(collected[i])),
        3.5,
        Paint()
          ..color = AppColors.greenInk
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      canvas.drawCircle(
        Offset(x, yFor(pending[i])),
        3.5,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.fill,
      );
      canvas.drawCircle(
        Offset(x, yFor(pending[i])),
        3.5,
        Paint()
          ..color = _pendingColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );

      final labelPainter = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: const TextStyle(fontSize: 9.5, color: AppColors.muted),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      labelPainter.paint(canvas, Offset(x - labelPainter.width / 2, baseY + 7));
    }
  }

  @override
  bool shouldRepaint(covariant _RentLinePainter old) =>
      old.collected != collected || old.pending != pending || old.maxValue != maxValue;
}
