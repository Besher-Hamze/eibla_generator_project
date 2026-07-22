import '../../shared/reference_projects_screen.dart';
import 'package:flutter/material.dart';

/// مرجع المشاريع للطالب
class StudentHome extends StatelessWidget {
  const StudentHome({super.key});

  @override
  Widget build(BuildContext context) {
    return const ReferenceProjectsScreen(showStudentActions: true);
  }
}
