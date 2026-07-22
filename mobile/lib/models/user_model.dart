class UserModel {
  final String id;
  final String name;
  final String email;
  final String role;
  final String department;
  final String studentId;
  final String approvalStatus;

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.department = '',
    this.studentId = '',
    this.approvalStatus = 'approved',
  });

  bool get isStudent => role == 'student';
  bool get isDoctor => role == 'doctor';
  bool get isApproved => approvalStatus == 'approved';
  bool get isPending => approvalStatus == 'pending';
  bool get isRejected => approvalStatus == 'rejected';

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
        id: json['id'] ?? json['_id'] ?? '',
        name: json['name'] ?? '',
        email: json['email'] ?? '',
        role: json['role'] ?? '',
        department: json['department'] ?? '',
        studentId: json['studentId'] ?? '',
        approvalStatus: json['approvalStatus'] ?? 'approved',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'role': role,
        'department': department,
        'studentId': studentId,
        'approvalStatus': approvalStatus,
      };

  UserModel copyWith({String? approvalStatus}) => UserModel(
        id: id,
        name: name,
        email: email,
        role: role,
        department: department,
        studentId: studentId,
        approvalStatus: approvalStatus ?? this.approvalStatus,
      );
}
