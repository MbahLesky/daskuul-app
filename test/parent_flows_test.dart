import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:daskuul_app/firebase/auth_service.dart';
import 'package:daskuul_app/firebase/membership_service.dart';
import 'package:daskuul_app/firebase/onboarding_service.dart';
import 'package:daskuul_app/firebase/parent_service.dart';
import 'package:daskuul_app/models/models.dart';
import 'package:daskuul_app/screens/child_hub_screen.dart';
import 'package:daskuul_app/screens/children_list_screen.dart';
import 'package:daskuul_app/screens/link_child_screen.dart';
import 'package:daskuul_app/strings/app_strings.dart';
import 'package:daskuul_app/theme/app_theme.dart';
import 'package:daskuul_app/widgets/sync_badge.dart';

const _secMembership = SchoolMembership(
  schoolId: 'demo-secondary',
  schoolName: 'Demo Secondary School, Bamenda',
  schoolStatus: 'active',
  uid: 'parent_1',
  role: 'parent',
  status: 'active',
  children: ['stu_1', 'stu_2'],
);

const _primMembership = SchoolMembership(
  schoolId: 'demo-primary',
  schoolName: 'Demo Primary School, Bamenda',
  schoolStatus: 'active',
  uid: 'parent_1',
  role: 'parent',
  status: 'active',
  children: ['stu_p1'],
);

const _studentMembership = SchoolMembership(
  schoolId: 'demo-secondary',
  schoolName: 'Demo Secondary School, Bamenda',
  schoolStatus: 'active',
  uid: 'stu_uid_1',
  role: 'student',
  status: 'active',
  studentId: 'stu_1',
);

const _year2026 = AcademicYear(
  id: 'yr_2026',
  label: '2026/2027',
  startDate: '2026-09-07',
  endDate: '2027-06-25',
  status: YearStatus.active,
  terms: [
    TermConfig(
      id: 't1',
      order: 1,
      startDate: '2026-09-07',
      endDate: '2026-12-18',
    ),
  ],
  sequences: [
    SequenceConfig(
      id: 'seq_1',
      termId: 't1',
      order: 1,
      startDate: '2026-09-07',
      endDate: '2026-10-23',
      markDeadline: '2026-10-20',
      publishDate: '2026-10-25',
    ),
    SequenceConfig(
      id: 'seq_2',
      termId: 't1',
      order: 2,
      startDate: '2026-10-26',
      endDate: '2026-12-18',
      markDeadline: '2026-12-11',
      publishDate: '2026-12-15',
    ),
  ],
);

const _mercy = Student(
  id: 'stu_1',
  firstName: 'Mercy',
  lastName: 'Bih',
  dob: '2011-05-14',
  gender: 'F',
  matricule: 'DSS26-001',
  classId: 'cls_4a',
  status: StudentStatus.active,
);

const _elvis = Student(
  id: 'stu_2',
  firstName: 'Elvis',
  lastName: 'Fon',
  dob: '2011-08-11',
  gender: 'M',
  classId: 'cls_4a',
  status: StudentStatus.active,
);

