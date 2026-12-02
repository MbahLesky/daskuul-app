import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../firebase/auth_service.dart';
import '../firebase/membership_service.dart';
import '../firebase/onboarding_service.dart';
import '../firebase/parent_service.dart';
import '../models/models.dart';
import '../strings/app_strings.dart';
import '../theme/app_theme.dart';
import '../theme/design_tokens.g.dart';
import '../widgets/flow_widgets.dart';
import '../widgets/sync_badge.dart';

enum LinkChildMode { code, search, linked, requestSent }

/// Reusable P01 'Child linked' success view shown after redeeming a link code
/// in either M02 Onboarding or P01 LinkChildScreen.
class ChildLinkedSuccessView extends StatelessWidget {
  const ChildLinkedSuccessView({
    super.key,
    required this.result,
    required this.onViewMarks,
  });

  final RedeemedChildResult result;
  final VoidCallback onViewMarks;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          AppStrings.childLinkedTitle,
          style: AppTypographyTokens.headingXl.copyWith(color: colors.text),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          AppStrings.childLinkedSubtitle,
          style: AppTypographyTokens.bodyMd.copyWith(color: colors.textMuted),
        ),
        const SizedBox(height: AppSpacing.lg),

        // Linked student summary card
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
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.check_outlined,
                    size: AppSpacing.md + AppSpacing.xs,
                    color: colors.success,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    AppStrings.linkedBadge,
                    style: AppTypographyTokens.labelLg.copyWith(
                      color: colors.success,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                result.studentName?.isNotEmpty == true
                    ? result.studentName!
                    : result.studentId,
                style: AppTypographyTokens.headingLg.copyWith(color: colors.text),
              ),
              if (result.className != null && result.className!.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  result.className!,
                  style: AppTypographyTokens.labelLg.copyWith(color: colors.text),
                ),
              ],
              const SizedBox(height: AppSpacing.sm),
              Text(
                result.schoolName?.isNotEmpty == true
                    ? result.schoolName!
                    : result.schoolId,
                style: AppTypographyTokens.bodyMd.copyWith(color: colors.textMuted),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // Updates from school info card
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
              Text(
                AppStrings.updatesFromSchoolTitle,
                style: AppTypographyTokens.headingSm.copyWith(color: colors.text),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                AppStrings.updatesFromSchoolBody,
                style: AppTypographyTokens.bodyMd.copyWith(color: colors.textMuted),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),

        ElevatedButton(
          onPressed: onViewMarks,
          child: const Text(AppStrings.viewMarksButton),
        ),
      ],
    );
  }
}

/// P01 Link your child screen: link-code redemption + search-for-my-child request.
class LinkChildScreen extends ConsumerStatefulWidget {
  const LinkChildScreen({
    super.key,
    this.initialMode = LinkChildMode.code,
    this.initialSchoolId,
  });

  final LinkChildMode initialMode;
  final String? initialSchoolId;

  @override
  ConsumerState<LinkChildScreen> createState() => _LinkChildScreenState();
}

class _LinkChildScreenState extends ConsumerState<LinkChildScreen> {
  late LinkChildMode _mode;
  late final TextEditingController _schoolIdController;
  final _codeController = TextEditingController();
  final _childNameController = TextEditingController();
  final _relationshipController = TextEditingController(text: 'Parent');

