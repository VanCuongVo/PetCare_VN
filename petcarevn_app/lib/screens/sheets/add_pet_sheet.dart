import 'package:material_ui/material_ui.dart';

import '../../models/pet_models.dart';
import '../../state/petcare_store.dart';
import '../../theme/petcare_colors.dart';
import '../../theme/petcare_tokens.dart';
import '../../theme/petcare_typography.dart';
import '../../widgets/pet_buttons.dart';

/// Modal sheet to register a new pet and generate a digital PetCare VN passport.
class AddPetSheet extends StatefulWidget {
  const AddPetSheet({super.key, required this.store});

  final PetCareStore store;

  @override
  State<AddPetSheet> createState() => _AddPetSheetState();
}

class _AddPetSheetState extends State<AddPetSheet> {
  PetSpecies _species = PetSpecies.dog;
  String _gender = 'Đực';
  bool _isNeutered = false;
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _breedCtrl = TextEditingController();
  final TextEditingController _weightCtrl = TextEditingController(text: '4.5');
  final TextEditingController _coatCtrl = TextEditingController(text: 'Vàng kem');

  @override
  void dispose() {
    _nameCtrl.dispose();
    _breedCtrl.dispose();
    _weightCtrl.dispose();
    _coatCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;
    final weight =
        double.tryParse(_weightCtrl.text.trim().replaceAll(',', '.')) ?? 4.0;
    final today = widget.store.now;

    widget.store.addPet(
      name: name,
      species: _species,
      breed: _breedCtrl.text.trim().isEmpty
          ? (_species == PetSpecies.dog ? 'Poodle' : 'Mèo ta')
          : _breedCtrl.text.trim(),
      gender: _gender,
      birthDate: DateTime(today.year - 1, today.month, today.day),
      weightKg: weight.clamp(0.5, 90.0),
      coatColor: _coatCtrl.text.trim().isEmpty ? 'Trắng kem' : _coatCtrl.text.trim(),
      isNeutered: _isNeutered,
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Padding(
      padding: EdgeInsets.only(
        left: PetCareSpacing.pageMargin,
        right: PetCareSpacing.pageMargin,
        top: 12,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.outlineVariant,
                  borderRadius: PetCareRadii.fullBorder,
                ),
              ),
            ),
            const SizedBox(height: PetCareSpacing.gutterLg),
            Text(
              'Thêm bé cưng mới',
              style: PetCareTypography.headlineMd.copyWith(
                color: colors.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Hộ chiếu sức khỏe điện tử sẽ được tạo tự động cho bé.',
              style: PetCareTypography.bodySm.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: PetCareSpacing.gutterMd),
            Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    label: const Text('Chó'),
                    avatar: const Icon(Icons.pets_rounded, size: 16),
                    selected: _species == PetSpecies.dog,
                    onSelected: (_) => setState(() => _species = PetSpecies.dog),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ChoiceChip(
                    label: const Text('Mèo'),
                    avatar: const Icon(Icons.cruelty_free_rounded, size: 16),
                    selected: _species == PetSpecies.cat,
                    onSelected: (_) => setState(() => _species = PetSpecies.cat),
                  ),
                ),
              ],
            ),
            const SizedBox(height: PetCareSpacing.gutterMd),
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Tên bé cưng',
                hintText: 'Ví dụ: Bông, Lu, Nâu',
              ),
            ),
            const SizedBox(height: PetCareSpacing.gutterMd),
            TextField(
              controller: _breedCtrl,
              decoration: const InputDecoration(
                labelText: 'Giống loài',
                hintText: 'Ví dụ: Poodle Toy, Mèo Munchkin',
              ),
            ),
            const SizedBox(height: PetCareSpacing.gutterMd),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _weightCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Cân nặng (kg)',
                      suffixText: 'kg',
                    ),
                  ),
                ),
                const SizedBox(width: PetCareSpacing.gutterMd),
                Expanded(
                  child: TextField(
                    controller: _coatCtrl,
                    decoration: const InputDecoration(labelText: 'Màu lông'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: PetCareSpacing.gutterMd),
            Row(
              children: [
                ChoiceChip(
                  label: const Text('Đực'),
                  selected: _gender == 'Đực',
                  onSelected: (_) => setState(() => _gender = 'Đực'),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Cái'),
                  selected: _gender == 'Cái',
                  onSelected: (_) => setState(() => _gender = 'Cái'),
                ),
                const Spacer(),
                Row(
                  children: [
                    Checkbox(
                      value: _isNeutered,
                      onChanged: (v) => setState(() => _isNeutered = v ?? false),
                    ),
                    Text(
                      'Đã triệt sản',
                      style: PetCareTypography.bodySm.copyWith(
                        color: colors.onSurface,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: PetCareSpacing.gutterLg),
            PetPrimaryButton(
              label: 'Tạo hộ chiếu cho bé',
              expanded: true,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
