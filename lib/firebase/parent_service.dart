import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/models.dart';
import '../widgets/sync_badge.dart';
import 'auth_service.dart';
import 'membership_service.dart';

class AttendanceSummary {
  const AttendanceSummary({
    required this.total,
    required this.present,
    required this.absent,
    required this.late,
    required this.excused,
  });

  final int total;
  final int present;
  final int absent;
  final int late;
  final int excused;

  int get presentPercent => total == 0 ? 0 : ((present * 100) / total).round();
}

class ChildAttendanceEntry {
  const ChildAttendanceEntry({
    required this.session,
    required this.record,
    this.subjectName,
  });

  final AttendanceSession session;
  final AttendanceRecord record;
  final String? subjectName;
}

class LatestMarkItem {
  const LatestMarkItem({
    required this.assessment,
    required this.subjectName,
    required this.mark,
    required this.isNew,
    this.sequenceOrder,
  });

  final Assessment assessment;
  final String subjectName;
  final Mark mark;
  final bool isNew;
  final int? sequenceOrder;
}

class SubjectAssessmentMarkRow {
  const SubjectAssessmentMarkRow({
    required this.assessment,
    required this.mark,
    required this.isNew,
    this.componentSubjectName,
  });

  final Assessment assessment;
  final Mark? mark;
  final bool isNew;
  final String? componentSubjectName;
}

class SubjectMarksGroup {
  const SubjectMarksGroup({
    required this.subject,
    required this.coefficient,
    required this.rows,
    required this.displayAverage,
    required this.hasNewMark,
    this.sequenceLabels = const [],
  });

  final Subject subject;
  final double coefficient;
  final List<SubjectAssessmentMarkRow> rows;
  final double? displayAverage;
  final bool hasNewMark;
  final List<String> sequenceLabels;
}

class ParentSchoolWorkspace {
  const ParentSchoolWorkspace({
    required this.school,
    required this.member,
    required this.years,
    required this.levels,
    required this.classes,
    required this.subjects,
    required this.classSubjects,
    required this.children,
    required this.linkRequests,
    required this.hasPendingWrites,
  });

  final School? school;
  final SchoolMember? member;
  final List<AcademicYear> years;
  final List<SchoolLevel> levels;
  final List<SchoolClass> classes;
  final List<Subject> subjects;
  final List<ClassSubject> classSubjects;
  final List<Student> children;
  final List<LinkRequest> linkRequests;
  final bool hasPendingWrites;

  bool get isStudentRole => member?.role == MemberRole.student;

  AcademicYear? get activeYear {
    for (final y in years) {
      if (y.status == YearStatus.active) return y;
    }
    return years.isNotEmpty ? years.first : null;
  }

  SequenceConfig? currentSequence(DateTime now) {
    final year = activeYear;
    if (year == null || year.sequences.isEmpty) return null;
    final y = now.year.toString().padLeft(4, '0');
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    final todayIso = '$y-$m-$d';
    final sorted = [...year.sequences]..sort((a, b) => a.order.compareTo(b.order));
    for (final s in sorted) {
      if (s.startDate.compareTo(todayIso) <= 0 &&
          todayIso.compareTo(s.publishDate) <= 0) {
        return s;
      }
    }
    for (final s in sorted) {
      if (s.endDate.compareTo(todayIso) >= 0) return s;
    }
    return sorted.last;
  }

  SchoolClass? classById(String id) =>
      classes.where((c) => c.id == id).firstOrNull;

  Subject? subjectById(String id) =>
      subjects.where((s) => s.id == id).firstOrNull;

  List<ClassSubject> classSubjectsForClass(String classId) {
    final activeYr = activeYear;
    return classSubjects.where((cs) {
      if (cs.classId != classId) return false;
      if (activeYr != null && cs.yearId.isNotEmpty && cs.yearId != activeYr.id) {
        return false;
      }
      return true;
    }).toList(growable: false);
  }
}

