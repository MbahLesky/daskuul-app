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
import '../widgets/flow_widgets.dart';
import '../widgets/status_states.dart';
import '../widgets/sync_badge.dart';

class MarksGridScreen extends ConsumerStatefulWidget {
  const MarksGridScreen({super.key, required this.assessmentId});

  final String assessmentId;

  @override
  ConsumerState<MarksGridScreen> createState() => _MarksGridScreenState();
}

class _MarksGridScreenState extends ConsumerState<MarksGridScreen> {
  final Map<String, TextEditingController> _controllers = {};
  final Map<String, bool> _absentFlags = {};
  final Map<String, String?> _rowErrors = {};
  bool _hydrated = false;
  bool _saving = false;
  bool _submittedLocallyOffline = false;
  String? _bannerNotice;

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _controllerFor(String studentId) {
    return _controllers.putIfAbsent(studentId, TextEditingController.new);
  }

  void _hydrateFromMarks(List<Student> students, List<Mark> marks) {
    if (_hydrated) return;
    final byStudent = {for (final m in marks) m.studentId: m};
    for (final student in students) {
      final existing = byStudent[student.id];
      final ctrl = _controllerFor(student.id);
      if (existing != null) {
        _absentFlags[student.id] = existing.absent;
        if (!existing.absent && existing.score != null) {
          ctrl.text = _formatEditableScore(existing.score!);
        } else {
          ctrl.text = '';
        }
      } else {
        _absentFlags[student.id] = false;
      }
      _rowErrors[student.id] = null;
    }
    _hydrated = true;
  }

  String _formatEditableScore(double score) {
    if (score == score.truncateToDouble()) {
      return score.toInt().toString();
    }
    final fixed = score.toStringAsFixed(2);
    return fixed.endsWith('0') ? fixed.substring(0, fixed.length - 1) : fixed;
  }

  void _onScoreChanged(String studentId, String value) {
    setState(() {
      _absentFlags[studentId] = false;
      _rowErrors[studentId] = validateMarkInput(value);
      _bannerNotice = null;
    });
  }

  void _toggleAbsent(String studentId) {
    setState(() {
      final next = !(_absentFlags[studentId] ?? false);
      _absentFlags[studentId] = next;
      if (next) {
        _controllerFor(studentId).clear();
        _rowErrors[studentId] = null;
      }
      _bannerNotice = null;
    });
  }

  Map<String, ({double? score, bool absent})> _collectEntries(
    List<Student> students,
  ) {
    final result = <String, ({double? score, bool absent})>{};
    for (final student in students) {
      final isAbs = _absentFlags[student.id] ?? false;
      if (isAbs) {
        result[student.id] = (score: null, absent: true);
        continue;
      }
      final raw = _controllerFor(student.id).text.trim();
      if (raw.isEmpty) continue;
      final parsed = double.tryParse(raw);
      if (parsed != null && validateMarkInput(raw) == null) {
        result[student.id] = (score: parsed, absent: false);
      }
    }
    return result;
  }

  int _errorCount(List<Student> students) {
    var count = 0;
    for (final s in students) {
      if (_rowErrors[s.id] != null) count += 1;
    }
    return count;
  }

  int _enteredCount(List<Student> students) {
    var count = 0;
    for (final s in students) {
      final isAbs = _absentFlags[s.id] ?? false;
      final text = _controllerFor(s.id).text.trim();
      if (isAbs || (text.isNotEmpty && _rowErrors[s.id] == null)) {
        count += 1;
      }
    }
    return count;
  }

