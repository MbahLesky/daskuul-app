import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../firebase/auth_service.dart';
import '../firebase/membership_service.dart';
import '../firebase/teacher_service.dart';
import '../models/models.dart';
import '../strings/app_strings.dart';
import '../theme/app_theme.dart';
import '../theme/design_tokens.g.dart';
import '../utils/date_formatters.dart';
import '../widgets/status_states.dart';
import '../widgets/sync_badge.dart';

class TeacherHomeTab extends ConsumerWidget {
  const TeacherHomeTab({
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
    final workspaceAsync = ref.watch(teacherWorkspaceProvider);
    final syncStatus = ref.watch(syncStatusProvider);
    final now = DateTime.now();

    return workspaceAsync.when(
      loading: () => const Center(child: LoadingStateCard()),
      error: (err, _) => Center(
        child: ErrorStateCard(
          title: AppStrings.schoolsErrorTitle,
          message: err.toString(),
          onRetry: () => ref.invalidate(teacherWorkspaceProvider),
        ),
      ),
      data: (workspace) {
        if (workspace == null) {
          return const Center(child: LoadingStateCard());
        }

        final teacherName = workspace.teacher != null
            ? workspace.teacher!.fullName
            : (user?.displayName?.trim().isNotEmpty == true
                ? user!.displayName!.trim()
                : AppStrings.roleTeacher);

        final assignments = workspace.assignmentsForTeacher(activeSchool.teacherId);
        final currentSeq = workspace.currentSequence(now);
        final isSchoolActive = activeSchool.schoolStatus == 'active';

        // Build deadline to-do notice when current sequence has a markDeadline
        String? deadlineNote;
        bool isDeadlineUrgent = false;
        if (currentSeq != null && currentSeq.markDeadline.isNotEmpty) {
          final parsedDeadline = DateTime.tryParse(currentSeq.markDeadline);
          if (parsedDeadline != null) {
            final daysLeft = parsedDeadline
                .difference(DateTime(now.year, now.month, now.day))
                .inDays;
            if (daysLeft < 0) {
              deadlineNote =
                  'Sequence ${currentSeq.order} marks were due ${-daysLeft} day${daysLeft == -1 ? '' : 's'} ago';
              isDeadlineUrgent = true;
            } else if (daysLeft == 0) {
              deadlineNote = 'Sequence ${currentSeq.order} marks due today';
              isDeadlineUrgent = true;
            } else if (daysLeft <= 14) {
              deadlineNote =
                  'Sequence ${currentSeq.order} marks due in $daysLeft day${daysLeft == 1 ? '' : 's'}';
            }
          }
        }

        final firstAssignment = assignments.isNotEmpty ? assignments.first : null;

        return ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            // School switcher selector matching T01
            InkWell(
              onTap: onOpenSchoolSwitcher,
              borderRadius: BorderRadius.circular(AppRadius.control),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        activeSchool.schoolName,
                        style: AppTypographyTokens.bodyMd.copyWith(
                          color: colors.textMuted,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Icon(
                      Icons.keyboard_arrow_down_outlined,
                      size: AppSpacing.lg,
                      color: colors.textMuted,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),

            // Greeting matching T01
            Text(
              '${greetingForHour(now.hour)},\n$teacherName',
              style: AppTypographyTokens.headingXl.copyWith(color: colors.text),
            ),
            const SizedBox(height: AppSpacing.md),

            if (!isSchoolActive) ...[
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: colors.warningSoft,
                  borderRadius: BorderRadius.circular(AppRadius.control),
                ),
                child: Text(
                  AppStrings.schoolInactiveBanner,
                  style: AppTypographyTokens.labelMd.copyWith(
                    color: colors.onWarningSoft,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],

            if (syncStatus == SyncStatus.willSync ||
                syncStatus == SyncStatus.offline) ...[
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: colors.warningSoft,
                  borderRadius: BorderRadius.circular(AppRadius.control),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.cloud_off_outlined,
                      size: AppSpacing.lg,
                      color: colors.onWarningSoft,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        syncStatus == SyncStatus.willSync
                            ? AppStrings.pendingSyncHomeNotice
                            : AppStrings.offlineBanner,
                        style: AppTypographyTokens.labelMd.copyWith(
                          color: colors.onWarningSoft,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],

            // Today card matching T01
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
                    AppStrings.todayCardTitle,
                    style: AppTypographyTokens.headingSm.copyWith(color: colors.text),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    formatLongDate(now),
                    style: AppTypographyTokens.bodyMd.copyWith(color: colors.textMuted),
                  ),
                  if (firstAssignment != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          formatTime24(now),
                          style: AppTypographyTokens.headingLg.copyWith(
                            color: colors.text,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            firstAssignment.displayTitle,
                            style: AppTypographyTokens.bodyMedium.copyWith(
                              color: colors.text,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),

            // To do section with deadline chip
            if (deadlineNote != null) ...[
              const SizedBox(height: AppSpacing.lg),
              Text(
                AppStrings.todoHeading,
                style: AppTypographyTokens.headingMd.copyWith(color: colors.text),
              ),
              const SizedBox(height: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                decoration: BoxDecoration(
                  color: isDeadlineUrgent ? colors.errorSoft : colors.warningSoft,
                  borderRadius: BorderRadius.circular(AppRadius.control),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.schedule_outlined,
                      size: AppSpacing.lg,
                      color: isDeadlineUrgent
                          ? colors.onErrorSoft
                          : colors.onWarningSoft,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        deadlineNote,
                        style: AppTypographyTokens.labelLg.copyWith(
                          color: isDeadlineUrgent
                              ? colors.onErrorSoft
                              : colors.onWarningSoft,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: AppSpacing.lg),

            // My classes section matching T01
            Text(
              AppStrings.myClassesHeading,
              style: AppTypographyTokens.headingMd.copyWith(color: colors.text),
            ),
            const SizedBox(height: AppSpacing.sm),

            if (assignments.isEmpty)
              const EmptyStateCard(
                title: AppStrings.noClassesAssignedTitle,
                description: AppStrings.noClassesAssignedDesc,
                icon: Icons.class_outlined,
              )
            else
              ...assignments.map((item) {
                final isPrimaryDailyOnly =
                    item.teachingModel == TeachingModel.classTeacher &&
                        item.classSubject == null;

                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Container(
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
                          item.displayTitle,
                          style: AppTypographyTokens.headingSm.copyWith(
                            color: colors.text,
                          ),
                        ),
                        if (isPrimaryDailyOnly) ...[
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            AppStrings.dailyRollCallLabel,
                            style: AppTypographyTokens.labelMd.copyWith(
                              color: colors.textMuted,
                            ),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.md),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: isSchoolActive
                                    ? () {
                                        final uri = Uri(
                                          path: '/attendance/start',
                                          queryParameters: {
                                            'classId': item.schoolClass.id,
                                            if (item.subject != null &&
                                                item.teachingModel ==
                                                    TeachingModel.subjectTeacher)
                                              'subjectId': item.subject!.id,
                                          },
                                        );
                                        context.push(uri.toString());
                                      }
                                    : null,
                                child: const Text(AppStrings.attendanceAction),
                              ),
                            ),
                            if (item.classSubject != null) ...[
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: TextButton(
                                  style: TextButton.styleFrom(
                                    minimumSize: const Size(
                                      0,
                                      AppLayoutTokens.touchTargetMin,
                                    ),
                                  ),
                                  onPressed: () {
                                    context.push(
                                      '/marks/list?classSubjectId=${item.classSubject!.id}',
                                    );
                                  },
                                  child: const Text(AppStrings.marksAction),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }),
          ],
        );
      },
    );
  }
}
