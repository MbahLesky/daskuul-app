import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/models.dart';
import '../strings/app_strings.dart';
import '../widgets/sync_badge.dart';
import 'auth_service.dart';
import 'membership_service.dart';

/// Pure validation helper for a mark entry string (0 to 20, max 2 decimals).
/// Returns null if valid (including empty string), or an error string.
String? validateMarkInput(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) {
    return null;
  }
  final parsed = double.tryParse(trimmed);
  if (parsed == null || parsed.isNaN || parsed.isInfinite) {
    return AppStrings.invalidScoreError;
  }
  if (parsed < 0) {
    return AppStrings.invalidScoreError;
  }
  if (parsed > 20) {
    return AppStrings.maxScoreError;
  }
  if (!RegExp(r'^\d+(?:\.\d{1,2})?$').hasMatch(trimmed)) {
    return AppStrings.invalidScoreError;
  }
  return null;
}

class TeacherClassAssignment {
  const TeacherClassAssignment({
    required this.schoolClass,
    required this.teachingModel,
    this.classSubject,
    this.subject,
    required this.isClassTeacher,
  });

  final SchoolClass schoolClass;
  final TeachingModel teachingModel;
  final ClassSubject? classSubject;
  final Subject? subject;
  final bool isClassTeacher;

  String get displayTitle {
    if (subject != null) {
      return '${schoolClass.name} · ${subject!.name}';
    }
    return schoolClass.name;
  }
}

class TeacherWorkspace {
  const TeacherWorkspace({
    required this.school,
    required this.teacher,
    required this.years,
    required this.levels,
    required this.classes,
    required this.subjects,
    required this.classSubjects,
    required this.students,
    required this.attendanceSessions,
    required this.assessments,
    required this.hasPendingWrites,
  });

  final School? school;
  final Teacher? teacher;
  final List<AcademicYear> years;
  final List<SchoolLevel> levels;
  final List<SchoolClass> classes;
  final List<Subject> subjects;
  final List<ClassSubject> classSubjects;
  final List<Student> students;
  final List<AttendanceSession> attendanceSessions;
  final List<Assessment> assessments;
  final bool hasPendingWrites;

  AcademicYear? get activeYear {
    for (final y in years) {
      if (y.status == YearStatus.active) {
        return y;
      }
    }
    return years.isNotEmpty ? years.first : null;
  }

  SequenceConfig? currentSequence(DateTime now) {
    final year = activeYear;
    if (year == null || year.sequences.isEmpty) return null;
    final todayIso = _formatIsoDate(now);
    final sorted = [...year.sequences]..sort((a, b) => a.order.compareTo(b.order));
    for (final s in sorted) {
      if (s.startDate.compareTo(todayIso) <= 0 &&
          todayIso.compareTo(s.publishDate) <= 0) {
        return s;
      }
    }
    for (final s in sorted) {
      if (s.endDate.compareTo(todayIso) >= 0) {
        return s;
      }
    }
    return sorted.last;
  }

  TeachingModel teachingModelForClass(SchoolClass schoolClass) {
    final level = levels.where((l) => l.id == schoolClass.levelId).firstOrNull;
    if (level != null && school != null) {
      final section =
          school!.sections.where((s) => s.type == level.sectionType).firstOrNull;
      if (section != null) {
        return section.teachingModel;
      }
    }
    if (schoolClass.classTeacherId != null &&
        schoolClass.classTeacherId!.isNotEmpty) {
      return TeachingModel.classTeacher;
    }
    return TeachingModel.subjectTeacher;
  }

  List<ClassSubject> classSubjectsForTeacher(String? teacherId) {
    if (teacherId == null || teacherId.isEmpty) return const [];
    final activeYr = activeYear;
    return classSubjects.where((cs) {
      if (cs.teacherId != teacherId) return false;
      if (activeYr != null && cs.yearId.isNotEmpty && cs.yearId != activeYr.id) {
        return false;
      }
      return true;
    }).toList(growable: false);
  }

  List<SchoolClass> homeroomClassesForTeacher(String? teacherId) {
    if (teacherId == null || teacherId.isEmpty) return const [];
    return classes
        .where((c) => c.classTeacherId == teacherId)
        .toList(growable: false);
  }

