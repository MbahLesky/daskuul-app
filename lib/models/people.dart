import 'package:cloud_firestore/cloud_firestore.dart';

import 'enums.dart';
import 'user_and_school.dart';

class Student {
  const Student({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.dob,
    required this.gender,
    this.matricule,
    required this.classId,
    required this.status,
    this.accountUid,
  });

  final String id;
  final String firstName;
  final String lastName;
  final String dob;
  final String gender;
  final String? matricule;
  final String classId;
  final StudentStatus status;
  final String? accountUid;

  String get fullName => '$firstName $lastName'.trim();

  factory Student.fromMap(String id, Map<String, dynamic> data) {
    return Student(
      id: id,
      firstName: data['firstName'] is String ? data['firstName'] as String : '',
      lastName: data['lastName'] is String ? data['lastName'] as String : '',
      dob: data['dob'] is String ? data['dob'] as String : '',
      gender: data['gender'] is String ? data['gender'] as String : '',
      matricule: data['matricule'] is String ? data['matricule'] as String : null,
      classId: data['classId'] is String ? data['classId'] as String : '',
      status: StudentStatus.fromValue(data['status']),
      accountUid:
          data['accountUid'] is String ? data['accountUid'] as String : null,
    );
  }

  factory Student.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    return Student.fromMap(doc.id, doc.data() ?? const {});
  }

  Map<String, dynamic> toFirestore() {
    return {
      'firstName': firstName,
      'lastName': lastName,
      'dob': dob,
      'gender': gender,
      if (matricule != null) 'matricule': matricule,
      'classId': classId,
      'status': status.value,
      if (accountUid != null) 'accountUid': accountUid,
    };
  }
}

class Teacher {
  const Teacher({
    required this.id,
    required this.firstName,
    required this.lastName,
    this.email,
    this.phone,
    this.accountUid,
    required this.status,
  });

  final String id;
  final String firstName;
  final String lastName;
  final String? email;
  final String? phone;
  final String? accountUid;
  final TeacherStatus status;

  String get fullName => '$firstName $lastName'.trim();

  factory Teacher.fromMap(String id, Map<String, dynamic> data) {
    return Teacher(
      id: id,
      firstName: data['firstName'] is String ? data['firstName'] as String : '',
      lastName: data['lastName'] is String ? data['lastName'] as String : '',
      email: data['email'] is String ? data['email'] as String : null,
      phone: data['phone'] is String ? data['phone'] as String : null,
      accountUid:
          data['accountUid'] is String ? data['accountUid'] as String : null,
      status: TeacherStatus.fromValue(data['status']),
    );
  }

  factory Teacher.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    return Teacher.fromMap(doc.id, doc.data() ?? const {});
  }

  Map<String, dynamic> toFirestore() {
    return {
      'firstName': firstName,
      'lastName': lastName,
      if (email != null) 'email': email,
      if (phone != null) 'phone': phone,
      if (accountUid != null) 'accountUid': accountUid,
      'status': status.value,
    };
  }
}

class GuardianLink {
  const GuardianLink({
    required this.id,
    required this.studentId,
    required this.parentUid,
    required this.relationship,
    required this.status,
    required this.createdBy,
    this.linkCode,
  });

  final String id;
  final String studentId;
  final String parentUid;
  final String relationship;
  final GuardianLinkStatus status;
  final String createdBy;
  final String? linkCode;

  factory GuardianLink.fromMap(String id, Map<String, dynamic> data) {
    return GuardianLink(
      id: id,
      studentId: data['studentId'] is String ? data['studentId'] as String : '',
      parentUid: data['parentUid'] is String ? data['parentUid'] as String : '',
      relationship:
          data['relationship'] is String ? data['relationship'] as String : '',
      status: GuardianLinkStatus.fromValue(data['status']),
      createdBy: data['createdBy'] is String ? data['createdBy'] as String : '',
      linkCode: data['linkCode'] is String ? data['linkCode'] as String : null,
    );
  }

  factory GuardianLink.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    return GuardianLink.fromMap(doc.id, doc.data() ?? const {});
  }

  Map<String, dynamic> toFirestore() {
    return {
      'studentId': studentId,
      'parentUid': parentUid,
      'relationship': relationship,
      'status': status.value,
      'createdBy': createdBy,
      if (linkCode != null) 'linkCode': linkCode,
    };
  }
}

class LinkCode {
  const LinkCode({
    required this.code,
    required this.studentId,
    required this.expiresAt,
    this.usedBy,
    required this.revoked,
  });

  final String code;
  final String studentId;
  final DateTime expiresAt;
  final String? usedBy;
  final bool revoked;

  factory LinkCode.fromMap(String code, Map<String, dynamic> data) {
    return LinkCode(
      code: code,
      studentId: data['studentId'] is String ? data['studentId'] as String : '',
      expiresAt: parseFirestoreDate(data['expiresAt']),
      usedBy: data['usedBy'] is String ? data['usedBy'] as String : null,
      revoked: data['revoked'] == true,
    );
  }

  factory LinkCode.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    return LinkCode.fromMap(doc.id, doc.data() ?? const {});
  }

  Map<String, dynamic> toFirestore() {
    return {
      'studentId': studentId,
      'expiresAt': Timestamp.fromDate(expiresAt),
      'usedBy': usedBy,
      'revoked': revoked,
    };
  }
}

class LinkRequest {
  const LinkRequest({
    required this.id,
    required this.parentUid,
    required this.parentName,
    required this.studentName,
    this.classId,
    this.studentId,
    required this.relationship,
    required this.status,
    required this.createdAt,
    this.reviewedBy,
    this.reviewedAt,
  });

  final String id;
  final String parentUid;
  final String parentName;
  final String studentName;
  final String? classId;
  final String? studentId;
  final String relationship;
  final LinkRequestStatus status;
  final DateTime createdAt;
  final String? reviewedBy;
  final DateTime? reviewedAt;

  factory LinkRequest.fromMap(String id, Map<String, dynamic> data) {
    return LinkRequest(
      id: id,
      parentUid: data['parentUid'] is String ? data['parentUid'] as String : '',
      parentName:
          data['parentName'] is String ? data['parentName'] as String : '',
      studentName:
          data['studentName'] is String ? data['studentName'] as String : '',
      classId: data['classId'] is String ? data['classId'] as String : null,
      studentId: data['studentId'] is String ? data['studentId'] as String : null,
      relationship:
          data['relationship'] is String ? data['relationship'] as String : '',
      status: LinkRequestStatus.fromValue(data['status']),
      createdAt: parseFirestoreDate(data['createdAt']),
      reviewedBy:
          data['reviewedBy'] is String ? data['reviewedBy'] as String : null,
      reviewedAt: parseNullableFirestoreDate(data['reviewedAt']),
    );
  }

  factory LinkRequest.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    return LinkRequest.fromMap(doc.id, doc.data() ?? const {});
  }

  Map<String, dynamic> toFirestore() {
    return {
      'parentUid': parentUid,
      'parentName': parentName,
      'studentName': studentName,
      if (classId != null) 'classId': classId,
      if (studentId != null) 'studentId': studentId,
      'relationship': relationship,
      'status': status.value,
      'createdAt': Timestamp.fromDate(createdAt),
      if (reviewedBy != null) 'reviewedBy': reviewedBy,
      if (reviewedAt != null) 'reviewedAt': Timestamp.fromDate(reviewedAt!),
    };
  }
}