  Future<void> _saveDraft({
    required String schoolId,
    required String teacherId,
    required List<Student> students,
  }) async {
    final user = ref.read(authStateProvider).valueOrNull;
    if (user == null) return;
    if (_errorCount(students) > 0) return;

    setState(() {
      _saving = true;
      _bannerNotice = null;
    });

    try {
      final entries = _collectEntries(students);
      final synced = await ref.read(teacherServiceProvider).saveDraftMarks(
            schoolId: schoolId,
            assessmentId: widget.assessmentId,
            teacherId: teacherId,
            actorUid: user.uid,
            entries: entries,
          );
      if (!mounted) return;
      setState(() {
        _bannerNotice = synced
            ? AppStrings.draftSavedMessage
            : AppStrings.queuedSyncNotice;
      });
    } catch (err) {
      if (!mounted) return;
      setState(() => _bannerNotice = err.toString());
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _confirmAndSubmit({
    required String schoolId,
    required String teacherId,
    required List<Student> students,
  }) async {
    if (_errorCount(students) > 0) return;
    final isOnline = ref.read(isOnlineProvider).valueOrNull ?? true;

    final confirmed = await showModalBottomSheet<bool>(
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
                  AppStrings.submitConfirmTitle,
                  style: AppTypographyTokens.headingLg
                      .copyWith(color: colors.text),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  AppStrings.submitConfirmBody,
                  style: AppTypographyTokens.bodyMd
                      .copyWith(color: colors.textMuted),
                ),
                if (!isOnline) ...[
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: colors.warningSoft,
                      borderRadius: BorderRadius.circular(AppRadius.control),
                    ),
                    child: Text(
                      AppStrings.submitOfflineWarning,
                      style: AppTypographyTokens.bodyMd
                          .copyWith(color: colors.onWarningSoft),
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                ElevatedButton(
                  onPressed: () => Navigator.of(ctx).pop(true),
                  child: Text(
                    isOnline
                        ? AppStrings.submitAndLockButton
                        : AppStrings.submitWhenOnlineButton,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton(
                  onPressed: () => Navigator.of(ctx).pop(false),
                  child: const Text(AppStrings.cancel),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (confirmed != true || !mounted) return;
    final user = ref.read(authStateProvider).valueOrNull;
    if (user == null) return;

    setState(() {
      _saving = true;
      _bannerNotice = null;
    });

    try {
      final entries = _collectEntries(students);
      final synced =
          await ref.read(teacherServiceProvider).submitAndLockAssessment(
                schoolId: schoolId,
                assessmentId: widget.assessmentId,
                teacherId: teacherId,
                actorUid: user.uid,
                entries: entries,
              );
      if (!mounted) return;
      setState(() {
        _submittedLocallyOffline = !synced;
      });
    } catch (err) {
      if (!mounted) return;
      setState(() => _bannerNotice = err.toString());
    } finally {
      if (mounted) {
        setState(() => _saving = false);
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

    final marksAsync = ref.watch(
      assessmentMarksProvider(
        (schoolId: activeSchool.schoolId, assessmentId: widget.assessmentId),
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.marksTitle),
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
          final assessment = workspace.assessments
              .where((a) => a.id == widget.assessmentId)
              .firstOrNull;
          if (assessment == null) {
            return const Center(child: LoadingStateCard());
          }

          final cs = workspace.classSubjectById(assessment.classSubjectId);
          final cls = cs != null ? workspace.classById(cs.classId) : null;
          final subj = cs != null ? workspace.subjectById(cs.subjectId) : null;
          final seq = workspace.activeYear?.sequences
              .where((s) => s.id == assessment.sequenceId)
              .firstOrNull;
          final students = cs != null
              ? workspace.activeStudentsInClass(cs.classId)
              : const <Student>[];
          final existingMarks = marksAsync.valueOrNull ?? const <Mark>[];
          final marksByStudent = {for (final m in existingMarks) m.studentId: m};

          if (!marksAsync.isLoading) {
            _hydrateFromMarks(students, existingMarks);
          }

          final isLocked = assessment.status == AssessmentStatus.submitted;
          final canEdit = !isLocked &&
              activeSchool.schoolStatus == 'active' &&
              activeSchool.teacherId != null &&
              cs?.teacherId == activeSchool.teacherId;

          final invalidCount = _errorCount(students);
          final entered = _enteredCount(students);
          final progress =
              students.isEmpty ? 0.0 : (entered / students.length).clamp(0.0, 1.0);

          final (Color statusFg, Color statusBg) = switch (assessment.status) {
            AssessmentStatus.submitted => (colors.primary, colors.primarySoft),
            AssessmentStatus.unlocked => (colors.warning, colors.warningSoft),
            AssessmentStatus.draft => (colors.textMuted, colors.surface),
          };

          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  children: [
                    if (!isLocked) ...[
                      const StepProgressStrip(
                        currentStep: 2,
                        totalSteps: 2,
                        stepTitle: AppStrings.stepMarksEnter,
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    // Header matching T07
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            cls?.name ?? '',
                            style: AppTypographyTokens.headingXl
                                .copyWith(color: colors.text),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.xs + 2,
                          ),
                          decoration: BoxDecoration(
                            color: statusBg,
                            borderRadius:
                                BorderRadius.circular(AppRadius.control),
                            border: Border.all(color: colors.border),
                          ),
                          child: Text(
                            AppStrings.assessmentStatusDisplay(
                              assessment.status.value,
                            ),
                            style: AppTypographyTokens.labelMd
                                .copyWith(color: statusFg),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      '${subj?.name ?? ''} · ${assessment.title}',
                      style: AppTypographyTokens.headingSm
                          .copyWith(color: colors.text),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      '${seq != null ? 'Sequence ${seq.order}' : assessment.sequenceId} · ${AppStrings.outOf20}',
                      style: AppTypographyTokens.bodyMd
                          .copyWith(color: colors.textMuted),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    if (isLocked) ...[
                      // T07 • Submitted marks.png locked card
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
                                Icon(
                                  Icons.lock_outline,
                                  size: AppSpacing.lg,
                                  color: colors.text,
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Text(
                                  AppStrings.marksLockedTitle,
                                  style: AppTypographyTokens.headingSm
                                      .copyWith(color: colors.text),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              _submittedLocallyOffline
                                  ? AppStrings.submittedQueuedBanner
                                  : AppStrings.marksLockedBody,
                              style: AppTypographyTokens.bodyMd
                                  .copyWith(color: colors.textMuted),
                            ),
                          ],
                        ),
                      ),
                    ] else ...[
                      // Progress indicator matching T07
                      const TipBanner(
                        message: AppStrings.marksEntryTip,
                        icon: Icons.edit_note_outlined,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        '$entered of ${students.length} entered',
                        style: AppTypographyTokens.bodyMd.copyWith(
                          color: colors.textMuted,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: AppSpacing.xs + 2,
                          backgroundColor: colors.border,
                          valueColor: AlwaysStoppedAnimation(colors.primary),
                        ),
                      ),
                    ],

                    if (_bannerNotice != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: colors.primarySoft,
                          borderRadius:
                              BorderRadius.circular(AppRadius.control),
                        ),
                        child: Text(
                          _bannerNotice!,
                          style: AppTypographyTokens.labelMd
                              .copyWith(color: colors.onPrimarySoft),
                        ),
                      ),
                    ],

                    const SizedBox(height: AppSpacing.md),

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
                              _StudentMarkRow(
                                student: students[i],
                                controller: _controllerFor(students[i].id),
                                absent: _absentFlags[students[i].id] ?? false,
                                errorText: _rowErrors[students[i].id],
                                isAdminEntered:
                                    marksByStudent[students[i].id]?.source ==
                                        MarkSource.admin,
                                editable: canEdit,
                                onScoreChanged: (v) =>
                                    _onScoreChanged(students[i].id, v),
                                onToggleAbsent: () =>
                                    _toggleAbsent(students[i].id),
                              ),
                            ],
                          ],
                        ),
                      ),
                  ],
                ),
              ),

              // Sticky Bottom Action Bar matching T07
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
                  child: isLocked
                      ? ElevatedButton(
                          onPressed: () => context.go('/'),
                          child: const Text(AppStrings.backToHome),
                        )
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (invalidCount > 0) ...[
                              Text(
                                'Fix $invalidCount mark${invalidCount == 1 ? '' : 's'} before submitting.',
                                style: AppTypographyTokens.labelLg
                                    .copyWith(color: colors.error),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                            ],
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: (!canEdit ||
                                            _saving ||
                                            invalidCount > 0)
                                        ? null
                                        : () => _saveDraft(
                                              schoolId: activeSchool.schoolId,
                                              teacherId:
                                                  activeSchool.teacherId!,
                                              students: students,
                                            ),
                                    child: const Text(
                                      AppStrings.saveDraftButton,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: ElevatedButton(
                                    onPressed: (!canEdit ||
                                            _saving ||
                                            invalidCount > 0 ||
                                            students.isEmpty)
                                        ? null
                                        : () => _confirmAndSubmit(
                                              schoolId: activeSchool.schoolId,
                                              teacherId:
                                                  activeSchool.teacherId!,
                                              students: students,
                                            ),
                                    child: Text(
                                      _saving
                                          ? AppStrings.submitting
                                          : AppStrings.submitMarksButton,
                                    ),
                                  ),
                                ),
                              ],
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

class _StudentMarkRow extends StatelessWidget {
  const _StudentMarkRow({
    required this.student,
    required this.controller,
    required this.absent,
    required this.errorText,
    required this.isAdminEntered,
    required this.editable,
    required this.onScoreChanged,
    required this.onToggleAbsent,
  });

  final Student student;
  final TextEditingController controller;
  final bool absent;
  final String? errorText;
  final bool isAdminEntered;
  final bool editable;
  final ValueChanged<String> onScoreChanged;
  final VoidCallback onToggleAbsent;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final hasError = errorText != null;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm + AppSpacing.xs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      student.fullName,
                      style: AppTypographyTokens.bodyMedium
                          .copyWith(color: colors.text),
                    ),
                    if (isAdminEntered) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: colors.warningSoft,
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                        ),
                        child: Text(
                          AppStrings.enteredByAdminBadge,
                          style: AppTypographyTokens.labelMd
                              .copyWith(color: colors.onWarningSoft),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),

              // Large tabular score input matching T07
              SizedBox(
                width: AppSpacing.xxl + AppSpacing.xl,
                child: TextField(
                  controller: controller,
                  enabled: editable && !absent,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textAlign: TextAlign.center,
                  style: AppTypographyTokens.markLg.copyWith(
                    color: absent ? colors.textMuted : colors.text,
                  ),
                  decoration: InputDecoration(
                    hintText: absent ? AppStrings.absLabel : '—',
                    hintStyle: AppTypographyTokens.headingSm.copyWith(
                      color: colors.textMuted,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.sm,
                    ),
                    fillColor: absent ? colors.mutedSurface : colors.surface,
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.control),
                      borderSide: BorderSide(
                        color: hasError ? colors.error : colors.border,
                        width: hasError ? 1.5 : 1,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.control),
                      borderSide: BorderSide(
                        color: hasError ? colors.error : colors.primary,
                        width: 2,
                      ),
                    ),
                  ),
                  onChanged: onScoreChanged,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),

              // ABS toggle button (>= 48px touch target) matching T07
              InkWell(
                onTap: editable ? onToggleAbsent : null,
                borderRadius: BorderRadius.circular(AppRadius.control),
                child: Container(
                  width: AppSpacing.xxl + AppSpacing.md,
                  height: AppLayoutTokens.touchTargetMin + AppSpacing.xs,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: absent ? colors.primarySoft : colors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.control),
                    border: Border.all(
                      color: absent ? colors.primary : colors.border,
                      width: absent ? 1.5 : 1,
                    ),
                  ),
                  child: Text(
                    AppStrings.absLabel,
                    style: AppTypographyTokens.labelLg.copyWith(
                      color: absent ? colors.primary : colors.textMuted,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (hasError) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              errorText!,
              style: AppTypographyTokens.labelMd.copyWith(color: colors.error),
            ),
          ],
        ],
      ),
    );
  }
}
