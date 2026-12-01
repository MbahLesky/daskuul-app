import 'package:cloud_firestore/cloud_firestore.dart';

import 'enums.dart';

DateTime parseFirestoreDate(Object? raw, {DateTime? fallback}) {
  if (raw is Timestamp) {
    return raw.toDate();
  }
  if (raw is DateTime) {
    return raw;
  }
  if (raw is String) {
    final parsed = DateTime.tryParse(raw);
    if (parsed != null) {
      return parsed;
    }
  }
  return fallback ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
}

DateTime? parseNullableFirestoreDate(Object? raw) {
  if (raw == null) {
    return null;
  }
  return parseFirestoreDate(raw);
}

class AppUser {
  const AppUser({
    required this.uid,
    required this.displayName,
    required this.email,
    required this.platformAdmin,
  });

  final String uid;
  final String displayName;
  final String email;
  final bool platformAdmin;

  factory AppUser.fromMap(String uid, Map<String, dynamic> data) {
    return AppUser(
      uid: uid,
      displayName: data['displayName'] is String ? data['displayName'] as String : '',
      email: data['email'] is String ? data['email'] as String : '',
      platformAdmin: data['platformAdmin'] == true,
    );
  }

  factory AppUser.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    return AppUser.fromMap(doc.id, doc.data() ?? const {});
  }

  Map<String, dynamic> toFirestore() {
    return {
      'displayName': displayName,
      'email': email,
    };
  }
}

class SchoolSection {
  const SchoolSection({
    required this.type,
    required this.teachingModel,
  });

  final SectionType type;
  final TeachingModel teachingModel;

  factory SchoolSection.fromMap(Map<String, dynamic> data) {
    return SchoolSection(
      type: SectionType.fromValue(data['type']),
      teachingModel: TeachingModel.fromValue(data['teachingModel']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'type': type.value,
      'teachingModel': teachingModel.value,
    };
  }
}

class SchoolSettings {
  const SchoolSettings({
    required this.attendanceMode,
    required this.markVisibility,
    required this.showRank,
    required this.countedTypes,
  });

  static const SchoolSettings defaults = SchoolSettings(
    attendanceMode: AttendanceMode.optional,
    markVisibility: MarkVisibility.onSubmit,
    showRank: true,
    countedTypes: [AssessmentType.test, AssessmentType.exam],
  );

  final AttendanceMode attendanceMode;
  final MarkVisibility markVisibility;
  final bool showRank;
  final List<AssessmentType> countedTypes;

  factory SchoolSettings.fromMap(Map<String, dynamic> data) {
    final rawTypes = data['countedTypes'];
    final types = rawTypes is List
        ? rawTypes.whereType<String>().map(AssessmentType.fromValue).toList()
        : defaults.countedTypes;
    return SchoolSettings(
      attendanceMode: AttendanceMode.fromValue(data['attendanceMode']),
      markVisibility: MarkVisibility.fromValue(data['markVisibility']),
      showRank: data['showRank'] is bool ? data['showRank'] as bool : defaults.showRank,
      countedTypes: types.isEmpty ? defaults.countedTypes : types,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'attendanceMode': attendanceMode.value,
      'markVisibility': markVisibility.value,
      'showRank': showRank,
      'countedTypes': countedTypes.map((e) => e.value).toList(),
    };
  }
}

class School {
  const School({
    required this.id,
    required this.name,
    required this.status,
    required this.createdAt,
    required this.sections,
    required this.settings,
  });

  final String id;
  final String name;
  final SchoolStatus status;
  final DateTime createdAt;
  final List<SchoolSection> sections;
  final SchoolSettings settings;

  factory School.fromMap(String id, Map<String, dynamic> data) {
    final rawSections = data['sections'];
    final sections = rawSections is List
        ? rawSections
            .whereType<Map>()
            .map((e) => SchoolSection.fromMap(Map<String, dynamic>.from(e)))
            .toList()
        : const <SchoolSection>[];
    final rawSettings = data['settings'];
    final settings = rawSettings is Map
        ? SchoolSettings.fromMap(Map<String, dynamic>.from(rawSettings))
        : SchoolSettings.defaults;

    return School(
      id: id,
      name: data['name'] is String && (data['name'] as String).isNotEmpty
          ? data['name'] as String
          : id,
      status: SchoolStatus.fromValue(data['status']),
      createdAt: parseFirestoreDate(data['createdAt']),
      sections: sections,
      settings: settings,
    );
  }

  factory School.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    return School.fromMap(doc.id, doc.data() ?? const {});
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'status': status.value,
      'createdAt': Timestamp.fromDate(createdAt),
      'sections': sections.map((s) => s.toMap()).toList(),
      'settings': settings.toMap(),
    };
  }
}

class SchoolMember {
  const SchoolMember({
    required this.uid,
    required this.role,
    this.teacherId,
    this.studentId,
    this.children = const [],
    required this.status,
    this.lastRedeemedCode,
  });

  final String uid;
  final MemberRole role;
  final String? teacherId;
  final String? studentId;
  final List<String> children;
  final MemberStatus status;
  final String? lastRedeemedCode;

  factory SchoolMember.fromMap(String uid, Map<String, dynamic> data) {
    final rawChildren = data['children'];
    final children = rawChildren is List
        ? rawChildren.whereType<String>().toList()
        : const <String>[];
    return SchoolMember(
      uid: data['uid'] is String ? data['uid'] as String : uid,
      role: MemberRole.fromValue(data['role']),
      teacherId: data['teacherId'] is String ? data['teacherId'] as String : null,
      studentId: data['studentId'] is String ? data['studentId'] as String : null,
      children: children,
      status: MemberStatus.fromValue(data['status']),
      lastRedeemedCode:
          data['lastRedeemedCode'] is String ? data['lastRedeemedCode'] as String : null,
    );
  }

  factory SchoolMember.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    return SchoolMember.fromMap(doc.id, doc.data() ?? const {});
  }

  Map<String, dynamic> toFirestore() {
    return {
      'uid': uid,
      'role': role.value,
      if (teacherId != null) 'teacherId': teacherId,
      if (studentId != null) 'studentId': studentId,
      'children': children,
      'status': status.value,
      if (lastRedeemedCode != null) 'lastRedeemedCode': lastRedeemedCode,
    };
  }
}
