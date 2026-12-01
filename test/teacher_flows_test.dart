import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:daskuul_app/firebase/auth_service.dart';
import 'package:daskuul_app/firebase/membership_service.dart';
import 'package:daskuul_app/firebase/teacher_service.dart';
import 'package:daskuul_app/models/models.dart';
import 'package:daskuul_app/screens/attendance_register_screen.dart';
import 'package:daskuul_app/screens/attendance_start_screen.dart';
import 'package:daskuul_app/screens/marks_grid_screen.dart';
import 'package:daskuul_app/screens/onboarding_screen.dart';
import 'package:daskuul_app/strings/app_strings.dart';
import 'package:daskuul_app/theme/app_theme.dart';
import 'package:daskuul_app/widgets/sync_badge.dart';

TeacherWorkspace _buildPrimaryWorkspace() {
  return TeacherWorkspace(
    school: School(
      id: 'demo-primary',
      name: 'Demo Primary School, Bamenda',
      status: SchoolStatus.active,
      createdAt: DateTime.utc(2026, 9, 1),
      sections: const [
        SchoolSection(
          type: SectionType.primary,
          teachingModel: TeachingModel.classTeacher,
        ),
      ],
      settings: SchoolSettings.defaults,
    ),
    teacher: const Teacher(
      id: 'tch_p1',
      firstName: 'Grace',
      lastName: 'Neba',
      status: TeacherStatus.active,
    ),
    years: const [],
    levels: const [
      SchoolLevel(
        id: 'lvl_c5',
        sectionType: SectionType.primary,
        name: 'Class 5',
        order: 5,
      ),
    ],
    classes: const [
      SchoolClass(
        id: 'cls_5a',
        levelId: 'lvl_c5',
        name: 'Class 5A',
        classTeacherId: 'tch_p1',
      ),
    ],
    subjects: const [Subject(id: 'sub_fr', name: 'French')],
    classSubjects: const [],
    students: const [
      Student(
        id: 'stu_1',
        firstName: 'Mercy',
        lastName: 'Bih',
        dob: '2015-05-14',
        gender: 'F',
        classId: 'cls_5a',
        status: StudentStatus.active,
      ),
    ],
    attendanceSessions: const [],
    assessments: const [],
    hasPendingWrites: false,
  );
}

TeacherWorkspace _buildSecondaryWorkspace({
  AssessmentStatus assessmentStatus = AssessmentStatus.draft,
}) {
  return TeacherWorkspace(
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
      settings: SchoolSettings.defaults,
    ),
    teacher: const Teacher(
      id: 'tch_1',
      firstName: 'Emmanuel',
      lastName: 'Tabe',
      status: TeacherStatus.active,
    ),
    years: const [
      AcademicYear(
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
            id: 'seq_2',
            termId: 't1',
            order: 2,
            startDate: '2026-10-26',
            endDate: '2026-12-18',
            markDeadline: '2026-12-11',
            publishDate: '2026-12-15',
          ),
        ],
      ),
    ],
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
    subjects: const [Subject(id: 'sub_math', name: 'Mathematics')],
    classSubjects: const [
      ClassSubject(
        id: 'cs_1',
        classId: 'cls_4a',
        subjectId: 'sub_math',
        teacherId: 'tch_1',
        coefficient: 3,
        yearId: 'yr_2026',
      ),
    ],
    students: const [
      Student(
        id: 'stu_1',
        firstName: 'Mercy',
        lastName: 'Bih',
        dob: '2011-05-14',
        gender: 'F',
        classId: 'cls_4a',
        status: StudentStatus.active,
      ),
      Student(
        id: 'stu_2',
        firstName: 'Elvis',
        lastName: 'Fon',
        dob: '2011-08-11',
        gender: 'M',
        classId: 'cls_4a',
        status: StudentStatus.active,
      ),
    ],
    attendanceSessions: const [],
    assessments: [
      Assessment(
        id: 'asm_1',
        classSubjectId: 'cs_1',
        sequenceId: 'seq_2',
        type: AssessmentType.test,
        title: 'Test 1',
        date: '2026-11-18',
        status: assessmentStatus,
      ),
    ],
    hasPendingWrites: false,
  );
}

