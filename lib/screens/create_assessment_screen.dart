import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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

class CreateAssessmentScreen extends ConsumerStatefulWidget {
  const CreateAssessmentScreen({super.key, this.initialClassSubjectId});

  final String? initialClassSubjectId;

  @override
  ConsumerState<CreateAssessmentScreen> createState() =>
      _CreateAssessmentScreenState();
}

class _CreateAssessmentScreenState
    extends ConsumerState<CreateAssessmentScreen> {
  String? _classSubjectId;
  String? _sequenceId;
  AssessmentType _type = AssessmentType.test;
  final _titleController = TextEditingController(text: 'Test 1');
  DateTime _selectedDate = DateTime.now();
  bool _creating = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _classSubjectId = widget.initialClassSubjectId;
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
    );
    if (picked != null && mounted) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _create(
    String schoolId,
    String classSubjectId,
    String sequenceId,
  ) async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      setState(() => _error = AppStrings.assessmentTitleRequired);
      return;
    }

    setState(() {
      _creating = true;
      _error = null;
    });

    try {
      final result =
          await ref.read(teacherServiceProvider).createDraftAssessment(
                schoolId: schoolId,
                classSubjectId: classSubjectId,
                sequenceId: sequenceId,
                type: _type,
                title: title,
                date: formatIsoDate(_selectedDate),
              );
      if (!mounted) return;
      context.pushReplacement('/marks/grid/${result.assessmentId}');
    } catch (err) {
      if (!mounted) return;
      setState(() => _error = err.toString());
    } finally {
      if (mounted) {
        setState(() => _creating = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final activeSchool = ref.watch(activeSchoolProvider);
    final workspaceAsync = ref.watch(teacherWorkspaceProvider);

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
      body: SafeArea(
        child: activeSchool == null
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

                  final myCS =
                      workspace.classSubjectsForTeacher(activeSchool.teacherId);
                  final year = workspace.activeYear;
                  final sequences = year != null
                      ? ([...year.sequences]
                        ..sort((a, b) => a.order.compareTo(b.order)))
                      : const <SequenceConfig>[];

                  if (myCS.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.all(AppSpacing.md),
                      child: EmptyStateCard(
                        title: AppStrings.noClassesAssignedTitle,
                        description: AppStrings.noClassesAssignedDesc,
                      ),
                    );
                  }

                  if (sequences.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.all(AppSpacing.md),
                      child: EmptyStateCard(
                        title: AppStrings.createAssessmentTitle,
                        description: AppStrings.assessmentNoYearError,
                      ),
                    );
                  }

                  final resolvedCSId = myCS.any((c) => c.id == _classSubjectId)
                      ? _classSubjectId!
                      : myCS.first.id;
                  final defaultSeq =
                      workspace.currentSequence(DateTime.now()) ??
                          sequences.first;
                  final resolvedSeqId =
                      sequences.any((s) => s.id == _sequenceId)
                          ? _sequenceId!
                          : defaultSeq.id;

                  return ListView(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    children: [
                      const StepProgressStrip(
                        currentStep: 1,
                        totalSteps: 2,
                        stepTitle: AppStrings.stepMarksDetails,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        AppStrings.createAssessmentTitle,
                        style: AppTypographyTokens.headingXl
                            .copyWith(color: colors.text),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        AppStrings.createAssessmentSubtitle,
                        style: AppTypographyTokens.bodyMd
                            .copyWith(color: colors.textMuted),
                      ),
                      const SizedBox(height: AppSpacing.lg),

                      Text(
                        AppStrings.classAndSubjectLabel,
                        style: AppTypographyTokens.labelLg
                            .copyWith(color: colors.text),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      DropdownButtonFormField<String>(
                        initialValue: resolvedCSId,
                        decoration: const InputDecoration(),
                        items: myCS.map((cs) {
                          final cls = workspace.classById(cs.classId);
                          final subj = workspace.subjectById(cs.subjectId);
                          return DropdownMenuItem(
                            value: cs.id,
                            child: Text(
                              '${cls?.name ?? cs.classId} · ${subj?.name ?? cs.subjectId}',
                            ),
                          );
                        }).toList(),
                        onChanged: (val) =>
                            setState(() => _classSubjectId = val),
                      ),
                      const SizedBox(height: AppSpacing.md),

                      Text(
                        AppStrings.assessmentTypeLabel,
                        style: AppTypographyTokens.labelLg
                            .copyWith(color: colors.text),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Row(
                        children: AssessmentType.values.map((t) {
                          final selected = t == _type;
                          return Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(
                                right: t == AssessmentType.exam
                                    ? 0
                                    : AppSpacing.sm,
                              ),
                              child: InkWell(
                                onTap: () => setState(() => _type = t),
                                borderRadius:
                                    BorderRadius.circular(AppRadius.control),
                                child: Container(
                                  constraints: const BoxConstraints(
                                    minHeight: AppLayoutTokens.touchTargetMin,
                                  ),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? colors.primarySoft
                                        : colors.surface,
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.control,
                                    ),
                                    border: Border.all(
                                      color: selected
                                          ? colors.primary
                                          : colors.border,
                                    ),
                                  ),
                                  child: Text(
                                    AppStrings.assessmentTypeDisplay(t.value),
                                    style: AppTypographyTokens.labelLg.copyWith(
                                      color: selected
                                          ? colors.primary
                                          : colors.text,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: AppSpacing.md),

                      Text(
                        AppStrings.assessmentTitleLabel,
                        style: AppTypographyTokens.labelLg
                            .copyWith(color: colors.text),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      TextField(
                        controller: _titleController,
                        decoration: const InputDecoration(
                          hintText: AppStrings.assessmentTitleHint,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),

                      Text(
                        AppStrings.assessmentSequenceLabel,
                        style: AppTypographyTokens.labelLg
                            .copyWith(color: colors.text),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      DropdownButtonFormField<String>(
                        initialValue: resolvedSeqId,
                        decoration: const InputDecoration(),
                        items: sequences.map((seq) {
                          return DropdownMenuItem(
                            value: seq.id,
                            child: Text('Sequence ${seq.order}'),
                          );
                        }).toList(),
                        onChanged: (val) => setState(() => _sequenceId = val),
                      ),
                      const SizedBox(height: AppSpacing.md),

                      Text(
                        AppStrings.assessmentDateLabel,
                        style: AppTypographyTokens.labelLg
                            .copyWith(color: colors.text),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      InkWell(
                        onTap: _pickDate,
                        borderRadius: BorderRadius.circular(AppRadius.control),
                        child: Container(
                          constraints: const BoxConstraints(
                            minHeight: AppLayoutTokens.touchTargetMin,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                          ),
                          decoration: BoxDecoration(
                            color: colors.surface,
                            borderRadius:
                                BorderRadius.circular(AppRadius.control),
                            border: Border.all(color: colors.border),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                formatIsoDate(_selectedDate),
                                style: AppTypographyTokens.bodyMd.copyWith(
                                  color: colors.text,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.calendar_today_outlined,
                                size: AppSpacing.lg,
                                color: colors.textMuted,
                              ),
                            ],
                          ),
                        ),
                      ),

                      if (_error != null) ...[
                        const SizedBox(height: AppSpacing.md),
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
                      ],

                      const SizedBox(height: AppSpacing.xl),
                      ElevatedButton(
                        onPressed: _creating
                            ? null
                            : () => _create(
                                  activeSchool.schoolId,
                                  resolvedCSId,
                                  resolvedSeqId,
                                ),
                        child: Text(
                          _creating
                              ? AppStrings.loading
                              : AppStrings.createAndEnterMarks,
                        ),
                      ),
                    ],
                  );
                },
              ),
      ),
    );
  }
}
