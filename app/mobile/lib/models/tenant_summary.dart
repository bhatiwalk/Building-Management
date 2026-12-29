class TenantFlat {
  const TenantFlat({
    required this.flatNumber,
    required this.flatType,
    required this.monthlyRent,
    required this.securityDeposit,
    required this.status,
    this.members,
    this.checkInDate,
    this.leaseEndDate,
    this.emergencyContact,
  });

  final String flatNumber;
  final String flatType;
  final int monthlyRent;
  final int securityDeposit;
  final String status;
  final String? members;
  final String? checkInDate;
  final String? leaseEndDate;
  final String? emergencyContact;

  factory TenantFlat.fromJson(Map<String, dynamic> json) => TenantFlat(
    flatNumber: '${json['flatNumber'] ?? ''}',
    flatType: '${json['flatType'] ?? ''}',
    monthlyRent: (json['monthlyRent'] as num?)?.toInt() ?? 0,
    securityDeposit: (json['securityDeposit'] as num?)?.toInt() ?? 0,
    status: '${json['status'] ?? ''}',
    members: json['members'] == null ? null : '${json['members']}',
    checkInDate: json['checkInDate'] as String?,
    leaseEndDate: json['leaseEndDate'] as String?,
    emergencyContact: json['emergencyContact'] as String?,
  );
}

class RentStatus {
  const RentStatus({
    required this.period,
    required this.month,
    required this.amount,
    required this.status,
    this.rawStatus,
    this.paidDate,
    this.dueDate,
    this.dueAt,
    this.daysLeft,
    this.daysOverdue,
    this.method,
    this.screenshotUrl,
    this.submittedAt,
    this.paymentQrUrl,
    this.paymentQrSlot,
    this.paymentQrLabel,
  });

  final String period;
  final String month;
  final int amount;
  final String status;
  final String? rawStatus;
  final String? paidDate;
  final String? dueDate;
  final String? dueAt;
  final int? daysLeft;
  final int? daysOverdue;
  final String? method;
  final String? screenshotUrl;
  final String? submittedAt;
  final String? paymentQrUrl;
  final int? paymentQrSlot;
  final String? paymentQrLabel;

  bool get isPaid =>
      status.toLowerCase() == 'paid' || (rawStatus?.toLowerCase() == 'paid');
  bool get isAwaitingApproval =>
      !isPaid && submittedAt != null && submittedAt!.isNotEmpty;
  bool get isOverdue =>
      status.toLowerCase() == 'overdue' || (!isPaid && (daysOverdue ?? 0) > 0);

  static int? _days(dynamic value) =>
      value is num ? value.toInt() : int.tryParse('$value');

  factory RentStatus.fromJson(Map<String, dynamic> json) {
    final dueDate = json['dueDate'] as String?;
    // The countdown needs a full date-time. Build it from the due
    // date when the server sends only the date.
    final dueAt =
        (json['dueAt'] as String?) ??
        (dueDate != null && dueDate.isNotEmpty
            ? '${dueDate.substring(0, dueDate.length >= 10 ? 10 : dueDate.length)}T23:59:59'
            : null);
    return RentStatus(
      period: '${json['period'] ?? ''}',
      month: '${json['month'] ?? ''}',
      amount: (json['amount'] as num?)?.toInt() ?? 0,
      status: '${json['status'] ?? 'Pending'}',
      rawStatus: json['rawStatus'] as String?,
      paidDate: json['paidDate'] as String?,
      dueDate: dueDate,
      dueAt: dueAt,
      daysLeft: _days(json['daysLeft']),
      daysOverdue: _days(json['daysOverdue']),
      method: json['method'] as String?,
      screenshotUrl: json['screenshotUrl'] as String?,
      submittedAt: json['submittedAt'] as String?,
      paymentQrUrl: json['paymentQrUrl'] as String?,
      paymentQrSlot: (json['paymentQrSlot'] as num?)?.toInt(),
      paymentQrLabel: json['paymentQrLabel'] as String?,
    );
  }
}

/// One unpaid bill from a month before the current month, added
/// on top of this month's bill on the Home page.
class PreviousUnpaid {
  const PreviousUnpaid({
    required this.period,
    required this.month,
    required this.amount,
    this.status,
    this.dueDate,
  });

  final String period;
  final String month;
  final int amount;
  final String? status;
  final String? dueDate;

  factory PreviousUnpaid.fromJson(Map<String, dynamic> json) => PreviousUnpaid(
    period: '${json['period'] ?? ''}',
    month: '${json['month'] ?? ''}',
    amount: (json['amount'] as num?)?.toInt() ?? 0,
    status: json['status'] as String?,
    dueDate: json['dueDate'] as String?,
  );
}

class TenantSummary {
  const TenantSummary({
    required this.name,
    required this.flat,
    required this.currentPeriodLabel,
    required this.currentRent,
    required this.noticesCount,
    required this.openComplaints,
    this.checkInDate,
    this.paymentQrUrl,
    this.previousUnpaid = const <PreviousUnpaid>[],
    this.previousUnpaidTotal = 0,
    this.totalDueAmount,
  });

  final String name;
  final TenantFlat flat;
  final String currentPeriodLabel;
  final RentStatus currentRent;
  final int noticesCount;
  final int openComplaints;
  final String? checkInDate;
  final String? paymentQrUrl;
  final List<PreviousUnpaid> previousUnpaid;
  final int previousUnpaidTotal;
  final int? totalDueAmount;

  factory TenantSummary.fromJson(Map<String, dynamic> json) {
    final tenant =
        (json['tenant'] as Map?)?.cast<String, dynamic>() ??
        <String, dynamic>{};
    return TenantSummary(
      name: '${tenant['name'] ?? ''}',
      flat: TenantFlat.fromJson(
        (json['flat'] as Map?)?.cast<String, dynamic>() ?? <String, dynamic>{},
      ),
      currentPeriodLabel: '${json['currentPeriodLabel'] ?? ''}',
      currentRent: RentStatus.fromJson(
        (json['currentRent'] as Map?)?.cast<String, dynamic>() ??
            <String, dynamic>{},
      ),
      noticesCount: (json['noticesCount'] as num?)?.toInt() ?? 0,
      openComplaints: (json['openComplaints'] as num?)?.toInt() ?? 0,
      checkInDate:
          ((json['rentCycle'] as Map?)?['checkInDate'] as String?) ??
          ((json['flat'] as Map?)?['checkInDate'] as String?),
      paymentQrUrl:
          (json['paymentQrUrl'] as String?) ??
          ((json['currentRent'] as Map?)?['paymentQrUrl'] as String?),
      previousUnpaid: ((json['previousUnpaid'] as List?) ?? const <dynamic>[])
          .whereType<Map>()
          .map((row) => PreviousUnpaid.fromJson(row.cast<String, dynamic>()))
          .toList(),
      previousUnpaidTotal: (json['previousUnpaidTotal'] as num?)?.toInt() ?? 0,
      totalDueAmount: (json['totalDueAmount'] as num?)?.toInt(),
    );
  }
}
