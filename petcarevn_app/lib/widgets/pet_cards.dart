import 'package:material_ui/material_ui.dart';

import '../theme/petcare_colors.dart';
import '../theme/petcare_tokens.dart';
import '../theme/petcare_typography.dart';

/// Standard crisp white floating card (`card-elevated`).
/// Relies on soft ambient shadow on #F8FAFC rather than heavy borders.
class PetElevatedCard extends StatelessWidget {
  const PetElevatedCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(PetCareSpacing.gutterLg),
    this.radius = PetCareRadii.lg,
    this.backgroundColor,
    this.borderColor,
    this.showBorder = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? backgroundColor;
  final Color? borderColor;
  final bool showBorder;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors = context.colors;
    final useBorder = showBorder || borderColor != null || isDark;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: isDark
            ? PetCareShadows.ambientCardDark
            : PetCareShadows.ambientCard,
      ),
      child: Material(
        color: backgroundColor ?? colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: useBorder
              ? BorderSide(
                  color: borderColor ??
                      colors.outlineVariant.withValues(
                        alpha: isDark ? 0.8 : 0.65,
                      ),
                )
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: padding,
          child: child,
        ),
      ),
    );
  }
}

/// Interactive card with gentle 120ms tap scale feedback (`card-interactive`).
class PetInteractiveCard extends StatefulWidget {
  const PetInteractiveCard({
    super.key,
    required this.child,
    required this.onTap,
    this.padding = const EdgeInsets.all(PetCareSpacing.gutterLg),
    this.radius = PetCareRadii.lg,
    this.backgroundColor,
    this.borderColor,
    this.showBorder = false,
  });

  final Widget child;
  final VoidCallback onTap;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? backgroundColor;
  final Color? borderColor;
  final bool showBorder;

  @override
  State<PetInteractiveCard> createState() => _PetInteractiveCardState();
}

class _PetInteractiveCardState extends State<PetInteractiveCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors = context.colors;
    final useBorder = widget.showBorder || widget.borderColor != null || isDark;

    return AnimatedScale(
      scale: _pressed ? 0.985 : 1.0,
      duration: PetCareMotion.stateChange,
      curve: PetCareMotion.stateChangeCurve,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.radius),
          boxShadow: isDark
              ? PetCareShadows.ambientCardDark
              : PetCareShadows.ambientCard,
        ),
        child: Material(
          color: widget.backgroundColor ?? colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(widget.radius),
            side: useBorder
                ? BorderSide(
                    color: widget.borderColor ??
                        colors.outlineVariant.withValues(
                          alpha: isDark ? 0.8 : 0.65,
                        ),
                  )
                : BorderSide.none,
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: widget.onTap,
            onHighlightChanged: (v) => setState(() => _pressed = v),
            borderRadius: BorderRadius.circular(widget.radius),
            child: Padding(
              padding: widget.padding,
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact quick-action tile (`card-action`).
class PetActionCard extends StatelessWidget {
  const PetActionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.iconBg,
    this.iconColor,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Color? iconBg;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final semantic = context.semanticColors;

    return PetInteractiveCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      radius: PetCareRadii.lg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: iconBg ?? semantic.tealTint,
                  borderRadius: PetCareRadii.mdBorder,
                ),
                alignment: Alignment.center,
                child: Icon(
                  icon,
                  size: 20,
                  color: iconColor ?? semantic.calmingTeal,
                ),
              ),
              const Spacer(),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 13,
                color: colors.outline.withValues(alpha: 0.6),
              ),
            ],
          ),
          const SizedBox(height: PetCareSpacing.gutterMd),
          Text(
            title,
            style: PetCareTypography.labelLg.copyWith(color: colors.onSurface),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: PetCareTypography.bodySm.copyWith(
              color: colors.onSurfaceVariant,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

/// Secondary interactive horizontal card (`card-interactive-2`) with leading
/// tinted icon badge, metadata, optional trailing widget, and chevron.
class PetMetricRowCard extends StatelessWidget {
  const PetMetricRowCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.iconBg,
    this.iconColor,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Color? iconBg;
  final Color? iconColor;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final semantic = context.semanticColors;

    return PetInteractiveCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: iconBg ?? semantic.tealTint,
              borderRadius: PetCareRadii.mdBorder,
            ),
            alignment: Alignment.center,
            child: Icon(
              icon,
              size: 22,
              color: iconColor ?? semantic.calmingTeal,
            ),
          ),
          const SizedBox(width: PetCareSpacing.gutterMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: PetCareTypography.titleMd.copyWith(
                    color: colors.onSurface,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: PetCareTypography.bodySm.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: PetCareSpacing.gutterSm),
          trailing ?? Icon(Icons.chevron_right_rounded, color: colors.outline),
        ],
      ),
    );
  }
}