ParentSchoolWorkspace _buildParentWorkspace({
  MarkVisibility markVisibility = MarkVisibility.onSubmit,
  bool showRank = true,
  bool isStudent = false,
}) {
  return ParentSchoolWorkspace(
    school: School(
      id: 'demo-secondary',
      name: 'Demo Secondary School, Bamenda',
      status: SchoolStatus.active,
      createdAt: DateTime.utc(2026, 9, 1),
      sections: const [
        SchoolSection(
          type: SectionType.secondary,
          teachingModel: TeachingModel.subjectTeacher,
        ),
      ],
      settings: SchoolSettings(
        attendanceMode: AttendanceMode.optional,
        markVisibility: markVisibility,
        showRank: showRank,
        countedTypes: const [AssessmentType.test, AssessmentType.exam],
      ),
    ),
    member: SchoolMember(
      uid: isStudent ? 'stu_uid_1' : 'parent_1',
      role: isStudent ? MemberRole.student : MemberRole.parent,
      status: MemberStatus.active,
      studentId: isStudent ? 'stu_1' : null,
      children: isStudent ? const [] : const ['stu_1', 'stu_2'],
    ),
    years: const [_year2026],
    levels: const [
      SchoolLevel(
        id: 'lvl_f4',
        sectionType: SectionType.secondary,
        name: 'Form 4',
        order: 4,
      ),
    ],
    classes: const [
      SchoolClass(id: 'cls_4a', levelId: 'lvl_f4', name: 'Form 4A'),
    ],
    subjects: const [
      Subject(id: 'sub_math', name: 'Mathematics'),
      Subject(id: 'sub_eng', name: 'English'),
      Subject(id: 'sub_chem', name: 'Chemistry'),
      Subject(
        id: 'sub_chem_th',
        name: 'Chemistry Theory',
        parentSubjectId: 'sub_chem',
      ),
      Subject(
        id: 'sub_chem_pr',
        name: 'Chemistry Practical',
        parentSubjectId: 'sub_chem',
      ),
    ],
    classSubjects: const [
      ClassSubject(
        id: 'cs_math',
        classId: 'cls_4a',
        subjectId: 'sub_math',
        teacherId: 'tch_1',
        coefficient: 3,
        yearId: 'yr_2026',
      ),
      ClassSubject(
        id: 'cs_eng',
        classId: 'cls_4a',
        subjectId: 'sub_eng',
        teacherId: 'tch_2',
        coefficient: 2,
        yearId: 'yr_2026',
      ),
      ClassSubject(
        id: 'cs_chem',
        classId: 'cls_4a',
        subjectId: 'sub_chem',
        teacherId: 'tch_3',
        coefficient: 2,
        yearId: 'yr_2026',
      ),
      ClassSubject(
        id: 'cs_chem_th',
        classId: 'cls_4a',
        subjectId: 'sub_chem_th',
        teacherId: 'tch_3',
        coefficient: 1,
        yearId: 'yr_2026',
      ),
      ClassSubject(
        id: 'cs_chem_pr',
        classId: 'cls_4a',
        subjectId: 'sub_chem_pr',
        teacherId: 'tch_3',
        coefficient: 1,
        yearId: 'yr_2026',
      ),
    ],
    children: isStudent ? const [_mercy] : const [_mercy, _elvis],
    linkRequests: isStudent
        ? const []
        : [
            LinkRequest(
              id: 'req_1',
              parentUid: 'parent_1',
              parentName: 'Pauline Bih',
              studentName: 'Nadia Chuo',
              relationship: 'Aunt',
              status: LinkRequestStatus.pending,
              createdAt: DateTime.utc(2026, 11, 18),
            ),
          ],
    hasPendingWrites: false,
  );
}

ChildProgressData _buildChildProgress({
  required ParentSchoolWorkspace workspace,
  List<ReportCard> publishedReportCards = const [],
}) {
  return ChildProgressData(
    student: _mercy,
    school: workspace.school,
    schoolClass: workspace.classes.first,
    activeYear: _year2026,
    subjects: workspace.subjects,
    classSubjects: workspace.classSubjects,
    submittedAssessments: const [
      Assessment(
        id: 'asm_math_1',
        classSubjectId: 'cs_math',
        sequenceId: 'seq_2',
        type: AssessmentType.test,
        title: 'Test 1',
        date: '2026-11-18',
        status: AssessmentStatus.submitted,
      ),
      Assessment(
        id: 'asm_eng_1',
        classSubjectId: 'cs_eng',
        sequenceId: 'seq_2',
        type: AssessmentType.test,
        title: 'Essay Test',
        date: '2026-11-16',
        status: AssessmentStatus.submitted,
      ),
      Assessment(
        id: 'asm_chem_th',
        classSubjectId: 'cs_chem_th',
        sequenceId: 'seq_2',
        type: AssessmentType.test,
        title: 'Theory Test',
        date: '2026-11-17',
        status: AssessmentStatus.submitted,
      ),
      Assessment(
        id: 'asm_chem_pr',
        classSubjectId: 'cs_chem_pr',
        sequenceId: 'seq_2',
        type: AssessmentType.exam,
        title: 'Lab Practical',
        date: '2026-11-17',
        status: AssessmentStatus.submitted,
      ),
    ],
    marksByAssessmentId: const {
      'asm_math_1': Mark(
        studentId: 'stu_1',
        score: 14,
        absent: false,
        enteredBy: 'tch_1_uid',
        teacherOfRecord: 'tch_1',
        source: MarkSource.teacher,
      ),
      'asm_eng_1': Mark(
        studentId: 'stu_1',
        score: null,
        absent: true,
        enteredBy: 'admin_1_uid',
        teacherOfRecord: 'tch_2',
        source: MarkSource.admin,
        reason: 'Teacher away',
      ),
      'asm_chem_th': Mark(
        studentId: 'stu_1',
        score: 12,
        absent: false,
        enteredBy: 'tch_3_uid',
        teacherOfRecord: 'tch_3',
        source: MarkSource.teacher,
      ),
      'asm_chem_pr': Mark(
        studentId: 'stu_1',
        score: 16,
        absent: false,
        enteredBy: 'tch_3_uid',
        teacherOfRecord: 'tch_3',
        source: MarkSource.teacher,
      ),
    },
    attendanceEntries: const [
      ChildAttendanceEntry(
        session: AttendanceSession(
          id: 'att_1',
          classId: 'cls_4a',
          subjectId: 'sub_math',
          date: '2026-11-18',
          startedBy: 'tch_1_uid',
          topic: 'Simultaneous equations',
          status: AttendanceSessionStatus.submitted,
        ),
        record: AttendanceRecord(
          studentId: 'stu_1',
          status: AttendanceStatus.present,
        ),
        subjectName: 'Mathematics',
      ),
      ChildAttendanceEntry(
        session: AttendanceSession(
          id: 'att_2',
          classId: 'cls_4a',
          subjectId: 'sub_eng',
          date: '2026-11-17',
          startedBy: 'tch_2_uid',
          status: AttendanceSessionStatus.submitted,
        ),
        record: AttendanceRecord(
          studentId: 'stu_1',
          status: AttendanceStatus.absent,
        ),
        subjectName: 'English',
      ),
      ChildAttendanceEntry(
        session: AttendanceSession(
          id: 'att_3',
          classId: 'cls_4a',
          subjectId: 'sub_math',
          date: '2026-11-16',
          startedBy: 'tch_1_uid',
          status: AttendanceSessionStatus.submitted,
        ),
        record: AttendanceRecord(
          studentId: 'stu_1',
          status: AttendanceStatus.present,
        ),
        subjectName: 'Mathematics',
      ),
      ChildAttendanceEntry(
        session: AttendanceSession(
          id: 'att_4',
          classId: 'cls_4a',
          subjectId: 'sub_math',
          date: '2026-11-15',
          startedBy: 'tch_1_uid',
          status: AttendanceSessionStatus.submitted,
        ),
        record: AttendanceRecord(
          studentId: 'stu_1',
          status: AttendanceStatus.present,
        ),
        subjectName: 'Mathematics',
      ),
    ],
    publishedReportCards: publishedReportCards,
    newlyArrivedAssessmentIds: const {'asm_math_1'},
  );
}

