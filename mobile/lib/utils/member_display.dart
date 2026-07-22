/// عرض بيانات عضو الفريق (اسم بدل MongoDB id)
class MemberDisplay {
  MemberDisplay._();

  static String id(dynamic member) {
    if (member is Map) {
      return (member['_id'] ?? member['id'])?.toString() ?? '';
    }
    return member?.toString() ?? '';
  }

  static String name(
    dynamic member, {
    List<Map<String, dynamic>> lookup = const [],
  }) {
    if (member is Map) {
      final n = member['name']?.toString().trim();
      if (n != null && n.isNotEmpty) return n;
    }

    final memberId = id(member);
    if (memberId.isNotEmpty) {
      for (final u in lookup) {
        if ((u['_id'] ?? u['id'])?.toString() == memberId) {
          final n = u['name']?.toString().trim();
          if (n != null && n.isNotEmpty) return n;
        }
      }
    }

    if (member is Map) {
      final email = member['email']?.toString().trim();
      if (email != null && email.isNotEmpty) return email;
    }

    return 'عضو';
  }

  static String subtitle(
    dynamic member, {
    List<Map<String, dynamic>> lookup = const [],
  }) {
    Map<String, dynamic>? map;
    if (member is Map<String, dynamic>) {
      map = member;
    } else {
      final memberId = id(member);
      for (final u in lookup) {
        if ((u['_id'] ?? u['id'])?.toString() == memberId) {
          map = u;
          break;
        }
      }
    }
    if (map == null) return '';

    final sid = map['studentId']?.toString().trim();
    if (sid != null && sid.isNotEmpty) return 'الرقم الجامعي: $sid';
    final email = map['email']?.toString().trim();
    if (email != null && email.isNotEmpty) return email;
    return '';
  }
}
