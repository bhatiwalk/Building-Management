class TenantUser {
  const TenantUser({
    required this.id,
    required this.fullName,
    required this.email,
    required this.role,
    this.phone,
    this.flatNumber,
  });

  final String id;
  final String fullName;
  final String email;
  final String role;
  final String? phone;
  final String? flatNumber;

  factory TenantUser.fromJson(Map<String, dynamic> json) => TenantUser(
        id: '${json['id'] ?? ''}',
        fullName: '${json['fullName'] ?? ''}',
        email: '${json['email'] ?? ''}',
        role: '${json['role'] ?? ''}',
        phone: json['phone'] as String?,
        flatNumber: json['flatNumber'] as String?,
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'fullName': fullName,
        'email': email,
        'role': role,
        'phone': phone,
        'flatNumber': flatNumber,
      };

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1)).toUpperCase();
  }
}
