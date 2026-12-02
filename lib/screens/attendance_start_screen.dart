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

class AttendanceStartScreen extends ConsumerStatefulWidget {
  const AttendanceStartScreen({
    super.key,
    this.embedded = false,
    this.initialClassId,
    this.initialSubjectId,
  });

  final bool embedded;
  final String? initialClassId;
  final String? initialSubjectId;

  @override
  ConsumerState<AttendanceStartScreen> createState() =>
      _AttendanceStartScreenState();
}

class _AttendanceStartScreenState extends ConsumerState<AttendanceStartScreen> {
  String? _selectedKey;
  final _topicController = TextEditingController();
  bool _starting = false;
  String? _error;

  @override
  void dispose() {
    _topicController.dispose();
    super.dispose();
  }

  String _assignmentKey(TeacherClassAssignment a) =>
      '${a.schoolClass.id}|${a.subject?.id ?? ''}';

  TeacherClassAssignment? _resolveSelected(
    List<TeacherClassAssignment> options,
  ) {
    if (options.isEmpty) return null;
    if (_selectedKey != null) {
      for (final opt in options) {
        if (_assignmentKey(opt) == _selectedKey) return opt;
      }
    }
    if (widget.initialClassId != null) {
      for (final opt in options) {
        final classMatch = opt.schoolClass.id == widget.initialClassId;
        final subjectMatch = widget.initialSubjectId == null
            ? true
            : opt.subject?.id == widget.initialSubjectId;
        if (classMatch && subjectMatch) return opt;
      }
    }
    return options.first;
  }

