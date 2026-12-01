import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../firebase/membership_service.dart';
import '../firebase/parent_service.dart';
import '../strings/app_strings.dart';
import '../theme/app_theme.dart';
import '../theme/design_tokens.g.dart';
import '../widgets/school_switcher_sheet.dart';
import '../widgets/status_states.dart';
import '../widgets/sync_badge.dart';
import 'assessments_list_screen.dart';
import 'attendance_start_screen.dart';
import 'child_hub_screen.dart';
import 'children_list_screen.dart';
import 'onboarding_screen.dart';
import 'profile_tab.dart';
import 'teacher_home_tab.dart';

class ShellHomeScreen extends ConsumerStatefulWidget {
  const ShellHomeScreen({super.key});

  @override
  ConsumerState<ShellHomeScreen> createState() => _ShellHomeScreenState();
}

class _ShellHomeScreenState extends ConsumerState<ShellHomeScreen> {
  int _tabIndex = 0;
  int? _requestedChildSubTab;

  void _openSchoolSwitcher(
    List<SchoolMembership> memberships,
    SchoolMembership activeSchool,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => SchoolSwitcherSheet(
        memberships: memberships,
        activeSchoolId: activeSchool.schoolId,
        onSelect: (selected) async {
          Navigator.of(sheetContext).pop();
          ref.read(selectedChildIdProvider.notifier).state = null;
          await ref
              .read(selectedSchoolIdProvider.notifier)
              .selectSchool(selected.schoolId);
          if (mounted) {
            setState(() {
              _tabIndex = 0;
              _requestedChildSubTab = null;
            });
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final membershipsAsync = ref.watch(membershipsStreamProvider);
    final activeSchool = ref.watch(activeSchoolProvider);

    // Handle one-shot navigation requests (e.g. P01 'View marks' -> Progress -> Marks)
    final pendingNav = ref.watch(parentRequestedNavProvider);
    if (pendingNav != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref.read(parentRequestedNavProvider.notifier).state = null;
        setState(() {
          _tabIndex = pendingNav.shellTab;
          _requestedChildSubTab = pendingNav.childSubTab;
        });
      });
    }

    return membershipsAsync.when(
      loading: () => Scaffold(
        appBar: AppBar(
          title: Text(
            AppStrings.appName,
            style: AppTypographyTokens.headingMd.copyWith(color: colors.text),
          ),
          actions: const [
            Padding(
              padding: EdgeInsets.only(right: AppSpacing.md),
              child: Center(child: SyncBadge()),
            ),
          ],
        ),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(AppSpacing.md),
            child: LoadingStateCard(message: AppStrings.loadingSchools),
          ),
        ),
      ),
      error: (err, _) => Scaffold(
        appBar: AppBar(
          title: Text(
            AppStrings.appName,
            style: AppTypographyTokens.headingMd.copyWith(color: colors.text),
          ),
          actions: const [
            Padding(
              padding: EdgeInsets.only(right: AppSpacing.md),
              child: Center(child: SyncBadge()),
            ),
          ],
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: ErrorStateCard(
              title: AppStrings.schoolsErrorTitle,
              message: err.toString(),
              onRetry: () => ref.invalidate(membershipsStreamProvider),
            ),
          ),
        ),
      ),
      data: (result) {
        final memberships = result.memberships;

        // No school memberships yet -> launch M02 Onboarding directly
        if (memberships.isEmpty || activeSchool == null) {
          return const OnboardingScreen();
        }

        // Parent shell: Children (P02) | Progress (P03-P06) | Profile
        if (activeSchool.role == 'parent') {
          final safeTab = _tabIndex.clamp(0, 2);
          return Scaffold(
            appBar: AppBar(
              title: Text(
                AppStrings.appName,
                style:
                    AppTypographyTokens.headingMd.copyWith(color: colors.text),
              ),
              actions: const [
                Padding(
                  padding: EdgeInsets.only(right: AppSpacing.md),
                  child: Center(child: SyncBadge()),
                ),
              ],
            ),
            body: IndexedStack(
              index: safeTab,
              children: [
                ChildrenListScreen(
                  activeSchool: activeSchool,
                  memberships: memberships,
                  onOpenSchoolSwitcher: () =>
                      _openSchoolSwitcher(memberships, activeSchool),
                  onSelectChild: (student) {
                    ref.read(selectedChildIdProvider.notifier).state =
                        student.id;
                    setState(() {
                      _tabIndex = 1;
                      _requestedChildSubTab = 0;
                    });
                  },
                ),
                ChildHubScreen(
                  activeSchool: activeSchool,
                  memberships: memberships,
                  onOpenSchoolSwitcher: () =>
                      _openSchoolSwitcher(memberships, activeSchool),
                  requestedSubTab: _requestedChildSubTab,
                  onConsumedRequestedSubTab: () {
                    if (mounted) {
                      setState(() => _requestedChildSubTab = null);
                    }
                  },
                ),
                ProfileTab(
                  activeSchool: activeSchool,
                  memberships: memberships,
                  onOpenSchoolSwitcher: () =>
                      _openSchoolSwitcher(memberships, activeSchool),
                ),
              ],
            ),
            bottomNavigationBar: NavigationBar(
              selectedIndex: safeTab,
              onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.people_outline),
                  selectedIcon: Icon(Icons.people),
                  label: AppStrings.navChildren,
                ),
                NavigationDestination(
                  icon: Icon(Icons.school_outlined),
                  selectedIcon: Icon(Icons.school),
                  label: AppStrings.navProgress,
                ),
                NavigationDestination(
                  icon: Icon(Icons.person_outline),
                  selectedIcon: Icon(Icons.person),
                  label: AppStrings.navProfile,
                ),
              ],
            ),
          );
        }

        // Student shell (read-only): My progress (P03-P06) | Profile
        if (activeSchool.role == 'student') {
          final safeTab = _tabIndex.clamp(0, 1);
          return Scaffold(
            appBar: AppBar(
              title: Text(
                AppStrings.appName,
                style:
                    AppTypographyTokens.headingMd.copyWith(color: colors.text),
              ),
              actions: const [
                Padding(
                  padding: EdgeInsets.only(right: AppSpacing.md),
                  child: Center(child: SyncBadge()),
                ),
              ],
            ),
            body: IndexedStack(
              index: safeTab,
              children: [
                ChildHubScreen(
                  activeSchool: activeSchool,
                  memberships: memberships,
                  onOpenSchoolSwitcher: () =>
                      _openSchoolSwitcher(memberships, activeSchool),
                ),
                ProfileTab(
                  activeSchool: activeSchool,
                  memberships: memberships,
                  onOpenSchoolSwitcher: () =>
                      _openSchoolSwitcher(memberships, activeSchool),
                ),
              ],
            ),
            bottomNavigationBar: NavigationBar(
              selectedIndex: safeTab,
              onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.school_outlined),
                  selectedIcon: Icon(Icons.school),
                  label: AppStrings.navMyProgress,
                ),
                NavigationDestination(
                  icon: Icon(Icons.person_outline),
                  selectedIcon: Icon(Icons.person),
                  label: AppStrings.navProfile,
                ),
              ],
            ),
          );
        }

        // Teacher / SchoolAdmin mobile shell: Home | Attendance | Marks | Profile
        final safeTab = _tabIndex.clamp(0, 3);
        return Scaffold(
          appBar: AppBar(
            title: Text(
              AppStrings.appName,
              style: AppTypographyTokens.headingMd.copyWith(color: colors.text),
            ),
            actions: const [
              Padding(
                padding: EdgeInsets.only(right: AppSpacing.md),
                child: Center(child: SyncBadge()),
              ),
            ],
          ),
          body: IndexedStack(
            index: safeTab,
            children: [
              TeacherHomeTab(
                activeSchool: activeSchool,
                memberships: memberships,
                onOpenSchoolSwitcher: () =>
                    _openSchoolSwitcher(memberships, activeSchool),
              ),
              const AttendanceStartScreen(embedded: true),
              const AssessmentsListScreen(embedded: true),
              ProfileTab(
                activeSchool: activeSchool,
                memberships: memberships,
                onOpenSchoolSwitcher: () =>
                    _openSchoolSwitcher(memberships, activeSchool),
              ),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: safeTab,
            onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home),
                label: AppStrings.navHome,
              ),
              NavigationDestination(
                icon: Icon(Icons.event_available_outlined),
                selectedIcon: Icon(Icons.event_available),
                label: AppStrings.navAttendance,
              ),
              NavigationDestination(
                icon: Icon(Icons.article_outlined),
                selectedIcon: Icon(Icons.article),
                label: AppStrings.navMarks,
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline),
                selectedIcon: Icon(Icons.person),
                label: AppStrings.navProfile,
              ),
            ],
          ),
        );
      },
    );
  }
}
