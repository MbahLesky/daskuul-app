import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../firebase/auth_service.dart';
import '../firebase/demo_accounts.dart';
import '../firebase/firebase_bootstrap.dart';
import '../strings/app_strings.dart';
import '../theme/app_theme.dart';
import '../theme/design_tokens.g.dart';
import '../theme/theme_provider.dart';
import '../widgets/status_states.dart';
import '../widgets/sync_badge.dart';

class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _resetMode = false;
  bool _submitting = false;
  String? _errorMessage;
  String? _infoMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submitEmail() async {
    setState(() {
      _errorMessage = null;
      _infoMessage = null;
    });

    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (_resetMode) {
      if (email.isEmpty) {
        setState(() => _errorMessage = AppStrings.missingEmailError);
        return;
      }
      setState(() => _submitting = true);
      try {
        await ref.read(authServiceProvider).sendPasswordReset(email);
        if (mounted) {
          setState(() => _infoMessage = AppStrings.resetSent);
        }
      } catch (e) {
        if (mounted) {
          setState(() => _errorMessage = AuthService.mapError(e));
        }
      } finally {
        if (mounted) {
          setState(() => _submitting = false);
        }
      }
      return;
    }

    if (email.isEmpty || password.isEmpty) {
      setState(() => _errorMessage = AppStrings.missingCredentialsError);
      return;
    }

    setState(() => _submitting = true);
    try {
      await ref.read(authServiceProvider).signInWithEmail(email, password);
    } catch (e) {
      if (mounted) {
        setState(() => _errorMessage = AuthService.mapError(e));
      }
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  Future<void> _submitGoogle() async {
    setState(() {
      _errorMessage = null;
      _infoMessage = null;
      _submitting = true;
    });
    try {
      await ref.read(authServiceProvider).signInWithGoogle();
    } catch (e) {
      if (mounted) {
        setState(() => _errorMessage = AuthService.mapError(e));
      }
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  Future<void> _submitDemoAccount(DemoAccount account) async {
    setState(() {
      _errorMessage = null;
      _infoMessage = null;
      _submitting = true;
    });
    try {
      await ref
          .read(authServiceProvider)
          .signInWithEmail(account.email, account.password);
    } catch (e) {
      if (mounted) {
        setState(() => _errorMessage = AuthService.mapError(e));
      }
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  void _cycleThemeMode() {
    final current = ref.read(themeModeProvider);
    final next = switch (current) {
      ThemeMode.light => ThemeMode.dark,
      ThemeMode.dark => ThemeMode.system,
      ThemeMode.system => ThemeMode.light,
    };
    ref.read(themeModeProvider.notifier).setThemeMode(next);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final online = ref.watch(isOnlineProvider).valueOrNull ?? true;
    final themeMode = ref.watch(themeModeProvider);
    final demoAccounts = ref.watch(demoAccountsProvider);
    final themeIcon = switch (themeMode) {
      ThemeMode.light => Icons.light_mode_outlined,
      ThemeMode.dark => Icons.dark_mode_outlined,
      ThemeMode.system => Icons.settings_brightness_outlined,
    };

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    AppBrandTokens.wordmark,
                    style: AppTypographyTokens.headingMd.copyWith(color: colors.text),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: AppStrings.themeLabel,
                        onPressed: _cycleThemeMode,
                        icon: Icon(themeIcon, color: colors.textMuted),
                        constraints: const BoxConstraints(
                          minWidth: AppLayoutTokens.touchTargetMin,
                          minHeight: AppLayoutTokens.touchTargetMin,
                        ),
                      ),
                      const SyncBadge(),
                    ],
                  ),
                ],
              ),
              if (FirebaseBootstrap.useEmulators) ...[
                const SizedBox(height: AppSpacing.xs),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: colors.mutedSurface,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Text(
                      AppStrings.emulatorBadge,
                      style: AppTypographyTokens.labelMd.copyWith(
                        color: colors.textMuted,
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              Text(
                _resetMode ? AppStrings.resetTitle : AppStrings.signInTitle,
                style: AppTypographyTokens.headingXl.copyWith(color: colors.text),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                _resetMode ? AppStrings.resetSubtitle : AppStrings.tagline,
                style: AppTypographyTokens.bodyMd.copyWith(color: colors.textMuted),
              ),
              if (!online) ...[
                const SizedBox(height: AppSpacing.md),
                const OfflineNoticeBanner(),
              ],
              if (_errorMessage != null) ...[
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: colors.errorSoft,
                    borderRadius: BorderRadius.circular(AppRadius.control),
                  ),
                  child: Text(
                    _errorMessage!,
                    style: AppTypographyTokens.labelMd.copyWith(
                      color: colors.onErrorSoft,
                    ),
                  ),
                ),
              ],
              if (_infoMessage != null) ...[
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: colors.successSoft,
                    borderRadius: BorderRadius.circular(AppRadius.control),
                  ),
                  child: Text(
                    _infoMessage!,
                    style: AppTypographyTokens.labelMd.copyWith(
                      color: colors.onSuccessSoft,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              if (!_resetMode) ...[
                OutlinedButton(
                  onPressed: _submitting ? null : _submitGoogle,
                  child: const Text(AppStrings.continueWithGoogle),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(child: Divider(color: colors.border)),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                      child: Text(
                        AppStrings.orDivider,
                        style: AppTypographyTokens.labelMd.copyWith(
                          color: colors.textMuted,
                        ),
                      ),
                    ),
                    Expanded(child: Divider(color: colors.border)),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              Text(
                AppStrings.emailLabel,
                style: AppTypographyTokens.labelMd.copyWith(color: colors.text),
              ),
              const SizedBox(height: AppSpacing.xs),
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                decoration: const InputDecoration(
                  hintText: AppStrings.emailHint,
                ),
              ),
              if (!_resetMode) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  AppStrings.passwordLabel,
                  style: AppTypographyTokens.labelMd.copyWith(color: colors.text),
                ),
                const SizedBox(height: AppSpacing.xs),
                TextField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  autofillHints: const [AutofillHints.password],
                  decoration: InputDecoration(
                    hintText: AppStrings.passwordHint,
                    suffixIcon: IconButton(
                      tooltip: _obscurePassword
                          ? AppStrings.showPassword
                          : AppStrings.hidePassword,
                      onPressed: () {
                        setState(() => _obscurePassword = !_obscurePassword);
                      },
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: colors.textMuted,
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              FilledButton(
                onPressed: _submitting ? null : _submitEmail,
                child: _submitting
                    ? SizedBox(
                        width: AppSpacing.lg - AppSpacing.xs,
                        height: AppSpacing.lg - AppSpacing.xs,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: colors.onPrimary,
                        ),
                      )
                    : Text(
                        _resetMode
                            ? AppStrings.resetButton
                            : AppStrings.signInButton,
                      ),
              ),
              const SizedBox(height: AppSpacing.sm),
              OutlinedButton(
                onPressed: _submitting
                    ? null
                    : () {
                        setState(() {
                          _resetMode = !_resetMode;
                          _errorMessage = null;
                          _infoMessage = null;
                        });
                      },
                child: Text(
                  _resetMode
                      ? AppStrings.backToSignIn
                      : AppStrings.forgotPassword,
                ),
              ),
              if (!_resetMode && demoAccounts.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.lg),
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
                      Text(
                        AppStrings.demoModeTitle,
                        style: AppTypographyTokens.headingSm
                            .copyWith(color: colors.text),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        AppStrings.demoModeSubtitle,
                        style: AppTypographyTokens.bodyMd
                            .copyWith(color: colors.textMuted),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      ...demoAccounts.map((acc) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: InkWell(
                            onTap: _submitting
                                ? null
                                : () => _submitDemoAccount(acc),
                            borderRadius:
                                BorderRadius.circular(AppRadius.control),
                            child: Container(
                              constraints: const BoxConstraints(
                                minHeight: AppLayoutTokens.touchTargetMin,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.md,
                                vertical: AppSpacing.sm,
                              ),
                              decoration: BoxDecoration(
                                color: colors.background,
                                borderRadius:
                                    BorderRadius.circular(AppRadius.control),
                                border: Border.all(color: colors.border),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    acc.label,
                                    style: AppTypographyTokens.labelLg
                                        .copyWith(color: colors.primary),
                                  ),
                                  const SizedBox(height: AppSpacing.xs),
                                  Text(
                                    acc.subtitle,
                                    style: AppTypographyTokens.labelMd
                                        .copyWith(color: colors.textMuted),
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
              ],
            ],
          ),
        ),
      ),
    );
  }
}
