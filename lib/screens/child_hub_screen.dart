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
import '../widgets/flow_widgets.dart';
import '../widgets/status_states.dart';
import '../widgets/sync_badge.dart';

/// Unified Parent & Read-only Student hub covering:
/// - P03 Child overview (latest marks, attendance summary, report card status)
/// - P04 Marks by subject (live on teacher submit)
/// - P05 Attendance history (summary + status filters + session timeline)
/// - P06 Report card (published frozen snapshot OR 'Not published yet')
class ChildHubScreen extends ConsumerStatefulWidget {
  const ChildHubScreen({
    super.key,
    required this.activeSchool,
    required this.memberships,
    required this.onOpenSchoolSwitcher,
    this.initialSubTab = 0,
    this.requestedSubTab,
    this.onConsumedRequestedSubTab,
    this.standalone = false,
    this.forcedStudentId,
  });

  final SchoolMembership activeSchool;
  final List<SchoolMembership> memberships;
  final VoidCallback onOpenSchoolSwitcher;
  final int initialSubTab;
  final int? requestedSubTab;
  final VoidCallback? onConsumedRequestedSubTab;
  final bool standalone;
  final String? forcedStudentId;

  @override
  ConsumerState<ChildHubScreen> createState() => _ChildHubScreenState();
}

class _ChildHubScreenState extends ConsumerState<ChildHubScreen> {
  late int _subTabIndex;
  String? _selectedSequenceId; // null => All sequences
  AttendanceStatus? _attendanceFilter; // null => All
  String? _selectedReportCardId;

  @override
  void initState() {
    super.initState();
    _subTabIndex = widget.initialSubTab.clamp(0, 3);
  }

