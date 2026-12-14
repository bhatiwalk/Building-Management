import 'tenant_summary.dart';

class RentYear {
  const RentYear({
    required this.year,
    required this.flatNumber,
    required this.monthlyRent,
    required this.securityDeposit,
    required this.paid,
    required this.pending,
    required this.payments,
    this.checkInDate,
    this.paymentQrUrl,
  });

  final int year;
  final String flatNumber;
  final int monthlyRent;
  final int securityDeposit;
  final int paid;
  final int pending;
  final List<RentStatus> payments;
  final String? checkInDate;
  final String? paymentQrUrl;

  static bool _isVisible(RentStatus row, String? checkInDate, DateTime today) {
    final period = row.period;
    if (period.length < 7) return true;
    if (checkInDate == null || checkInDate.length < 10) return true;
    final checkInPeriod = checkInDate.substring(0, 7);
    // Hide every bill before the check-in month. Example:
    // check-in 10 Nov 2026, so a January 2026 bill is not shown.
    if (period.compareTo(checkInPeriod) < 0) return false;
    // Hide every bill of a later month. Example: on 09 Dec 2026
    // the member sees only the December 2026 bill (current month).
    final currentPeriod = '${today.year}-${today.month.toString().padLeft(2, '0')}';
    if (period.compareTo(currentPeriod) > 0) return false;
    // Hide a bill whose cycle has not started yet, unless it is
    // the current month bill. The current month bill always shows.
    final day = int.tryParse(checkInDate.substring(8, 10));
    final year = int.tryParse(period.substring(0, 4));
    final month = int.tryParse(period.substring(5, 7));
    if (day == null || year == null || month == null) return true;
    if (period == currentPeriod) return true;
    final cycleStart = DateTime(year, month, day);
    return !today.isBefore(cycleStart);
  }

  factory RentYear.fromJson(Map<String, dynamic> json) {
    final checkInDate = json['checkInDate'] as String?;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final payments = ((json['payments'] as List?) ?? const <dynamic>[])
        .whereType<Map>()
        .map((row) => RentStatus.fromJson(row.cast<String, dynamic>()))
        .where((row) => _isVisible(row, checkInDate, today))
        .toList();
    final paid = payments.where((row) => row.isPaid).fold<int>(0, (sum, row) => sum + row.amount);
    final pending =
        payments.where((row) => !row.isPaid).fold<int>(0, (sum, row) => sum + row.amount);
    return RentYear(
      year: (json['year'] as num?)?.toInt() ?? 0,
      flatNumber: '${json['flatNumber'] ?? ''}',
      monthlyRent: (json['monthlyRent'] as num?)?.toInt() ?? 0,
      securityDeposit: (json['securityDeposit'] as num?)?.toInt() ?? 0,
      paid: paid,
      pending: pending,
      checkInDate: checkInDate,
      paymentQrUrl: json['paymentQrUrl'] as String?,
      payments: payments,
    );
  }
}
