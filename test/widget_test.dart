import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:daskuul_app/firebase/demo_accounts.dart';
import 'package:daskuul_app/firebase/membership_service.dart';
import 'package:daskuul_app/screens/sign_in_screen.dart';
import 'package:daskuul_app/strings/app_strings.dart';
import 'package:daskuul_app/theme/app_theme.dart';
import 'package:daskuul_app/theme/theme_provider.dart';
import 'package:daskuul_app/widgets/school_switcher_sheet.dart';
import 'package:daskuul_app/widgets/sync_badge.dart';
import 'package:daskuul_app/widgets/theme_selector.dart';

void main() {
  testWidgets('SignInScreen shows Daskuul wordmark and validates empty fields',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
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
          darkTheme: AppTheme.dark(),
          home: const SignInScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.appName), findsOneWidget);
    expect(find.text(AppStrings.continueWithGoogle), findsOneWidget);
    expect(find.text(AppStrings.syncSaved), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, AppStrings.signInButton));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.missingCredentialsError), findsOneWidget);
  });

  testWidgets('ThemeSelector switches between light and dark theme modes',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    late WidgetRef capturedRef;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: Consumer(
          builder: (context, ref, _) {
            capturedRef = ref;
            return MaterialApp(
              theme: AppTheme.light(),
              darkTheme: AppTheme.dark(),
              themeMode: ref.watch(themeModeProvider),
              home: const Scaffold(body: Center(child: ThemeSelector())),
            );
          },
        ),
      ),
    );

    await tester.tap(find.text(AppStrings.themeDark));
    await tester.pumpAndSettle();
    expect(capturedRef.read(themeModeProvider), ThemeMode.dark);
    expect(prefs.getString('daskuul_theme_mode'), 'dark');

    await tester.tap(find.text(AppStrings.themeLight));
    await tester.pumpAndSettle();
    expect(capturedRef.read(themeModeProvider), ThemeMode.light);
    expect(prefs.getString('daskuul_theme_mode'), 'light');
  });

  testWidgets('SchoolSwitcherSheet lists memberships and invokes selection',
      (WidgetTester tester) async {
    const memberships = [
      SchoolMembership(
        schoolId: 'school-secondary',
        schoolName: 'Demo Secondary School, Bamenda',
        schoolStatus: 'active',
        uid: 'u1',
        role: 'teacher',
        status: 'active',
      ),
      SchoolMembership(
        schoolId: 'school-primary',
        schoolName: 'Demo Primary School, Bamenda',
        schoolStatus: 'active',
        uid: 'u1',
        role: 'parent',
        status: 'active',
      ),
    ];

    SchoolMembership? picked;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: SchoolSwitcherSheet(
            memberships: memberships,
            activeSchoolId: 'school-secondary',
            onSelect: (m) => picked = m,
          ),
        ),
      ),
    );

    expect(find.text('Demo Secondary School, Bamenda'), findsOneWidget);
    expect(find.text('Demo Primary School, Bamenda'), findsOneWidget);
    expect(find.text(AppStrings.roleTeacher), findsOneWidget);
    expect(find.text(AppStrings.roleParent), findsOneWidget);

    await tester.tap(find.text('Demo Primary School, Bamenda'));
    await tester.pumpAndSettle();
    expect(picked?.schoolId, 'school-primary');
  });

  testWidgets('SignInScreen shows Demo mode Try as buttons only when configured and excludes Admin',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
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
          demoAccountsProvider.overrideWithValue(const [
            DemoAccount(
              id: 'teacherMaths',
              label: AppStrings.tryAsTeacherMaths,
              subtitle: AppStrings.tryAsTeacherMathsDesc,
              email: 'teacher.maths@daskuul.demo',
              password: 'fixture-only-not-secret',
            ),
            DemoAccount(
              id: 'parentMulti',
              label: AppStrings.tryAsParentMulti,
              subtitle: AppStrings.tryAsParentMultiDesc,
              email: 'parent.multi@daskuul.demo',
              password: 'fixture-only-not-secret',
            ),
          ]),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const SignInScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text(AppStrings.tryAsParentMulti));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.demoModeTitle), findsOneWidget);
    expect(find.text(AppStrings.tryAsTeacherMaths), findsOneWidget);
    expect(find.text(AppStrings.tryAsParentMulti), findsOneWidget);
    expect(find.textContaining('Try as Admin'), findsNothing);
  });
}
