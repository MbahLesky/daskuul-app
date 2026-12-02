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

class AttendanceRegisterScreen extends ConsumerStatefulWidget {
  const AttendanceRegisterScreen({super.key, required this.sessionId});

  final String sessionId;

  @override
  ConsumerState<AttendanceRegisterScreen> createState() =>
      _AttendanceRegisterScreenState();
}

class _AttendanceRegisterScreenState
    extends ConsumerState<AttendanceRegisterScreen> {
  final Map<String, AttendanceStatus> _drafts = {};
  bool _hydratedFromRecords = false;
  bool _submitting = false;
  bool _submittedDone = false;
  bool _syncedOnline = true;
  String? _error;

  void _hydrateIfNeeded(
    List<Student> students,
    List<AttendanceRecord> existingRecords,
  ) {
    if (_hydratedFromRecords) return;
    final byStudent = {for (final r in existingRecords) r.studentId: r.status};
    for (final student in students) {
      _drafts[student.id] = byStudent[student.id] ?? AttendanceStatus.present;
    }
    _hydratedFromRecords = true;
  }

  void _markAllPresent(List<Student> students) {
    setState(() {
      for (final student in students) {
        _drafts[student.id] = AttendanceStatus.present;
      }
    });
  }

  Future<void> _showStatusPicker(Student student) async {
    final current = _drafts[student.id] ?? AttendanceStatus.present;
    final picked = await showModalBottomSheet<AttendanceStatus>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        final colors = ctx.colors;
        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
              AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: AppSpacing.xl + AppSpacing.sm,
                    height: AppSpacing.xs,
                    decoration: BoxDecoration(
                      color: colors.border,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  student.fullName,
                  style: AppTypographyTokens.headingMd
                      .copyWith(color: colors.text),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  AppStrings.chooseAttendanceStatus,
                  style: AppTypographyTokens.labelMd
                      .copyWith(color: colors.textMuted),
                ),
                const SizedBox(height: AppSpacing.md),
                ...AttendanceStatus.values.map((status) {
                  final selected = status == current;
                  final (fg, bg) = _statusColors(colors, status);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: InkWell(
                      onTap: () => Navigator.of(ctx).pop(status),
                      borderRadius: BorderRadius.circular(AppRadius.control),
                      child: Container(
                        constraints: const BoxConstraints(
                          minHeight: AppLayoutTokens.touchTargetMin,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm,
                        ),
                        decoration: BoxDecoration(
                          color: selected ? bg : colors.surface,
                          borderRadius:
                              BorderRadius.circular(AppRadius.control),
                          border: Border.all(
                            color: selected ? fg : colors.border,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              AppStrings.attendanceStatusDisplay(status.value),
                              style: AppTypographyTokens.labelLg
                                  .copyWith(color: fg),
                            ),
                            if (selected)
                              Icon(
                                Icons.check_outlined,
                                color: fg,
                                size: AppSpacing.lg,
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );

    if (picked != null && mounted) {
      setState(() => _drafts[student.id] = picked);
    }
  }

  Future<void> _submit(
    String schoolId,
    AttendanceSession session,
    List<Student> students,
    List<AttendanceRecord> existingRecords,
  ) async {
    final user = ref.read(authStateProvider).valueOrNull;
    if (user == null) return;

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final statuses = <String, AttendanceStatus>{
        for (final s in students)
          s.id: _drafts[s.id] ?? AttendanceStatus.present,
      };
      final previous = <String, AttendanceStatus>{
        for (final r in existingRecords) r.studentId: r.status,
      };
      final synced =
          await ref.read(teacherServiceProvider).submitAttendanceSession(
                schoolId: schoolId,
                session: session,
                statusesByStudent: statuses,
                previousStatuses: previous,
                actorUid: user.uid,
              );
      if (!mounted) return;
      setState(() {
        _submittedDone = true;
        _syncedOnline = synced;
      });
    } catch (err) {
      if (!mounted) return;
      setState(() => _error = err.toString());
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final activeSchool = ref.watch(activeSchoolProvider);
    final workspaceAsync = ref.watch(teacherWorkspaceProvider);

    if (activeSchool == null) {
      return const Scaffold(body: Center(child: LoadingStateCard()));
    }

    final recordsAsync = ref.watch(
      attendanceRecordsProvider(
        (schoolId: activeSchool.schoolId, sessionId: widget.sessionId),
      ),
    );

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
      body: workspaceAsync.when(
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
          final session = workspace.attendanceSessions
              .where((s) => s.id == widget.sessionId)
              .firstOrNull;
          if (session == null) {
            return const Center(child: LoadingStateCard());
          }

          final cls = workspace.classById(session.classId);
          final subj = session.subjectId != null
              ? workspace.subjectById(session.subjectId!)
              : null;
          final students = workspace.activeStudentsInClass(session.classId);
          final records = recordsAsync.valueOrNull ?? const <AttendanceRecord>[];

          if (!recordsAsync.isLoading) {
            _hydrateIfNeeded(students, records);
          }

          if (_submittedDone) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      decoration: BoxDecoration(
                        color: colors.surface,
                        borderRadius: BorderRadius.circular(AppRadius.card),
                        border: Border.all(color: colors.border),
                      ),
                      child: Column(
                        children: [
                          Container(
                            width: AppSpacing.xxl,
                            height: AppSpacing.xxl,
                            decoration: BoxDecoration(
                              color: _syncedOnline
                                  ? colors.successSoft
                                  : colors.warningSoft,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              _syncedOnline
                                  ? Icons.check_outlined
                                  : Icons.schedule_outlined,
                              color: _syncedOnline
                                  ? colors.success
                                  : colors.warning,
                              size: AppSpacing.lg,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            AppStrings.attendanceSubmittedTitle,
                            style: AppTypographyTokens.headingLg
                                .copyWith(color: colors.text),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            _syncedOnline
                                ? AppStrings.attendanceSubmittedBody
                                : AppStrings.attendanceOfflineSubmittedBody,
                            style: AppTypographyTokens.bodyMd
                                .copyWith(color: colors.textMuted),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    ElevatedButton(
                      onPressed: () => context.go('/'),
                      child: const Text(AppStrings.backToHome),
                    ),
                  ],
                ),
              ),
            );
          }

          var presentCount = 0;
          var absentCount = 0;
          var lateCount = 0;
          var excusedCount = 0;
          for (final s in students) {
            switch (_drafts[s.id] ?? AttendanceStatus.present) {
              case AttendanceStatus.present:
                presentCount += 1;
              case AttendanceStatus.absent:
                absentCount += 1;
              case AttendanceStatus.late:
                lateCount += 1;
              case AttendanceStatus.excused:
                excusedCount += 1;
            }
          }

          final isAlreadySubmitted =
              session.status == AttendanceSessionStatus.submitted;

          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  children: [
                    const StepProgressStrip(
                      currentStep: 2,
                      totalSteps: 2,
                      stepTitle: AppStrings.stepAttendanceMark,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      cls?.name ?? session.classId,
                      style: AppTypographyTokens.headingXl
                          .copyWith(color: colors.text),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      subj != null
                          ? '${subj.name} · ${session.date}'
                          : '${AppStrings.dailyRollCallLabel} · ${session.date}',
                      style: AppTypographyTokens.bodyMd
                          .copyWith(color: colors.textMuted),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    const TipBanner(
                      message: AppStrings.attendanceRegisterTip,
                      icon: Icons.touch_app_outlined,
                    ),
                    const SizedBox(height: AppSpacing.md),

                    if (students.isNotEmpty) ...[
                      OutlinedButton(
                        onPressed: () => _markAllPresent(students),
                        child: const Text(AppStrings.markAllPresent),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],

                    if (_error != null) ...[
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: colors.errorSoft,
                          borderRadius:
                              BorderRadius.circular(AppRadius.control),
                        ),
                        child: Text(
                          _error!,
                          style: AppTypographyTokens.labelMd
                              .copyWith(color: colors.onErrorSoft),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],

                    if (students.isEmpty)
                      const EmptyStateCard(
                        title: AppStrings.noStudentsInClassTitle,
                        description: AppStrings.noStudentsInClassDesc,
                      )
                    else
                      Container(
                        decoration: BoxDecoration(
                          color: colors.surface,
                          borderRadius: BorderRadius.circular(AppRadius.card),
                          border: Border.all(color: colors.border),
                        ),
                        child: Column(
                          children: [
                            for (var i = 0; i < students.length; i += 1) ...[
                              if (i > 0)
                                Divider(height: 1, color: colors.border),
                              _StudentAttendanceRow(
                                student: students[i],
                                status: _drafts[students[i].id] ??
                                    AttendanceStatus.present,
                                onTap: () => _showStatusPicker(students[i]),
                              ),
                            ],
                          ],
                        ),
                      ),
                  ],
                ),
              ),

              // Sticky bottom summary & submit bar matching T03
              Container(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.sm + AppSpacing.xs,
                  AppSpacing.md,
                  AppSpacing.md,
                ),
                decoration: BoxDecoration(
                  color: colors.surface,
                  border: Border(top: BorderSide(color: colors.border)),
                ),
                child: SafeArea(
                  top: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        '${AppStrings.statusPresent} $presentCount · ${AppStrings.statusAbsent} $absentCount\n${AppStrings.statusLate} $lateCount · ${AppStrings.statusExcused} $excusedCount',
                        style: AppTypographyTokens.labelMd.copyWith(
                          color: colors.textMuted,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      ElevatedButton(
                        onPressed: (_submitting || students.isEmpty)
                            ? null
                            : () => _submit(
                                  activeSchool.schoolId,
                                  session,
                                  students,
                                  records,
                                ),
                        child: Text(
                          _submitting
                              ? AppStrings.submitting
                              : isAlreadySubmitted
                                  ? AppStrings.saveAttendanceEdits
                                  : AppStrings.submitAttendance,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

(Color fg, Color bg) _statusColors(AppColors colors, AttendanceStatus status) {
  return switch (status) {
    AttendanceStatus.present => (colors.success, colors.successSoft),
    AttendanceStatus.absent => (colors.error, colors.errorSoft),
    AttendanceStatus.late => (colors.warning, colors.warningSoft),
    AttendanceStatus.excused => (colors.textMuted, colors.mutedSurface),
  };
}

class _StudentAttendanceRow extends StatelessWidget {
  const _StudentAttendanceRow({
    required this.student,
    required this.status,
    required this.onTap,
  });

  final Student student;
  final AttendanceStatus status;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final (fg, bg) = _statusColors(colors, status);

    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(
          minHeight: AppLayoutTokens.touchTargetMin + AppSpacing.md,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: [
            Container(
              width: AppSpacing.xl + AppSpacing.sm,
              height: AppSpacing.xl + AppSpacing.sm,
              decoration: BoxDecoration(
                color: colors.mutedSurface,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                initialsFromName(student.firstName, student.lastName),
                style: AppTypographyTokens.labelMd
                    .copyWith(color: colors.textMuted),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                student.fullName,
                style: AppTypographyTokens.bodyMedium
                    .copyWith(color: colors.text),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Container(
              constraints: const BoxConstraints(
                minHeight: AppLayoutTokens.touchTargetMin - AppSpacing.sm,
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(AppRadius.control),
                border: Border.all(color: colors.border),
              ),
              alignment: Alignment.center,
              child: Text(
                AppStrings.attendanceStatusDisplay(status.value),
                style: AppTypographyTokens.labelMd.copyWith(color: fg),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
