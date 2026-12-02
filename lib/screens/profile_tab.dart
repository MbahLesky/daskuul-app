import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../firebase/auth_service.dart';
import '../firebase/membership_service.dart';
import '../strings/app_strings.dart';
import '../theme/app_theme.dart';
import '../theme/design_tokens.g.dart';
import '../widgets/flow_widgets.dart';
import '../widgets/status_states.dart';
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
          style: AppTypographyTokens.headingXl.copyWith(color: colors.text),
        ),
        if (!isOnline) ...[
          const SizedBox(height: AppSpacing.md),
          const OfflineNoticeBanner(),
        ],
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
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const IconBadge(icon: Icons.school_outlined, compact: true),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppStrings.activeSchoolSection,
                          style: AppTypographyTokens.labelMd
                              .copyWith(color: colors.textMuted),
                        ),
                        Text(
                          activeSchool.schoolName,
                          style: AppTypographyTokens.headingSm
                              .copyWith(color: colors.text),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: colors.primarySoft,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    AppStrings.roleDisplay(activeSchool.role),
                    style: AppTypographyTokens.labelMd
                        .copyWith(color: colors.primary),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              if (memberships.length > 1) ...[
                OutlinedButton.icon(
                  onPressed: onOpenSchoolSwitcher,
                  icon: const Icon(Icons.swap_horiz_outlined),
                  label: const Text(AppStrings.switchSchoolAction),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              if (activeSchool.role == 'parent') ...[
                OutlinedButton.icon(
                  onPressed: () => context.push('/link-child'),
                  icon: const Icon(Icons.person_add_alt_1_outlined),
                  label: const Text(AppStrings.linkAnotherChild),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              if (activeSchool.role != 'student')
                OutlinedButton.icon(
                  onPressed: () => context.push('/onboarding'),
                  icon: const Icon(Icons.add_business_outlined),
                  label: const Text(AppStrings.connectAnotherSchool),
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
              Row(
                children: [
                  const IconBadge(icon: Icons.palette_outlined, compact: true),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppStrings.themeLabel,
                          style: AppTypographyTokens.headingSm
                              .copyWith(color: colors.text),
                        ),
                        Text(
                          AppStrings.themeDescription,
                          style: AppTypographyTokens.labelMd
                              .copyWith(color: colors.textMuted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              const ThemeSelector(),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // Account card (clean, no developer jargon)
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: colors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const IconBadge(icon: Icons.person_outline, compact: true),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppStrings.accountSection,
                          style: AppTypographyTokens.labelMd
                              .copyWith(color: colors.textMuted),
                        ),
                        Text(
                          user?.displayName?.isNotEmpty == true
                              ? user!.displayName!
                              : (user?.email ?? ''),
                          style: AppTypographyTokens.bodyMedium
                              .copyWith(color: colors.text),
                        ),
                        if (user?.email != null && user!.email!.isNotEmpty)
                          Text(
                            user.email!,
                            style: AppTypographyTokens.labelMd
                                .copyWith(color: colors.textMuted),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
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
