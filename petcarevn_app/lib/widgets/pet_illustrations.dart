import 'package:material_ui/material_ui.dart';

import '../theme/petcare_colors.dart';
import '../theme/petcare_tokens.dart';
import '../theme/petcare_typography.dart';

/// Official PetCareVN brand illustrations bundled in `assets/images/`.
abstract final class PetCareAssets {
  /// Compact heart + puppy & kitten + PetCareVN wordmark (`PNG`).
  static const String logo = 'assets/images/petcare_logo.png';

  /// Home roof + puppy brushing & cat with bowtie (`JPG`, white background).
  static const String homeCare = 'assets/images/petcare_home_care.jpg';

  /// Veterinarian examining dog & cat in warm clinic (`JPG`, full-bleed cream).
  static const String vetClinic = 'assets/images/petcare_vet_clinic.jpg';

  /// Caregiver bathing puppy + happy cat on towel (`JPG`, white background).
  static const String groomingCare = 'assets/images/petcare_grooming_care.jpg';
}

/// Compact rounded brand logo badge used in app headers and footers.
class PetBrandLogoBadge extends StatelessWidget {
  const PetBrandLogoBadge({
    super.key,
    this.width = 56,
    this.height = 44,
    this.radius = PetCareRadii.md,
  });

  final double width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      width: width,
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: colors.outlineVariant),
        boxShadow: PetCareShadows.ambientCard,
      ),
      child: Image.asset(
        PetCareAssets.logo,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, _, _) => Icon(
          Icons.pets_rounded,
          color: colors.primary,
          size: 22,
        ),
      ),
    );
  }
}

/// Centered hero illustration block for onboarding, auth, and empty states.
///
/// Preserves the full `"PetCareVN"` wordmark on white-canvas illustrations
/// (`BoxFit.contain`) and supports edge-to-edge cropping (`fullBleed: true`)
/// for full-scene artwork like [PetCareAssets.vetClinic].
class PetIllustrationCard extends StatelessWidget {
  const PetIllustrationCard({
    super.key,
    required this.assetPath,
    this.height = 164,
    this.fullBleed = false,
    this.radius = PetCareRadii.lg,
    this.padding,
  });

  final String assetPath;
  final double height;
  final bool fullBleed;
  final double radius;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final bgColor = fullBleed ? const Color(0xFFFAF3E8) : Colors.white;

    return Container(
      width: double.infinity,
      height: height,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: colors.outlineVariant.withValues(alpha: 0.75),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: padding ??
            (fullBleed
                ? EdgeInsets.zero
                : const EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
        child: Image.asset(
          assetPath,
          fit: fullBleed ? BoxFit.cover : BoxFit.contain,
          alignment: Alignment.center,
          filterQuality: FilterQuality.medium,
          errorBuilder: (_, _, _) => Center(
            child: Icon(
              Icons.pets_rounded,
              size: 40,
              color: colors.primary,
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact horizontal banner pairing short Vietnamese guidance copy with one
/// of the PetCareVN brand illustrations (390px overflow-safe).
class PetIllustratedBanner extends StatelessWidget {
  const PetIllustratedBanner({
    super.key,
    required this.assetPath,
    required this.badgeText,
    required this.title,
    required this.subtitle,
    this.fullBleedImage = false,
    this.onTap,
  });

  final String assetPath;
  final String badgeText;
  final String title;
  final String subtitle;
  final bool fullBleedImage;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final semantic = context.semanticColors;

    final content = Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: semantic.tealTint,
                    borderRadius: PetCareRadii.fullBorder,
                  ),
                  child: Text(
                    badgeText,
                    style: PetCareTypography.labelSm.copyWith(
                      fontSize: 10.5,
                      color: colors.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  title,
                  style: PetCareTypography.titleMd.copyWith(
                    color: colors.onSurface,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: PetCareTypography.bodySm.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 96,
            height: 76,
            decoration: BoxDecoration(
              color: fullBleedImage ? const Color(0xFFFAF3E8) : Colors.white,
              borderRadius: PetCareRadii.mdBorder,
              border: Border.all(
                color: colors.outlineVariant.withValues(alpha: 0.7),
              ),
            ),
            clipBehavior: Clip.antiAlias,
            padding: fullBleedImage
                ? EdgeInsets.zero
                : const EdgeInsets.all(4),
            child: Image.asset(
              assetPath,
              fit: fullBleedImage ? BoxFit.cover : BoxFit.contain,
              filterQuality: FilterQuality.medium,
              errorBuilder: (_, _, _) => Icon(
                Icons.pets_rounded,
                color: colors.primary,
              ),
            ),
          ),
        ],
      ),
    );

    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: PetCareRadii.xlBorder,
        side: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.75)),
      ),
      clipBehavior: Clip.antiAlias,
      child: onTap != null ? InkWell(onTap: onTap, child: content) : content,
    );
  }
}
