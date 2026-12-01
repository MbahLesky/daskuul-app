import 'package:cloud_firestore/cloud_firestore.dart';

import 'enums.dart';
import 'user_and_school.dart';

class AttendanceSession {
  const AttendanceSession({
    required this.id,
    required this.classId,
    this.subjectId,
    required this.date,
    required this.startedBy,
    this.topic,
    required this.status,
  });

  final String id;
  final String classId;
  final String? subjectId;
  final String date;
  final String startedBy;
  final String? topic;
  final AttendanceSessionStatus status;

  factory AttendanceSession.fromMap(String id, Map<String, dynamic> data) {
    return AttendanceSession(
      id: id,
      classId: data['classId'] is String ? data['classId'] as String : '',
      subjectId: data['subjectId'] is String ? data['subjectId'] as String : null,
      date: data['date'] is String ? data['date'] as String : '',
      startedBy: data['startedBy'] is String ? data['startedBy'] as String : '',
      topic: data['topic'] is String ? data['topic'] as String : null,
      status: AttendanceSessionStatus.fromValue(data['status']),
    );
  }

  factory AttendanceSession.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    return AttendanceSession.fromMap(doc.id, doc.data() ?? const {});
  }

  Map<String, dynamic> toFirestore() {
    return {
      'classId': classId,
      if (subjectId != null) 'subjectId': subjectId,
      'date': date,
      'startedBy': startedBy,
      if (topic != null) 'topic': topic,
      'status': status.value,
    };
  }
}

class AttendanceRecord {
  const AttendanceRecord({
    required this.studentId,
    required this.status,
  });

  final String studentId;
  final AttendanceStatus status;

  factory AttendanceRecord.fromMap(String studentId, Map<String, dynamic> data) {
    return AttendanceRecord(
      studentId: studentId,
      status: AttendanceStatus.fromValue(data['status']),
    );
  }

  factory AttendanceRecord.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    return AttendanceRecord.fromMap(doc.id, doc.data() ?? const {});
  }

  Map<String, dynamic> toFirestore() {
    return {
      'status': status.value,
    };
  }
}

class Assessment {
  const Assessment({
    required this.id,
    required this.classSubjectId,
    required this.sequenceId,
    required this.type,
    required this.title,
    required this.date,
    required this.status,
  });

  final String id;
  final String classSubjectId;
  final String sequenceId;
  final AssessmentType type;
  final String title;
  final String date;
  final AssessmentStatus status;

  factory Assessment.fromMap(String id, Map<String, dynamic> data) {
    return Assessment(
      id: id,
      classSubjectId: data['classSubjectId'] is String
          ? data['classSubjectId'] as String
          : '',
      sequenceId:
          data['sequenceId'] is String ? data['sequenceId'] as String : '',
      type: AssessmentType.fromValue(data['type']),
      title: data['title'] is String ? data['title'] as String : '',
      date: data['date'] is String ? data['date'] as String : '',
      status: AssessmentStatus.fromValue(data['status']),
    );
  }

  factory Assessment.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    return Assessment.fromMap(doc.id, doc.data() ?? const {});
  }

  Map<String, dynamic> toFirestore() {
    return {
      'classSubjectId': classSubjectId,
      'sequenceId': sequenceId,
      'type': type.value,
      'title': title,
      'date': date,
      'status': status.value,
    };
  }
}

class Mark {
  const Mark({
    required this.studentId,
    required this.score,
    required this.absent,
    required this.enteredBy,
    required this.teacherOfRecord,
    required this.source,
    this.reason,
  });

  final String studentId;
  final double? score;
  final bool absent;
  final String enteredBy;
  final String teacherOfRecord;
  final MarkSource source;
  final String? reason;

  factory Mark.fromMap(String studentId, Map<String, dynamic> data) {
    final isAbsent = data['absent'] == true;
    final rawScore = data['score'];
    return Mark(
      studentId: studentId,
      score: isAbsent
          ? null
          : (rawScore is num ? rawScore.toDouble() : null),
      absent: isAbsent,
      enteredBy: data['enteredBy'] is String ? data['enteredBy'] as String : '',
      teacherOfRecord: data['teacherOfRecord'] is String
          ? data['teacherOfRecord'] as String
          : '',
      source: MarkSource.fromValue(data['source']),
      reason: data['reason'] is String ? data['reason'] as String : null,
    );
  }

