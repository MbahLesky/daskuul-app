import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../firebase/auth_service.dart';
import '../firebase/membership_service.dart';
import '../strings/app_strings.dart';
import '../theme/app_theme.dart';
import '../theme/design_tokens.g.dart';
import '../widgets/sync_badge.dart';
import '../widgets/theme_selector.dart';

class ProfileTab extends ConsumerWidget {
  const ProfileTab({
    super.key,
    required this.activeSchool,
    required this.memberships,
    required this.onOpenSchoolSwitcher,
  });

  final SchoolMembership activeSchool;
  final List<SchoolMembership> memberships;
  final VoidCallback onOpenSchoolSwitcher;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final user = ref.watch(authStateProvider).valueOrNull;
    final isOnline = ref.watch(isOnlineProvider).valueOrNull ?? true;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Text(
          AppStrings.settingsTitle,
          style: AppTypographyTokens.headingLg.copyWith(color: colors.text),
        ),
        const SizedBox(height: AppSpacing.md),

        // Active school card
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: colors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppStrings.activeSchoolSection,
                style: AppTypographyTokens.labelMd.copyWith(color: colors.textMuted),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                activeSchool.schoolName,
                style: AppTypographyTokens.headingMd.copyWith(color: colors.text),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                '${AppStrings.roleDisplay(activeSchool.role)} · ${AppStrings.schoolStatusDisplay(activeSchool.schoolStatus)}',
                style: AppTypographyTokens.bodyMd.copyWith(color: colors.textMuted),
              ),
              const SizedBox(height: AppSpacing.md),
              if (memberships.length > 1) ...[
                OutlinedButton(
                  onPressed: onOpenSchoolSwitcher,
                  child: const Text(AppStrings.switchSchoolAction),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              if (activeSchool.role == 'parent') ...[
                OutlinedButton(
                  onPressed: () => context.push('/link-child'),
                  child: const Text(AppStrings.linkAnotherChild),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              if (activeSchool.role != 'student')
                OutlinedButton(
                  onPressed: () => context.push('/onboarding'),
                  child: const Text(AppStrings.connectAnotherSchool),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // Theme card
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: colors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppStrings.themeLabel,
                style: AppTypographyTokens.headingSm.copyWith(color: colors.text),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                AppStrings.themeDescription,
                style: AppTypographyTokens.labelMd.copyWith(color: colors.textMuted),
              ),
              const SizedBox(height: AppSpacing.md),
              const ThemeSelector(),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // Connection & account card
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: colors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppStrings.connectionSection,
                style: AppTypographyTokens.labelMd.copyWith(color: colors.textMuted),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                isOnline ? AppStrings.onlineStatus : AppStrings.offlineStatus,
                style: AppTypographyTokens.bodyMedium.copyWith(color: colors.text),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                AppStrings.offlineCacheReady,
                style: AppTypographyTokens.labelMd.copyWith(color: colors.textMuted),
              ),
              const Divider(height: AppSpacing.lg),
              Text(
                AppStrings.accountSection,
                style: AppTypographyTokens.labelMd.copyWith(color: colors.textMuted),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                user?.displayName?.isNotEmpty == true
                    ? user!.displayName!
                    : (user?.email ?? ''),
                style: AppTypographyTokens.bodyMedium.copyWith(color: colors.text),
              ),
              if (user?.email != null && user!.email!.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  user.email!,
                  style: AppTypographyTokens.labelMd.copyWith(color: colors.textMuted),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              OutlinedButton.icon(
                onPressed: () => ref.read(authServiceProvider).signOut(),
                icon: const Icon(Icons.logout_outlined),
                label: const Text(AppStrings.signOut),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
