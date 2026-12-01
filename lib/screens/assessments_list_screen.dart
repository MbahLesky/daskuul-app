import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../firebase/membership_service.dart';
import '../firebase/teacher_service.dart';
import '../models/models.dart';
import '../strings/app_strings.dart';
import '../theme/app_theme.dart';
import '../theme/design_tokens.g.dart';
import '../widgets/status_states.dart';
import '../widgets/sync_badge.dart';

class AssessmentsListScreen extends ConsumerStatefulWidget {
  const AssessmentsListScreen({
    super.key,
    this.embedded = false,
    this.initialClassSubjectId,
  });

  final bool embedded;
  final String? initialClassSubjectId;

  @override
  ConsumerState<AssessmentsListScreen> createState() =>
      _AssessmentsListScreenState();
}

class _AssessmentsListScreenState extends ConsumerState<AssessmentsListScreen> {
  String? _filterClassSubjectId;

  @override
  void initState() {
    super.initState();
    _filterClassSubjectId = widget.initialClassSubjectId;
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

              final myCS = workspace.classSubjectsForTeacher(activeSchool.teacherId);
              final myCSIds = myCS.map((cs) => cs.id).toSet();
              final isSchoolActive = activeSchool.schoolStatus == 'active';

              final activeFilter = _filterClassSubjectId != null &&
                      myCSIds.contains(_filterClassSubjectId)
                  ? _filterClassSubjectId
                  : null;

              final assessments = workspace.assessments.where((a) {
                if (!myCSIds.contains(a.classSubjectId)) return false;
                if (activeFilter != null && a.classSubjectId != activeFilter) {
                  return false;
                }
                return true;
              }).toList(growable: false);

              return ListView(
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        AppStrings.marksTitle,
                        style: AppTypographyTokens.headingXl
                            .copyWith(color: colors.text),
                      ),
                      if (myCS.isNotEmpty)
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(
                              AppSpacing.xxl * 2,
                              AppLayoutTokens.touchTargetMin,
                            ),
                          ),
                          onPressed: isSchoolActive
                              ? () {
                                  final uri = Uri(
                                    path: '/marks/new',
                                    queryParameters: {
                                      'classSubjectId': ?activeFilter,
                                    },
                                  );
                                  context.push(uri.toString());
                                }
                              : null,
                          child: const Text(AppStrings.newAssessmentButton),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),

                  if (myCS.length > 1) ...[
                    DropdownButtonFormField<String?>(
                      initialValue: activeFilter,
                      decoration: const InputDecoration(),
                      items: [
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text(AppStrings.myClassesHeading),
                        ),
                        ...myCS.map((cs) {
                          final cls = workspace.classById(cs.classId);
                          final subj = workspace.subjectById(cs.subjectId);
                          return DropdownMenuItem<String?>(
                            value: cs.id,
                            child: Text(
                              '${cls?.name ?? cs.classId} · ${subj?.name ?? cs.subjectId}',
                            ),
                          );
                        }),
                      ],
                      onChanged: (val) =>
                          setState(() => _filterClassSubjectId = val),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],

                  if (myCS.isEmpty)
                    const EmptyStateCard(
                      title: AppStrings.noClassesAssignedTitle,
                      description: AppStrings.noClassesAssignedDesc,
                      icon: Icons.article_outlined,
                    )
                  else if (assessments.isEmpty)
                    EmptyStateCard(
                      title: AppStrings.noAssessmentsTitle,
                      description: AppStrings.noAssessmentsDesc,
                      icon: Icons.edit_note_outlined,
                      actionLabel:
                          isSchoolActive ? AppStrings.createAssessmentTitle : null,
                      onAction: isSchoolActive
                          ? () {
                              final uri = Uri(
                                path: '/marks/new',
                                queryParameters: {
                                  'classSubjectId': ?activeFilter,
                                },
                              );
                              context.push(uri.toString());
                            }
                          : null,
                    )
                  else
                    ...assessments.map((assessment) {
                      final cs = workspace.classSubjectById(assessment.classSubjectId);
                      final cls =
                          cs != null ? workspace.classById(cs.classId) : null;
                      final subj =
                          cs != null ? workspace.subjectById(cs.subjectId) : null;

                      final (Color chipFg, Color chipBg, IconData? chipIcon) =
                          switch (assessment.status) {
                        AssessmentStatus.submitted => (
                            colors.primary,
                            colors.primarySoft,
                            Icons.lock_outline,
                          ),
                        AssessmentStatus.unlocked => (
                            colors.warning,
                            colors.warningSoft,
                            Icons.lock_open_outlined,
                          ),
                        AssessmentStatus.draft => (
                            colors.textMuted,
                            colors.mutedSurface,
                            null,
                          ),
                      };

                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: InkWell(
                          onTap: () =>
                              context.push('/marks/grid/${assessment.id}'),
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
                                        '${cls?.name ?? ''} · ${subj?.name ?? ''}',
                                        style: AppTypographyTokens.labelMd
                                            .copyWith(color: colors.textMuted),
                                      ),
                                      const SizedBox(height: AppSpacing.xs),
                                      Text(
                                        '${assessment.title} · ${AppStrings.assessmentTypeDisplay(assessment.type.value)}',
                                        style: AppTypographyTokens.headingSm
                                            .copyWith(color: colors.text),
                                      ),
                                      const SizedBox(height: AppSpacing.xs),
                                      Text(
                                        '${assessment.date} · ${AppStrings.outOf20}',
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
                                const SizedBox(width: AppSpacing.sm),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.sm,
                                    vertical: AppSpacing.xs,
                                  ),
                                  decoration: BoxDecoration(
                                    color: chipBg,
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.control,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (chipIcon != null) ...[
                                        Icon(
                                          chipIcon,
                                          size: AppSpacing.md,
                                          color: chipFg,
                                        ),
                                        const SizedBox(width: AppSpacing.xs),
                                      ],
                                      Text(
                                        AppStrings.assessmentStatusDisplay(
                                          assessment.status.value,
                                        ),
                                        style: AppTypographyTokens.labelMd
                                            .copyWith(color: chipFg),
                                      ),
                                    ],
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
        title: const Text(AppStrings.marksTitle),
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
