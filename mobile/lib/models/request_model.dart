class ProjectRequestModel {
  final String id;
  final String status;
  final String studentNote;
  final ProjectRef? project;
  final UserRef? student;
  final UserRef? doctor;

  ProjectRequestModel({
    required this.id,
    required this.status,
    this.studentNote = '',
    this.project,
    this.student,
    this.doctor,
  });

  factory ProjectRequestModel.fromJson(Map<String, dynamic> json) =>
      ProjectRequestModel(
        id: json['_id'] ?? '',
        status: json['status'] ?? 'pending',
        studentNote: json['studentNote'] ?? '',
        project: json['projectId'] is Map
            ? ProjectRef.fromJson(json['projectId'])
            : null,
        student: json['studentId'] is Map
            ? UserRef.fromJson(json['studentId'])
            : null,
        doctor: json['doctorId'] is Map
            ? UserRef.fromJson(json['doctorId'])
            : null,
      );
}

class ProjectRef {
  final String id;
  final String title;
  final String description;

  ProjectRef({required this.id, required this.title, this.description = ''});

  factory ProjectRef.fromJson(Map<String, dynamic> json) => ProjectRef(
        id: json['_id'] ?? '',
        title: json['title'] ?? '',
        description: json['description'] ?? '',
      );
}

class UserRef {
  final String id;
  final String name;
  final String email;

  UserRef({required this.id, required this.name, this.email = ''});

  factory UserRef.fromJson(Map<String, dynamic> json) => UserRef(
        id: json['_id'] ?? '',
        name: json['name'] ?? '',
        email: json['email'] ?? '',
      );
}