  factory Mark.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    return Mark.fromMap(doc.id, doc.data() ?? const {});
  }

  Map<String, dynamic> toFirestore() {
    return {
      'score': absent ? null : score,
      'absent': absent,
      'enteredBy': enteredBy,
      'teacherOfRecord': teacherOfRecord,
      'source': source.value,
      if (reason != null && reason!.isNotEmpty) 'reason': reason,
    };
  }
}

class ReportCardPeriod {
  const ReportCardPeriod({
    required this.type,
    required this.id,
  });

  final ReportCardPeriodType type;
  final String id;

  factory ReportCardPeriod.fromMap(Map<String, dynamic> data) {
    return ReportCardPeriod(
      type: ReportCardPeriodType.fromValue(data['type']),
      id: data['id'] is String ? data['id'] as String : '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'type': type.value,
      'id': id,
    };
  }
}

class ReportCardSubjectSnapshot {
  const ReportCardSubjectSnapshot({
    required this.subjectId,
    required this.subjectName,
    required this.mark,
    required this.coefficient,
    required this.weighted,
    required this.remark,
  });

  final String subjectId;
  final String subjectName;
  final double? mark;
  final double coefficient;
  final double? weighted;
  final String? remark;

  factory ReportCardSubjectSnapshot.fromMap(Map<String, dynamic> data) {
    return ReportCardSubjectSnapshot(
      subjectId: data['subjectId'] is String ? data['subjectId'] as String : '',
      subjectName:
          data['subjectName'] is String ? data['subjectName'] as String : '',
      mark: data['mark'] is num ? (data['mark'] as num).toDouble() : null,
      coefficient:
          data['coefficient'] is num ? (data['coefficient'] as num).toDouble() : 1.0,
      weighted:
          data['weighted'] is num ? (data['weighted'] as num).toDouble() : null,
      remark: data['remark'] is String ? data['remark'] as String : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'subjectId': subjectId,
      'subjectName': subjectName,
      'mark': mark,
      'coefficient': coefficient,
      'weighted': weighted,
      'remark': remark,
    };
  }
}

class ReportCardSnapshot {
  const ReportCardSnapshot({
    required this.schoolName,
    required this.academicYearLabel,
    required this.studentName,
    this.matricule,
    required this.className,
    required this.periodLabel,
    required this.subjects,
    required this.average,
    required this.classAverage,
    required this.rank,
    required this.classSize,
    required this.showRank,
    required this.remark,
    this.teacherComment,
    this.principalComment,
  });

  final String schoolName;
  final String academicYearLabel;
  final String studentName;
  final String? matricule;
  final String className;
  final String periodLabel;
  final List<ReportCardSubjectSnapshot> subjects;
  final double? average;
  final double? classAverage;
  final int? rank;
  final int classSize;
  final bool showRank;
  final String? remark;
  final String? teacherComment;
  final String? principalComment;

  factory ReportCardSnapshot.fromMap(Map<String, dynamic> data) {
    final rawSubjects = data['subjects'];
    final subjects = rawSubjects is List
        ? rawSubjects
            .whereType<Map>()
            .map((e) => ReportCardSubjectSnapshot.fromMap(
                Map<String, dynamic>.from(e)))
            .toList()
        : const <ReportCardSubjectSnapshot>[];

    return ReportCardSnapshot(
      schoolName:
          data['schoolName'] is String ? data['schoolName'] as String : '',
      academicYearLabel: data['academicYearLabel'] is String
          ? data['academicYearLabel'] as String
          : '',
      studentName:
          data['studentName'] is String ? data['studentName'] as String : '',
      matricule: data['matricule'] is String ? data['matricule'] as String : null,
      className: data['className'] is String ? data['className'] as String : '',
      periodLabel:
          data['periodLabel'] is String ? data['periodLabel'] as String : '',
      subjects: subjects,
      average: data['average'] is num ? (data['average'] as num).toDouble() : null,
      classAverage: data['classAverage'] is num
          ? (data['classAverage'] as num).toDouble()
          : null,
      rank: data['rank'] is num ? (data['rank'] as num).toInt() : null,
      classSize: data['classSize'] is num ? (data['classSize'] as num).toInt() : 0,
      showRank: data['showRank'] is bool ? data['showRank'] as bool : true,
      remark: data['remark'] is String ? data['remark'] as String : null,
      teacherComment: data['teacherComment'] is String
          ? data['teacherComment'] as String
          : null,
      principalComment: data['principalComment'] is String
          ? data['principalComment'] as String
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'schoolName': schoolName,
      'academicYearLabel': academicYearLabel,
      'studentName': studentName,
      if (matricule != null) 'matricule': matricule,
      'className': className,
      'periodLabel': periodLabel,
      'subjects': subjects.map((s) => s.toMap()).toList(),
      'average': average,
      'classAverage': classAverage,
      'rank': rank,
      'classSize': classSize,
      'showRank': showRank,
      'remark': remark,
      if (teacherComment != null) 'teacherComment': teacherComment,
      if (principalComment != null) 'principalComment': principalComment,
    };
  }
}