  @override
  void didUpdateWidget(covariant ChildHubScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.requestedSubTab != null &&
        widget.requestedSubTab != oldWidget.requestedSubTab) {
      setState(() => _subTabIndex = widget.requestedSubTab!.clamp(0, 3));
      widget.onConsumedRequestedSubTab?.call();
    }
  }

  void _openChildSwitcher(
    ParentSchoolWorkspace workspace,
    Student activeChild,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetCtx) {
        final colors = sheetCtx.colors;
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
                  AppStrings.chooseChildSheetTitle,
                  style:
                      AppTypographyTokens.headingLg.copyWith(color: colors.text),
                ),
                const SizedBox(height: AppSpacing.md),
                ...workspace.children.map((child) {
                  final selected = child.id == activeChild.id;
                  final cls = workspace.classById(child.classId);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: InkWell(
                      onTap: () {
                        Navigator.of(sheetCtx).pop();
                        ref.read(selectedChildIdProvider.notifier).state =
                            child.id;
                        setState(() {
                          _selectedSequenceId = null;
                          _attendanceFilter = null;
                          _selectedReportCardId = null;
                        });
                      },
                      borderRadius: BorderRadius.circular(AppRadius.card),
                      child: Container(
                        constraints: const BoxConstraints(
                          minHeight:
                              AppLayoutTokens.touchTargetMin + AppSpacing.md,
                        ),
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: selected ? colors.primarySoft : colors.surface,
                          borderRadius: BorderRadius.circular(AppRadius.card),
                          border: Border.all(
                            color: selected ? colors.primary : colors.border,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    child.fullName,
                                    style: AppTypographyTokens.labelLg
                                        .copyWith(color: colors.text),
                                  ),
                                  if (cls != null) ...[
                                    const SizedBox(height: AppSpacing.xs),
                                    Text(
                                      cls.name,
                                      style: AppTypographyTokens.labelMd
                                          .copyWith(color: colors.textMuted),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            if (selected)
                              Icon(
                                Icons.check_outlined,
                                color: colors.primary,
                                size: AppSpacing.lg,
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
                const SizedBox(height: AppSpacing.xs),
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.of(sheetCtx).pop();
                    context.push('/link-child');
                  },
                  icon: const Icon(Icons.person_add_alt_1_outlined),
                  label: const Text(AppStrings.linkAnotherChild),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isStudentRole = widget.activeSchool.role == 'student';
    final isOnline = ref.watch(isOnlineProvider).valueOrNull ?? true;
    final workspaceAsync = ref.watch(parentSchoolWorkspaceProvider);

    Widget content = workspaceAsync.when(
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
        if (workspace == null || workspace.children.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: EmptyStateCard(
                icon: isStudentRole
                    ? Icons.school_outlined
                    : Icons.family_restroom_outlined,
                title: isStudentRole
                    ? AppStrings.studentNoRecordTitle
                    : AppStrings.noChildrenLinkedTitle,
                description: isStudentRole
                    ? AppStrings.studentNoRecordDesc
                    : AppStrings.noChildrenLinkedDesc,
                actionLabel: isStudentRole ? null : AppStrings.linkChildTitle,
                onAction:
                    isStudentRole ? null : () => context.push('/link-child'),
              ),
            ),
          );
        }

        Student activeChild;
        if (widget.forcedStudentId != null) {
          activeChild = workspace.children
                  .where((c) => c.id == widget.forcedStudentId)
                  .firstOrNull ??
              workspace.children.first;
        } else {
          activeChild = ref.watch(activeChildProvider) ?? workspace.children.first;
        }

        final cls = workspace.classById(activeChild.classId);
        final progressAsync = ref.watch(childProgressProvider(activeChild.id));

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header area matching P03 / P04 / P06
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
                0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _subTabIndex == 3
                        ? AppStrings.reportCardHeading
                        : activeChild.fullName,
                    style: AppTypographyTokens.headingXl
                        .copyWith(color: colors.text),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  InkWell(
                    onTap: widget.memberships.length > 1
                        ? widget.onOpenSchoolSwitcher
                        : null,
                    borderRadius: BorderRadius.circular(AppRadius.control),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              _subTabIndex == 3
                                  ? (cls != null
                                      ? '${activeChild.fullName} · ${cls.name}'
                                      : activeChild.fullName)
                                  : (cls != null
                                      ? '${cls.name} · ${widget.activeSchool.schoolName}'
                                      : widget.activeSchool.schoolName),
                              style: AppTypographyTokens.bodyMd
                                  .copyWith(color: colors.textMuted),
                            ),
                          ),
                          if (widget.memberships.length > 1) ...[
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

                  if (isStudentRole) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: AppSpacing.xs,
                      ),
                      decoration: BoxDecoration(
                        color: colors.mutedSurface,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      child: Text(
                        AppStrings.studentReadOnlyBadge,
                        style: AppTypographyTokens.labelSm
                            .copyWith(color: colors.textMuted),
                      ),
                    ),
                  ] else if (_subTabIndex == 0) ...[
                    const SizedBox(height: AppSpacing.sm),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: () => _openChildSwitcher(workspace, activeChild),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              AppStrings.switchChildButton,
                              style: AppTypographyTokens.labelLg
                                  .copyWith(color: colors.primary),
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Icon(
                              Icons.keyboard_arrow_down_outlined,
                              size: AppSpacing.lg,
                              color: colors.primary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],

                  if (!isOnline) ...[
                    const SizedBox(height: AppSpacing.sm),
                    const OfflineNoticeBanner(),
                  ],
                ],
              ),
            ),

            const SizedBox(height: AppSpacing.sm),

            // 4-tab underline navigation bar matching P03 / P04 / P06
            _ChildSubTabBar(
              selectedIndex: _subTabIndex,
              onSelect: (idx) => setState(() => _subTabIndex = idx),
            ),

            // Active sub-tab body
            Expanded(
              child: progressAsync.when(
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
                      onRetry: () =>
                          ref.invalidate(childProgressProvider(activeChild.id)),
                    ),
                  ),
                ),
                data: (progress) {
                  if (progress == null) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(AppSpacing.md),
                        child: LoadingStateCard(message: AppStrings.loading),
                      ),
                    );
                  }

                  return switch (_subTabIndex) {
                    0 => _OverviewTab(
                        progress: progress,
                        workspace: workspace,
                        onOpenMarks: () => setState(() => _subTabIndex = 1),
                        onOpenAttendance: () => setState(() => _subTabIndex = 2),
                        onOpenReportCard: () => setState(() => _subTabIndex = 3),
                      ),
                    1 => _MarksBySubjectTab(
                        progress: progress,
                        selectedSequenceId: _selectedSequenceId,
                        onSelectSequence: (id) =>
                            setState(() => _selectedSequenceId = id),
                      ),
                    2 => _AttendanceHistoryTab(
                        progress: progress,
                        selectedStatus: _attendanceFilter,
                        onSelectStatus: (st) =>
                            setState(() => _attendanceFilter = st),
                      ),
                    _ => _ReportCardTab(
                        progress: progress,
                        workspace: workspace,
                        selectedCardId: _selectedReportCardId,
                        onSelectCard: (id) =>
                            setState(() => _selectedReportCardId = id),
                        onBackToOverview: () => setState(() => _subTabIndex = 0),
                      ),
                  };
                },
              ),
            ),
          ],
        );
      },
    );

    if (!widget.standalone) {
      return content;
    }

    return Scaffold(
      appBar: AppBar(
        title: const BrandMark(compact: true),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: AppSpacing.md),
            child: Center(child: SyncBadge()),
          ),
        ],
      ),
      body: content,
    );
  }
}

