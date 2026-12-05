import 'package:material_ui/material_ui.dart';

import '../models/pet_models.dart';
import '../theme/petcare_colors.dart';
import '../theme/petcare_tokens.dart';
import '../theme/petcare_typography.dart';

/// Horizontal pet switcher pills with "+ Thêm bé" button.
class PetSwitcherBar extends StatelessWidget {
  const PetSwitcherBar({
    super.key,
    required this.pets,
    required this.activePetId,
    required this.onSelectPet,
    required this.onAddPet,
  });

  final List<PetProfile> pets;
  final String activePetId;
  final ValueChanged<String> onSelectPet;
  final VoidCallback onAddPet;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          ...pets.map((pet) {
            final isSelected = pet.id == activePetId;
            return Padding(
              padding: const EdgeInsets.only(right: PetCareSpacing.gutterSm),
              child: GestureDetector(
                onTap: () => onSelectPet(pet.id),
                child: AnimatedContainer(
                  duration: PetCareMotion.stateChange,
                  curve: PetCareMotion.stateChangeCurve,
                  padding: const EdgeInsets.fromLTRB(6, 6, 14, 6),
                  decoration: BoxDecoration(
                    color: isSelected ? colors.primary : colors.surface,
                    borderRadius: PetCareRadii.fullBorder,
                    border: Border.all(
                      color: isSelected ? colors.primary : colors.outlineVariant,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? Colors.white.withValues(alpha: 0.22)
                              : pet.avatarBg,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          pet.species.icon,
                          size: 16,
                          color: isSelected ? colors.onPrimary : pet.avatarAccent,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        pet.name,
                        style: PetCareTypography.labelLg.copyWith(
                          color: isSelected
                              ? colors.onPrimary
                              : colors.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
          GestureDetector(
            onTap: onAddPet,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: colors.surfaceContainer,
                borderRadius: PetCareRadii.fullBorder,
                border: Border.all(color: colors.outlineVariant),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.add_rounded, size: 16, color: colors.primary),
                  const SizedBox(width: 4),
                  Text(
                    'Thêm bé',
                    style: PetCareTypography.labelSm.copyWith(
                      color: colors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
