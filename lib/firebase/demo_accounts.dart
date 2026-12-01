import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../strings/app_strings.dart';

class DemoAccount {
  const DemoAccount({
    required this.id,
    required this.label,
    required this.subtitle,
    required this.email,
    required this.password,
  });

  final String id;
  final String label;
  final String subtitle;
  final String email;
  final String password;
}

/// Reads prototype-only mobile 'Try as' demo credentials exclusively from
/// compile-time `--dart-define-from-file=dart_defines.local.json` (git-ignored).
/// Mobile offers only Teacher, Parent, and Student accounts (Admin is web-only).
List<DemoAccount> loadMobileDemoAccounts() {
  const enabled = bool.fromEnvironment('DEMO_TRY_AS_ENABLED', defaultValue: false);
  if (!enabled) return const [];

  const pwTeacherMaths = String.fromEnvironment('DEMO_PW_TEACHER_MATHS');
  const pwTeacherForm5 = String.fromEnvironment('DEMO_PW_TEACHER_FORM5');
  const pwTeacherPrimary = String.fromEnvironment('DEMO_PW_TEACHER_PRIMARY');
  const pwParentMulti = String.fromEnvironment('DEMO_PW_PARENT_MULTI');
  const pwParentSecondary = String.fromEnvironment('DEMO_PW_PARENT_SECONDARY');
  const pwStudent = String.fromEnvironment('DEMO_PW_STUDENT');

  final list = <DemoAccount>[];
  if (pwTeacherMaths.length >= 6) {
    list.add(
      const DemoAccount(
        id: 'teacherMaths',
        label: AppStrings.tryAsTeacherMaths,
        subtitle: AppStrings.tryAsTeacherMathsDesc,
        email: 'teacher.maths@daskuul.demo',
        password: pwTeacherMaths,
      ),
    );
  }
  if (pwTeacherForm5.length >= 6) {
    list.add(
      const DemoAccount(
        id: 'teacherForm5',
        label: AppStrings.tryAsTeacherForm5,
        subtitle: AppStrings.tryAsTeacherForm5Desc,
        email: 'teacher.form5@daskuul.demo',
        password: pwTeacherForm5,
      ),
    );
  }
  if (pwTeacherPrimary.length >= 6) {
    list.add(
      const DemoAccount(
        id: 'teacherPrimary',
        label: AppStrings.tryAsTeacherPrimary,
        subtitle: AppStrings.tryAsTeacherPrimaryDesc,
        email: 'teacher.primary@daskuul.demo',
        password: pwTeacherPrimary,
      ),
    );
  }
  if (pwParentMulti.length >= 6) {
    list.add(
      const DemoAccount(
        id: 'parentMulti',
        label: AppStrings.tryAsParentMulti,
        subtitle: AppStrings.tryAsParentMultiDesc,
        email: 'parent.multi@daskuul.demo',
        password: pwParentMulti,
      ),
    );
  }
  if (pwParentSecondary.length >= 6) {
    list.add(
      const DemoAccount(
        id: 'parentSecondary',
        label: AppStrings.tryAsParentSecondary,
        subtitle: AppStrings.tryAsParentSecondaryDesc,
        email: 'parent.secondary@daskuul.demo',
        password: pwParentSecondary,
      ),
    );
  }
  if (pwStudent.length >= 6) {
    list.add(
      const DemoAccount(
        id: 'student',
        label: AppStrings.tryAsStudent,
        subtitle: AppStrings.tryAsStudentDesc,
        email: 'student@daskuul.demo',
        password: pwStudent,
      ),
    );
  }
  return List.unmodifiable(list);
}

final demoAccountsProvider = Provider<List<DemoAccount>>(
  (ref) => loadMobileDemoAccounts(),
);
