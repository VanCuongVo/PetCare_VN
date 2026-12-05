import 'package:material_ui/material_ui.dart';

import '../../state/petcare_store.dart';
import '../../theme/petcare_colors.dart';
import '../../theme/petcare_tokens.dart';
import '../../theme/petcare_typography.dart';
import '../../widgets/pet_buttons.dart';

/// Modal sheet to log a veterinary clinic visit and prescription note.
class AddVisitSheet extends StatefulWidget {
  const AddVisitSheet({super.key, required this.store});

  final PetCareStore store;

  @override
  State<AddVisitSheet> createState() => _AddVisitSheetState();
}

class _AddVisitSheetState extends State<AddVisitSheet> {
  final TextEditingController _titleCtrl = TextEditingController();
  late final TextEditingController _clinicCtrl;
  final TextEditingController _vetCtrl =
      TextEditingController(text: 'BS. Nguyễn Minh Thảo');
  final TextEditingController _summaryCtrl = TextEditingController();
  final TextEditingController _rxCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _clinicCtrl = TextEditingController(text: widget.store.activePet.primaryClinic);
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _clinicCtrl.dispose();
    _vetCtrl.dispose();
    _summaryCtrl.dispose();
    _rxCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) return;
    widget.store.addMedicalVisit(
      petId: widget.store.activePetId,
      title: title,
      clinicName: _clinicCtrl.text.trim(),
      vetName: _vetCtrl.text.trim(),
      summary: _summaryCtrl.text.trim().isEmpty
          ? 'Bé ổn định, ăn uống bình thường.'
          : _summaryCtrl.text.trim(),
      prescription: _rxCtrl.text,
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
              'Ghi nhận lần khám cho ${pet.name}',
              style: PetCareTypography.headlineMd.copyWith(
                color: colors.onSurface,
              ),
            ),
            const SizedBox(height: PetCareSpacing.gutterMd),
            TextField(
              controller: _titleCtrl,
              decoration: const InputDecoration(
                labelText: 'Lý do khám',
                hintText: 'Ví dụ: Khám tai định kỳ',
              ),
            ),
            const SizedBox(height: PetCareSpacing.gutterMd),
            TextField(
              controller: _clinicCtrl,
              decoration: const InputDecoration(labelText: 'Phòng khám thú y'),
            ),
            const SizedBox(height: PetCareSpacing.gutterMd),
            TextField(
              controller: _summaryCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Kết luận của bác sĩ',
                hintText: 'Ghi chú tình trạng sức khỏe của bé',
              ),
            ),
            const SizedBox(height: PetCareSpacing.gutterMd),
            TextField(
              controller: _rxCtrl,
              decoration: const InputDecoration(
                labelText: 'Đơn thuốc / Chăm sóc (không bắt buộc)',
              ),
            ),
            const SizedBox(height: PetCareSpacing.gutterLg),
            PetPrimaryButton(
              label: 'Lưu ghi chú khám bệnh',
              expanded: true,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