class ReportCard {
  const ReportCard({
    required this.id,
    required this.studentId,
    required this.period,
    required this.version,
    required this.status,
    required this.snapshot,
    this.publishedAt,
    this.publishedBy,
  });

  final String id;
  final String studentId;
  final ReportCardPeriod period;
  final int version;
  final ReportCardStatus status;
  final ReportCardSnapshot snapshot;
  final DateTime? publishedAt;
  final String? publishedBy;

  factory ReportCard.fromMap(String id, Map<String, dynamic> data) {
    final rawPeriod = data['period'];
    final rawSnapshot = data['snapshot'];
    return ReportCard(
      id: id,
      studentId: data['studentId'] is String ? data['studentId'] as String : '',
      period: rawPeriod is Map
          ? ReportCardPeriod.fromMap(Map<String, dynamic>.from(rawPeriod))
          : const ReportCardPeriod(
              type: ReportCardPeriodType.sequence,
              id: '',
            ),
      version: data['version'] is num ? (data['version'] as num).toInt() : 1,
      status: ReportCardStatus.fromValue(data['status']),
      snapshot: rawSnapshot is Map
          ? ReportCardSnapshot.fromMap(Map<String, dynamic>.from(rawSnapshot))
          : const ReportCardSnapshot(
              schoolName: '',
              academicYearLabel: '',
              studentName: '',
              className: '',
              periodLabel: '',
              subjects: [],
              average: null,
              classAverage: null,
              rank: null,
              classSize: 0,
              showRank: true,
              remark: null,
            ),
      publishedAt: parseNullableFirestoreDate(data['publishedAt']),
      publishedBy:
          data['publishedBy'] is String ? data['publishedBy'] as String : null,
    );
  }

  factory ReportCard.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    return ReportCard.fromMap(doc.id, doc.data() ?? const {});
  }

  Map<String, dynamic> toFirestore() {
    return {
      'studentId': studentId,
      'period': period.toMap(),
      'version': version,
      'status': status.value,
      'snapshot': snapshot.toMap(),
      'publishedAt':
          publishedAt != null ? Timestamp.fromDate(publishedAt!) : null,
      'publishedBy': publishedBy,
    };
  }
}

class AuditLogEntry {
  const AuditLogEntry({
    required this.id,
    required this.actorUid,
    required this.actorRole,
    required this.action,
    required this.entityPath,
    this.before,
    this.after,
    this.reason,
    required this.createdAt,
  });

  final String id;
  final String actorUid;
  final String actorRole;
  final String action;
  final String entityPath;
  final Map<String, dynamic>? before;
  final Map<String, dynamic>? after;
  final String? reason;
  final DateTime createdAt;

  factory AuditLogEntry.fromMap(String id, Map<String, dynamic> data) {
    return AuditLogEntry(
      id: id,
      actorUid: data['actorUid'] is String ? data['actorUid'] as String : '',
      actorRole: data['actorRole'] is String ? data['actorRole'] as String : '',
      action: data['action'] is String ? data['action'] as String : '',
      entityPath:
          data['entityPath'] is String ? data['entityPath'] as String : '',
      before: data['before'] is Map
          ? Map<String, dynamic>.from(data['before'] as Map)
          : null,
      after: data['after'] is Map
          ? Map<String, dynamic>.from(data['after'] as Map)
          : null,
      reason: data['reason'] is String ? data['reason'] as String : null,
      createdAt: parseFirestoreDate(data['createdAt']),
    );
  }

  factory AuditLogEntry.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    return AuditLogEntry.fromMap(doc.id, doc.data() ?? const {});
  }

  Map<String, dynamic> toFirestore() {
    return {
      'actorUid': actorUid,
      'actorRole': actorRole,
      'action': action,
      'entityPath': entityPath,
      'before': before,
      'after': after,
      if (reason != null && reason!.isNotEmpty) 'reason': reason,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
