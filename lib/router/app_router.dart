import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../firebase/auth_service.dart';
import '../firebase/membership_service.dart';
import '../screens/assessments_list_screen.dart';
import '../screens/attendance_register_screen.dart';
import '../screens/attendance_start_screen.dart';
import '../screens/child_hub_screen.dart';
import '../screens/create_assessment_screen.dart';
import '../screens/link_child_screen.dart';
import '../screens/marks_grid_screen.dart';
import '../screens/onboarding_screen.dart';
import '../screens/shell_home_screen.dart';
import '../screens/sign_in_screen.dart';
import '../widgets/school_switcher_sheet.dart';
import '../widgets/status_states.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final authAsync = ref.watch(authStateProvider);

  return GoRouter(
    initialLocation: '/sign-in',
    redirect: (context, state) {
      if (authAsync.isLoading) {
        return null;
      }
      final isSignedIn = authAsync.valueOrNull != null;
      final isOnSignIn = state.matchedLocation == '/sign-in';

      if (!isSignedIn && !isOnSignIn) {
        return '/sign-in';
      }
      if (isSignedIn && isOnSignIn) {
        return '/';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/sign-in',
        builder: (context, state) {
          if (authAsync.isLoading) {
            return const Scaffold(
              body: Center(child: LoadingStateCard()),
            );
          }
          return const SignInScreen();
        },
      ),
      GoRoute(
        path: '/',
        builder: (context, state) {
          if (authAsync.isLoading) {
            return const Scaffold(
              body: Center(child: LoadingStateCard()),
            );
          }
          return const ShellHomeScreen();
        },
      ),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(allowBackToApp: true),
      ),
      GoRoute(
        path: '/link-child',
        builder: (context, state) {
          final modeParam = state.uri.queryParameters['mode'];
          return LinkChildScreen(
            initialMode: modeParam == 'search'
                ? LinkChildMode.search
                : LinkChildMode.code,
            initialSchoolId: state.uri.queryParameters['schoolId'],
          );
        },
      ),
      GoRoute(
        path: '/child/:studentId',
        builder: (context, state) {
          final tabParam = state.uri.queryParameters['tab'];
          final initialSubTab = switch (tabParam) {
            'marks' => 1,
            'attendance' => 2,
            'reportCard' => 3,
            _ => 0,
          };
          return _StandaloneChildRoute(
            studentId: state.pathParameters['studentId'] ?? '',
            initialSubTab: initialSubTab,
          );
        },
      ),
      GoRoute(
        path: '/attendance/start',
        builder: (context, state) => AttendanceStartScreen(
          initialClassId: state.uri.queryParameters['classId'],
          initialSubjectId: state.uri.queryParameters['subjectId'],
        ),
      ),
      GoRoute(
        path: '/attendance/register/:sessionId',
        builder: (context, state) => AttendanceRegisterScreen(
          sessionId: state.pathParameters['sessionId'] ?? '',
        ),
      ),
      GoRoute(
        path: '/marks/list',
        builder: (context, state) => AssessmentsListScreen(
          initialClassSubjectId: state.uri.queryParameters['classSubjectId'],
        ),
      ),
      GoRoute(
        path: '/marks/new',
        builder: (context, state) => CreateAssessmentScreen(
          initialClassSubjectId: state.uri.queryParameters['classSubjectId'],
        ),
      ),
      GoRoute(
        path: '/marks/grid/:assessmentId',
        builder: (context, state) => MarksGridScreen(
          assessmentId: state.pathParameters['assessmentId'] ?? '',
        ),
      ),
    ],
  );
});

class _StandaloneChildRoute extends ConsumerWidget {
  const _StandaloneChildRoute({
    required this.studentId,
    required this.initialSubTab,
  });

  final String studentId;
  final int initialSubTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final memberships =
        ref.watch(membershipsStreamProvider).valueOrNull?.memberships ??
            const <SchoolMembership>[];
    final activeSchool = ref.watch(activeSchoolProvider);
    if (activeSchool == null) {
      return const Scaffold(body: Center(child: LoadingStateCard()));
    }

    return ChildHubScreen(
      activeSchool: activeSchool,
      memberships: memberships,
      standalone: true,
      forcedStudentId: studentId,
      initialSubTab: initialSubTab,
      onOpenSchoolSwitcher: () {
        showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          builder: (sheetCtx) => SchoolSwitcherSheet(
            memberships: memberships,
            activeSchoolId: activeSchool.schoolId,
            onSelect: (selected) async {
              Navigator.of(sheetCtx).pop();
              await ref
                  .read(selectedSchoolIdProvider.notifier)
                  .selectSchool(selected.schoolId);
              if (context.mounted) {
                context.go('/');
              }
            },
          ),
        );
      },
    );
  }
}