  List<TeacherClassAssignment> assignmentsForTeacher(String? teacherId) {
    if (teacherId == null || teacherId.isEmpty) return const [];
    final classesById = {for (final c in classes) c.id: c};
    final subjectsById = {for (final s in subjects) s.id: s};
    final result = <TeacherClassAssignment>[];

    // 1. Homeroom classes (classTeacher model) appear first as single daily-attendance entries
    final homerooms = homeroomClassesForTeacher(teacherId);
    for (final cls in homerooms) {
      final model = teachingModelForClass(cls);
      if (model == TeachingModel.classTeacher) {
        result.add(
          TeacherClassAssignment(
            schoolClass: cls,
            teachingModel: model,
            isClassTeacher: true,
          ),
        );
      }
    }

    // 2. Subject assignments (all subjectTeacher classes, plus any specialist overrides)
    final myCS = classSubjectsForTeacher(teacherId);
    for (final cs in myCS) {
      final cls = classesById[cs.classId];
      if (cls == null) continue;
      final subj = subjectsById[cs.subjectId];
      final model = teachingModelForClass(cls);
      final isHomeroom = cls.classTeacherId == teacherId;
      // Avoid duplicating homeroom daily card if already added unless we show subject for marks
      result.add(
        TeacherClassAssignment(
          schoolClass: cls,
          teachingModel: isHomeroom && model == TeachingModel.classTeacher
              ? TeachingModel.classTeacher
              : TeachingModel.subjectTeacher,
          classSubject: cs,
          subject: subj,
          isClassTeacher: isHomeroom,
        ),
      );
    }

    result.sort((a, b) => a.displayTitle.compareTo(b.displayTitle));
    return result;
  }

  List<Student> activeStudentsInClass(String classId) {
    final list = students
        .where((s) => s.classId == classId && s.status == StudentStatus.active)
        .toList();
    list.sort((a, b) => '${a.lastName} ${a.firstName}'
        .toLowerCase()
        .compareTo('${b.lastName} ${b.firstName}'.toLowerCase()));
    return list;
  }

  SchoolClass? classById(String id) =>
      classes.where((c) => c.id == id).firstOrNull;

  Subject? subjectById(String id) =>
      subjects.where((s) => s.id == id).firstOrNull;

  ClassSubject? classSubjectById(String id) =>
      classSubjects.where((cs) => cs.id == id).firstOrNull;
}

