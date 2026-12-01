import 'package:cloud_firestore/cloud_firestore.dart';

import 'enums.dart';

class TermConfig {
  const TermConfig({
    required this.id,
    required this.order,
    required this.startDate,
    required this.endDate,
  });

  final String id;
  final int order;
  final String startDate;
  final String endDate;

  factory TermConfig.fromMap(Map<String, dynamic> data) {
    return TermConfig(
      id: data['id'] is String ? data['id'] as String : '',
      order: data['order'] is num ? (data['order'] as num).toInt() : 1,
      startDate: data['startDate'] is String ? data['startDate'] as String : '',
      endDate: data['endDate'] is String ? data['endDate'] as String : '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'order': order,
      'startDate': startDate,
      'endDate': endDate,
    };
  }
}

class SequenceConfig {
  const SequenceConfig({
    required this.id,
    required this.termId,
    required this.order,
    required this.startDate,
    required this.endDate,
    required this.markDeadline,
    required this.publishDate,
  });

  final String id;
  final String termId;
  final int order;
  final String startDate;
  final String endDate;
  final String markDeadline;
  final String publishDate;

  factory SequenceConfig.fromMap(Map<String, dynamic> data) {
    return SequenceConfig(
      id: data['id'] is String ? data['id'] as String : '',
      termId: data['termId'] is String ? data['termId'] as String : '',
      order: data['order'] is num ? (data['order'] as num).toInt() : 1,
      startDate: data['startDate'] is String ? data['startDate'] as String : '',
      endDate: data['endDate'] is String ? data['endDate'] as String : '',
      markDeadline:
          data['markDeadline'] is String ? data['markDeadline'] as String : '',
      publishDate:
          data['publishDate'] is String ? data['publishDate'] as String : '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'termId': termId,
      'order': order,
      'startDate': startDate,
      'endDate': endDate,
      'markDeadline': markDeadline,
      'publishDate': publishDate,
    };
  }
}

class AcademicYear {
  const AcademicYear({
    required this.id,
    required this.label,
    required this.startDate,
    required this.endDate,
    required this.status,
    required this.terms,
    required this.sequences,
  });

  final String id;
  final String label;
  final String startDate;
  final String endDate;
  final YearStatus status;
  final List<TermConfig> terms;
  final List<SequenceConfig> sequences;

  factory AcademicYear.fromMap(String id, Map<String, dynamic> data) {
    final rawTerms = data['terms'];
    final terms = rawTerms is List
        ? rawTerms
            .whereType<Map>()
            .map((e) => TermConfig.fromMap(Map<String, dynamic>.from(e)))
            .toList()
        : const <TermConfig>[];
    final rawSequences = data['sequences'];
    final sequences = rawSequences is List
        ? rawSequences
            .whereType<Map>()
            .map((e) => SequenceConfig.fromMap(Map<String, dynamic>.from(e)))
            .toList()
        : const <SequenceConfig>[];

    return AcademicYear(
      id: id,
      label: data['label'] is String ? data['label'] as String : '',
      startDate: data['startDate'] is String ? data['startDate'] as String : '',
      endDate: data['endDate'] is String ? data['endDate'] as String : '',
      status: YearStatus.fromValue(data['status']),
      terms: terms,
      sequences: sequences,
    );
  }

  factory AcademicYear.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    return AcademicYear.fromMap(doc.id, doc.data() ?? const {});
  }

  Map<String, dynamic> toFirestore() {
    return {
      'label': label,
      'startDate': startDate,
      'endDate': endDate,
      'status': status.value,
      'terms': terms.map((t) => t.toMap()).toList(),
      'sequences': sequences.map((s) => s.toMap()).toList(),
    };
  }
}

class SchoolLevel {
  const SchoolLevel({
    required this.id,
    required this.sectionType,
    required this.name,
    required this.order,
  });

  final String id;
  final SectionType sectionType;
  final String name;
  final int order;

  factory SchoolLevel.fromMap(String id, Map<String, dynamic> data) {
    return SchoolLevel(
      id: id,
      sectionType: SectionType.fromValue(data['sectionType']),
      name: data['name'] is String ? data['name'] as String : '',
      order: data['order'] is num ? (data['order'] as num).toInt() : 0,
    );
  }

  factory SchoolLevel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    return SchoolLevel.fromMap(doc.id, doc.data() ?? const {});
  }

  Map<String, dynamic> toFirestore() {
    return {
      'sectionType': sectionType.value,
      'name': name,
      'order': order,
    };
  }
}

class SchoolClass {
  const SchoolClass({
    required this.id,
    required this.levelId,
    required this.name,
    this.classTeacherId,
  });

  final String id;
  final String levelId;
  final String name;
  final String? classTeacherId;

  factory SchoolClass.fromMap(String id, Map<String, dynamic> data) {
    return SchoolClass(
      id: id,
      levelId: data['levelId'] is String ? data['levelId'] as String : '',
      name: data['name'] is String ? data['name'] as String : '',
      classTeacherId:
          data['classTeacherId'] is String ? data['classTeacherId'] as String : null,
    );
  }

  factory SchoolClass.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    return SchoolClass.fromMap(doc.id, doc.data() ?? const {});
  }

  Map<String, dynamic> toFirestore() {
    return {
      'levelId': levelId,
      'name': name,
      if (classTeacherId != null) 'classTeacherId': classTeacherId,
    };
  }
}

class Subject {
  const Subject({
    required this.id,
    required this.name,
    this.parentSubjectId,
  });

  final String id;
  final String name;
  final String? parentSubjectId;

  factory Subject.fromMap(String id, Map<String, dynamic> data) {
    return Subject(
      id: id,
      name: data['name'] is String ? data['name'] as String : '',
      parentSubjectId:
          data['parentSubjectId'] is String ? data['parentSubjectId'] as String : null,
    );
  }

  factory Subject.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    return Subject.fromMap(doc.id, doc.data() ?? const {});
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      if (parentSubjectId != null) 'parentSubjectId': parentSubjectId,
    };
  }
}

class ClassSubject {
  const ClassSubject({
    required this.id,
    required this.classId,
    required this.subjectId,
    required this.teacherId,
    this.coefficient = 1,
    required this.yearId,
  });

  final String id;
  final String classId;
  final String subjectId;
  final String teacherId;
  final double coefficient;
  final String yearId;

  factory ClassSubject.fromMap(String id, Map<String, dynamic> data) {
    return ClassSubject(
      id: id,
      classId: data['classId'] is String ? data['classId'] as String : '',
      subjectId: data['subjectId'] is String ? data['subjectId'] as String : '',
      teacherId: data['teacherId'] is String ? data['teacherId'] as String : '',
      coefficient:
          data['coefficient'] is num ? (data['coefficient'] as num).toDouble() : 1.0,
      yearId: data['yearId'] is String ? data['yearId'] as String : '',
    );
  }

  factory ClassSubject.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    return ClassSubject.fromMap(doc.id, doc.data() ?? const {});
  }

  Map<String, dynamic> toFirestore() {
    return {
      'classId': classId,
      'subjectId': subjectId,
      'teacherId': teacherId,
      'coefficient': coefficient,
      'yearId': yearId,
    };
  }
}
