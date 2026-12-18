import 'package:material_ui/material_ui.dart';

import '../../state/petcare_store.dart';
import '../../theme/petcare_colors.dart';
import '../../theme/petcare_tokens.dart';
import '../../theme/petcare_typography.dart';
import '../../widgets/pet_buttons.dart';

/// Quick modal sheet to log a pet's latest weight in kg (`PUT /api/pets/{petId}`).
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
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    final currentWeight = widget.store.hasPets
        ? widget.store.activePet.latestWeightKg
        : 0.0;
    _weightCtrl = TextEditingController(
      text: currentWeight > 0 ? currentWeight.toStringAsFixed(1) : '',
    );
  }

  @override
  void dispose() {
    _weightCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final parsed = double.tryParse(_weightCtrl.text.trim().replaceAll(',', '.'));
    if (parsed == null || parsed <= 0 || parsed > 150) {
      setState(
        () => _error = 'Vui lòng nhập cân nặng hợp lệ (từ 0,1 đến 150 kg).',
      );
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    final err = await widget.store.updatePetWeightAsync(
      petId: widget.store.activePetId,
      weightKg: parsed,
      note: _noteCtrl.text,
    );
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _submitting = false;
        _error = err;
      });
      return;
    }
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final petName = widget.store.activePetOrNull?.name ?? 'bé cưng';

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
            'Cập nhật cân nặng cho $petName',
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
            ),
          ),
          const SizedBox(height: PetCareSpacing.gutterLg),
          PetPrimaryButton(
            label: _submitting ? 'Đang lưu...' : 'Lưu cân nặng',
            expanded: true,
            onPressed: _submitting ? null : _submit,
          ),
        ],
      ),
    );
  }
}
