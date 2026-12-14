import 'complaint.dart';
import 'notice.dart';

class StaffSummary {
  const StaffSummary({
    required this.name,
    required this.role,
    required this.employmentType,
    required this.periodLabel,
    required this.openComplaints,
    required this.visitorsInside,
    required this.visitorsToday,
    required this.totalFlats,
    required this.occupiedFlats,
    required this.tankerCount,
    required this.tankerAmount,
    required this.recentComplaints,
    required this.notices,
  });

  final String name;
  final String role;
  final String employmentType;
  final String periodLabel;
  final int openComplaints;
  final int visitorsInside;
  final int visitorsToday;
  final int totalFlats;
  final int occupiedFlats;
  final int tankerCount;
  final int tankerAmount;
  final List<Complaint> recentComplaints;
  final List<Notice> notices;

  factory StaffSummary.fromJson(Map<String, dynamic> json) {
    final staff = (json['staff'] as Map?)?.cast<String, dynamic>() ?? <String, dynamic>{};
    final complaints = (json['complaints'] as Map?)?.cast<String, dynamic>() ?? <String, dynamic>{};
    final flats = (json['flats'] as Map?)?.cast<String, dynamic>() ?? <String, dynamic>{};
    final tankers = (json['tankersThisMonth'] as Map?)?.cast<String, dynamic>() ?? <String, dynamic>{};

    return StaffSummary(
      name: '${staff['name'] ?? ''}',
      role: '${staff['role'] ?? 'Staff'}',
      employmentType: '${staff['employmentType'] ?? 'Staff'}',
      periodLabel: '${json['periodLabel'] ?? ''}',
      openComplaints: (complaints['open'] as num?)?.toInt() ?? 0,
      visitorsInside: ((json['visitorsInside'] as List?) ?? const <dynamic>[]).length,
      visitorsToday: (json['visitorsToday'] as num?)?.toInt() ?? 0,
      totalFlats: (flats['total'] as num?)?.toInt() ?? 0,
      occupiedFlats: (flats['occupied'] as num?)?.toInt() ?? 0,
      tankerCount: (tankers['count'] as num?)?.toInt() ?? 0,
      tankerAmount: (tankers['amount'] as num?)?.toInt() ?? 0,
      recentComplaints: ((json['complaintList'] as List?) ?? const <dynamic>[])
          .whereType<Map>()
          .map((row) => Complaint.fromJson(row.cast<String, dynamic>()))
          .toList(),
      notices: ((json['notices'] as List?) ?? const <dynamic>[])
          .whereType<Map>()
          .map((row) => Notice.fromJson(row.cast<String, dynamic>()))
          .toList(),
    );
  }
}
