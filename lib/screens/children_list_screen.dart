import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../firebase/membership_service.dart';
import '../firebase/parent_service.dart';
import '../models/models.dart';
import '../strings/app_strings.dart';
import '../theme/app_theme.dart';
import '../theme/design_tokens.g.dart';
import '../utils/date_formatters.dart';
import '../widgets/status_states.dart';
import '../widgets/sync_badge.dart';

/// P02 Children list for parents (with multi-school switcher, linked children,
/// + Link another child, and pending/reviewed search link requests).
class ChildrenListScreen extends ConsumerWidget {
  const ChildrenListScreen({
    super.key,
    required this.activeSchool,
    required this.memberships,
    required this.onOpenSchoolSwitcher,
    required this.onSelectChild,
  });

  final SchoolMembership activeSchool;
  final List<SchoolMembership> memberships;
  final VoidCallback onOpenSchoolSwitcher;
  final ValueChanged<Student> onSelectChild;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final workspaceAsync = ref.watch(parentSchoolWorkspaceProvider);
    final isOnline = ref.watch(isOnlineProvider).valueOrNull ?? true;

    return workspaceAsync.when(
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.md),
          child: LoadingStateCard(message: AppStrings.loading),
        ),
      ),
      error: (err, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: ErrorStateCard(
            title: AppStrings.schoolsErrorTitle,
            message: err.toString(),
            onRetry: () => ref.invalidate(parentSchoolWorkspaceProvider),
          ),
        ),
      ),
      data: (workspace) {
        final children = workspace?.children ?? const <Student>[];
        final requests = workspace?.linkRequests ?? const <LinkRequest>[];

        return ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            // School switcher header (M03 trigger)
            InkWell(
              onTap: memberships.length > 1 ? onOpenSchoolSwitcher : null,
              borderRadius: BorderRadius.circular(AppRadius.control),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        activeSchool.schoolName,
                        style: AppTypographyTokens.bodyMd.copyWith(
                          color: colors.textMuted,
                        ),
                      ),
                    ),
                    if (memberships.length > 1) ...[
                      const SizedBox(width: AppSpacing.xs),
                      Icon(
                        Icons.keyboard_arrow_down_outlined,
                        size: AppSpacing.lg,
                        color: colors.textMuted,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),

            Row(
              children: [
                Expanded(
                  child: Text(
                    AppStrings.childrenListTitle,
                    style: AppTypographyTokens.headingXl
                        .copyWith(color: colors.text),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => context.push('/link-child'),
                  icon: const Icon(Icons.add_outlined, size: AppSpacing.lg),
                  label: const Text(AppStrings.linkButton),
                ),
              ],
            ),

            if (!isOnline) ...[
              const SizedBox(height: AppSpacing.sm),
              const OfflineNoticeBanner(),
            ],

            const SizedBox(height: AppSpacing.md),

            if (children.isEmpty)
              EmptyStateCard(
                icon: Icons.family_restroom_outlined,
                title: AppStrings.noChildrenLinkedTitle,
                description: AppStrings.noChildrenLinkedDesc,
                actionLabel: AppStrings.linkChildTitle,
                onAction: () => context.push('/link-child'),
              )
            else ...[
              ...children.map((child) {
                final cls = workspace?.classById(child.classId);
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: InkWell(
                    onTap: () => onSelectChild(child),
                    borderRadius: BorderRadius.circular(AppRadius.card),
                    child: Container(
                      constraints: const BoxConstraints(
                        minHeight: AppLayoutTokens.touchTargetMin + AppSpacing.lg,
                      ),
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: colors.surface,
                        borderRadius: BorderRadius.circular(AppRadius.card),
                        border: Border.all(color: colors.border),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: AppSpacing.xxl,
                            height: AppSpacing.xxl,
                            decoration: BoxDecoration(
                              color: colors.primarySoft,
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              initialsFromName(child.firstName, child.lastName),
                              style: AppTypographyTokens.labelLg.copyWith(
                                color: colors.onPrimarySoft,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  child.fullName,
                                  style: AppTypographyTokens.headingSm
                                      .copyWith(color: colors.text),
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                Text(
                                  cls != null
                                      ? (child.matricule != null &&
                                              child.matricule!.isNotEmpty
                                          ? '${cls.name} · ${child.matricule}'
                                          : cls.name)
                                      : activeSchool.schoolName,
                                  style: AppTypographyTokens.bodyMd
                                      .copyWith(color: colors.textMuted),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_outlined,
                            color: colors.textMuted,
                            size: AppSpacing.lg,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
              const SizedBox(height: AppSpacing.sm),
              OutlinedButton.icon(
                onPressed: () => context.push('/link-child'),
                icon: const Icon(Icons.person_add_alt_1_outlined),
                label: const Text(AppStrings.linkAnotherChild),
              ),
            ],

            if (requests.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.lg),
              Text(
                AppStrings.pendingLinkRequestsHeading,
                style: AppTypographyTokens.headingSm
                    .copyWith(color: colors.text),
              ),
              const SizedBox(height: AppSpacing.sm),
              ...requests.map((req) {
                final (fg, bg) = switch (req.status) {
                  LinkRequestStatus.approved => (
                      colors.onSuccessSoft,
                      colors.successSoft,
                    ),
                  LinkRequestStatus.rejected => (
                      colors.onErrorSoft,
                      colors.errorSoft,
                    ),
                  LinkRequestStatus.pending => (
                      colors.onWarningSoft,
                      colors.warningSoft,
                    ),
                };
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(AppRadius.card),
                      border: Border.all(color: colors.border),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                req.studentName,
                                style: AppTypographyTokens.labelLg
                                    .copyWith(color: colors.text),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                '${req.relationship} · ${formatShortIsoDate(formatIsoDate(req.createdAt))}',
                                style: AppTypographyTokens.labelMd
                                    .copyWith(color: colors.textMuted),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: AppSpacing.xs,
                          ),
                          decoration: BoxDecoration(
                            color: bg,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                          child: Text(
                            AppStrings.linkRequestStatusDisplay(req.status.value),
                            style: AppTypographyTokens.labelSm
                                .copyWith(color: fg),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ],
        );
      },
    );
  }
}
