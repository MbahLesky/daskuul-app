import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:daskuul_app/models/models.dart';

void main() {
  test('School parses sections, settings, and serializes back cleanly', () {
    final createdAt = DateTime.utc(2026, 9, 1);
    final school = School.fromMap('demo-sec', {
      'name': 'Demo Secondary School, Bamenda',
      'status': 'active',
      'createdAt': Timestamp.fromDate(createdAt),
      'sections': [
        {'type': 'secondary', 'teachingModel': 'subjectTeacher'},
      ],
      'settings': {
        'attendanceMode': 'required',
        'markVisibility': 'onSubmit',
        'showRank': true,
        'countedTypes': ['test', 'exam'],
      },
    });

    expect(school.status, SchoolStatus.active);
    expect(school.sections.single.teachingModel, TeachingModel.subjectTeacher);
    expect(school.settings.countedTypes, [AssessmentType.test, AssessmentType.exam]);
    expect(school.toFirestore()['name'], 'Demo Secondary School, Bamenda');
  });

  test('Mark distinguishes zero score from absent', () {
    final zero = Mark.fromMap('s1', {
      'score': 0,
      'absent': false,
      'enteredBy': 'u-teacher',
      'teacherOfRecord': 't1',
      'source': 'teacher',
    });
    expect(zero.score, 0.0);
    expect(zero.absent, isFalse);

    final absent = Mark.fromMap('s2', {
      'score': 15,
      'absent': true,
      'enteredBy': 'u-admin',
      'teacherOfRecord': 't1',
      'source': 'admin',
      'reason': 'Illness',
    });
    expect(absent.score, isNull);
    expect(absent.absent, isTrue);
    expect(absent.source, MarkSource.admin);
    expect(absent.toFirestore()['score'], isNull);
  });

  test('ReportCard and AuditLogEntry round-trip cleanly', () {
    final card = ReportCard.fromMap('rc1', {
      'studentId': 's1',
      'period': {'type': 'sequence', 'id': 'seq1'},
      'version': 1,
      'status': 'published',
      'snapshot': {
        'schoolName': 'Demo Secondary School, Bamenda',
        'academicYearLabel': '2026/2027',
        'studentName': 'Bih Mercy',
        'className': 'Form 4A',
        'periodLabel': 'Term 1, Sequence 1',
        'subjects': [
          {
            'subjectId': 'math',
            'subjectName': 'Mathematics',
            'mark': 15,
            'coefficient': 3,
            'weighted': 45,
            'remark': 'Very Good',
          },
        ],
        'average': 12.43,
        'classAverage': 11.52,
        'rank': 2,
        'classSize': 12,
        'showRank': true,
        'remark': 'Good',
      },
      'publishedAt': Timestamp.fromDate(DateTime.utc(2026, 12, 15)),
      'publishedBy': 'u-admin',
    });

    expect(card.status, ReportCardStatus.published);
    expect(card.snapshot.subjects.single.mark, 15.0);
    expect(card.snapshot.average, 12.43);

    final log = AuditLogEntry.fromMap('log1', {
      'actorUid': 'u-admin',
      'actorRole': 'schoolAdmin',
      'action': 'reportCard.publish',
      'entityPath': 'schools/demo-sec/reportCards/rc1',
      'before': {'status': 'draft'},
      'after': {'status': 'published'},
      'createdAt': Timestamp.fromDate(DateTime.utc(2026, 12, 15)),
    });
    expect(log.actorUid, 'u-admin');
    expect(log.toFirestore()['action'], 'reportCard.publish');
  });
}