class ChildProgressData {
  const ChildProgressData({
    required this.student,
    required this.school,
    required this.schoolClass,
    required this.activeYear,
    required this.subjects,
    required this.classSubjects,
    required this.submittedAssessments,
    required this.marksByAssessmentId,
    required this.attendanceEntries,
    required this.publishedReportCards,
    this.newlyArrivedAssessmentIds = const {},
    this.hasPendingWrites = false,
  });

  final Student student;
  final School? school;
  final SchoolClass? schoolClass;
  final AcademicYear? activeYear;
  final List<Subject> subjects;
  final List<ClassSubject> classSubjects;
  final List<Assessment> submittedAssessments;
  final Map<String, Mark?> marksByAssessmentId;
  final List<ChildAttendanceEntry> attendanceEntries;
  final List<ReportCard> publishedReportCards;
  final Set<String> newlyArrivedAssessmentIds;
  final bool hasPendingWrites;

  MarkVisibility get markVisibility =>
      school?.settings.markVisibility ?? MarkVisibility.onSubmit;

  AttendanceMode get attendanceMode =>
      school?.settings.attendanceMode ?? AttendanceMode.optional;

  bool get showRankSetting => school?.settings.showRank ?? true;

  AttendanceSummary get attendanceSummary {
    var present = 0;
    var absent = 0;
    var late = 0;
    var excused = 0;
    for (final entry in attendanceEntries) {
      switch (entry.record.status) {
        case AttendanceStatus.present:
          present += 1;
        case AttendanceStatus.absent:
          absent += 1;
        case AttendanceStatus.late:
          late += 1;
        case AttendanceStatus.excused:
          excused += 1;
      }
    }
    return AttendanceSummary(
      total: attendanceEntries.length,
      present: present,
      absent: absent,
      late: late,
      excused: excused,
    );
  }

  List<LatestMarkItem> get latestMarks {
    if (markVisibility != MarkVisibility.onSubmit) return const [];
    final csById = {for (final cs in classSubjects) cs.id: cs};
    final subjById = {for (final s in subjects) s.id: s};
    final seqById = {
      for (final s in activeYear?.sequences ?? const <SequenceConfig>[]) s.id: s,
    };

    final items = <LatestMarkItem>[];
    for (final asm in submittedAssessments) {
      final mark = marksByAssessmentId[asm.id];
      if (mark == null) continue;
      if (!mark.absent && mark.score == null) continue;
      final cs = csById[asm.classSubjectId];
      final subj = cs != null ? subjById[cs.subjectId] : null;
      items.add(
        LatestMarkItem(
          assessment: asm,
          subjectName: subj?.name ?? cs?.subjectId ?? '',
          mark: mark,
          isNew: newlyArrivedAssessmentIds.contains(asm.id),
          sequenceOrder: seqById[asm.sequenceId]?.order,
        ),
      );
    }

    items.sort((a, b) {
      final byDate = b.assessment.date.compareTo(a.assessment.date);
      if (byDate != 0) return byDate;
      return b.assessment.title.compareTo(a.assessment.title);
    });
    return items;
  }

