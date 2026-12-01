enum SectionType {
  nursery('nursery'),
  primary('primary'),
  secondary('secondary'),
  highSchool('highSchool');

  const SectionType(this.value);
  final String value;

  static SectionType fromValue(Object? raw) {
    return SectionType.values.firstWhere(
      (e) => e.value == raw,
      orElse: () => SectionType.secondary,
    );
  }
}

enum TeachingModel {
  classTeacher('classTeacher'),
  subjectTeacher('subjectTeacher');

  const TeachingModel(this.value);
  final String value;

  static TeachingModel fromValue(Object? raw) {
    return TeachingModel.values.firstWhere(
      (e) => e.value == raw,
      orElse: () => TeachingModel.subjectTeacher,
    );
  }
}

enum SchoolStatus {
  pending('pending'),
  active('active'),
  suspended('suspended');

  const SchoolStatus(this.value);
  final String value;

  static SchoolStatus fromValue(Object? raw) {
    return SchoolStatus.values.firstWhere(
      (e) => e.value == raw,
      orElse: () => SchoolStatus.pending,
    );
  }
}

enum AttendanceMode {
  off('off'),
  optional('optional'),
  required('required');

  const AttendanceMode(this.value);
  final String value;

  static AttendanceMode fromValue(Object? raw) {
    return AttendanceMode.values.firstWhere(
      (e) => e.value == raw,
      orElse: () => AttendanceMode.optional,
    );
  }
}

enum MarkVisibility {
  onSubmit('onSubmit'),
  onPublish('onPublish');

  const MarkVisibility(this.value);
  final String value;

  static MarkVisibility fromValue(Object? raw) {
    return MarkVisibility.values.firstWhere(
      (e) => e.value == raw,
      orElse: () => MarkVisibility.onSubmit,
    );
  }
}

enum AssessmentType {
  quiz('quiz'),
  test('test'),
  exam('exam');

  const AssessmentType(this.value);
  final String value;

  static AssessmentType fromValue(Object? raw) {
    return AssessmentType.values.firstWhere(
      (e) => e.value == raw,
      orElse: () => AssessmentType.test,
    );
  }
}

enum MemberRole {
  schoolAdmin('schoolAdmin'),
  teacher('teacher'),
  parent('parent'),
  student('student');

  const MemberRole(this.value);
  final String value;

  static MemberRole fromValue(Object? raw) {
    return MemberRole.values.firstWhere(
      (e) => e.value == raw,
      orElse: () => MemberRole.parent,
    );
  }
}

enum MemberStatus {
  active('active'),
  invited('invited'),
  revoked('revoked');

  const MemberStatus(this.value);
  final String value;

  static MemberStatus fromValue(Object? raw) {
    return MemberStatus.values.firstWhere(
      (e) => e.value == raw,
      orElse: () => MemberStatus.active,
    );
  }
}

enum YearStatus {
  active('active'),
  archived('archived');

  const YearStatus(this.value);
  final String value;

  static YearStatus fromValue(Object? raw) {
    return YearStatus.values.firstWhere(
      (e) => e.value == raw,
      orElse: () => YearStatus.active,
    );
  }
}

enum StudentStatus {
  active('active'),
  inactive('inactive'),
  transferred('transferred');

  const StudentStatus(this.value);
  final String value;

  static StudentStatus fromValue(Object? raw) {
    return StudentStatus.values.firstWhere(
      (e) => e.value == raw,
      orElse: () => StudentStatus.active,
    );
  }
}

enum TeacherStatus {
  active('active'),
  inactive('inactive');

  const TeacherStatus(this.value);
  final String value;

  static TeacherStatus fromValue(Object? raw) {
    return TeacherStatus.values.firstWhere(
      (e) => e.value == raw,
      orElse: () => TeacherStatus.active,
    );
  }
}

enum GuardianLinkStatus {
  active('active'),
  revoked('revoked');

  const GuardianLinkStatus(this.value);
  final String value;

  static GuardianLinkStatus fromValue(Object? raw) {
    return GuardianLinkStatus.values.firstWhere(
      (e) => e.value == raw,
      orElse: () => GuardianLinkStatus.active,
    );
  }
}

enum LinkRequestStatus {
  pending('pending'),
  approved('approved'),
  rejected('rejected');

  const LinkRequestStatus(this.value);
  final String value;

  static LinkRequestStatus fromValue(Object? raw) {
    return LinkRequestStatus.values.firstWhere(
      (e) => e.value == raw,
      orElse: () => LinkRequestStatus.pending,
    );
  }
}

enum AttendanceSessionStatus {
  open('open'),
  submitted('submitted');

  const AttendanceSessionStatus(this.value);
  final String value;

  static AttendanceSessionStatus fromValue(Object? raw) {
    return AttendanceSessionStatus.values.firstWhere(
      (e) => e.value == raw,
      orElse: () => AttendanceSessionStatus.open,
    );
  }
}

enum AttendanceStatus {
  present('present'),
  absent('absent'),
  late('late'),
  excused('excused');

  const AttendanceStatus(this.value);
  final String value;

  static AttendanceStatus fromValue(Object? raw) {
    return AttendanceStatus.values.firstWhere(
      (e) => e.value == raw,
      orElse: () => AttendanceStatus.present,
    );
  }
}

enum AssessmentStatus {
  draft('draft'),
  submitted('submitted'),
  unlocked('unlocked');

  const AssessmentStatus(this.value);
  final String value;

  static AssessmentStatus fromValue(Object? raw) {
    return AssessmentStatus.values.firstWhere(
      (e) => e.value == raw,
      orElse: () => AssessmentStatus.draft,
    );
  }
}

enum MarkSource {
  teacher('teacher'),
  admin('admin');

  const MarkSource(this.value);
  final String value;

  static MarkSource fromValue(Object? raw) {
    return MarkSource.values.firstWhere(
      (e) => e.value == raw,
      orElse: () => MarkSource.teacher,
    );
  }
}

enum ReportCardPeriodType {
  sequence('sequence'),
  term('term'),
  annual('annual');

  const ReportCardPeriodType(this.value);
  final String value;

  static ReportCardPeriodType fromValue(Object? raw) {
    return ReportCardPeriodType.values.firstWhere(
      (e) => e.value == raw,
      orElse: () => ReportCardPeriodType.sequence,
    );
  }
}

enum ReportCardStatus {
  draft('draft'),
  published('published'),
  superseded('superseded');

  const ReportCardStatus(this.value);
  final String value;

  static ReportCardStatus fromValue(Object? raw) {
    return ReportCardStatus.values.firstWhere(
      (e) => e.value == raw,
      orElse: () => ReportCardStatus.draft,
    );
  }
}
