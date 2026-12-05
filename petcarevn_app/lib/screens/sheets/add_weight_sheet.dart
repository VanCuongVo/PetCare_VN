import 'package:material_ui/material_ui.dart';

import '../../state/petcare_store.dart';
import '../../theme/petcare_colors.dart';
import '../../theme/petcare_tokens.dart';
import '../../theme/petcare_typography.dart';
import '../../widgets/pet_buttons.dart';

/// Quick modal sheet to log a pet's latest weight in kg.
class AddWeightSheet extends StatefulWidget {
  const AddWeightSheet({super.key, required this.store});

  final PetCareStore store;

  @override
  State<AddWeightSheet> createState() => _AddWeightSheetState();
}

class _AddWeightSheetState extends State<AddWeightSheet> {
  late final TextEditingController _weightCtrl;
  final TextEditingController _noteCtrl = TextEditingController();
  String? _error;

  @override
  void initState() {
    super.initState();
    _weightCtrl = TextEditingController(
      text: widget.store.activePet.latestWeightKg.toStringAsFixed(1),
    );
  }

  @override
  void dispose() {
    _weightCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    final parsed = double.tryParse(_weightCtrl.text.trim().replaceAll(',', '.'));
    if (parsed == null || parsed <= 0 || parsed > 120) {
      setState(() => _error = 'Vui lòng nhập cân nặng hợp lệ (từ 0,1 đến 120 kg).');
      return;
    }
    widget.store.addWeightEntry(
      petId: widget.store.activePetId,
      weightKg: parsed,
      note: _noteCtrl.text,
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final pet = widget.store.activePet;

    return Padding(
      padding: EdgeInsets.only(
        left: PetCareSpacing.pageMargin,
        right: PetCareSpacing.pageMargin,
        top: 12,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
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
            'Thêm cân nặng cho ${pet.name}',
            style: PetCareTypography.headlineMd.copyWith(
              color: colors.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Cập nhật định kỳ giúp theo dõi dinh dưỡng và liều thuốc tẩy giun chính xác.',
            style: PetCareTypography.bodySm.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: PetCareSpacing.gutterLg),
          TextField(
            controller: _weightCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Cân nặng (kg)',
              suffixText: 'kg',
              errorText: _error,
            ),
          ),
          const SizedBox(height: PetCareSpacing.gutterMd),
          TextField(
            controller: _noteCtrl,
            decoration: const InputDecoration(
              labelText: 'Ghi chú (không bắt buộc)',
              hintText: 'Ví dụ: Sau khi đổi hạt cá hồi',
            ),
          ),
          const SizedBox(height: PetCareSpacing.gutterLg),
          PetPrimaryButton(
            label: 'Lưu cân nặng',
            expanded: true,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}