  String? _selectedClassId;
  bool _customSchoolId = false;
  bool _submitting = false;
  String? _error;
  RedeemedChildResult? _redeemed;

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
    final activeSchool = ref.read(activeSchoolProvider);
    final seedSchoolId = widget.initialSchoolId ?? activeSchool?.schoolId ?? '';
    _schoolIdController = TextEditingController(text: seedSchoolId);
  }

  @override
  void dispose() {
    _schoolIdController.dispose();
    _codeController.dispose();
    _childNameController.dispose();
    _relationshipController.dispose();
    super.dispose();
  }

  Future<void> _redeemCode() async {
    final user = ref.read(authStateProvider).valueOrNull;
    if (user == null) return;
    final online = ref.read(isOnlineProvider).valueOrNull ?? true;
    if (!online) {
      setState(() => _error = AppStrings.onboardingOfflineError);
      return;
    }

    final schoolId = _schoolIdController.text.trim();
    final code = _codeController.text.trim().toUpperCase();
    if (schoolId.isEmpty || code.isEmpty) {
      setState(() => _error = AppStrings.onboardingCodeRequired);
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final result = await ref.read(onboardingServiceProvider).redeemParentLinkCode(
            schoolId: schoolId,
            rawCode: code,
            uid: user.uid,
          );
      await ref
          .read(selectedSchoolIdProvider.notifier)
          .selectSchool(result.schoolId);
      ref.read(selectedChildIdProvider.notifier).state = result.studentId;
      ref.invalidate(membershipsStreamProvider);
      if (!mounted) return;
      setState(() {
        _redeemed = result;
        _mode = LinkChildMode.linked;
      });
    } on OnboardingException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = AppStrings.onboardingCodeInvalid);
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  Future<void> _submitSearchRequest() async {
    final user = ref.read(authStateProvider).valueOrNull;
    if (user == null) return;
    final online = ref.read(isOnlineProvider).valueOrNull ?? true;
    if (!online) {
      setState(() => _error = AppStrings.onboardingOfflineError);
      return;
    }

    final schoolId = _schoolIdController.text.trim();
    final childName = _childNameController.text.trim();
    final relationship = _relationshipController.text.trim();
    if (schoolId.isEmpty || childName.isEmpty || relationship.isEmpty) {
      setState(() => _error = AppStrings.onboardingRequestMissingFields);
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      await ref.read(onboardingServiceProvider).submitParentLinkRequest(
            schoolId: schoolId,
            uid: user.uid,
            parentName: user.displayName ?? user.email ?? 'Parent',
            studentName: childName,
            relationship: relationship,
            classId: _selectedClassId,
          );
      if (!mounted) return;
      setState(() => _mode = LinkChildMode.requestSent);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = AppStrings.onboardingCodeInvalid);
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  void _openMarksForRedeemed(RedeemedChildResult result) {
    ref.read(selectedChildIdProvider.notifier).state = result.studentId;
    ref.read(parentRequestedNavProvider.notifier).state =
        (shellTab: 1, childSubTab: 1);
    ref.invalidate(membershipsStreamProvider);
    context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final activeSchool = ref.watch(activeSchoolProvider);
    final workspace = ref.watch(parentSchoolWorkspaceProvider).valueOrNull;
    final matchingActiveSchool = activeSchool != null &&
        _schoolIdController.text.trim() == activeSchool.schoolId;
    final availableClasses =
        matchingActiveSchool ? (workspace?.classes ?? const <SchoolClass>[]) : const <SchoolClass>[];

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () {
            if (_mode == LinkChildMode.search &&
                widget.initialMode == LinkChildMode.code) {
              setState(() {
                _error = null;
                _mode = LinkChildMode.code;
              });
              return;
            }
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/');
            }
          },
          icon: const Icon(Icons.arrow_back_outlined),
          tooltip: AppStrings.back,
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: AppSpacing.md),
            child: Center(child: SyncBadge()),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_mode == LinkChildMode.code) ...[
                const StepProgressStrip(
                  currentStep: 1,
                  totalSteps: 2,
                  stepTitle: AppStrings.stepLinkCode,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  AppStrings.linkChildTitle,
                  style: AppTypographyTokens.headingXl.copyWith(color: colors.text),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  AppStrings.linkChildSubtitle,
                  style: AppTypographyTokens.bodyMd.copyWith(color: colors.textMuted),
                ),
                const SizedBox(height: AppSpacing.lg),

                if (activeSchool != null && !_customSchoolId) ...[
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(AppRadius.card),
                      border: Border.all(color: colors.border),
                    ),
                    child: Row(
                      children: [
                        const IconBadge(
                          icon: Icons.school_outlined,
                          compact: true,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AppStrings.linkingToSchoolLabel,
                                style: AppTypographyTokens.labelMd
                                    .copyWith(color: colors.textMuted),
                              ),
                              Text(
                                activeSchool.schoolName,
                                style: AppTypographyTokens.labelLg
                                    .copyWith(color: colors.text),
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: () =>
                              setState(() => _customSchoolId = true),
                          child: const Text(AppStrings.differentSchoolAction),
                        ),
                      ],
                    ),
                  ),
                ] else ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        AppStrings.onboardingSchoolIdLabel,
                        style: AppTypographyTokens.labelLg
                            .copyWith(color: colors.text),
                      ),
                      if (activeSchool != null)
                        TextButton(
                          onPressed: () {
                            _schoolIdController.text = activeSchool.schoolId;
                            setState(() => _customSchoolId = false);
                          },
                          child: const Text(AppStrings.useActiveSchoolAction),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  TextField(
                    controller: _schoolIdController,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      hintText: AppStrings.onboardingSchoolIdHint,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),

                Text(
                  AppStrings.linkChildCodeLabel,
                  style: AppTypographyTokens.labelLg.copyWith(color: colors.text),
                ),
                const SizedBox(height: AppSpacing.xs),
                TextField(
                  controller: _codeController,
                  textCapitalization: TextCapitalization.characters,
                  style: AppTypographyTokens.headingMd.copyWith(
                    color: colors.text,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                  decoration: const InputDecoration(
                    hintText: AppStrings.onboardingCodeHint,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  AppStrings.linkChildCodeHelper,
                  style: AppTypographyTokens.labelMd.copyWith(color: colors.textMuted),
                ),
                const SizedBox(height: AppSpacing.md),

                // Privacy card matching P01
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
                        AppStrings.linkChildPrivacyTitle,
                        style: AppTypographyTokens.headingSm.copyWith(color: colors.text),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        AppStrings.linkChildPrivacyBody,
                        style: AppTypographyTokens.bodyMd.copyWith(color: colors.textMuted),
                      ),
                    ],
                  ),
                ),

                if (_error != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  _InlineErrorBanner(message: _error!),
                ],

                const SizedBox(height: AppSpacing.xl),
                ElevatedButton(
                  onPressed: _submitting ? null : _redeemCode,
                  child: Text(
                    _submitting ? AppStrings.onboardingRedeeming : AppStrings.linkButton,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton(
                  onPressed: _submitting
                      ? null
                      : () {
                          setState(() {
                            _error = null;
                            _mode = LinkChildMode.search;
                          });
                        },
                  child: const Text(AppStrings.searchChildInstead),
                ),
              ],

              if (_mode == LinkChildMode.search) ...[
                const StepProgressStrip(
                  currentStep: 1,
                  totalSteps: 2,
                  stepTitle: AppStrings.stepLinkSearch,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  AppStrings.onboardingFindSchoolTitle,
                  style: AppTypographyTokens.headingXl.copyWith(color: colors.text),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  AppStrings.onboardingFindSchoolSubtitle,
                  style: AppTypographyTokens.bodyMd.copyWith(color: colors.textMuted),
                ),
                const SizedBox(height: AppSpacing.lg),

                if (activeSchool != null && !_customSchoolId) ...[
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(AppRadius.card),
                      border: Border.all(color: colors.border),
                    ),
                    child: Row(
                      children: [
                        const IconBadge(
                          icon: Icons.school_outlined,
                          compact: true,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AppStrings.linkingToSchoolLabel,
                                style: AppTypographyTokens.labelMd
                                    .copyWith(color: colors.textMuted),
                              ),
                              Text(
                                activeSchool.schoolName,
                                style: AppTypographyTokens.labelLg
                                    .copyWith(color: colors.text),
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: () =>
                              setState(() => _customSchoolId = true),
                          child: const Text(AppStrings.differentSchoolAction),
                        ),
                      ],
                    ),
                  ),
                ] else ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        AppStrings.onboardingSchoolIdLabel,
                        style: AppTypographyTokens.labelLg
                            .copyWith(color: colors.text),
                      ),
                      if (activeSchool != null)
                        TextButton(
                          onPressed: () {
                            _schoolIdController.text = activeSchool.schoolId;
                            setState(() {
                              _customSchoolId = false;
                              _selectedClassId = null;
                            });
                          },
                          child: const Text(AppStrings.useActiveSchoolAction),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  TextField(
                    controller: _schoolIdController,
                    onChanged: (_) => setState(() => _selectedClassId = null),
                    decoration: const InputDecoration(
                      hintText: AppStrings.onboardingSchoolIdHint,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),

                Text(
                  AppStrings.onboardingChildNameLabel,
                  style: AppTypographyTokens.labelLg.copyWith(color: colors.text),
                ),
                const SizedBox(height: AppSpacing.xs),
                TextField(
                  controller: _childNameController,
                  decoration: const InputDecoration(
                    hintText: AppStrings.onboardingChildNameHint,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                if (availableClasses.isNotEmpty) ...[
                  Text(
                    AppStrings.optionalClassLabel,
                    style: AppTypographyTokens.labelLg.copyWith(color: colors.text),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  DropdownButtonFormField<String?>(
                    initialValue: _selectedClassId,
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text(AppStrings.anyClassOption),
                      ),
                      ...availableClasses.map(
                        (c) => DropdownMenuItem<String?>(
                          value: c.id,
                          child: Text(c.name),
                        ),
                      ),
                    ],
                    onChanged: (val) => setState(() => _selectedClassId = val),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],

                Text(
                  AppStrings.onboardingRelationshipLabel,
                  style: AppTypographyTokens.labelLg.copyWith(color: colors.text),
                ),
                const SizedBox(height: AppSpacing.xs),
                TextField(
                  controller: _relationshipController,
                  decoration: const InputDecoration(
                    hintText: AppStrings.onboardingRelationshipHint,
                  ),
                ),

                if (_error != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  _InlineErrorBanner(message: _error!),
                ],

                const SizedBox(height: AppSpacing.lg),
                ElevatedButton(
                  onPressed: _submitting ? null : _submitSearchRequest,
                  child: Text(
                    _submitting
                        ? AppStrings.onboardingRedeeming
                        : AppStrings.onboardingSubmitRequest,
                  ),
                ),
              ],

              if (_mode == LinkChildMode.linked && _redeemed != null)
                ChildLinkedSuccessView(
                  result: _redeemed!,
                  onViewMarks: () => _openMarksForRedeemed(_redeemed!),
                ),

              if (_mode == LinkChildMode.requestSent) ...[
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
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: AppSpacing.xs,
                        ),
                        decoration: BoxDecoration(
                          color: colors.warningSoft,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        child: Text(
                          AppStrings.statusPending,
                          style: AppTypographyTokens.labelMd.copyWith(
                            color: colors.onWarningSoft,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        AppStrings.onboardingRequestSentTitle,
                        style: AppTypographyTokens.headingLg.copyWith(color: colors.text),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        AppStrings.onboardingRequestSentBody,
                        style: AppTypographyTokens.bodyMd.copyWith(color: colors.textMuted),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      ElevatedButton(
                        onPressed: () {
                          if (context.canPop()) {
                            context.pop();
                          } else {
                            context.go('/');
                          }
                        },
                        child: const Text(AppStrings.onboardingOpenApp),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _InlineErrorBanner extends StatelessWidget {
  const _InlineErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.errorSoft,
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline, size: AppSpacing.lg, color: colors.error),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: AppTypographyTokens.labelMd.copyWith(color: colors.onErrorSoft),
            ),
          ),
        ],
      ),
    );
  }
}