class _ChildSubTabBar extends StatelessWidget {
  const _ChildSubTabBar({
    required this.selectedIndex,
    required this.onSelect,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelect;

  static const _labels = [
    AppStrings.childTabOverview,
    AppStrings.childTabMarks,
    AppStrings.childTabAttendance,
    AppStrings.childTabReportCard,
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.border)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
        child: Row(
          children: List.generate(_labels.length, (i) {
            final selected = i == selectedIndex;
            return InkWell(
              onTap: () => onSelect(i),
              child: Container(
                constraints: const BoxConstraints(
                  minHeight: AppLayoutTokens.touchTargetMin,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                decoration: BoxDecoration(
                  border: selected
                      ? Border(
                          bottom: BorderSide(
                            color: colors.primary,
                            width: 2.5,
                          ),
                        )
                      : null,
                ),
                alignment: Alignment.center,
                child: Text(
                  _labels[i],
                  style: AppTypographyTokens.labelLg.copyWith(
                    color: selected ? colors.primary : colors.textMuted,
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

// =============================================================================
// P03: Overview Tab
// =============================================================================

class _OverviewTab extends StatelessWidget {
  const _OverviewTab({
    required this.progress,
    required this.workspace,
    required this.onOpenMarks,
    required this.onOpenAttendance,
    required this.onOpenReportCard,
  });

  final ChildProgressData progress;
  final ParentSchoolWorkspace workspace;
  final VoidCallback onOpenMarks;
  final VoidCallback onOpenAttendance;
  final VoidCallback onOpenReportCard;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final latest = progress.latestMarks.take(3).toList();
    final att = progress.attendanceSummary;
    final publishedCard = progress.latestPublishedReportCard;
    final currentSeq = workspace.currentSequence(DateTime.now());

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        // Card 1: Latest marks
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
                  const IconBadge(
                    icon: Icons.grade_outlined,
                    compact: true,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      AppStrings.latestMarksHeading,
                      style: AppTypographyTokens.headingMd
                          .copyWith(color: colors.text),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              if (progress.markVisibility == MarkVisibility.onPublish)
                Text(
                  AppStrings.marksOnPublishOnlyDesc,
                  style: AppTypographyTokens.bodyMd
                      .copyWith(color: colors.textMuted),
                )
              else if (latest.isEmpty)
                Text(
                  AppStrings.noMarksPublishedYetDesc,
                  style: AppTypographyTokens.bodyMd
                      .copyWith(color: colors.textMuted),
                )
              else ...[
                ...latest.map((item) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      item.subjectName,
                                      style: AppTypographyTokens.labelLg
                                          .copyWith(color: colors.text),
                                    ),
                                  ),
                                  if (item.isNew) ...[
                                    const SizedBox(width: AppSpacing.xs),
                                    _PillTag(
                                      label: AppStrings.newBadge,
                                      fg: colors.onPrimarySoft,
                                      bg: colors.primarySoft,
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                '${item.assessment.title} · ${formatShortIsoDate(item.assessment.date)}',
                                style: AppTypographyTokens.labelMd
                                    .copyWith(color: colors.textMuted),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        _MarkValueChip(mark: item.mark),
                      ],
                    ),
                  );
                }),
                OutlinedButton(
                  onPressed: onOpenMarks,
                  child: const Text(AppStrings.viewAllMarksButton),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // Card 2: Attendance this term
        InkWell(
          onTap: onOpenAttendance,
          borderRadius: BorderRadius.circular(AppRadius.card),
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
                    IconBadge(
                      icon: Icons.event_available_outlined,
                      foreground: colors.success,
                      background: colors.successSoft,
                      compact: true,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        AppStrings.attendanceThisTermHeading,
                        style: AppTypographyTokens.headingSm
                            .copyWith(color: colors.text),
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_outlined,
                      color: colors.textMuted,
                      size: AppSpacing.lg,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                if (progress.attendanceMode == AttendanceMode.off)
                  Text(
                    AppStrings.attendanceOffNotice,
                    style: AppTypographyTokens.bodyMd
                        .copyWith(color: colors.textMuted),
                  )
                else if (att.total == 0)
                  Text(
                    AppStrings.noAttendanceRecordsDesc,
                    style: AppTypographyTokens.bodyMd
                        .copyWith(color: colors.textMuted),
                  )
                else ...[
                  Text(
                    '${att.presentPercent}% ${AppStrings.attendancePresentSuffix}',
                    style: AppTypographyTokens.headingXl.copyWith(
                      color: colors.text,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    child: LinearProgressIndicator(
                      value: (att.presentPercent / 100).clamp(0.0, 1.0),
                      minHeight: AppSpacing.xs + 2,
                      backgroundColor: colors.mutedSurface,
                      valueColor: AlwaysStoppedAnimation(
                        att.presentPercent >= 75
                            ? colors.success
                            : colors.warning,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    att.presentPercent >= 90
                        ? AppStrings.attendanceEncouragementHigh
                        : att.presentPercent >= 75
                            ? AppStrings.attendanceEncouragementMid
                            : AppStrings.attendanceEncouragementLow,
                    style: AppTypographyTokens.bodyMd
                        .copyWith(color: colors.textMuted),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // Card 3: Report card status
        InkWell(
          onTap: onOpenReportCard,
          borderRadius: BorderRadius.circular(AppRadius.card),
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(color: colors.border),
            ),
            child: Row(
              children: [
                IconBadge(
                  icon: Icons.description_outlined,
                  foreground:
                      publishedCard != null ? colors.success : colors.primary,
                  background: publishedCard != null
                      ? colors.successSoft
                      : colors.primarySoft,
                  compact: true,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (publishedCard != null) ...[
                        _PillTag(
                          label: AppStrings.publishedBadge,
                          fg: colors.onSuccessSoft,
                          bg: colors.successSoft,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          publishedCard.snapshot.periodLabel.isNotEmpty
                              ? publishedCard.snapshot.periodLabel
                              : AppStrings.reportCardPublishedCardLine,
                          style: AppTypographyTokens.headingSm
                              .copyWith(color: colors.text),
                        ),
                        if (publishedCard.snapshot.average != null) ...[
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            '${AppStrings.averageHeading}: ${formatFixedTwo(publishedCard.snapshot.average!)} ${AppStrings.scoreOutOfTwentySuffix}',
                            style: AppTypographyTokens.bodyMd.copyWith(
                              color: colors.textMuted,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ] else ...[
                        Text(
                          AppStrings.reportCardNotPublishedCardLine,
                          style: AppTypographyTokens.headingSm
                              .copyWith(color: colors.text),
                        ),
                        if (currentSeq != null &&
                            currentSeq.publishDate.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            AppStrings.scheduledPublishMessage(
                              formatDayMonthIsoDate(currentSeq.publishDate),
                            ),
                            style: AppTypographyTokens.bodyMd
                                .copyWith(color: colors.textMuted),
                          ),
                        ],
                      ],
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
      ],
    );
  }
}

// =============================================================================
// P04: Marks by Subject Tab (live on teacher submit)
// =============================================================================

class _MarksBySubjectTab extends StatelessWidget {
  const _MarksBySubjectTab({
    required this.progress,
    required this.selectedSequenceId,
    required this.onSelectSequence,
  });

  final ChildProgressData progress;
  final String? selectedSequenceId;
  final ValueChanged<String?> onSelectSequence;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    if (progress.markVisibility == MarkVisibility.onPublish) {
      return ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: const [
          EmptyStateCard(
            icon: Icons.lock_clock_outlined,
            title: AppStrings.marksOnPublishOnlyTitle,
            description: AppStrings.marksOnPublishOnlyDesc,
          ),
        ],
      );
    }

    final populatedSeqIds =
        progress.submittedAssessments.map((a) => a.sequenceId).toSet();
    final sequences = [
      ...(progress.activeYear?.sequences ?? const <SequenceConfig>[])
          .where((s) => populatedSeqIds.contains(s.id) || s.id == selectedSequenceId),
    ]..sort((a, b) => a.order.compareTo(b.order));
    final groups = progress.subjectMarksGroups(sequenceId: selectedSequenceId);

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Text(
          AppStrings.marksBySubjectHeading,
          style: AppTypographyTokens.headingMd.copyWith(color: colors.text),
        ),
        if (sequences.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _FilterChipPill(
                  label: AppStrings.allSequencesLabel,
                  selected: selectedSequenceId == null,
                  onTap: () => onSelectSequence(null),
                ),
                ...sequences.map((seq) {
                  return Padding(
                    padding: const EdgeInsets.only(left: AppSpacing.sm),
                    child: _FilterChipPill(
                      label: 'Sequence ${seq.order}',
                      selected: selectedSequenceId == seq.id,
                      onTap: () => onSelectSequence(seq.id),
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.md),

        if (groups.isEmpty || groups.every((g) => g.rows.isEmpty))
          const EmptyStateCard(
            icon: Icons.assignment_outlined,
            title: AppStrings.noMarksPublishedYetTitle,
            description: AppStrings.noMarksPublishedYetDesc,
          )
        else
          ...groups.map((group) {
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: Container(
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
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            group.subject.name,
                            style: AppTypographyTokens.headingMd
                                .copyWith(color: colors.text),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Text(
                          group.displayAverage != null
                              ? '${formatMarkNumber(group.displayAverage!)} ${AppStrings.scoreOutOfTwentySuffix}'
                              : AppStrings.noMarksDash,
                          style: AppTypographyTokens.headingLg.copyWith(
                            color: colors.text,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    if ((selectedSequenceId == null &&
                            group.sequenceLabels.isNotEmpty) ||
                        group.hasNewMark) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.xs,
                        children: [
                          if (selectedSequenceId == null)
                            ...group.sequenceLabels.map(
                              (label) => _PillTag(
                                label: label,
                                fg: colors.textMuted,
                                bg: colors.mutedSurface,
                              ),
                            ),
                          if (group.hasNewMark)
                            _PillTag(
                              label: AppStrings.newBadge,
                              fg: colors.onPrimarySoft,
                              bg: colors.primarySoft,
                            ),
                        ],
                      ),
                    ],
                    if (group.rows.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.md),
                      ...group.rows.map((row) {
                        final subtitleParts = <String>[
                          if (row.componentSubjectName != null &&
                              row.componentSubjectName!.isNotEmpty)
                            row.componentSubjectName!,
                          AppStrings.assessmentTypeDisplay(
                            row.assessment.type.value,
                          ),
                          formatShortIsoDate(row.assessment.date),
                        ];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            row.assessment.title,
                                            style: AppTypographyTokens.bodyMedium
                                                .copyWith(color: colors.text),
                                          ),
                                        ),
                                        if (row.mark?.source ==
                                            MarkSource.admin) ...[
                                          const SizedBox(width: AppSpacing.xs),
                                          _PillTag(
                                            label: AppStrings.enteredByAdminBadge,
                                            fg: colors.onWarningSoft,
                                            bg: colors.warningSoft,
                                          ),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: AppSpacing.xs),
                                    Text(
                                      row.mark == null
                                          ? '${subtitleParts.join(' · ')} · ${AppStrings.notEnteredYet}'
                                          : subtitleParts.join(' · '),
                                      style: AppTypographyTokens.labelMd
                                          .copyWith(color: colors.textMuted),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              _MarkValueChip(mark: row.mark, compact: true),
                            ],
                          ),
                        );
                      }),
                    ],
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}

// =============================================================================
// P05: Attendance History Tab
// =============================================================================

class _AttendanceHistoryTab extends StatelessWidget {
  const _AttendanceHistoryTab({
    required this.progress,
    required this.selectedStatus,
    required this.onSelectStatus,
  });

  final ChildProgressData progress;
  final AttendanceStatus? selectedStatus;
  final ValueChanged<AttendanceStatus?> onSelectStatus;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    if (progress.attendanceMode == AttendanceMode.off) {
      return ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: const [
          EmptyStateCard(
            icon: Icons.event_busy_outlined,
            title: AppStrings.attendanceTitle,
            description: AppStrings.attendanceOffNotice,
          ),
        ],
      );
    }

    final summary = progress.attendanceSummary;
    final filtered = selectedStatus == null
        ? progress.attendanceEntries
        : progress.attendanceEntries
            .where((e) => e.record.status == selectedStatus)
            .toList(growable: false);

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        // Summary card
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
                AppStrings.attendanceThisTermHeading,
                style: AppTypographyTokens.labelMd
                    .copyWith(color: colors.textMuted),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                summary.total == 0
                    ? AppStrings.noMarksDash
                    : '${summary.presentPercent}% ${AppStrings.attendancePresentSuffix}',
                style: AppTypographyTokens.headingXl.copyWith(
                  color: colors.text,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: [
                  _PillTag(
                    label: '${AppStrings.statusPresent} ${summary.present}',
                    fg: colors.onSuccessSoft,
                    bg: colors.successSoft,
                  ),
                  _PillTag(
                    label: '${AppStrings.statusAbsent} ${summary.absent}',
                    fg: colors.onErrorSoft,
                    bg: colors.errorSoft,
                  ),
                  _PillTag(
                    label: '${AppStrings.statusLate} ${summary.late}',
                    fg: colors.onWarningSoft,
                    bg: colors.warningSoft,
                  ),
                  _PillTag(
                    label: '${AppStrings.statusExcused} ${summary.excused}',
                    fg: colors.textMuted,
                    bg: colors.mutedSurface,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // Filter chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _FilterChipPill(
                label: AppStrings.filterAll,
                selected: selectedStatus == null,
                onTap: () => onSelectStatus(null),
              ),
              ...AttendanceStatus.values.map((st) {
                return Padding(
                  padding: const EdgeInsets.only(left: AppSpacing.sm),
                  child: _FilterChipPill(
                    label: AppStrings.attendanceStatusDisplay(st.value),
                    selected: selectedStatus == st,
                    onTap: () => onSelectStatus(st),
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        if (filtered.isEmpty)
          const EmptyStateCard(
            icon: Icons.event_available_outlined,
            title: AppStrings.noAttendanceRecordsTitle,
            description: AppStrings.noAttendanceRecordsDesc,
          )
        else
          ...filtered.map((entry) {
            final (fg, bg) = switch (entry.record.status) {
              AttendanceStatus.present => (
                  colors.onSuccessSoft,
                  colors.successSoft,
                ),
              AttendanceStatus.absent => (
                  colors.onErrorSoft,
                  colors.errorSoft,
                ),
              AttendanceStatus.late => (
                  colors.onWarningSoft,
                  colors.warningSoft,
                ),
              AttendanceStatus.excused => (
                  colors.textMuted,
                  colors.mutedSurface,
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            formatShortIsoDate(entry.session.date),
                            style: AppTypographyTokens.labelLg
                                .copyWith(color: colors.text),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            entry.subjectName ?? AppStrings.dailyRollCallLabel,
                            style: AppTypographyTokens.bodyMd
                                .copyWith(color: colors.textMuted),
                          ),
                          if (entry.session.topic != null &&
                              entry.session.topic!.trim().isNotEmpty) ...[
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              entry.session.topic!,
                              style: AppTypographyTokens.labelMd
                                  .copyWith(color: colors.textMuted),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    _PillTag(
                      label: AppStrings.attendanceStatusDisplay(
                        entry.record.status.value,
                      ),
                      fg: fg,
                      bg: bg,
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}

// =============================================================================
// P06: Report Card Tab (Published frozen snapshot OR Not published yet)
// =============================================================================

class _ReportCardTab extends StatelessWidget {
  const _ReportCardTab({
    required this.progress,
    required this.workspace,
    required this.selectedCardId,
    required this.onSelectCard,
    required this.onBackToOverview,
  });

  final ChildProgressData progress;
  final ParentSchoolWorkspace workspace;
  final String? selectedCardId;
  final ValueChanged<String> onSelectCard;
  final VoidCallback onBackToOverview;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final cards = progress.publishedReportCards;

    // Unpublished state (matching P06 · Not published yet.png)
    if (cards.isEmpty) {
      final currentSeq = workspace.currentSequence(DateTime.now());
      return ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(color: colors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.calendar_today_outlined,
                  size: AppSpacing.xl,
                  color: colors.textMuted,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  AppStrings.reportCardNotPublishedTitle,
                  style: AppTypographyTokens.headingLg
                      .copyWith(color: colors.text),
                ),
                const SizedBox(height: AppSpacing.sm),
                if (currentSeq != null && currentSeq.publishDate.isNotEmpty) ...[
                  Text(
                    AppStrings.scheduledPublishMessage(
                      formatDayMonthIsoDate(currentSeq.publishDate),
                    ),
                    style: AppTypographyTokens.bodyMd
                        .copyWith(color: colors.textMuted),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                Text(
                  AppStrings.reportCardNothingToDo,
                  style: AppTypographyTokens.bodyMd
                      .copyWith(color: colors.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          OutlinedButton(
            onPressed: onBackToOverview,
            child: const Text(AppStrings.backToOverviewButton),
          ),
        ],
      );
    }

    // Published state (matching P06 · Published report card.png) — frozen snapshot only!
    final sortedCards = [...cards]..sort((a, b) {
        final aTime = a.publishedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bTime = b.publishedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final byTime = bTime.compareTo(aTime);
        if (byTime != 0) return byTime;
        return b.version.compareTo(a.version);
      });

    final activeCard = sortedCards
            .where((c) => c.id == selectedCardId)
            .firstOrNull ??
        sortedCards.first;
    final snap = activeCard.snapshot;
    final showRank =
        snap.showRank && progress.showRankSetting && snap.rank != null;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        if (sortedCards.length > 1) ...[
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: sortedCards.map((card) {
                final selected = card.id == activeCard.id;
                return Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.sm),
                  child: _FilterChipPill(
                    label: card.snapshot.periodLabel.isNotEmpty
                        ? card.snapshot.periodLabel
                        : card.period.id,
                    selected: selected,
                    onTap: () => onSelectCard(card.id),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],

        // Frozen Report Card Subject Table Card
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
                snap.schoolName.isNotEmpty
                    ? snap.schoolName
                    : (progress.school?.name ?? ''),
                style: AppTypographyTokens.headingMd
                    .copyWith(color: colors.text),
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: [
                  _PillTag(
                    label: AppStrings.publishedBadge,
                    fg: colors.onSuccessSoft,
                    bg: colors.successSoft,
                  ),
                  if (activeCard.version > 1)
                    _PillTag(
                      label: 'v${activeCard.version}',
                      fg: colors.textMuted,
                      bg: colors.mutedSurface,
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              if (snap.periodLabel.isNotEmpty)
                Text(
                  snap.periodLabel,
                  style: AppTypographyTokens.bodyMedium
                      .copyWith(color: colors.textMuted),
                ),
              if (snap.academicYearLabel.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '${AppStrings.academicYearPrefix} ${snap.academicYearLabel}',
                  style: AppTypographyTokens.bodyMd
                      .copyWith(color: colors.textMuted),
                ),
              ],
              const SizedBox(height: AppSpacing.md),

              // Table header
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                child: Row(
                  children: [
                    Expanded(
                      flex: 4,
                      child: Text(
                        AppStrings.subjectColumnHeader,
                        style: AppTypographyTokens.labelMd
                            .copyWith(color: colors.textMuted),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        AppStrings.markColumnHeader,
                        textAlign: TextAlign.right,
                        style: AppTypographyTokens.labelMd
                            .copyWith(color: colors.textMuted),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        AppStrings.coefColumnHeader,
                        textAlign: TextAlign.right,
                        style: AppTypographyTokens.labelMd
                            .copyWith(color: colors.textMuted),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        AppStrings.weightedColumnHeader,
                        textAlign: TextAlign.right,
                        style: AppTypographyTokens.labelMd
                            .copyWith(color: colors.textMuted),
                      ),
                    ),
                  ],
                ),
              ),
              Divider(color: colors.border, height: AppSpacing.sm),

              // Subject rows (from frozen snapshot)
              ...snap.subjects.map((sub) {
                return Column(
                  children: [
                    Padding(
                      padding:
                          const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                      child: Row(
                        children: [
                          Expanded(
                            flex: 4,
                            child: Text(
                              sub.subjectName,
                              style: AppTypographyTokens.bodyMedium
                                  .copyWith(color: colors.text),
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Text(
                              sub.mark != null
                                  ? formatMarkNumber(sub.mark!)
                                  : AppStrings.noMarksDash,
                              textAlign: TextAlign.right,
                              style: AppTypographyTokens.bodyMedium.copyWith(
                                color: colors.text,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Text(
                              formatMarkNumber(sub.coefficient),
                              textAlign: TextAlign.right,
                              style: AppTypographyTokens.bodyMd.copyWith(
                                color: colors.textMuted,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Text(
                              sub.weighted != null
                                  ? formatMarkNumber(sub.weighted!)
                                  : AppStrings.noMarksDash,
                              textAlign: TextAlign.right,
                              style: AppTypographyTokens.bodyMedium.copyWith(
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
                    Divider(color: colors.border, height: 1),
                  ],
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // Average, Remark & Rank Card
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
                AppStrings.averageHeading,
                style: AppTypographyTokens.headingSm
                    .copyWith(color: colors.text),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                snap.average != null
                    ? '${formatFixedTwo(snap.average!)} ${AppStrings.scoreOutOfTwentySuffix}'
                    : AppStrings.noMarksDash,
                style: AppTypographyTokens.headingXl.copyWith(
                  color: colors.text,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                [
                  if (snap.remark != null && snap.remark!.isNotEmpty)
                    snap.remark!,
                  if (showRank)
                    AppStrings.classRankLabel(snap.rank!, snap.classSize),
                ].join(' · '),
                style: AppTypographyTokens.bodyMd
                    .copyWith(color: colors.textMuted),
              ),
              if (snap.classAverage != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '${AppStrings.classAverageLabel}: ${formatFixedTwo(snap.classAverage!)} ${AppStrings.scoreOutOfTwentySuffix}',
                  style: AppTypographyTokens.labelMd.copyWith(
                    color: colors.textMuted,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ],
          ),
        ),

        // Comments Card (when present on frozen snapshot)
        if ((snap.teacherComment != null &&
                snap.teacherComment!.trim().isNotEmpty) ||
            (snap.principalComment != null &&
                snap.principalComment!.trim().isNotEmpty)) ...[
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
                if (snap.teacherComment != null &&
                    snap.teacherComment!.trim().isNotEmpty) ...[
                  Text(
                    AppStrings.teacherCommentLabel,
                    style: AppTypographyTokens.labelMd
                        .copyWith(color: colors.textMuted),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    snap.teacherComment!,
                    style: AppTypographyTokens.bodyMd
                        .copyWith(color: colors.text),
                  ),
                ],
                if (snap.teacherComment != null &&
                    snap.teacherComment!.trim().isNotEmpty &&
                    snap.principalComment != null &&
                    snap.principalComment!.trim().isNotEmpty)
                  const Divider(height: AppSpacing.lg),
                if (snap.principalComment != null &&
                    snap.principalComment!.trim().isNotEmpty) ...[
                  Text(
                    AppStrings.principalCommentLabel,
                    style: AppTypographyTokens.labelMd
                        .copyWith(color: colors.textMuted),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    snap.principalComment!,
                    style: AppTypographyTokens.bodyMd
                        .copyWith(color: colors.text),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

// =============================================================================
// Shared UI helpers
// =============================================================================

class _MarkValueChip extends StatelessWidget {
  const _MarkValueChip({required this.mark, this.compact = false});

  final Mark? mark;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    if (mark == null) {
      return Text(
        AppStrings.noMarksDash,
        style: (compact
                ? AppTypographyTokens.bodyMedium
                : AppTypographyTokens.headingMd)
            .copyWith(color: colors.textMuted),
      );
    }
    if (mark!.absent) {
      return _PillTag(
        label: AppStrings.absLabel,
        fg: colors.onErrorSoft,
        bg: colors.errorSoft,
      );
    }
    if (mark!.score == null) {
      return Text(
        AppStrings.noMarksDash,
        style: (compact
                ? AppTypographyTokens.bodyMedium
                : AppTypographyTokens.headingMd)
            .copyWith(color: colors.textMuted),
      );
    }
    return Text(
      '${formatMarkNumber(mark!.score!)} ${AppStrings.scoreOutOfTwentySuffix}',
      style: (compact
              ? AppTypographyTokens.labelLg
              : AppTypographyTokens.headingMd)
          .copyWith(
        color: colors.text,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}

class _PillTag extends StatelessWidget {
  const _PillTag({
    required this.label,
    required this.fg,
    required this.bg,
  });

  final String label;
  final Color fg;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        label,
        style: AppTypographyTokens.labelSm.copyWith(color: fg),
      ),
    );
  }
}

class _FilterChipPill extends StatelessWidget {
  const _FilterChipPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: Container(
        constraints: const BoxConstraints(
          minHeight: AppLayoutTokens.touchTargetMin - AppSpacing.sm,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: selected ? colors.primarySoft : colors.surface,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(
            color: selected ? colors.primary : colors.border,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: AppTypographyTokens.labelMd.copyWith(
            color: selected ? colors.primary : colors.textMuted,
          ),
        ),
      ),
    );
  }
}