  /// Groups submitted assessments and live marks by subject (rolling up composite
  /// component subjects under their parent subject when configured).
  List<SubjectMarksGroup> subjectMarksGroups({String? sequenceId}) {
    if (markVisibility != MarkVisibility.onSubmit) return const [];

    final subjById = {for (final s in subjects) s.id: s};
    final seqById = {
      for (final s in activeYear?.sequences ?? const <SequenceConfig>[]) s.id: s,
    };
    final countedTypes =
        school?.settings.countedTypes ?? const [AssessmentType.test, AssessmentType.exam];

    final filteredAssessments = sequenceId == null || sequenceId.isEmpty
        ? submittedAssessments
        : submittedAssessments.where((a) => a.sequenceId == sequenceId).toList();

    final assessmentsByCsId = <String, List<Assessment>>{};
    for (final a in filteredAssessments) {
      assessmentsByCsId.putIfAbsent(a.classSubjectId, () => []).add(a);
    }

    // Build parent/standalone grouping matching admin's composite subject model.
    final childComponentsByParent = <String, List<ClassSubject>>{};
    final standaloneList = <ClassSubject>[];
    final parentIdsWithChildren = <String>{};

    for (final cs in classSubjects) {
      final subj = subjById[cs.subjectId];
      if (subj?.parentSubjectId != null && subj!.parentSubjectId!.isNotEmpty) {
        parentIdsWithChildren.add(subj.parentSubjectId!);
        childComponentsByParent
            .putIfAbsent(subj.parentSubjectId!, () => [])
            .add(cs);
      }
    }
    for (final cs in classSubjects) {
      final subj = subjById[cs.subjectId];
      final isComponent =
          subj?.parentSubjectId != null && subj!.parentSubjectId!.isNotEmpty;
      if (!isComponent && !parentIdsWithChildren.contains(cs.subjectId)) {
        standaloneList.add(cs);
      }
    }

    final groups = <SubjectMarksGroup>[];

    double? computeMean(List<SubjectAssessmentMarkRow> rows) {
      final countedScores = <double>[];
      final allScores = <double>[];
      for (final r in rows) {
        final m = r.mark;
        if (m == null || m.absent || m.score == null) continue;
        allScores.add(m.score!);
        if (countedTypes.contains(r.assessment.type)) {
          countedScores.add(m.score!);
        }
      }
      final target = countedScores.isNotEmpty ? countedScores : allScores;
      if (target.isEmpty) return null;
      final sum = target.fold<double>(0, (acc, v) => acc + v);
      return sum / target.length;
    }

    // 1. Standalone subjects
    for (final cs in standaloneList) {
      final subj = subjById[cs.subjectId];
      if (subj == null) continue;
      final asms = [...(assessmentsByCsId[cs.id] ?? const <Assessment>[])]
        ..sort((a, b) => b.date.compareTo(a.date));
      final rows = asms
          .map(
            (a) => SubjectAssessmentMarkRow(
              assessment: a,
              mark: marksByAssessmentId[a.id],
              isNew: newlyArrivedAssessmentIds.contains(a.id),
            ),
          )
          .toList(growable: false);

      final seqLabels = asms
          .map((a) {
            final ord = seqById[a.sequenceId]?.order;
            return ord != null ? 'Sequence $ord' : a.sequenceId;
          })
          .toSet()
          .toList();

      groups.add(
        SubjectMarksGroup(
          subject: subj,
          coefficient: cs.coefficient,
          rows: rows,
          displayAverage: computeMean(rows),
          hasNewMark: rows.any((r) => r.isNew),
          sequenceLabels: seqLabels,
        ),
      );
    }

    // 2. Composite parent subjects (equal-weight average of components that have a mark)
    for (final entry in childComponentsByParent.entries) {
      final parentSubj = subjById[entry.key];
      if (parentSubj == null) continue;
      final parentCs =
          classSubjects.where((cs) => cs.subjectId == parentSubj.id).firstOrNull;
      final compRows = <SubjectAssessmentMarkRow>[];
      final compAverages = <double>[];
      final seqLabelSet = <String>{};

      for (final compCs in entry.value) {
        final compSubj = subjById[compCs.subjectId];
        final asms = [...(assessmentsByCsId[compCs.id] ?? const <Assessment>[])]
          ..sort((a, b) => b.date.compareTo(a.date));
        final rowsForComp = asms
            .map(
              (a) => SubjectAssessmentMarkRow(
                assessment: a,
                mark: marksByAssessmentId[a.id],
                isNew: newlyArrivedAssessmentIds.contains(a.id),
                componentSubjectName: compSubj?.name,
              ),
            )
            .toList(growable: false);
        compRows.addAll(rowsForComp);
        final compAvg = computeMean(rowsForComp);
        if (compAvg != null) compAverages.add(compAvg);
        for (final a in asms) {
          final ord = seqById[a.sequenceId]?.order;
          seqLabelSet.add(ord != null ? 'Sequence $ord' : a.sequenceId);
        }
      }

      compRows.sort((a, b) => b.assessment.date.compareTo(a.assessment.date));
      final compositeAvg = compAverages.isEmpty
          ? null
          : compAverages.fold<double>(0, (acc, v) => acc + v) /
              compAverages.length;

      groups.add(
        SubjectMarksGroup(
          subject: parentSubj,
          coefficient: parentCs?.coefficient ?? entry.value.first.coefficient,
          rows: compRows,
          displayAverage: compositeAvg,
          hasNewMark: compRows.any((r) => r.isNew),
          sequenceLabels: seqLabelSet.toList(),
        ),
      );
    }

    groups.sort((a, b) {
      // Subjects with marks appear first, then alphabetical
      final aHas = a.rows.isNotEmpty ? 0 : 1;
      final bHas = b.rows.isNotEmpty ? 0 : 1;
      if (aHas != bHas) return aHas.compareTo(bHas);
      return a.subject.name.compareTo(b.subject.name);
    });
    return groups;
  }