final _publishedReportCard = ReportCard(
  id: 'rc_seq1_v1',
  studentId: 'stu_1',
  period: const ReportCardPeriod(
    type: ReportCardPeriodType.sequence,
    id: 'seq_1',
  ),
  version: 1,
  status: ReportCardStatus.published,
  publishedAt: DateTime.utc(2026, 10, 25),
  publishedBy: 'admin_1',
  snapshot: const ReportCardSnapshot(
    schoolName: 'Demo Secondary School, Bamenda',
    academicYearLabel: '2026/2027',
    studentName: 'Mercy Bih',
    matricule: 'DSS26-001',
    className: 'Form 4A',
    periodLabel: 'Term 1 · Sequence 1',
    subjects: [
      ReportCardSubjectSnapshot(
        subjectId: 'sub_math',
        subjectName: 'Mathematics',
        mark: 15,
        coefficient: 3,
        weighted: 45,
        remark: 'Very Good',
      ),
      ReportCardSubjectSnapshot(
        subjectId: 'sub_eng',
        subjectName: 'English',
        mark: 12,
        coefficient: 2,
        weighted: 24,
        remark: 'Good',
      ),
    ],
    average: 12.43,
    classAverage: 11.52,
    rank: 2,
    classSize: 12,
    showRank: true,
    remark: 'Good',
    teacherComment: 'Consistent effort in Mathematics.',
    principalComment: 'Keep it up.',
  ),
);

