import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/models.dart';

class RedeemedChildResult {
  const RedeemedChildResult({
    required this.schoolId,
    required this.studentId,
    required this.code,
    this.schoolName,
    this.studentName,
    this.className,
  });

  final String schoolId;
  final String studentId;
  final String code;
  final String? schoolName;
  final String? studentName;
  final String? className;
}

class OnboardingException implements Exception {
  const OnboardingException(this.message);
  final String message;

  @override
  String toString() => message;
}

class OnboardingService {
  OnboardingService(this._firestore);

  final FirebaseFirestore _firestore;

  /// Redeems a parent link code via the atomic 3-write batch required by
  /// Firestore security rule 7:
  ///   1. update schools/{schoolId}/linkCodes/{code} (usedBy = uid)
  ///   2. create schools/{schoolId}/guardianLinks/{code}
  ///   3. create or update schools/{schoolId}/members/{uid} (children + lastRedeemedCode)
  Future<RedeemedChildResult> redeemParentLinkCode({
    required String schoolId,
    required String rawCode,
    required String uid,
    String relationship = 'Parent',
  }) async {
    final cleanSchoolId = schoolId.trim();
    final code = rawCode.trim().toUpperCase();
    if (cleanSchoolId.isEmpty || code.isEmpty) {
      throw const OnboardingException(
        'Enter both the school ID and your link code.',
      );
    }

    final codeRef = _firestore
        .collection('schools')
        .doc(cleanSchoolId)
        .collection('linkCodes')
        .doc(code);

    final DocumentSnapshot<Map<String, dynamic>> codeSnap;
    try {
      codeSnap = await codeRef.get();
    } on FirebaseException {
      throw const OnboardingException(
        'This code is invalid, already used, revoked, or expired. Check with your school.',
      );
    }

    final codeData = codeSnap.data();
    if (!codeSnap.exists || codeData == null) {
      throw const OnboardingException(
        'This code is invalid, already used, revoked, or expired. Check with your school.',
      );
    }

    final studentId = codeData['studentId'];
    if (studentId is! String || studentId.isEmpty) {
      throw const OnboardingException(
        'This link code is missing a student reference. Contact your school.',
      );
    }

    final memberRef = _firestore
        .collection('schools')
        .doc(cleanSchoolId)
        .collection('members')
        .doc(uid);

    DocumentSnapshot<Map<String, dynamic>>? memberSnap;
    try {
      memberSnap = await memberRef.get();
    } catch (_) {
      memberSnap = null;
    }

    final guardianLinkRef = _firestore
        .collection('schools')
        .doc(cleanSchoolId)
        .collection('guardianLinks')
        .doc(code);

    final batch = _firestore.batch();

    // (1) Mark link code used
    batch.update(codeRef, {'usedBy': uid});

    // (2) Create guardian link doc with ID == code
    batch.set(guardianLinkRef, {
      'studentId': studentId,
      'parentUid': uid,
      'relationship': relationship.trim().isEmpty ? 'Parent' : relationship.trim(),
      'status': 'active',
      'createdBy': uid,
      'linkCode': code,
    });

    // (3) Create or update parent membership doc with lastRedeemedCode
    if (memberSnap != null && memberSnap.exists) {
      final prevData = memberSnap.data() ?? const <String, dynamic>{};
      final rawChildren = prevData['children'];
      final prevChildren = rawChildren is List
          ? rawChildren.whereType<String>().toList()
          : <String>[];
      final nextChildren = <String>{...prevChildren, studentId}.toList();
      batch.update(memberRef, {
        'children': nextChildren,
        'lastRedeemedCode': code,
      });
    } else {
      batch.set(memberRef, {
        'uid': uid,
        'role': 'parent',
        'status': 'active',
        'children': [studentId],
        'lastRedeemedCode': code,
      });
    }

    try {
      await batch.commit();
    } on FirebaseException {
      throw const OnboardingException(
        'Could not redeem this code. It may be expired, revoked, or already used.',
      );
    }

    // Now that the parent is a member and the student is in their children list,
    // fetch school, student, and class names for the P01 'Child linked' confirmation card.
    String? schoolName;
    String? studentName;
    String? className;
    try {
      final schoolRef = _firestore.collection('schools').doc(cleanSchoolId);
      final schoolSnap = await schoolRef.get();
      if (schoolSnap.exists) {
        final name = schoolSnap.data()?['name'];
        if (name is String && name.trim().isNotEmpty) {
          schoolName = name.trim();
        }
      }
      final studentSnap = await schoolRef.collection('students').doc(studentId).get();
      if (studentSnap.exists) {
        final student = Student.fromFirestore(studentSnap);
        studentName = student.fullName;
        if (student.classId.isNotEmpty) {
          final classSnap =
              await schoolRef.collection('classes').doc(student.classId).get();
          if (classSnap.exists) {
            final cName = classSnap.data()?['name'];
            if (cName is String && cName.trim().isNotEmpty) {
              className = cName.trim();
            }
          }
        }
      }
    } catch (_) {
      // Enrichment lookup is non-fatal; redemption has already succeeded.
    }

    return RedeemedChildResult(
      schoolId: cleanSchoolId,
      studentId: studentId,
      code: code,
      schoolName: schoolName,
      studentName: studentName,
      className: className,
    );
  }

  /// Submits a parent link request when the parent does not have a link code.
  Future<void> submitParentLinkRequest({
    required String schoolId,
    required String uid,
    required String parentName,
    required String studentName,
    required String relationship,
    String? classId,
  }) async {
    final cleanSchoolId = schoolId.trim();
    final cleanClassId = classId?.trim();
    final ref = _firestore
        .collection('schools')
        .doc(cleanSchoolId)
        .collection('linkRequests')
        .doc();

    await ref.set({
      'parentUid': uid,
      'parentName': parentName.trim().isEmpty ? 'Parent' : parentName.trim(),
      'studentName': studentName.trim(),
      if (cleanClassId != null && cleanClassId.isNotEmpty) 'classId': cleanClassId,
      'relationship': relationship.trim().isEmpty ? 'Parent' : relationship.trim(),
      'status': 'pending',
      'createdAt': Timestamp.now(),
    });
  }

  /// Streams only the signed-in parent's own link requests in a school (rules-scoped).
  Stream<List<LinkRequest>> watchOwnLinkRequests({
    required String schoolId,
    required String uid,
  }) {
    return _firestore
        .collection('schools')
        .doc(schoolId)
        .collection('linkRequests')
        .where('parentUid', isEqualTo: uid)
        .snapshots(includeMetadataChanges: true)
        .map((snap) {
          final list = snap.docs.map(LinkRequest.fromFirestore).toList();
          list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return list;
        });
  }
}

final onboardingServiceProvider = Provider<OnboardingService>((ref) {
  return OnboardingService(FirebaseFirestore.instance);
});
