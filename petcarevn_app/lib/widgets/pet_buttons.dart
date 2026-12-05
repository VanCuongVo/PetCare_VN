import 'package:material_ui/material_ui.dart';

import '../theme/petcare_colors.dart';
import '../theme/petcare_tokens.dart';
import '../theme/petcare_typography.dart';

/// Primary accessible teal action button (`button-primary`).
class PetPrimaryButton extends StatelessWidget {
  const PetPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.expanded = false,
    this.pill = true,
    this.compact = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool expanded;
  final bool pill;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final button = FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
        disabledBackgroundColor: colors.surfaceContainerHigh,
        disabledForegroundColor: colors.outline,
        elevation: 0,
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 14 : 20,
          vertical: compact ? 10 : 14,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: pill ? PetCareRadii.fullBorder : PetCareRadii.mdBorder,
        ),
        textStyle: compact
            ? PetCareTypography.labelSm
            : PetCareTypography.labelLg,
      ),
      child: Text(label),
    );

    if (!expanded) return button;
    return SizedBox(width: double.infinity, child: button);
  }
}

/// Primary or tonal button with leading icon (`button-with-icon`).
class PetIconLabelButton extends StatelessWidget {
  const PetIconLabelButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.tonal = false,
    this.expanded = false,
    this.compact = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool tonal;
  final bool expanded;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final bg = tonal ? colors.primaryContainer : colors.primary;
    final fg = tonal ? colors.onPrimaryContainer : colors.onPrimary;

    final button = FilledButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: compact ? 16 : 18),
      label: Text(label),
      style: FilledButton.styleFrom(
        backgroundColor: bg,
        foregroundColor: fg,
        elevation: 0,
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 12 : 18,
          vertical: compact ? 9 : 13,
        ),
        shape: RoundedRectangleBorder(borderRadius: PetCareRadii.fullBorder),
        textStyle: compact
            ? PetCareTypography.labelSm
            : PetCareTypography.labelLg,
      ),
    );

    if (!expanded) return button;
    return SizedBox(width: double.infinity, child: button);
  }
}

/// Circular or rounded-square icon button (`button-icon`).
class PetIconButton extends StatelessWidget {
  const PetIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.backgroundColor,
    this.iconColor,
    this.size = 42,
    this.badge,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final Color? backgroundColor;
  final Color? iconColor;
  final double size;
  final Widget? badge;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final btn = Material(
      color: backgroundColor ?? colors.surface,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onPressed,
        customBorder: const CircleBorder(),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: colors.outlineVariant),
          ),
          alignment: Alignment.center,
          child: Icon(
            icon,
            size: 20,
            color: iconColor ?? colors.onSurface,
          ),
        ),
      ),
    );

    final withTooltip = tooltip != null ? Tooltip(message: tooltip!, child: btn) : btn;
    if (badge == null) return withTooltip;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        withTooltip,
        Positioned(top: -3, right: -3, child: badge!),
      ],
    );
  }
}

/// Outlined subtle button for secondary actions.
class PetOutlinedButton extends StatelessWidget {
  const PetOutlinedButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.expanded = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final style = OutlinedButton.styleFrom(
      foregroundColor: colors.onSurface,
      side: BorderSide(color: colors.outlineVariant),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      shape: RoundedRectangleBorder(borderRadius: PetCareRadii.fullBorder),
      textStyle: PetCareTypography.labelLg,
    );

    final button = icon != null
        ? OutlinedButton.icon(
            onPressed: onPressed,
            icon: Icon(icon, size: 18),
            label: Text(label),
            style: style,
          )
        : OutlinedButton(
            onPressed: onPressed,
            style: style,
            child: Text(label),
          );

    if (!expanded) return button;
    return SizedBox(width: double.infinity, child: button);
  }
}