void main() {
  group('validateMarkInput', () {
    test('accepts 0 to 20 with up to 2 decimal places and empty string', () {
      expect(validateMarkInput(''), isNull);
      expect(validateMarkInput('0'), isNull);
      expect(validateMarkInput('14'), isNull);
      expect(validateMarkInput('17.5'), isNull);
      expect(validateMarkInput('19.25'), isNull);
      expect(validateMarkInput('20'), isNull);
    });

    test('rejects values above 20, negatives, non-numbers, and >2 decimals', () {
      expect(validateMarkInput('23'), AppStrings.maxScoreError);
      expect(validateMarkInput('20.01'), AppStrings.maxScoreError);
      expect(validateMarkInput('-1'), AppStrings.invalidScoreError);
      expect(validateMarkInput('12.345'), AppStrings.invalidScoreError);
      expect(validateMarkInput('abc'), AppStrings.invalidScoreError);
    });
  });

  group('SyncBadge states', () {
    testWidgets('shows Saved, Syncing, Offline, and Will sync accurately',
        (tester) async {
      // Saved (online, no pending writes)
      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('saved'),
          overrides: [
            isOnlineProvider.overrideWith((ref) => Stream.value(true)),
            streamHasPendingWritesProvider.overrideWith((ref) => false),
            membershipsStreamProvider.overrideWith(
              (ref) => Stream.value(
                const MembershipDiscoveryResult(
                  memberships: [],
                  hasPendingWrites: false,
                  fromCache: false,
                ),
              ),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const Scaffold(body: SyncBadge()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.syncSaved), findsOneWidget);

      // Syncing (online, pending writes)
      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('syncing'),
          overrides: [
            isOnlineProvider.overrideWith((ref) => Stream.value(true)),
            streamHasPendingWritesProvider.overrideWith((ref) => true),
            membershipsStreamProvider.overrideWith(
              (ref) => Stream.value(
                const MembershipDiscoveryResult(
                  memberships: [],
                  hasPendingWrites: false,
                  fromCache: false,
                ),
              ),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const Scaffold(body: SyncBadge()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.syncSyncing), findsOneWidget);

      // Offline (no pending writes)
      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('offline'),
          overrides: [
            isOnlineProvider.overrideWith((ref) => Stream.value(false)),
            streamHasPendingWritesProvider.overrideWith((ref) => false),
            membershipsStreamProvider.overrideWith(
              (ref) => Stream.value(
                const MembershipDiscoveryResult(
                  memberships: [],
                  hasPendingWrites: false,
                  fromCache: true,
                ),
              ),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const Scaffold(body: SyncBadge()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.syncOffline), findsOneWidget);

      // Offline with queued writes -> Will sync
      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('willSync'),
          overrides: [
            isOnlineProvider.overrideWith((ref) => Stream.value(false)),
            streamHasPendingWritesProvider.overrideWith((ref) => true),
            membershipsStreamProvider.overrideWith(
              (ref) => Stream.value(
                const MembershipDiscoveryResult(
                  memberships: [],
                  hasPendingWrites: false,
                  fromCache: true,
                ),
              ),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const Scaffold(body: SyncBadge()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.syncWillSync), findsOneWidget);
    });
  });

  group('M02 OnboardingScreen', () {
    testWidgets('navigates from role selection to parent code entry and find school',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authStateProvider.overrideWith((ref) => Stream.value(null)),
            isOnlineProvider.overrideWith((ref) => Stream.value(true)),
            membershipsStreamProvider.overrideWith(
              (ref) => Stream.value(
                const MembershipDiscoveryResult(
                  memberships: [],
                  hasPendingWrites: false,
                  fromCache: false,
                ),
              ),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const OnboardingScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.onboardingRoleTitle), findsOneWidget);
      expect(find.text(AppStrings.onboardingRoleTeacherTitle), findsOneWidget);
      expect(find.text(AppStrings.onboardingRoleParentTitle), findsOneWidget);
      expect(find.text(AppStrings.onboardingRoleStudentTitle), findsOneWidget);

      await tester.ensureVisible(find.text(AppStrings.continueLabel));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.continueLabel));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.onboardingCodeTitle), findsOneWidget);
      expect(find.text(AppStrings.onboardingNoCodeFindSchool), findsOneWidget);

      await tester.ensureVisible(find.text(AppStrings.onboardingNoCodeFindSchool));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.onboardingNoCodeFindSchool));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.onboardingFindSchoolTitle), findsOneWidget);
    });
  });

  group('T02 Attendance teaching models', () {
    testWidgets('shows one-tap primary card for classTeacher model',
        (tester) async {
      final primaryWs = _buildPrimaryWorkspace();
      const membership = SchoolMembership(
        schoolId: 'demo-primary',
        schoolName: 'Demo Primary School, Bamenda',
        schoolStatus: 'active',
        uid: 'u1',
        role: 'teacher',
        status: 'active',
        teacherId: 'tch_p1',
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            isOnlineProvider.overrideWith((ref) => Stream.value(true)),
            membershipsStreamProvider.overrideWith(
              (ref) => Stream.value(
                const MembershipDiscoveryResult(
                  memberships: [membership],
                  hasPendingWrites: false,
                  fromCache: false,
                ),
              ),
            ),
            activeSchoolProvider.overrideWithValue(membership),
            teacherWorkspaceProvider.overrideWith((ref) => Stream.value(primaryWs)),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const AttendanceStartScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.todaysAttendanceTitle), findsOneWidget);
      expect(find.textContaining('Class 5A'), findsOneWidget);
      expect(find.text(AppStrings.oneRegisterWholeClass), findsOneWidget);
    });

    testWidgets('shows subject & topic form for subjectTeacher model',
        (tester) async {
      final secWs = _buildSecondaryWorkspace();
      const membership = SchoolMembership(
        schoolId: 'demo-secondary',
        schoolName: 'Demo Secondary School, Bamenda',
        schoolStatus: 'active',
        uid: 'u1',
        role: 'teacher',
        status: 'active',
        teacherId: 'tch_1',
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            isOnlineProvider.overrideWith((ref) => Stream.value(true)),
            membershipsStreamProvider.overrideWith(
              (ref) => Stream.value(
                const MembershipDiscoveryResult(
                  memberships: [membership],
                  hasPendingWrites: false,
                  fromCache: false,
                ),
              ),
            ),
            activeSchoolProvider.overrideWithValue(membership),
            teacherWorkspaceProvider.overrideWith((ref) => Stream.value(secWs)),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const AttendanceStartScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.startAttendanceTitle), findsOneWidget);
      expect(find.text(AppStrings.topicCoveredLabel), findsOneWidget);
      expect(find.text('Form 4A'), findsOneWidget);
      expect(find.text('Mathematics'), findsOneWidget);
    });
  });

  group('T07 & T08 MarksGridScreen validation and offline confirmation', () {
    testWidgets('validates >20, toggles ABS, and displays offline submit sheet',
        (tester) async {
      final secWs = _buildSecondaryWorkspace();
      const membership = SchoolMembership(
        schoolId: 'demo-secondary',
        schoolName: 'Demo Secondary School, Bamenda',
        schoolStatus: 'active',
        uid: 'u1',
        role: 'teacher',
        status: 'active',
        teacherId: 'tch_1',
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            isOnlineProvider.overrideWith((ref) => Stream.value(false)),
            membershipsStreamProvider.overrideWith(
              (ref) => Stream.value(
                const MembershipDiscoveryResult(
                  memberships: [membership],
                  hasPendingWrites: false,
                  fromCache: true,
                ),
              ),
            ),
            activeSchoolProvider.overrideWithValue(membership),
            teacherWorkspaceProvider.overrideWith((ref) => Stream.value(secWs)),
            assessmentMarksProvider(
              (schoolId: 'demo-secondary', assessmentId: 'asm_1'),
            ).overrideWith((ref) => Stream.value(const <Mark>[])),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const MarksGridScreen(assessmentId: 'asm_1'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.syncOffline), findsOneWidget);
      expect(find.text('Mercy Bih'), findsOneWidget);
      expect(find.text('Elvis Fon'), findsOneWidget);

      // Enter invalid score 23 -> shows Maximum is 20 and disables submit
      final scoreFields = find.byType(TextField);
      await tester.enterText(scoreFields.first, '23');
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.maxScoreError), findsOneWidget);
      expect(find.text('Fix 1 mark before submitting.'), findsOneWidget);

      // Fix score to 14.5 and toggle ABS on second student
      await tester.enterText(scoreFields.first, '14.5');
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.maxScoreError), findsNothing);

      final absButtons = find.text(AppStrings.absLabel);
      await tester.tap(absButtons.last);
      await tester.pumpAndSettle();

      // Tap Submit marks while offline -> opens offline T08 bottom sheet
      await tester.tap(find.text(AppStrings.submitMarksButton));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.submitConfirmTitle), findsOneWidget);
      expect(find.text(AppStrings.submitOfflineWarning), findsOneWidget);
      expect(find.text(AppStrings.submitWhenOnlineButton), findsOneWidget);
    });

    testWidgets('shows locked read-only banner when assessment is submitted',
        (tester) async {
      final lockedWs = _buildSecondaryWorkspace(
        assessmentStatus: AssessmentStatus.submitted,
      );
      const membership = SchoolMembership(
        schoolId: 'demo-secondary',
        schoolName: 'Demo Secondary School, Bamenda',
        schoolStatus: 'active',
        uid: 'u1',
        role: 'teacher',
        status: 'active',
        teacherId: 'tch_1',
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            isOnlineProvider.overrideWith((ref) => Stream.value(true)),
            membershipsStreamProvider.overrideWith(
              (ref) => Stream.value(
                const MembershipDiscoveryResult(
                  memberships: [membership],
                  hasPendingWrites: false,
                  fromCache: false,
                ),
              ),
            ),
            activeSchoolProvider.overrideWithValue(membership),
            teacherWorkspaceProvider.overrideWith((ref) => Stream.value(lockedWs)),
            assessmentMarksProvider(
              (schoolId: 'demo-secondary', assessmentId: 'asm_1'),
            ).overrideWith(
              (ref) => Stream.value(const [
                Mark(
                  studentId: 'stu_1',
                  score: 16.5,
                  absent: false,
                  enteredBy: 'u1',
                  teacherOfRecord: 'tch_1',
                  source: MarkSource.teacher,
                ),
              ]),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const MarksGridScreen(assessmentId: 'asm_1'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.marksLockedTitle), findsOneWidget);
      expect(find.text(AppStrings.marksLockedBody), findsOneWidget);
      expect(find.text(AppStrings.submitMarksButton), findsNothing);
      expect(find.text(AppStrings.saveDraftButton), findsNothing);
    });
  });

  group('T03 AttendanceRegisterScreen', () {
    testWidgets('defaults to Present, updates status via sheet, and Mark all present resets',
        (tester) async {
      final baseWs = _buildSecondaryWorkspace();
      final wsWithSession = TeacherWorkspace(
        school: baseWs.school,
        teacher: baseWs.teacher,
        years: baseWs.years,
        levels: baseWs.levels,
        classes: baseWs.classes,
        subjects: baseWs.subjects,
        classSubjects: baseWs.classSubjects,
        students: baseWs.students,
        attendanceSessions: const [
          AttendanceSession(
            id: 'att_1',
            classId: 'cls_4a',
            subjectId: 'sub_math',
            date: '2026-11-18',
            startedBy: 'u1',
            topic: 'Linear equations',
            status: AttendanceSessionStatus.open,
          ),
        ],
        assessments: baseWs.assessments,
        hasPendingWrites: false,
      );
      const membership = SchoolMembership(
        schoolId: 'demo-secondary',
        schoolName: 'Demo Secondary School, Bamenda',
        schoolStatus: 'active',
        uid: 'u1',
        role: 'teacher',
        status: 'active',
        teacherId: 'tch_1',
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            isOnlineProvider.overrideWith((ref) => Stream.value(true)),
            membershipsStreamProvider.overrideWith(
              (ref) => Stream.value(
                const MembershipDiscoveryResult(
                  memberships: [membership],
                  hasPendingWrites: false,
                  fromCache: false,
                ),
              ),
            ),
            activeSchoolProvider.overrideWithValue(membership),
            teacherWorkspaceProvider.overrideWith(
              (ref) => Stream.value(wsWithSession),
            ),
            attendanceRecordsProvider(
              (schoolId: 'demo-secondary', sessionId: 'att_1'),
            ).overrideWith((ref) => Stream.value(const <AttendanceRecord>[])),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const AttendanceRegisterScreen(sessionId: 'att_1'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Both students start Present (2 Present, 0 Absent)
      expect(find.text('Mercy Bih'), findsOneWidget);
      expect(find.text('Elvis Fon'), findsOneWidget);
      expect(find.textContaining('Present 2 · Absent 0'), findsOneWidget);

      // Tap first student row to open status sheet and choose Absent
      await tester.tap(find.text('Mercy Bih'));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.chooseAttendanceStatus), findsOneWidget);
      await tester.tap(find.text(AppStrings.statusAbsent).last);
      await tester.pumpAndSettle();

      expect(find.textContaining('Present 1 · Absent 1'), findsOneWidget);

      // Tap Mark all present -> resets back to 2 Present, 0 Absent
      await tester.tap(find.text(AppStrings.markAllPresent));
      await tester.pumpAndSettle();

      expect(find.textContaining('Present 2 · Absent 0'), findsOneWidget);
    });
  });
}
