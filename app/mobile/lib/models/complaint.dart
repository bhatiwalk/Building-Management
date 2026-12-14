class Complaint {
  const Complaint({
    required this.id,
    required this.flatNumber,
    required this.category,
    required this.priority,
    required this.description,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String flatNumber;
  final String category;
  final String priority;
  final String description;
  final String status;
  final String createdAt;

  factory Complaint.fromJson(Map<String, dynamic> json) => Complaint(
        id: '${json['id'] ?? ''}',
        flatNumber: '${json['flatNumber'] ?? ''}',
        category: '${json['category'] ?? 'Other'}',
        priority: '${json['priority'] ?? 'Medium'}',
        description: '${json['description'] ?? ''}',
        status: '${json['status'] ?? 'Open'}',
        createdAt: '${json['createdAt'] ?? ''}',
      );
}
