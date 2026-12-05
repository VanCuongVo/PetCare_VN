import 'package:material_ui/material_ui.dart';

import '../models/pet_models.dart';
import '../theme/petcare_colors.dart';
import '../theme/petcare_tokens.dart';
import '../theme/petcare_typography.dart';

/// Numeric notification badge (`badge-numeric`).
class PetBadgeNumeric extends StatelessWidget {
  const PetBadgeNumeric({
    super.key,
    required this.count,
    this.backgroundColor,
    this.foregroundColor,
  });

  final int count;
  final Color? backgroundColor;
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) {
    if (count <= 0) return const SizedBox.shrink();
    final semantic = context.semanticColors;
    final label = count > 99 ? '99+' : '$count';
    return Container(
      constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: backgroundColor ?? semantic.urgent,
        borderRadius: PetCareRadii.fullBorder,
      ),
      alignment: Alignment.center,
      child: Text(
        label,
        style: PetCareTypography.labelSm.copyWith(
          fontSize: 11,
          color: foregroundColor ?? Colors.white,
          height: 1.1,
        ),
      ),
    );
  }
}

/// Compact indicator dot badge (`badge-dot`).
class PetBadgeDot extends StatelessWidget {
  const PetBadgeDot({
    super.key,
    this.color,
    this.size = 8,
    this.showBorder = true,
  });

  final Color? color;
  final double size;
  final bool showBorder;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color ?? semantic.urgent,
        shape: BoxShape.circle,
        border: showBorder
            ? Border.all(color: context.colors.surface, width: 1.5)
            : null,
      ),
    );
  }
}

/// Semantic health status pill strictly reserved for vaccine/deworming/health status.
class HealthStatusPill extends StatelessWidget {
  const HealthStatusPill({
    super.key,
    required this.status,
    this.labelOverride,
    this.showDot = true,
  });

  final HealthStatus status;
  final String? labelOverride;
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final (bg, fg, dot) = switch (status) {
      HealthStatus.safe => (
        semantic.safeSurface,
        semantic.safeOnSurface,
        semantic.safe,
      ),
      HealthStatus.warning => (
        semantic.warningSurface,
        semantic.warningOnSurface,
        semantic.warning,
      ),
      HealthStatus.urgent => (
        semantic.urgentSurface,
        semantic.urgentOnSurface,
        semantic.urgent,
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: PetCareRadii.fullBorder,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot) ...[
            PetBadgeDot(color: dot, size: 7, showBorder: false),
            const SizedBox(width: 6),
          ],
          Text(
            labelOverride ?? status.label,
            style: PetCareTypography.labelSm.copyWith(color: fg),
          ),
        ],
      ),
    );
  }
}