void main() {
  group('ChildProgressData calculations', () {
    test('computes attendance summary, composite subjects, and respects onPublish visibility', () {
      final ws = _buildParentWorkspace();
      final progress = _buildChildProgress(workspace: ws);

      expect(progress.attendanceSummary.total, 4);
      expect(progress.attendanceSummary.present, 3);
      expect(progress.attendanceSummary.absent, 1);
      expect(progress.attendanceSummary.presentPercent, 75);

      final groups = progress.subjectMarksGroups();
      final chem = groups.firstWhere((g) => g.subject.id == 'sub_chem');
      expect(chem.displayAverage, 14.0); // (12 + 16) / 2
      final math = groups.firstWhere((g) => g.subject.id == 'sub_math');
      expect(math.displayAverage, 14.0);
      expect(math.hasNewMark, isTrue);
      final eng = groups.firstWhere((g) => g.subject.id == 'sub_eng');
      expect(eng.displayAverage, isNull); // ABS skipped

      // When markVisibility is onPublish, live marks are hidden
      final hiddenWs = _buildParentWorkspace(
        markVisibility: MarkVisibility.onPublish,
      );
      final hiddenProgress = _buildChildProgress(workspace: hiddenWs);
      expect(hiddenProgress.latestMarks, isEmpty);
      expect(hiddenProgress.subjectMarksGroups(), isEmpty);
    });
  });

  group('P01 LinkChildScreen & ChildLinkedSuccessView', () {
    testWidgets('switches between code entry and search request with optional class dropdown',
        (tester) async {
      final ws = _buildParentWorkspace();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authStateProvider.overrideWith((ref) => Stream.value(null)),
            isOnlineProvider.overrideWith((ref) => Stream.value(true)),
            membershipsStreamProvider.overrideWith(
              (ref) => Stream.value(
                const MembershipDiscoveryResult(
                  memberships: [_secMembership],
                  hasPendingWrites: false,
                  fromCache: false,
                ),
              ),
            ),
            activeSchoolProvider.overrideWithValue(_secMembership),
            parentSchoolWorkspaceProvider.overrideWith((ref) => Stream.value(ws)),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const LinkChildScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.linkChildTitle), findsOneWidget);
      expect(find.text(AppStrings.linkChildPrivacyTitle), findsOneWidget);
      expect(find.text(AppStrings.linkButton), findsOneWidget);

      await tester.ensureVisible(find.text(AppStrings.searchChildInstead));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.searchChildInstead));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.onboardingFindSchoolTitle), findsOneWidget);
      expect(find.text(AppStrings.optionalClassLabel), findsOneWidget);
    });

    testWidgets('ChildLinkedSuccessView displays real child details and invokes View marks',
        (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: ChildLinkedSuccessView(
                result: const RedeemedChildResult(
                  schoolId: 'demo-secondary',
                  schoolName: 'Demo Secondary School, Bamenda',
                  studentId: 'stu_1',
                  studentName: 'Mercy Bih',
                  className: 'Form 4A',
                  code: 'BIHM2026',
                ),
                onViewMarks: () => tapped = true,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.childLinkedTitle), findsOneWidget);
      expect(find.text(AppStrings.linkedBadge), findsOneWidget);
      expect(find.text('Mercy Bih'), findsOneWidget);
      expect(find.text('Form 4A'), findsOneWidget);
      expect(find.text('Demo Secondary School, Bamenda'), findsOneWidget);
      expect(find.text(AppStrings.updatesFromSchoolTitle), findsOneWidget);

      await tester.tap(find.text(AppStrings.viewMarksButton));
      expect(tapped, isTrue);
    });
  });

  group('P02 ChildrenListScreen', () {
    testWidgets('lists linked children, pending requests, and triggers multi-school switcher',
        (tester) async {
      final ws = _buildParentWorkspace();
      var switcherOpened = false;
      Student? picked;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            isOnlineProvider.overrideWith((ref) => Stream.value(true)),
            parentSchoolWorkspaceProvider.overrideWith((ref) => Stream.value(ws)),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              body: ChildrenListScreen(
                activeSchool: _secMembership,
                memberships: const [_secMembership, _primMembership],
                onOpenSchoolSwitcher: () => switcherOpened = true,
                onSelectChild: (s) => picked = s,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.childrenListTitle), findsOneWidget);
      expect(find.text('Mercy Bih'), findsOneWidget);
      expect(find.text('Elvis Fon'), findsOneWidget);
      expect(find.text('Nadia Chuo'), findsOneWidget);

      await tester.tap(find.text('Demo Secondary School, Bamenda'));
      expect(switcherOpened, isTrue);

      await tester.tap(find.text('Mercy Bih'));
      expect(picked?.id, 'stu_1');
    });
  });

  group('P03-P06 ChildHubScreen (Parent & Student read-only)', () {
    testWidgets('navigates Overview -> live Marks -> Attendance -> unpublished Report card',
        (tester) async {
      final ws = _buildParentWorkspace();
      final progress = _buildChildProgress(workspace: ws);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            isOnlineProvider.overrideWith((ref) => Stream.value(true)),
            parentSchoolWorkspaceProvider.overrideWith((ref) => Stream.value(ws)),
            childProgressProvider('stu_1')
                .overrideWith((ref) => Stream.value(progress)),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              body: ChildHubScreen(
                activeSchool: _secMembership,
                memberships: const [_secMembership, _primMembership],
                onOpenSchoolSwitcher: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // P03 Overview
      expect(find.text('Mercy Bih'), findsOneWidget);
      expect(find.text(AppStrings.switchChildButton), findsOneWidget);
      expect(find.text(AppStrings.latestMarksHeading), findsOneWidget);
      expect(find.text('14 / 20'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text(AppStrings.reportCardNotPublishedCardLine),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('75% present'), findsOneWidget);
      expect(find.text(AppStrings.reportCardNotPublishedCardLine), findsOneWidget);

      final verticalScroll = find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first;

      // P04 Marks by subject (Chemistry, English, Mathematics)
      await tester.tap(find.text(AppStrings.childTabMarks));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.marksBySubjectHeading), findsOneWidget);
      expect(find.text('Chemistry'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Mathematics'),
        200,
        scrollable: verticalScroll,
      );
      expect(find.text('Mathematics'), findsOneWidget);
      expect(find.text(AppStrings.newBadge), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text(AppStrings.absLabel),
        -200,
        scrollable: verticalScroll,
      );
      expect(find.text(AppStrings.absLabel), findsOneWidget);
      expect(find.text(AppStrings.enteredByAdminBadge), findsOneWidget);

      // P05 Attendance history + filter
      await tester.tap(find.text(AppStrings.childTabAttendance));
      await tester.pumpAndSettle();
      expect(find.text('Simultaneous equations'), findsOneWidget);
      await tester.tap(find.text(AppStrings.statusAbsent).first);
      await tester.pumpAndSettle();
      expect(find.text('Simultaneous equations'), findsNothing);
      expect(find.text('English'), findsOneWidget);

      // P06 Report card (Not published yet)
      await tester.tap(find.text(AppStrings.childTabReportCard));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.reportCardNotPublishedTitle), findsOneWidget);
      expect(find.text(AppStrings.reportCardNothingToDo), findsOneWidget);
      expect(find.text(AppStrings.backToOverviewButton), findsOneWidget);
    });

    testWidgets('renders published frozen Report card and hides rank when showRank is false',
        (tester) async {
      final ws = _buildParentWorkspace(showRank: true);
      final progress = _buildChildProgress(
        workspace: ws,
        publishedReportCards: [_publishedReportCard],
      );

      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('published-rank-on'),
          overrides: [
            isOnlineProvider.overrideWith((ref) => Stream.value(true)),
            parentSchoolWorkspaceProvider.overrideWith((ref) => Stream.value(ws)),
            childProgressProvider('stu_1')
                .overrideWith((ref) => Stream.value(progress)),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              body: ChildHubScreen(
                activeSchool: _secMembership,
                memberships: const [_secMembership],
                onOpenSchoolSwitcher: () {},
                initialSubTab: 3,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.publishedBadge), findsOneWidget);
      expect(find.text('Term 1 · Sequence 1'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Consistent effort in Mathematics.'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('12.43 / 20'), findsOneWidget);
      expect(find.text('Good · Class rank 2 of 12'), findsOneWidget);
      expect(find.text('Consistent effort in Mathematics.'), findsOneWidget);

      // With showRank = false, rank text must not appear
      final wsNoRank = _buildParentWorkspace(showRank: false);
      final progressNoRank = _buildChildProgress(
        workspace: wsNoRank,
        publishedReportCards: [_publishedReportCard],
      );
      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('published-rank-off'),
          overrides: [
            isOnlineProvider.overrideWith((ref) => Stream.value(true)),
            parentSchoolWorkspaceProvider
                .overrideWith((ref) => Stream.value(wsNoRank)),
            childProgressProvider('stu_1')
                .overrideWith((ref) => Stream.value(progressNoRank)),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              body: ChildHubScreen(
                activeSchool: _secMembership,
                memberships: const [_secMembership],
                onOpenSchoolSwitcher: () {},
                initialSubTab: 3,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('12.43 / 20'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('12.43 / 20'), findsOneWidget);
      expect(find.textContaining('Class rank'), findsNothing);
    });

    testWidgets('Student role renders read-only view without Switch child button',
        (tester) async {
      final ws = _buildParentWorkspace(isStudent: true);
      final progress = _buildChildProgress(workspace: ws);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            isOnlineProvider.overrideWith((ref) => Stream.value(true)),
            parentSchoolWorkspaceProvider.overrideWith((ref) => Stream.value(ws)),
            childProgressProvider('stu_1')
                .overrideWith((ref) => Stream.value(progress)),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              body: ChildHubScreen(
                activeSchool: _studentMembership,
                memberships: const [_studentMembership],
                onOpenSchoolSwitcher: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.studentReadOnlyBadge), findsOneWidget);
      expect(find.text(AppStrings.switchChildButton), findsNothing);
      expect(find.text('Mercy Bih'), findsOneWidget);
    });
  });
}
