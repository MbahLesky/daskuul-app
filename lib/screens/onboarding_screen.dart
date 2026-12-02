import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../firebase/auth_service.dart';
import '../firebase/membership_service.dart';
import '../firebase/onboarding_service.dart';
import '../firebase/parent_service.dart';
import '../strings/app_strings.dart';
import '../theme/app_theme.dart';
import '../theme/design_tokens.g.dart';
import '../widgets/flow_widgets.dart';
import '../widgets/sync_badge.dart';
import 'link_child_screen.dart';

enum OnboardingRoleChoice { teacher, parent, student }

enum _OnboardingView { chooseRole, enterCode, findSchool, success }

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key, this.allowBackToApp = false});

  final bool allowBackToApp;

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  _OnboardingView _view = _OnboardingView.chooseRole;
  OnboardingRoleChoice _selectedRole = OnboardingRoleChoice.parent;

  final _schoolIdController = TextEditingController();
  final _codeController = TextEditingController();
  final _childNameController = TextEditingController();
  final _relationshipController = TextEditingController(text: 'Parent');

  bool _submitting = false;
  bool _copiedUid = false;
  String? _error;
  bool _requestSent = false;
  RedeemedChildResult? _redeemedChild;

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
      await ref.read(selectedSchoolIdProvider.notifier).selectSchool(result.schoolId);
      ref.read(selectedChildIdProvider.notifier).state = result.studentId;
      ref.invalidate(membershipsStreamProvider);
      if (!mounted) return;
      setState(() {
        _redeemedChild = result;
        _requestSent = false;
        _view = _OnboardingView.success;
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

  Future<void> _submitFindSchoolRequest() async {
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
          );
      if (!mounted) return;
      setState(() {
        _requestSent = true;
        _view = _OnboardingView.success;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = AppStrings.onboardingCodeInvalid);
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  Future<void> _copyUid(String uid) async {
    await Clipboard.setData(ClipboardData(text: uid));
    if (!mounted) return;
    setState(() => _copiedUid = true);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() => _copiedUid = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final user = ref.watch(authStateProvider).valueOrNull;
    final stepNumber = _view == _OnboardingView.chooseRole ? 1 : 2;

    return Scaffold(
      appBar: AppBar(
        leading: _view != _OnboardingView.chooseRole && _view != _OnboardingView.success
            ? IconButton(
                onPressed: () {
                  setState(() {
                    _error = null;
                    _view = _view == _OnboardingView.findSchool
                        ? _OnboardingView.enterCode
                        : _OnboardingView.chooseRole;
                  });
                },
                icon: const Icon(Icons.arrow_back_outlined),
                tooltip: AppStrings.back,
              )
            : widget.allowBackToApp
                ? IconButton(
                    onPressed: () => context.pop(),
                    icon: const Icon(Icons.arrow_back_outlined),
                    tooltip: AppStrings.back,
                  )
                : null,
        title: const BrandMark(compact: true),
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
              // Step progress indicator matching M02
              Text(
                stepNumber == 1 ? AppStrings.step1Of2 : AppStrings.step2Of2,
                style: AppTypographyTokens.labelSm.copyWith(color: colors.textMuted),
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      height: AppSpacing.xs,
                      decoration: BoxDecoration(
                        color: colors.primary,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Container(
                      height: AppSpacing.xs,
                      decoration: BoxDecoration(
                        color: stepNumber == 2 ? colors.primary : colors.border,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),

              if (_view == _OnboardingView.chooseRole) ...[
                Text(
                  AppStrings.onboardingRoleTitle,
                  style: AppTypographyTokens.headingXl.copyWith(color: colors.text),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  AppStrings.onboardingRoleSubtitle,
                  style: AppTypographyTokens.bodyMd.copyWith(color: colors.textMuted),
                ),
                const SizedBox(height: AppSpacing.lg),
                _RoleCard(
                  icon: Icons.person_outline,
                  title: AppStrings.onboardingRoleTeacherTitle,
                  subtitle: AppStrings.onboardingRoleTeacherDesc,
                  selected: _selectedRole == OnboardingRoleChoice.teacher,
                  onTap: () => setState(() => _selectedRole = OnboardingRoleChoice.teacher),
                ),
                const SizedBox(height: AppSpacing.sm),
                _RoleCard(
                  icon: Icons.family_restroom_outlined,
                  title: AppStrings.onboardingRoleParentTitle,
                  subtitle: AppStrings.onboardingRoleParentDesc,
                  selected: _selectedRole == OnboardingRoleChoice.parent,
                  onTap: () => setState(() => _selectedRole = OnboardingRoleChoice.parent),
                ),
                const SizedBox(height: AppSpacing.sm),
                _RoleCard(
                  icon: Icons.school_outlined,
                  title: AppStrings.onboardingRoleStudentTitle,
                  subtitle: AppStrings.onboardingRoleStudentDesc,
                  selected: _selectedRole == OnboardingRoleChoice.student,
                  onTap: () => setState(() => _selectedRole = OnboardingRoleChoice.student),
                ),
                const SizedBox(height: AppSpacing.xl),
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _error = null;
                      _view = _OnboardingView.enterCode;
                    });
                  },
                  child: const Text(AppStrings.continueLabel),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  AppStrings.onboardingAddAnotherLater,
                  style: AppTypographyTokens.labelMd.copyWith(color: colors.textMuted),
                ),
              ],

              if (_view == _OnboardingView.enterCode &&
                  _selectedRole == OnboardingRoleChoice.parent) ...[
                Text(
                  AppStrings.onboardingCodeTitle,
                  style: AppTypographyTokens.headingXl.copyWith(color: colors.text),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  AppStrings.onboardingCodeSubtitle,
                  style: AppTypographyTokens.bodyMd.copyWith(color: colors.textMuted),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  AppStrings.onboardingSchoolIdLabel,
                  style: AppTypographyTokens.labelLg.copyWith(color: colors.text),
                ),
                const SizedBox(height: AppSpacing.xs),
                TextField(
                  controller: _schoolIdController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    hintText: AppStrings.onboardingSchoolIdHint,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  AppStrings.onboardingCodeLabel,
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
                  AppStrings.onboardingCodeHelper,
                  style: AppTypographyTokens.labelMd.copyWith(color: colors.textMuted),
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
                        AppStrings.onboardingCodePrivacyTitle,
                        style: AppTypographyTokens.labelLg.copyWith(color: colors.text),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        AppStrings.onboardingCodePrivacyBody,
                        style: AppTypographyTokens.bodyMd.copyWith(color: colors.textMuted),
                      ),
                    ],
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  _ErrorNotice(message: _error!),
                ],
                const SizedBox(height: AppSpacing.lg),
                ElevatedButton(
                  onPressed: _submitting ? null : _redeemCode,
                  child: Text(
                    _submitting ? AppStrings.onboardingRedeeming : AppStrings.continueLabel,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton(
                  onPressed: _submitting
                      ? null
                      : () {
                          setState(() {
                            _error = null;
                            _view = _OnboardingView.findSchool;
                          });
                        },
                  child: const Text(AppStrings.onboardingNoCodeFindSchool),
                ),
              ],

              if (_view == _OnboardingView.enterCode &&
                  _selectedRole != OnboardingRoleChoice.parent) ...[
                Text(
                  AppStrings.onboardingStaffHelpTitle,
                  style: AppTypographyTokens.headingLg.copyWith(color: colors.text),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  AppStrings.onboardingStaffHelpBody,
                  style: AppTypographyTokens.bodyMd.copyWith(color: colors.textMuted),
                ),
                const SizedBox(height: AppSpacing.lg),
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
                        AppStrings.onboardingAccountIdLabel,
                        style: AppTypographyTokens.labelMd.copyWith(color: colors.textMuted),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      SelectableText(
                        user?.uid ?? '',
                        style: AppTypographyTokens.labelLg.copyWith(
                          color: colors.text,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      OutlinedButton.icon(
                        onPressed: user == null ? null : () => _copyUid(user.uid),
                        icon: Icon(
                          _copiedUid ? Icons.check_outlined : Icons.copy_outlined,
                          size: AppSpacing.md,
                        ),
                        label: Text(_copiedUid ? AppStrings.copied : AppStrings.copy),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                ElevatedButton(
                  onPressed: () {
                    ref.invalidate(membershipsStreamProvider);
                    if (widget.allowBackToApp && mounted) {
                      context.go('/');
                    }
                  },
                  child: const Text(AppStrings.onboardingRefreshMemberships),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextButton(
                  onPressed: () => ref.read(authServiceProvider).signOut(),
                  child: const Text(AppStrings.signOut),
                ),
              ],

              if (_view == _OnboardingView.findSchool) ...[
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
                Text(
                  AppStrings.onboardingSchoolIdLabel,
                  style: AppTypographyTokens.labelLg.copyWith(color: colors.text),
                ),
                const SizedBox(height: AppSpacing.xs),
                TextField(
                  controller: _schoolIdController,
                  decoration: const InputDecoration(
                    hintText: AppStrings.onboardingSchoolIdHint,
                  ),
                ),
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
                  _ErrorNotice(message: _error!),
                ],
                const SizedBox(height: AppSpacing.lg),
                ElevatedButton(
                  onPressed: _submitting ? null : _submitFindSchoolRequest,
                  child: Text(
                    _submitting
                        ? AppStrings.onboardingRedeeming
                        : AppStrings.onboardingSubmitRequest,
                  ),
                ),
              ],

              if (_view == _OnboardingView.success &&
                  !_requestSent &&
                  _redeemedChild != null)
                ChildLinkedSuccessView(
                  result: _redeemedChild!,
                  onViewMarks: () {
                    ref.read(selectedChildIdProvider.notifier).state =
                        _redeemedChild!.studentId;
                    ref.read(parentRequestedNavProvider.notifier).state =
                        (shellTab: 1, childSubTab: 1);
                    ref.invalidate(membershipsStreamProvider);
                    context.go('/');
                  },
                ),

              if (_view == _OnboardingView.success &&
                  (_requestSent || _redeemedChild == null)) ...[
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
                          color: colors.successSoft,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        child: Text(
                          _requestSent
                              ? AppStrings.statusPending
                              : AppStrings.statusActive,
                          style: AppTypographyTokens.labelMd.copyWith(
                            color: colors.onSuccessSoft,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        _requestSent
                            ? AppStrings.onboardingRequestSentTitle
                            : AppStrings.onboardingLinkSuccessTitle,
                        style: AppTypographyTokens.headingLg.copyWith(color: colors.text),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        _requestSent
                            ? AppStrings.onboardingRequestSentBody
                            : AppStrings.onboardingLinkSuccessBody,
                        style: AppTypographyTokens.bodyMd.copyWith(color: colors.textMuted),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      ElevatedButton(
                        onPressed: () {
                          ref.invalidate(membershipsStreamProvider);
                          context.go('/');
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

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: Container(
        constraints: const BoxConstraints(
          minHeight: AppLayoutTokens.touchTargetMin + AppSpacing.lg,
        ),
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: selected ? colors.primarySoft : colors.surface,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(
            color: selected ? colors.primary : colors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            IconBadge(
              icon: icon,
              foreground: selected ? colors.onPrimary : colors.primary,
              background: selected ? colors.primary : colors.primarySoft,
              compact: true,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTypographyTokens.headingSm.copyWith(
                      color: selected ? colors.primary : colors.text,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    subtitle,
                    style: AppTypographyTokens.bodyMd
                        .copyWith(color: colors.textMuted),
                  ),
                ],
              ),
            ),
            if (selected)
              Icon(
                Icons.check_circle_outline,
                size: AppSpacing.lg,
                color: colors.primary,
              ),
          ],
        ),
      ),
    );
  }
}

class _ErrorNotice extends StatelessWidget {
  const _ErrorNotice({required this.message});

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
