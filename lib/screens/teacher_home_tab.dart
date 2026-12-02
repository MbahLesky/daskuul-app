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
import '../widgets/flow_widgets.dart';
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
        final todayIso = formatIsoDate(now);
        final myClassIds = assignments.map((a) => a.schoolClass.id).toSet();
        final todaySessionCount = workspace.attendanceSessions
            .where((s) => s.date == todayIso && myClassIds.contains(s.classId))
            .length;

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
            SchoolPillButton(
              schoolName: activeSchool.schoolName,
              canSwitch: memberships.length > 1,
              onTap: onOpenSchoolSwitcher,
            ),
            const SizedBox(height: AppSpacing.md),

            // Rich Hero Summary Card
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(AppRadius.card),
                border: Border.all(
                  color: colors.primary.withValues(alpha: 0.25),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${greetingForHour(now.hour)},',
                              style: AppTypographyTokens.bodyMd.copyWith(
                                color: colors.textMuted,
                              ),
                            ),
                            Text(
                              teacherName,
                              style: AppTypographyTokens.headingLg.copyWith(
                                color: colors.text,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              formatLongDate(now),
                              style: AppTypographyTokens.labelMd.copyWith(
                                color: colors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const IconBadge(icon: Icons.today_outlined),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    children: [
                      _HeroStatPill(
                        icon: Icons.class_outlined,
                        label: AppStrings.classesCountLabel(assignments.length),
                        bg: colors.primarySoft,
                        fg: colors.primary,
                      ),
                      _HeroStatPill(
                        icon: Icons.event_available_outlined,
                        label: AppStrings.sessionsTodayCountLabel(
                          todaySessionCount,
                        ),
                        bg: colors.successSoft,
                        fg: colors.onSuccessSoft,
                      ),
                    ],
                  ),
                  if (firstAssignment != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    ElevatedButton.icon(
                      onPressed: isSchoolActive
                          ? () {
                              final uri = Uri(
                                path: '/attendance/start',
                                queryParameters: {
                                  'classId': firstAssignment.schoolClass.id,
                                  if (firstAssignment.subject != null &&
                                      firstAssignment.teachingModel ==
                                          TeachingModel.subjectTeacher)
                                    'subjectId': firstAssignment.subject!.id,
                                },
                              );
                              context.push(uri.toString());
                            }
                          : null,
                      icon: const Icon(
                        Icons.event_available_outlined,
                        size: AppSpacing.md + AppSpacing.xs,
                      ),
                      label: const Text(AppStrings.takeAttendanceCta),
                    ),
                  ],
                ],
              ),
            ),

            if (!isSchoolActive) ...[
              const SizedBox(height: AppSpacing.md),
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
            ],

            if (syncStatus == SyncStatus.willSync ||
                syncStatus == SyncStatus.offline) ...[
              const SizedBox(height: AppSpacing.md),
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
            ],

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
                  vertical: AppSpacing.sm + AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: isDeadlineUrgent ? colors.errorSoft : colors.warningSoft,
                  borderRadius: BorderRadius.circular(AppRadius.card),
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

            // My classes section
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
                final studentCount =
                    workspace.activeStudentsInClass(item.schoolClass.id).length;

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
                        Row(
                          children: [
                            const IconBadge(
                              icon: Icons.menu_book_outlined,
                              compact: true,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.displayTitle,
                                    style: AppTypographyTokens.headingSm.copyWith(
                                      color: colors.text,
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.xs),
                                  Text(
                                    isPrimaryDailyOnly
                                        ? '${AppStrings.studentsCountLabel(studentCount)} · ${AppStrings.dailyRollCallLabel}'
                                        : AppStrings.studentsCountLabel(
                                            studentCount,
                                          ),
                                    style: AppTypographyTokens.labelMd.copyWith(
                                      color: colors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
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
                                icon: const Icon(
                                  Icons.fact_check_outlined,
                                  size: AppSpacing.md + AppSpacing.xs,
                                ),
                                label: const Text(AppStrings.attendanceAction),
                              ),
                            ),
                            if (item.classSubject != null) ...[
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () {
                                    context.push(
                                      '/marks/list?classSubjectId=${item.classSubject!.id}',
                                    );
                                  },
                                  icon: const Icon(
                                    Icons.edit_note_outlined,
                                    size: AppSpacing.md + AppSpacing.xs,
                                  ),
                                  label: const Text(AppStrings.marksAction),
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

class _HeroStatPill extends StatelessWidget {
  const _HeroStatPill({
    required this.icon,
    required this.label,
    required this.bg,
    required this.fg,
  });

  final IconData icon;
  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm + AppSpacing.xs,
        vertical: AppSpacing.xs + 2,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: AppSpacing.md, color: fg),
          const SizedBox(width: AppSpacing.xs),
          Text(
            label,
            style: AppTypographyTokens.labelMd.copyWith(
              color: fg,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
