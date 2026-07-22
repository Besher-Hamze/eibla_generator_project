class ProjectModel {
  final String id;
  final String title;
  final String description;
  final List<String> technologies;
  final String status;
  final int maxStudents;
  final int enrolledCount;
  final bool aiGenerated;

  ProjectModel({
    required this.id,
    required this.title,
    required this.description,
    required this.technologies,
    required this.status,
    required this.maxStudents,
    required this.enrolledCount,
    this.aiGenerated = false,
  });

  bool get isAvailable => status == 'available';

  factory ProjectModel.fromJson(Map<String, dynamic> json) => ProjectModel(
        id: json['_id'] ?? json['id'] ?? '',
        title: json['title'] ?? '',
        description: json['description'] ?? '',
        technologies: List<String>.from(json['technologies'] ?? []),
        status: json['status'] ?? 'available',
        maxStudents: json['maxStudents'] ?? 3,
        enrolledCount: json['enrolledCount'] ?? 0,
        aiGenerated: json['aiGenerated'] ?? false,
      );
}
