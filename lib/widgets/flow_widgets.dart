import 'package:flutter/material.dart';

import '../strings/app_strings.dart';
import '../theme/app_theme.dart';
import '../theme/design_tokens.g.dart';

/// Token-driven Daskuul brand emblem + wordmark for AppBars and Sign-in.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final boxSize = compact ? AppSpacing.xl : AppSpacing.xxl;
    final iconSize = compact ? AppSpacing.md + AppSpacing.xs : AppSpacing.lg;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: boxSize,
          height: boxSize,
          decoration: BoxDecoration(
            color: colors.primary,
            borderRadius: BorderRadius.circular(
              compact ? AppRadius.control : AppRadius.card,
            ),
          ),
          alignment: Alignment.center,
          child: Icon(
            Icons.school_rounded,
            size: iconSize,
            color: colors.onPrimary,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Text(
          AppStrings.appName,
          style: (compact
                  ? AppTypographyTokens.headingMd
                  : AppTypographyTokens.headingLg)
              .copyWith(color: colors.text),
        ),
      ],
    );
  }
}

/// Soft tinted icon anchor used inside cards and headers.
class IconBadge extends StatelessWidget {
  const IconBadge({
    super.key,
    required this.icon,
    this.foreground,
    this.background,
    this.compact = false,
  });

  final IconData icon;
  final Color? foreground;
  final Color? background;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final fg = foreground ?? colors.primary;
    final bg = background ?? colors.primarySoft;
    final boxSize = compact ? AppSpacing.xl : AppSpacing.xl + AppSpacing.sm;
    final iconSize = compact ? AppSpacing.md + AppSpacing.xs : AppSpacing.lg;

    return Container(
      width: boxSize,
      height: boxSize,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: iconSize, color: fg),
    );
  }
}

/// Clear horizontal step indicator for 2- or 3-step flows.
class StepProgressStrip extends StatelessWidget {
  const StepProgressStrip({
    super.key,
    required this.currentStep,
    required this.totalSteps,
    required this.stepTitle,
  });

  final int currentStep;
  final int totalSteps;
  final String stepTitle;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: colors.primarySoft,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              child: Text(
                AppStrings.stepProgressLabel(currentStep, totalSteps),
                style: AppTypographyTokens.labelSm.copyWith(
                  color: colors.primary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                stepTitle,
                style: AppTypographyTokens.labelMd.copyWith(
                  color: colors.textMuted,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: List.generate(totalSteps, (idx) {
            final active = idx < currentStep;
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  right: idx == totalSteps - 1 ? 0 : AppSpacing.xs,
                ),
                child: Container(
                  height: AppSpacing.xs,
                  decoration: BoxDecoration(
                    color: active ? colors.primary : colors.border,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}

/// Concise, calm 1-line guidance banner for first-time clarity.
class TipBanner extends StatelessWidget {
  const TipBanner({
    super.key,
    required this.message,
    this.icon = Icons.lightbulb_outline,
  });

  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm + AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: colors.primarySoft.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(AppRadius.control),
        border: Border.all(
          color: colors.primary.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: AppSpacing.md + AppSpacing.xs, color: colors.primary),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: AppTypographyTokens.labelMd.copyWith(
                color: colors.onPrimarySoft,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact pill for viewing and switching the active school.
class SchoolPillButton extends StatelessWidget {
  const SchoolPillButton({
    super.key,
    required this.schoolName,
    required this.canSwitch,
    this.onTap,
  });

  final String schoolName;
  final bool canSwitch;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Align(
      alignment: Alignment.centerLeft,
      child: InkWell(
        onTap: canSwitch ? onTap : null,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: Container(
          constraints: const BoxConstraints(
            minHeight: AppSpacing.xl + AppSpacing.sm,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs + 2,
          ),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(color: colors.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.school_outlined,
                size: AppSpacing.md,
                color: colors.primary,
              ),
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                child: Text(
                  schoolName,
                  style: AppTypographyTokens.labelMd.copyWith(
                    color: colors.text,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (canSwitch) ...[
                const SizedBox(width: AppSpacing.xs),
                Icon(
                  Icons.keyboard_arrow_down_outlined,
                  size: AppSpacing.md + AppSpacing.xs,
                  color: colors.textMuted,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Crisp, token-colored Google 'G' mark for the Google Sign-In button.
class GoogleMark extends StatelessWidget {
  const GoogleMark({super.key, this.size = AppSpacing.md + AppSpacing.xs});

  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _GoogleGPainter(color: colors.primary),
      ),
    );
  }
}

class _GoogleGPainter extends CustomPainter {
  const _GoogleGPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final strokeWidth = size.width * 0.19;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;

    final rect = Rect.fromCircle(
      center: Offset(size.width / 2, size.height / 2),
      radius: (size.width - strokeWidth) / 2,
    );

    // Draw open 'C' arc of the Google 'G' from 0.25 rad to 5.55 rad
    canvas.drawArc(rect, 0.22, 5.38, false, paint);

    // Draw horizontal crossbar on the right half
    final barPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.square;

    final cy = size.height / 2;
    canvas.drawLine(
      Offset(size.width * 0.52, cy),
      Offset(size.width - strokeWidth * 0.55, cy),
      barPaint,
    );

    // Close the lower-right turn cleanly
    canvas.drawArc(rect, 0.0, 0.35, false, paint);
  }

  @override
  bool shouldRepaint(covariant _GoogleGPainter oldDelegate) =>
      oldDelegate.color != color;
}
