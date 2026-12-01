import 'package:flutter/material.dart';

import '../firebase/membership_service.dart';
import '../strings/app_strings.dart';
import '../theme/app_theme.dart';
import '../theme/design_tokens.g.dart';

class SchoolSwitcherSheet extends StatelessWidget {
  const SchoolSwitcherSheet({
    super.key,
    required this.memberships,
    required this.activeSchoolId,
    required this.onSelect,
  });

  final List<SchoolMembership> memberships;
  final String? activeSchoolId;
  final ValueChanged<SchoolMembership> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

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
              AppStrings.switchSchoolTitle,
              style: AppTypographyTokens.headingLg.copyWith(color: colors.text),
            ),
            const SizedBox(height: AppSpacing.md),
            ...memberships.map((membership) {
              final isSelected = membership.schoolId == activeSchoolId;
              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: InkWell(
                  onTap: () => onSelect(membership),
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  child: Container(
                    constraints: const BoxConstraints(
                      minHeight: AppLayoutTokens.touchTargetMin + AppSpacing.lg,
                    ),
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: isSelected ? colors.primarySoft : colors.surface,
                      borderRadius: BorderRadius.circular(AppRadius.card),
                      border: Border.all(
                        color: isSelected ? colors.primary : colors.border,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                membership.schoolName,
                                style: AppTypographyTokens.labelLg.copyWith(
                                  color: colors.text,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                AppStrings.roleDisplay(membership.role),
                                style: AppTypographyTokens.labelMd.copyWith(
                                  color: colors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (isSelected)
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
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text(AppStrings.close),
            ),
          ],
        ),
      ),
    );
  }
}