  Future<void> _handleStartSession(
    SchoolMembership school,
    TeacherClassAssignment target,
  ) async {
    final user = ref.read(authStateProvider).valueOrNull;
    if (user == null) return;

    setState(() {
      _starting = true;
      _error = null;
    });

    try {
      final now = DateTime.now();
      final result = await ref.read(teacherServiceProvider).startAttendanceSession(
            schoolId: school.schoolId,
            classId: target.schoolClass.id,
            subjectId: target.teachingModel == TeachingModel.subjectTeacher
                ? target.subject?.id
                : null,
            date: formatIsoDate(now),
            startedByUid: user.uid,
            topic: target.teachingModel == TeachingModel.subjectTeacher
                ? _topicController.text.trim()
                : null,
          );
      if (!mounted) return;
      context.push('/attendance/register/${result.sessionId}');
    } catch (err) {
      if (!mounted) return;
      setState(() => _error = err.toString());
    } finally {
      if (mounted) {
        setState(() => _starting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final activeSchool = ref.watch(activeSchoolProvider);
    final workspaceAsync = ref.watch(teacherWorkspaceProvider);

    final body = activeSchool == null
        ? const Center(child: LoadingStateCard())
        : workspaceAsync.when(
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

              final allAssignments =
                  workspace.assignmentsForTeacher(activeSchool.teacherId);
              // Deduplicate daily classTeacher entries vs subject entries cleanly
              final options = <TeacherClassAssignment>[];
              final seen = <String>{};
              for (final a in allAssignments) {
                final key = _assignmentKey(a);
                if (seen.add(key)) {
                  options.add(a);
                }
              }

              if (options.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(AppSpacing.md),
                  child: EmptyStateCard(
                    title: AppStrings.noClassesAssignedTitle,
                    description: AppStrings.noClassesAssignedDesc,
                    icon: Icons.event_available_outlined,
                  ),
                );
              }

              final selected = _resolveSelected(options)!;
              final isPrimaryModel =
                  selected.teachingModel == TeachingModel.classTeacher &&
                      selected.subject == null;
              final isSchoolActive = activeSchool.schoolStatus == 'active';
              final now = DateTime.now();

              // Recent sessions for this teacher's classes
              final myClassIds =
                  options.map((o) => o.schoolClass.id).toSet();
              final recentSessions = workspace.attendanceSessions
                  .where((s) => myClassIds.contains(s.classId))
                  .take(8)
                  .toList(growable: false);

              return ListView(
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  const StepProgressStrip(
                    currentStep: 1,
                    totalSteps: 2,
                    stepTitle: AppStrings.stepAttendanceChoose,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (options.length > 1) ...[
                    Text(
                      isPrimaryModel
                          ? AppStrings.classLabel
                          : AppStrings.classAndSubjectLabel,
                      style: AppTypographyTokens.labelMd
                          .copyWith(color: colors.textMuted),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    DropdownButtonFormField<String>(
                      initialValue: _assignmentKey(selected),
                      decoration: const InputDecoration(),
                      items: options
                          .map(
                            (opt) => DropdownMenuItem(
                              value: _assignmentKey(opt),
                              child: Text(opt.displayTitle),
                            ),
                          )
                          .toList(),
                      onChanged: (val) => setState(() => _selectedKey = val),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],

                  if (isPrimaryModel) ...[
                    // T02 • Primary attendance.png (classTeacher one-tap card)
                    Text(
                      AppStrings.todaysAttendanceTitle,
                      style: AppTypographyTokens.headingXl
                          .copyWith(color: colors.text),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      decoration: BoxDecoration(
                        color: colors.surface,
                        borderRadius: BorderRadius.circular(AppRadius.card),
                        border: Border.all(color: colors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            '${AppStrings.takeTodaysAttendancePrefix} ${selected.schoolClass.name}',
                            style: AppTypographyTokens.headingLg
                                .copyWith(color: colors.text),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            formatLongDate(now),
                            style: AppTypographyTokens.bodyMd
                                .copyWith(color: colors.textMuted),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            AppStrings.oneRegisterWholeClass,
                            style: AppTypographyTokens.bodyMd
                                .copyWith(color: colors.textMuted),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          ElevatedButton(
                            onPressed: (!isSchoolActive || _starting)
                                ? null
                                : () =>
                                    _handleStartSession(activeSchool, selected),
                            child: Text(
                              _starting
                                  ? AppStrings.startingSession
                                  : AppStrings.startSessionButton,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      AppStrings.savedLocallyNote,
                      style: AppTypographyTokens.bodyMd
                          .copyWith(color: colors.textMuted),
                    ),
                  ] else ...[
                    // T02 • Start attendance.png (subjectTeacher lesson attendance)
                    Text(
                      AppStrings.startAttendanceTitle,
                      style: AppTypographyTokens.headingXl
                          .copyWith(color: colors.text),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      AppStrings.startAttendanceSubtitle,
                      style: AppTypographyTokens.bodyMd
                          .copyWith(color: colors.textMuted),
                    ),
                    const SizedBox(height: AppSpacing.md),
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
                            AppStrings.classAndSubjectLabel,
                            style: AppTypographyTokens.labelMd
                                .copyWith(color: colors.textMuted),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            selected.schoolClass.name,
                            style: AppTypographyTokens.headingMd
                                .copyWith(color: colors.text),
                          ),
                          if (selected.subject != null)
                            Text(
                              selected.subject!.name,
                              style: AppTypographyTokens.headingMd
                                  .copyWith(color: colors.text),
                            ),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            AppStrings.dateAndTimeLabel,
                            style: AppTypographyTokens.labelMd
                                .copyWith(color: colors.textMuted),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: AppSpacing.sm + AppSpacing.xs,
                            ),
                            decoration: BoxDecoration(
                              color: colors.background,
                              borderRadius:
                                  BorderRadius.circular(AppRadius.control),
                              border: Border.all(color: colors.border),
                            ),
                            child: Text(
                              formatLongDate(now),
                              style: AppTypographyTokens.bodyMd.copyWith(
                                color: colors.text,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      AppStrings.topicCoveredLabel,
                      style: AppTypographyTokens.labelLg
                          .copyWith(color: colors.text),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    TextField(
                      controller: _topicController,
                      maxLines: 1,
                      decoration: const InputDecoration(
                        hintText: AppStrings.topicCoveredHint,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      AppStrings.savedLocallyNote,
                      style: AppTypographyTokens.labelMd
                          .copyWith(color: colors.textMuted),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    ElevatedButton(
                      onPressed: (!isSchoolActive || _starting)
                          ? null
                          : () => _handleStartSession(activeSchool, selected),
                      child: Text(
                        _starting
                            ? AppStrings.startingSession
                            : AppStrings.startSessionButton,
                      ),
                    ),
                  ],

                  if (_error != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: colors.errorSoft,
                        borderRadius: BorderRadius.circular(AppRadius.control),
                      ),
                      child: Text(
                        _error!,
                        style: AppTypographyTokens.labelMd
                            .copyWith(color: colors.onErrorSoft),
                      ),
                    ),
                  ],

                  // Recent sessions (tap to resume or edit)
                  const SizedBox(height: AppSpacing.xl),
                  Text(
                    AppStrings.recentSessionsHeading,
                    style: AppTypographyTokens.headingMd
                        .copyWith(color: colors.text),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  if (recentSessions.isEmpty)
                    Text(
                      AppStrings.noSessionsYet,
                      style: AppTypographyTokens.bodyMd
                          .copyWith(color: colors.textMuted),
                    )
                  else
                    ...recentSessions.map((session) {
                      final cls = workspace.classById(session.classId);
                      final subj = session.subjectId != null
                          ? workspace.subjectById(session.subjectId!)
                          : null;
                      final isSubmitted =
                          session.status == AttendanceSessionStatus.submitted;

                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: InkWell(
                          onTap: () => context
                              .push('/attendance/register/${session.id}'),
                          borderRadius: BorderRadius.circular(AppRadius.card),
                          child: Container(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            decoration: BoxDecoration(
                              color: colors.surface,
                              borderRadius:
                                  BorderRadius.circular(AppRadius.card),
                              border: Border.all(color: colors.border),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        subj != null
                                            ? '${cls?.name ?? session.classId} · ${subj.name}'
                                            : (cls?.name ?? session.classId),
                                        style: AppTypographyTokens.bodyMedium
                                            .copyWith(color: colors.text),
                                      ),
                                      const SizedBox(height: AppSpacing.xs),
                                      Text(
                                        session.topic != null &&
                                                session.topic!.isNotEmpty
                                            ? '${session.date} · ${session.topic}'
                                            : session.date,
                                        style: AppTypographyTokens.labelMd
                                            .copyWith(
                                          color: colors.textMuted,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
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
                                    color: isSubmitted
                                        ? colors.primarySoft
                                        : colors.mutedSurface,
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.control,
                                    ),
                                  ),
                                  child: Text(
                                    isSubmitted
                                        ? AppStrings.sessionSubmitted
                                        : AppStrings.sessionOpen,
                                    style: AppTypographyTokens.labelMd.copyWith(
                                      color: isSubmitted
                                          ? colors.primary
                                          : colors.textMuted,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                ],
              );
            },
          );

    if (widget.embedded) {
      return body;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.attendanceTitle),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: AppSpacing.md),
            child: Center(child: SyncBadge()),
          ),
        ],
      ),
      body: SafeArea(child: body),
    );
  }
}