String _formatIsoDate(DateTime dt) {
  final y = dt.year.toString().padLeft(4, '0');
  final m = dt.month.toString().padLeft(2, '0');
  final d = dt.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

class TeacherService {
  TeacherService(this._firestore, this._ref);

  final FirebaseFirestore _firestore;
  final Ref _ref;

  /// Commits a Firestore Future without hanging the UI when offline (airplane mode).
  /// Tracks pending local writes in [pendingSyncCountProvider] until server ack arrives.
  Future<bool> _commitOfflineSafe(Future<void> writeFuture) async {
    final isOnline = _ref.read(isOnlineProvider).valueOrNull ?? true;
    final counter = _ref.read(pendingSyncCountProvider.notifier);
    counter.increment();

    final tracked = writeFuture.whenComplete(() {
      counter.decrement();
    });

    if (!isOnline) {
      // Write is already persisted in local Firestore SQLite cache synchronously;
      // do not block UI waiting for remote ack while offline.
      unawaited(tracked.catchError((Object _) {}));
      return false; // queued offline
    }

    try {
      await tracked.timeout(const Duration(seconds: 4));
      return true; // acked online
    } on TimeoutException {
      // Network silently stalled; keep queued in Firestore cache and let UI proceed.
      unawaited(tracked.catchError((Object _) {}));
      return false;
    }
  }

  /// Operation 1 of attendance flow: creates an 'open' attendance session doc.
  Future<({String sessionId, bool syncedOnline})> startAttendanceSession({
    required String schoolId,
    required String classId,
    String? subjectId,
    required String date,
    required String startedByUid,
    String? topic,
  }) async {
    final ref = _firestore
        .collection('schools')
        .doc(schoolId)
        .collection('attendanceSessions')
        .doc();

    final cleanTopic = topic?.trim();
    final payload = <String, dynamic>{
      'classId': classId,
      if (subjectId != null && subjectId.isNotEmpty) 'subjectId': subjectId,
      'date': date,
      'startedBy': startedByUid,
      if (cleanTopic != null && cleanTopic.isNotEmpty) 'topic': cleanTopic,
      'status': AttendanceSessionStatus.open.value,
    };

    final synced = await _commitOfflineSafe(ref.set(payload));
    return (sessionId: ref.id, syncedOnline: synced);
  }

  /// Operation 2 of attendance flow: writes per-student records and submits session.
  /// If editing an already-submitted session, also creates an auditLog entry.
  Future<bool> submitAttendanceSession({
    required String schoolId,
    required AttendanceSession session,
    required Map<String, AttendanceStatus> statusesByStudent,
    required Map<String, AttendanceStatus> previousStatuses,
    required String actorUid,
  }) async {
    final sessionRef = _firestore
        .collection('schools')
        .doc(schoolId)
        .collection('attendanceSessions')
        .doc(session.id);

    final batch = _firestore.batch();

    for (final entry in statusesByStudent.entries) {
      final recRef = sessionRef.collection('records').doc(entry.key);
      batch.set(recRef, {
        'studentId': entry.key,
        'status': entry.value.value,
      });
    }

    if (session.status != AttendanceSessionStatus.submitted) {
      batch.update(sessionRef, {
        'status': AttendanceSessionStatus.submitted.value,
      });
    } else {
      // Editing a previously submitted attendance session is allowed and audited.
      final beforeDiff = <String, String>{};
      final afterDiff = <String, String>{};
      for (final entry in statusesByStudent.entries) {
        final prev = previousStatuses[entry.key] ?? AttendanceStatus.present;
        if (prev != entry.value && beforeDiff.length < 40) {
          beforeDiff[entry.key] = prev.value;
          afterDiff[entry.key] = entry.value.value;
        }
      }
      if (afterDiff.isNotEmpty) {
        final auditRef = _firestore
            .collection('schools')
            .doc(schoolId)
            .collection('auditLog')
            .doc();
        batch.set(auditRef, {
          'actorUid': actorUid,
          'actorRole': MemberRole.teacher.value,
          'action': 'attendance.teacherEdit',
          'entityPath': 'schools/$schoolId/attendanceSessions/${session.id}',
          'before': beforeDiff,
          'after': afterDiff,
          'createdAt': Timestamp.now(),
        });
      }
    }

    return _commitOfflineSafe(batch.commit());
  }

  /// Operation 1 of marks flow: creates a new 'draft' assessment document.
  Future<({String assessmentId, bool syncedOnline})> createDraftAssessment({
    required String schoolId,
    required String classSubjectId,
    required String sequenceId,
    required AssessmentType type,
    required String title,
    required String date,
  }) async {
    final ref = _firestore
        .collection('schools')
        .doc(schoolId)
        .collection('assessments')
        .doc();

    final synced = await _commitOfflineSafe(
      ref.set({
        'classSubjectId': classSubjectId,
        'sequenceId': sequenceId,
        'type': type.value,
        'title': title.trim(),
        'date': date,
        'status': AssessmentStatus.draft.value,
      }),
    );

    return (assessmentId: ref.id, syncedOnline: synced);
  }

  /// Operation 2 of marks flow: writes marks while assessment is draft or unlocked.
  Future<bool> saveDraftMarks({
    required String schoolId,
    required String assessmentId,
    required String teacherId,
    required String actorUid,
    required Map<String, ({double? score, bool absent})> entries,
  }) async {
    if (entries.isEmpty) return true;
    final marksCol = _firestore
        .collection('schools')
        .doc(schoolId)
        .collection('assessments')
        .doc(assessmentId)
        .collection('marks');

    final batch = _firestore.batch();
    for (final entry in entries.entries) {
      batch.set(marksCol.doc(entry.key), {
        'studentId': entry.key,
        'score': entry.value.absent ? null : entry.value.score,
        'absent': entry.value.absent,
        'enteredBy': actorUid,
        'teacherOfRecord': teacherId,
        'source': MarkSource.teacher.value,
      });
    }

    return _commitOfflineSafe(batch.commit());
  }

  /// Operation 3 of marks flow: saves all marks FIRST, then locks the assessment
  /// as 'submitted' in a separate sequential write so Firestore rules replay cleanly
  /// after airplane mode.
  Future<bool> submitAndLockAssessment({
    required String schoolId,
    required String assessmentId,
    required String teacherId,
    required String actorUid,
    required Map<String, ({double? score, bool absent})> entries,
  }) async {
    final marksSynced = await saveDraftMarks(
      schoolId: schoolId,
      assessmentId: assessmentId,
      teacherId: teacherId,
      actorUid: actorUid,
      entries: entries,
    );

    final assessmentRef = _firestore
        .collection('schools')
        .doc(schoolId)
        .collection('assessments')
        .doc(assessmentId);

    final statusSynced = await _commitOfflineSafe(
      assessmentRef.update({
        'status': AssessmentStatus.submitted.value,
      }),
    );

    return marksSynced && statusSynced;
  }

  Stream<List<AttendanceRecord>> watchAttendanceRecords(
    String schoolId,
    String sessionId,
  ) {
    return _firestore
        .collection('schools')
        .doc(schoolId)
        .collection('attendanceSessions')
        .doc(sessionId)
        .collection('records')
        .snapshots(includeMetadataChanges: true)
        .map(
          (snap) => snap.docs
              .map(AttendanceRecord.fromFirestore)
              .toList(growable: false),
        );
  }

  Stream<List<Mark>> watchAssessmentMarks(
    String schoolId,
    String assessmentId,
  ) {
    return _firestore
        .collection('schools')
        .doc(schoolId)
        .collection('assessments')
        .doc(assessmentId)
        .collection('marks')
        .snapshots(includeMetadataChanges: true)
        .map(
          (snap) => snap.docs.map(Mark.fromFirestore).toList(growable: false),
        );
  }

  Stream<TeacherWorkspace> watchTeacherWorkspace({
    required String schoolId,
    String? teacherId,
  }) {
    final controller = StreamController<TeacherWorkspace>();
    School? school;
    Teacher? teacher;
    var years = const <AcademicYear>[];
    var levels = const <SchoolLevel>[];
    var classes = const <SchoolClass>[];
    var subjects = const <Subject>[];
    var classSubjects = const <ClassSubject>[];
    var students = const <Student>[];
    var sessions = const <AttendanceSession>[];
    var assessments = const <Assessment>[];

    final pendingFlags = <String, bool>{};
    final readyKeys = <String>{};
    final expectedKeys = <String>{
      'school',
      'years',
      'levels',
      'classes',
      'subjects',
      'classSubjects',
      'students',
      'sessions',
      'assessments',
      if (teacherId != null && teacherId.isNotEmpty) 'teacher',
    };

    void emit(String key, bool hasPending) {
      if (controller.isClosed) return;
      readyKeys.add(key);
      pendingFlags[key] = hasPending;
      final anyPending = pendingFlags.values.any((v) => v);
      // Update global sync badge state
      Future.microtask(() {
        try {
          _ref.read(streamHasPendingWritesProvider.notifier).state = anyPending;
        } catch (_) {}
      });
      if (readyKeys.length >= expectedKeys.length) {
        controller.add(
          TeacherWorkspace(
            school: school,
            teacher: teacher,
            years: years,
            levels: levels,
            classes: classes,
            subjects: subjects,
            classSubjects: classSubjects,
            students: students,
            attendanceSessions: sessions,
            assessments: assessments,
            hasPendingWrites: anyPending,
          ),
        );
      }
    }

    void onErr(Object err, StackTrace st) {
      if (!controller.isClosed) {
        controller.addError(err, st);
      }
    }

    final schoolRef = _firestore.collection('schools').doc(schoolId);
    final subs = <StreamSubscription<dynamic>>[
      schoolRef.snapshots(includeMetadataChanges: true).listen(
        (snap) {
          school = snap.exists ? School.fromFirestore(snap) : null;
          emit('school', snap.metadata.hasPendingWrites);
        },
        onError: onErr,
      ),
      schoolRef.collection('years').snapshots(includeMetadataChanges: true).listen(
        (snap) {
          years = snap.docs.map(AcademicYear.fromFirestore).toList(growable: false);
          emit('years', snap.metadata.hasPendingWrites);
        },
        onError: onErr,
      ),
      schoolRef.collection('levels').snapshots(includeMetadataChanges: true).listen(
        (snap) {
          levels = snap.docs.map(SchoolLevel.fromFirestore).toList(growable: false);
          emit('levels', snap.metadata.hasPendingWrites);
        },
        onError: onErr,
      ),
      schoolRef.collection('classes').snapshots(includeMetadataChanges: true).listen(
        (snap) {
          classes = snap.docs.map(SchoolClass.fromFirestore).toList(growable: false);
          emit('classes', snap.metadata.hasPendingWrites);
        },
        onError: onErr,
      ),
      schoolRef.collection('subjects').snapshots(includeMetadataChanges: true).listen(
        (snap) {
          subjects = snap.docs.map(Subject.fromFirestore).toList(growable: false);
          emit('subjects', snap.metadata.hasPendingWrites);
        },
        onError: onErr,
      ),
      schoolRef
          .collection('classSubjects')
          .snapshots(includeMetadataChanges: true)
          .listen(
        (snap) {
          classSubjects =
              snap.docs.map(ClassSubject.fromFirestore).toList(growable: false);
          emit('classSubjects', snap.metadata.hasPendingWrites);
        },
        onError: onErr,
      ),
      schoolRef.collection('students').snapshots(includeMetadataChanges: true).listen(
        (snap) {
          students = snap.docs.map(Student.fromFirestore).toList(growable: false);
          emit('students', snap.metadata.hasPendingWrites);
        },
        onError: onErr,
      ),
      schoolRef
          .collection('attendanceSessions')
          .snapshots(includeMetadataChanges: true)
          .listen(
        (snap) {
          sessions = snap.docs
              .map(AttendanceSession.fromFirestore)
              .toList(growable: false)
            ..sort((a, b) => b.date.compareTo(a.date));
          emit('sessions', snap.metadata.hasPendingWrites);
        },
        onError: onErr,
      ),
      schoolRef
          .collection('assessments')
          .snapshots(includeMetadataChanges: true)
          .listen(
        (snap) {
          assessments = snap.docs
              .map(Assessment.fromFirestore)
              .toList(growable: false)
            ..sort((a, b) => b.date.compareTo(a.date));
          emit('assessments', snap.metadata.hasPendingWrites);
        },
        onError: onErr,
      ),
    ];

    if (teacherId != null && teacherId.isNotEmpty) {
      subs.add(
        schoolRef
            .collection('teachers')
            .doc(teacherId)
            .snapshots(includeMetadataChanges: true)
            .listen(
          (snap) {
            teacher = snap.exists ? Teacher.fromFirestore(snap) : null;
            emit('teacher', snap.metadata.hasPendingWrites);
          },
          onError: (_) {
            // If teacher doc does not exist yet, keep null gracefully.
            teacher = null;
            emit('teacher', false);
          },
        ),
      );
    }

    controller.onCancel = () async {
      for (final sub in subs) {
        await sub.cancel();
      }
    };

    return controller.stream;
  }
}

final teacherServiceProvider = Provider<TeacherService>((ref) {
  return TeacherService(FirebaseFirestore.instance, ref);
});

final teacherWorkspaceProvider = StreamProvider<TeacherWorkspace?>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  final activeSchool = ref.watch(activeSchoolProvider);
  if (user == null || activeSchool == null) {
    return Stream.value(null);
  }
  if (activeSchool.role != 'teacher' && activeSchool.role != 'schoolAdmin') {
    return Stream.value(null);
  }
  return ref.watch(teacherServiceProvider).watchTeacherWorkspace(
        schoolId: activeSchool.schoolId,
        teacherId: activeSchool.teacherId,
      );
});

final attendanceRecordsProvider = StreamProvider.family<List<AttendanceRecord>,
    ({String schoolId, String sessionId})>((ref, args) {
  return ref
      .watch(teacherServiceProvider)
      .watchAttendanceRecords(args.schoolId, args.sessionId);
});

final assessmentMarksProvider = StreamProvider.family<List<Mark>,
    ({String schoolId, String assessmentId})>((ref, args) {
  return ref
      .watch(teacherServiceProvider)
      .watchAssessmentMarks(args.schoolId, args.assessmentId);
});
