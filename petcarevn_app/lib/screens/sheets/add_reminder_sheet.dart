
import 'package:material_ui/material_ui.dart';

import '../../models/pet_models.dart';
import '../../state/petcare_store.dart';
import '../../theme/petcare_colors.dart';
import '../../theme/petcare_tokens.dart';
import '../../theme/petcare_typography.dart';
import '../../utils/vn_formatters.dart';
import '../../widgets/pet_buttons.dart';

/// Modal sheet to create a new vaccine, deworming, or checkup reminder.
class AddReminderSheet extends StatefulWidget {
  const AddReminderSheet({super.key, required this.store});

  final PetCareStore store;

  @override
  State<AddReminderSheet> createState() => _AddReminderSheetState();
}

class _AddReminderSheetState extends State<AddReminderSheet> {
  ReminderCategory _category = ReminderCategory.vaccine;
  final TextEditingController _titleCtrl = TextEditingController();
  final TextEditingController _subtitleCtrl = TextEditingController();
  late final TextEditingController _clinicCtrl;
  int _daysFromNow = 7;

  @override
  void initState() {
    super.initState();
    _clinicCtrl = TextEditingController(text: widget.store.activePet.primaryClinic);
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _subtitleCtrl.dispose();
    _clinicCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) return;
    final dueDate = widget.store.now.add(Duration(days: _daysFromNow));
    widget.store.addReminder(
      petId: widget.store.activePetId,
      title: title,
      subtitle: _subtitleCtrl.text.trim().isEmpty
          ? _category.label
          : _subtitleCtrl.text.trim(),
      category: _category,
      dueDate: dueDate,
      clinicName: _clinicCtrl.text.trim().isEmpty
          ? widget.store.activePet.primaryClinic
          : _clinicCtrl.text.trim(),
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final pet = widget.store.activePet;
    final previewDate = widget.store.now.add(Duration(days: _daysFromNow));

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
              'Thêm lịch nhắc cho ${pet.name}',
              style: PetCareTypography.headlineMd.copyWith(
                color: colors.onSurface,
              ),
            ),
            const SizedBox(height: PetCareSpacing.gutterMd),
            Wrap(
              spacing: 8,
              children: ReminderCategory.values.map((cat) {
                final selected = cat == _category;
                return ChoiceChip(
                  label: Text(cat.label),
                  selected: selected,
                  onSelected: (_) => setState(() => _category = cat),
                );
              }).toList(),
            ),
            const SizedBox(height: PetCareSpacing.gutterMd),
            TextField(
              controller: _titleCtrl,
              decoration: const InputDecoration(
                labelText: 'Tên lịch nhắc',
                hintText: 'Ví dụ: Nhắc tẩy giun Drontal',
              ),
            ),
            const SizedBox(height: PetCareSpacing.gutterMd),
            TextField(
              controller: _subtitleCtrl,
              decoration: const InputDecoration(
                labelText: 'Mô tả / Liều dùng',
                hintText: 'Ví dụ: 1 viên theo cân nặng',
              ),
            ),
            const SizedBox(height: PetCareSpacing.gutterMd),
            Text(
              'Ngày hẹn: ${VnFormatters.dateFull(previewDate)}',
              style: PetCareTypography.labelLg.copyWith(color: colors.primary),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: [
                (0, 'Hôm nay'),
                (3, '3 ngày nữa'),
                (7, '1 tuần nữa'),
                (30, '1 tháng nữa'),
              ].map((opt) {
                return ChoiceChip(
                  label: Text(opt.$2),
                  selected: _daysFromNow == opt.$1,
                  onSelected: (_) => setState(() => _daysFromNow = opt.$1),
                );
              }).toList(),
            ),
            const SizedBox(height: PetCareSpacing.gutterMd),
            TextField(
              controller: _clinicCtrl,
              decoration: const InputDecoration(
                labelText: 'Địa điểm / Phòng khám',
              ),
            ),
            const SizedBox(height: PetCareSpacing.gutterLg),
            PetPrimaryButton(
              label: 'Tạo lịch nhắc',
              expanded: true,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