  /// Latest published report card (strictly frozen snapshot, never drafts/superseded).
  ReportCard? get latestPublishedReportCard {
    if (publishedReportCards.isEmpty) return null;
    final sorted = [...publishedReportCards]..sort((a, b) {
        final aTime = a.publishedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bTime = b.publishedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final byTime = bTime.compareTo(aTime);
        if (byTime != 0) return byTime;
        return b.version.compareTo(a.version);
      });
    return sorted.first;
  }
}

class ParentService {
  ParentService(this._firestore, this._ref);

  final FirebaseFirestore _firestore;
  final Ref _ref;

  /// Streams a parent or student's school-level metadata and ONLY their own
  /// linked student records (single-doc fetches; never lists all students or teachers).
  Stream<ParentSchoolWorkspace> watchParentSchoolWorkspace({
    required String schoolId,
    required String uid,
    required String role,
  }) {
    final controller = StreamController<ParentSchoolWorkspace>();

    School? school;
    SchoolMember? member;
    var years = const <AcademicYear>[];
    var levels = const <SchoolLevel>[];
    var classes = const <SchoolClass>[];
    var subjects = const <Subject>[];
    var classSubjects = const <ClassSubject>[];
    var linkRequests = const <LinkRequest>[];

    final childrenById = <String, Student>{};
    final childSubs = <String, StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>>{};
    final pendingFlags = <String, bool>{};
    final readyKeys = <String>{};
    final expectedKeys = <String>{
      'school',
      'member',
      'years',
      'levels',
      'classes',
      'subjects',
      'classSubjects',
      if (role == 'parent') 'linkRequests',
    };

    void emit(String key, bool hasPending) {
      if (controller.isClosed) return;
      readyKeys.add(key);
      pendingFlags[key] = hasPending;
      final anyPending = pendingFlags.values.any((v) => v);
      Future.microtask(() {
        try {
          _ref.read(streamHasPendingWritesProvider.notifier).state = anyPending;
        } catch (_) {}
      });

      if (readyKeys.length >= expectedKeys.length) {
        final childList = childrenById.values.toList()
          ..sort((a, b) => '${a.lastName} ${a.firstName}'
              .toLowerCase()
              .compareTo('${b.lastName} ${b.firstName}'.toLowerCase()));
        controller.add(
          ParentSchoolWorkspace(
            school: school,
            member: member,
            years: years,
            levels: levels,
            classes: classes,
            subjects: subjects,
            classSubjects: classSubjects,
            children: childList,
            linkRequests: linkRequests,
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

    void syncChildSubscriptions(List<String> allowedIds) {
      final wanted = allowedIds.where((id) => id.isNotEmpty).toSet();

      // Remove stale child listeners (e.g. if a guardian link was revoked)
      final toRemove = childSubs.keys.where((id) => !wanted.contains(id)).toList();
      for (final id in toRemove) {
        childSubs.remove(id)?.cancel();
        childrenById.remove(id);
        pendingFlags.remove('child:$id');
      }

      // Attach strictly scoped single-doc student listeners for each allowed childId
      for (final childId in wanted) {
        if (childSubs.containsKey(childId)) continue;
        childSubs[childId] = schoolRef
            .collection('students')
            .doc(childId)
            .snapshots(includeMetadataChanges: true)
            .listen(
          (snap) {
            if (snap.exists) {
              childrenById[childId] = Student.fromFirestore(snap);
            } else {
              childrenById.remove(childId);
            }
            emit('child:$childId', snap.metadata.hasPendingWrites);
          },
          onError: (_) {
            // Gracefully drop if access revoked without crashing parent workspace
            childrenById.remove(childId);
            emit('child:$childId', false);
          },
        );
      }
    }

    final subs = <StreamSubscription<dynamic>>[
      schoolRef.snapshots(includeMetadataChanges: true).listen(
        (snap) {
          school = snap.exists ? School.fromFirestore(snap) : null;
          emit('school', snap.metadata.hasPendingWrites);
        },
        onError: onErr,
      ),
      schoolRef
          .collection('members')
          .doc(uid)
          .snapshots(includeMetadataChanges: true)
          .listen(
        (snap) {
          member = snap.exists ? SchoolMember.fromFirestore(snap) : null;
          final allowedIds = <String>[
            if (member?.role == MemberRole.parent) ...?member?.children,
            if (member?.role == MemberRole.student &&
                member?.studentId != null &&
                member!.studentId!.isNotEmpty)
              member!.studentId!,
          ];
          syncChildSubscriptions(allowedIds);
          emit('member', snap.metadata.hasPendingWrites);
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
    ];

    if (role == 'parent') {
      subs.add(
        schoolRef
            .collection('linkRequests')
            .where('parentUid', isEqualTo: uid)
            .snapshots(includeMetadataChanges: true)
            .listen(
          (snap) {
            final list = snap.docs.map(LinkRequest.fromFirestore).toList()
              ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
            linkRequests = list;
            emit('linkRequests', snap.metadata.hasPendingWrites);
          },
          onError: (_) {
            linkRequests = const [];
            emit('linkRequests', false);
          },
        ),
      );
    }

    controller.onCancel = () async {
      for (final sub in subs) {
        await sub.cancel();
      }
      for (final sub in childSubs.values) {
        await sub.cancel();
      }
      childSubs.clear();
    };

    return controller.stream;
  }

  /// Streams live marks (submitted + onSubmit only), attendance history, and
  /// published-only report cards for a single authorized student.
  Stream<ChildProgressData> watchChildProgress({
    required String schoolId,
    required Student student,
    required ParentSchoolWorkspace workspace,
  }) {
    final controller = StreamController<ChildProgressData>();
    final schoolRef = _firestore.collection('schools').doc(schoolId);
    final school = workspace.school;
    final schoolClass = workspace.classById(student.classId);
    final classSubjects = workspace.classSubjectsForClass(student.classId);
    final classSubjectIds = classSubjects.map((cs) => cs.id).toSet();
    final subjectsById = {for (final s in workspace.subjects) s.id: s};
    final markVisibility =
        school?.settings.markVisibility ?? MarkVisibility.onSubmit;

    var submittedAssessments = const <Assessment>[];
    var attendanceSessions = const <AttendanceSession>[];
    var publishedReportCards = const <ReportCard>[];

    final marksByAssessmentId = <String, Mark?>{};
    final recordsBySessionId = <String, AttendanceRecord?>{};
    final newlyArrivedAssessmentIds = <String>{};
    var initialAssessmentsSeen = false;

    final markSubs = <String, StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>>{};
    final recordSubs =
        <String, StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>>{};

    final readyKeys = <String>{};
    final pendingFlags = <String, bool>{};

    void emit(String key, bool hasPending) {
      if (controller.isClosed) return;
      readyKeys.add(key);
      pendingFlags[key] = hasPending;

      if (readyKeys.contains('assessments') &&
          readyKeys.contains('attendance') &&
          readyKeys.contains('reportCards')) {
        final entries = <ChildAttendanceEntry>[];
        for (final session in attendanceSessions) {
          final rec = recordsBySessionId[session.id];
          if (rec == null) continue;
          final subjName = session.subjectId != null
              ? subjectsById[session.subjectId!]?.name
              : null;
          entries.add(
            ChildAttendanceEntry(
              session: session,
              record: rec,
              subjectName: subjName,
            ),
          );
        }
        entries.sort((a, b) => b.session.date.compareTo(a.session.date));

        controller.add(
          ChildProgressData(
            student: student,
            school: school,
            schoolClass: schoolClass,
            activeYear: workspace.activeYear,
            subjects: workspace.subjects,
            classSubjects: classSubjects,
            submittedAssessments: submittedAssessments,
            marksByAssessmentId: Map<String, Mark?>.unmodifiable(marksByAssessmentId),
            attendanceEntries: entries,
            publishedReportCards: publishedReportCards,
            newlyArrivedAssessmentIds:
                Set<String>.unmodifiable(newlyArrivedAssessmentIds),
            hasPendingWrites: pendingFlags.values.any((v) => v),
          ),
        );
      }
    }

    void syncMarkListeners(List<Assessment> assessments) {
      if (markVisibility != MarkVisibility.onSubmit) {
        for (final sub in markSubs.values) {
          sub.cancel();
        }
        markSubs.clear();
        marksByAssessmentId.clear();
        return;
      }

      final wantedIds = assessments.map((a) => a.id).toSet();
      final staleIds = markSubs.keys.where((id) => !wantedIds.contains(id)).toList();
      for (final id in staleIds) {
        markSubs.remove(id)?.cancel();
        marksByAssessmentId.remove(id);
      }

      for (final asm in assessments) {
        if (markSubs.containsKey(asm.id)) continue;
        if (initialAssessmentsSeen) {
          newlyArrivedAssessmentIds.add(asm.id);
        }
        markSubs[asm.id] = schoolRef
            .collection('assessments')
            .doc(asm.id)
            .collection('marks')
            .doc(student.id)
            .snapshots(includeMetadataChanges: true)
            .listen(
          (snap) {
            marksByAssessmentId[asm.id] =
                snap.exists ? Mark.fromFirestore(snap) : null;
            emit('mark:${asm.id}', snap.metadata.hasPendingWrites);
          },
          onError: (_) {
            // Gracefully handle transient permission-denied if admin unlocks assessment
            marksByAssessmentId.remove(asm.id);
            emit('mark:${asm.id}', false);
          },
        );
      }
      initialAssessmentsSeen = true;
    }

    void syncAttendanceRecordListeners(List<AttendanceSession> sessions) {
      final wantedIds = sessions.map((s) => s.id).toSet();
      final staleIds =
          recordSubs.keys.where((id) => !wantedIds.contains(id)).toList();
      for (final id in staleIds) {
        recordSubs.remove(id)?.cancel();
        recordsBySessionId.remove(id);
      }

      for (final session in sessions) {
        if (recordSubs.containsKey(session.id)) continue;
        recordSubs[session.id] = schoolRef
            .collection('attendanceSessions')
            .doc(session.id)
            .collection('records')
            .doc(student.id)
            .snapshots(includeMetadataChanges: true)
            .listen(
          (snap) {
            recordsBySessionId[session.id] =
                snap.exists ? AttendanceRecord.fromFirestore(snap) : null;
            emit('att:${session.id}', snap.metadata.hasPendingWrites);
          },
          onError: (_) {
            recordsBySessionId.remove(session.id);
            emit('att:${session.id}', false);
          },
        );
      }
    }

    void onErr(Object err, StackTrace st) {
      if (!controller.isClosed) {
        controller.addError(err, st);
      }
    }

    final subs = <StreamSubscription<dynamic>>[
      // 1. Submitted assessments only (filtered to child's class-subjects)
      schoolRef
          .collection('assessments')
          .where('status', isEqualTo: AssessmentStatus.submitted.value)
          .snapshots(includeMetadataChanges: true)
          .listen(
        (snap) {
          final relevant = snap.docs
              .map(Assessment.fromFirestore)
              .where((a) => classSubjectIds.contains(a.classSubjectId))
              .toList()
            ..sort((a, b) => b.date.compareTo(a.date));
          submittedAssessments = relevant;
          syncMarkListeners(relevant);
          emit('assessments', snap.metadata.hasPendingWrites);
        },
        onError: onErr,
      ),

      // 2. Attendance sessions for this child's class (records fetched per childId only)
      schoolRef
          .collection('attendanceSessions')
          .where('classId', isEqualTo: student.classId)
          .snapshots(includeMetadataChanges: true)
          .listen(
        (snap) {
          final sessions = snap.docs
              .map(AttendanceSession.fromFirestore)
              .toList()
            ..sort((a, b) => b.date.compareTo(a.date));
          attendanceSessions = sessions;
          syncAttendanceRecordListeners(sessions);
          emit('attendance', snap.metadata.hasPendingWrites);
        },
        onError: onErr,
      ),

      // 3. Report cards strictly filtered to (studentId == child.id AND status == 'published')
      schoolRef
          .collection('reportCards')
          .where('studentId', isEqualTo: student.id)
          .where('status', isEqualTo: ReportCardStatus.published.value)
          .snapshots(includeMetadataChanges: true)
          .listen(
        (snap) {
          publishedReportCards = snap.docs
              .map(ReportCard.fromFirestore)
              .where((rc) => rc.status == ReportCardStatus.published)
              .toList(growable: false);
          emit('reportCards', snap.metadata.hasPendingWrites);
        },
        onError: onErr,
      ),
    ];

    controller.onCancel = () async {
      for (final sub in subs) {
        await sub.cancel();
      }
      for (final sub in markSubs.values) {
        await sub.cancel();
      }
      for (final sub in recordSubs.values) {
        await sub.cancel();
      }
      markSubs.clear();
      recordSubs.clear();
    };

    return controller.stream;
  }
}

final parentServiceProvider = Provider<ParentService>((ref) {
  return ParentService(FirebaseFirestore.instance, ref);
});

final parentSchoolWorkspaceProvider =
    StreamProvider<ParentSchoolWorkspace?>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  final activeSchool = ref.watch(activeSchoolProvider);
  if (user == null || activeSchool == null) {
    return Stream.value(null);
  }
  if (activeSchool.role != 'parent' && activeSchool.role != 'student') {
    return Stream.value(null);
  }
  return ref.watch(parentServiceProvider).watchParentSchoolWorkspace(
        schoolId: activeSchool.schoolId,
        uid: user.uid,
        role: activeSchool.role,
      );
});

/// Currently selected child ID within the active school.
final selectedChildIdProvider = StateProvider<String?>((ref) => null);

/// Optional one-shot navigation target (e.g., from P01 'View marks' button).
final parentRequestedNavProvider =
    StateProvider<({int shellTab, int childSubTab})?>((ref) => null);

/// Resolves the active child safely against the current school's authorized children list.
final activeChildProvider = Provider<Student?>((ref) {
  final workspace = ref.watch(parentSchoolWorkspaceProvider).valueOrNull;
  if (workspace == null || workspace.children.isEmpty) return null;
  final selectedId = ref.watch(selectedChildIdProvider);
  if (selectedId != null) {
    for (final child in workspace.children) {
      if (child.id == selectedId) return child;
    }
  }
  return workspace.children.first;
});

/// Live progress stream for a specific authorized student in the active school.
final childProgressProvider =
    StreamProvider.family<ChildProgressData?, String>((ref, studentId) {
  final activeSchool = ref.watch(activeSchoolProvider);
  final workspace = ref.watch(parentSchoolWorkspaceProvider).valueOrNull;
  if (activeSchool == null || workspace == null) {
    return Stream.value(null);
  }
  final student =
      workspace.children.where((c) => c.id == studentId).firstOrNull;
  if (student == null) {
    return Stream.value(null);
  }
  return ref.watch(parentServiceProvider).watchChildProgress(
        schoolId: activeSchool.schoolId,
        student: student,
        workspace: workspace,
      );
});
