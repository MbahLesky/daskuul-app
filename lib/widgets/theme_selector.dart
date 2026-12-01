import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../strings/app_strings.dart';
import '../theme/app_theme.dart';
import '../theme/design_tokens.g.dart';
import '../theme/theme_provider.dart';

class ThemeSelector extends ConsumerWidget {
  const ThemeSelector({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentMode = ref.watch(themeModeProvider);
    final colors = context.colors;

    final options = [
      (ThemeMode.light, AppStrings.themeLight, Icons.light_mode_outlined),
      (ThemeMode.dark, AppStrings.themeDark, Icons.dark_mode_outlined),
      (ThemeMode.system, AppStrings.themeSystem, Icons.settings_brightness_outlined),
    ];

    return Container(
      padding: const EdgeInsets.all(AppSpacing.xs),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(AppRadius.control),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        children: options.map((entry) {
          final (mode, label, icon) = entry;
          final selected = currentMode == mode;
          return Expanded(
            child: InkWell(
              onTap: () => ref.read(themeModeProvider.notifier).setThemeMode(mode),
              borderRadius: BorderRadius.circular(AppRadius.sm),
              child: Container(
                constraints: const BoxConstraints(
                  minHeight: AppLayoutTokens.touchTargetMin,
                ),
                decoration: BoxDecoration(
                  color: selected ? colors.primarySoft : colors.background,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      icon,
                      size: AppSpacing.md,
                      color: selected ? colors.primary : colors.textMuted,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      label,
                      style: AppTypographyTokens.labelMd.copyWith(
                        color: selected ? colors.primary : colors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
