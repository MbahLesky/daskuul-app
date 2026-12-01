import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/theme_provider.dart';
import 'auth_service.dart';

const String _activeSchoolKeyPrefix = 'daskuul_active_school_';

class SchoolMembership {
  const SchoolMembership({
    required this.schoolId,
    required this.schoolName,
    required this.schoolStatus,
    required this.uid,
    required this.role,
    required this.status,
    this.teacherId,
    this.studentId,
    this.children = const [],
  });

  final String schoolId;
  final String schoolName;
  final String schoolStatus;
  final String uid;
  final String role;
  final String status;
  final String? teacherId;
  final String? studentId;
  final List<String> children;
}

class MembershipDiscoveryResult {
  const MembershipDiscoveryResult({
    required this.memberships,
    required this.hasPendingWrites,
    required this.fromCache,
  });

  final List<SchoolMembership> memberships;
  final bool hasPendingWrites;
  final bool fromCache;
}

class MembershipService {
  MembershipService(this._firestore);

  final FirebaseFirestore _firestore;

  Stream<MembershipDiscoveryResult> watchMemberships(String uid) {
    return _firestore
        .collectionGroup('members')
        .where('uid', isEqualTo: uid)
        .snapshots(includeMetadataChanges: true)
        .asyncMap((snapshot) async {
      final results = <SchoolMembership>[];

      for (final memberDoc in snapshot.docs) {
        final schoolRef = memberDoc.reference.parent.parent;
        if (schoolRef == null) {
          continue;
        }
        final schoolId = schoolRef.id;
        final data = memberDoc.data();

        String schoolName = schoolId;
        String schoolStatus = 'active';
        try {
          final schoolSnap = await _firestore.collection('schools').doc(schoolId).get();
          final schoolData = schoolSnap.data();
          if (schoolData != null) {
            final name = schoolData['name'];
            if (name is String && name.trim().isNotEmpty) {
              schoolName = name;
            }
            final status = schoolData['status'];
            if (status is String && status.isNotEmpty) {
              schoolStatus = status;
            }
          }
        } catch (_) {
          // Retain schoolId fallback if school doc is not yet cached offline.
        }

        final rawChildren = data['children'];
        final children = rawChildren is List
            ? rawChildren.whereType<String>().toList(growable: false)
            : const <String>[];

        results.add(
          SchoolMembership(
            schoolId: schoolId,
            schoolName: schoolName,
            schoolStatus: schoolStatus,
            uid: uid,
            role: data['role'] is String ? data['role'] as String : 'teacher',
            status: data['status'] is String ? data['status'] as String : 'active',
            teacherId: data['teacherId'] is String ? data['teacherId'] as String : null,
            studentId: data['studentId'] is String ? data['studentId'] as String : null,
            children: children,
          ),
        );
      }

      results.sort((a, b) => a.schoolName.compareTo(b.schoolName));

      return MembershipDiscoveryResult(
        memberships: results,
        hasPendingWrites: snapshot.metadata.hasPendingWrites,
        fromCache: snapshot.metadata.isFromCache,
      );
    });
  }
}

final membershipServiceProvider = Provider<MembershipService>((ref) {
  return MembershipService(FirebaseFirestore.instance);
});

final membershipsStreamProvider = StreamProvider<MembershipDiscoveryResult>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) {
    return Stream.value(
      const MembershipDiscoveryResult(
        memberships: [],
        hasPendingWrites: false,
        fromCache: false,
      ),
    );
  }
  return ref.watch(membershipServiceProvider).watchMemberships(user.uid);
});

class SelectedSchoolIdNotifier extends Notifier<String?> {
  @override
  String? build() {
    final user = ref.watch(authStateProvider).valueOrNull;
    if (user == null) {
      return null;
    }
    final prefs = ref.watch(sharedPreferencesProvider);
    return prefs.getString('$_activeSchoolKeyPrefix${user.uid}');
  }

  Future<void> selectSchool(String schoolId) async {
    state = schoolId;
    final user = ref.read(authStateProvider).valueOrNull;
    if (user != null) {
      final prefs = ref.read(sharedPreferencesProvider);
      await prefs.setString('$_activeSchoolKeyPrefix${user.uid}', schoolId);
    }
  }
}

final selectedSchoolIdProvider =
    NotifierProvider<SelectedSchoolIdNotifier, String?>(
  SelectedSchoolIdNotifier.new,
);

final activeSchoolProvider = Provider<SchoolMembership?>((ref) {
  final result = ref.watch(membershipsStreamProvider).valueOrNull;
  final memberships = result?.memberships ?? const <SchoolMembership>[];
  if (memberships.isEmpty) {
    return null;
  }
  final selectedId = ref.watch(selectedSchoolIdProvider);
  if (selectedId != null) {
    for (final membership in memberships) {
      if (membership.schoolId == selectedId) {
        return membership;
      }
    }
  }
  return memberships.first;
});
