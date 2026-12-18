import 'package:material_ui/material_ui.dart';

import '../../models/pet_models.dart';
import '../../state/petcare_store.dart';
import '../../theme/petcare_colors.dart';
import '../../theme/petcare_tokens.dart';
import '../../theme/petcare_typography.dart';
import '../../utils/vn_formatters.dart';
import '../../widgets/pet_buttons.dart';

/// Modal sheet to create a medical record with `nextDueDate`
/// via `POST /api/pets/{petId}/medical-records` using dynamic `MedicalRecordTypes`.
class AddReminderSheet extends StatefulWidget {
  const AddReminderSheet({super.key, required this.store});

  final PetCareStore store;

  @override
  State<AddReminderSheet> createState() => _AddReminderSheetState();
}

class _AddReminderSheetState extends State<AddReminderSheet> {
  String? _selectedRecordTypeId;
  final TextEditingController _titleCtrl = TextEditingController();
  final TextEditingController _subtitleCtrl = TextEditingController();
  final TextEditingController _clinicCtrl = TextEditingController();
  int _daysFromNow = 7;
  bool _loadingTypes = false;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _initRecordTypes();
  }

  Future<void> _initRecordTypes() async {
    if (widget.store.recordTypes.isEmpty) {
      setState(() => _loadingTypes = true);
      await widget.store.ensureCatalogsLoaded(forceRefresh: true);
      if (!mounted) return;
      setState(() => _loadingTypes = false);
    }
    if (widget.store.recordTypes.isNotEmpty && _selectedRecordTypeId == null) {
      setState(() {
        _selectedRecordTypeId = widget.store.resolveRecordTypeIdForCategory(
          ReminderCategory.vaccine,
        );
      });
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _subtitleCtrl.dispose();
    _clinicCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'Vui lòng nhập tên lịch nhắc.');
      return;
    }
    if (_selectedRecordTypeId == null || _selectedRecordTypeId!.isEmpty) {
      setState(() => _error = 'Vui lòng chọn phân loại mốc y tế.');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    final dueDate = widget.store.now.add(Duration(days: _daysFromNow));
    final err = await widget.store.createMedicalRecordAsync(
      petId: widget.store.activePetId,
      category: ReminderCategory.vaccine,
      recordTypeId: _selectedRecordTypeId,
      title: title,
      eventDate: widget.store.now,
      nextDueDate: dueDate,
      clinicName: _clinicCtrl.text.trim().isEmpty
          ? null
          : _clinicCtrl.text.trim(),
      notes: _subtitleCtrl.text.trim().isEmpty
          ? null
          : _subtitleCtrl.text.trim(),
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
    final semantic = context.semanticColors;
    final petName = widget.store.activePetOrNull?.name ?? 'bé cưng';
    final previewDate = widget.store.now.add(Duration(days: _daysFromNow));
    final types = widget.store.recordTypes;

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
              'Thêm lịch nhắc cho $petName',
              style: PetCareTypography.headlineMd.copyWith(
                color: colors.onSurface,
              ),
            ),
            const SizedBox(height: PetCareSpacing.gutterMd),

            if (_error != null) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: semantic.urgentSurface,
                  borderRadius: PetCareRadii.mdBorder,
                ),
                child: Text(
                  _error!,
                  style: PetCareTypography.bodySm.copyWith(
                    color: semantic.urgentOnSurface,
                  ),
                ),
              ),
              const SizedBox(height: PetCareSpacing.gutterMd),
            ],

            if (_loadingTypes)
              const LinearProgressIndicator(minHeight: 2)
            else if (types.isNotEmpty)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: types.map((t) {
                  return ChoiceChip(
                    label: Text(t.name),
                    selected: _selectedRecordTypeId == t.id,
                    onSelected: (_) =>
                        setState(() => _selectedRecordTypeId = t.id),
                  );
                }).toList(),
              )
            else
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Chưa tải được phân loại mốc y tế từ máy chủ.',
                      style: PetCareTypography.bodySm.copyWith(
                        color: semantic.warningOnSurface,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _initRecordTypes,
                    child: const Text('Tải lại'),
                  ),
                ],
              ),
            const SizedBox(height: PetCareSpacing.gutterMd),
            TextField(
              controller: _titleCtrl,
              decoration: const InputDecoration(
                labelText: 'Tên lịch nhắc',
                hintText: 'Nhập nội dung nhắc lịch',
              ),
            ),
            const SizedBox(height: PetCareSpacing.gutterMd),
            TextField(
              controller: _subtitleCtrl,
              decoration: const InputDecoration(
                labelText: 'Mô tả / Liều dùng (không bắt buộc)',
              ),
            ),
            const SizedBox(height: PetCareSpacing.gutterMd),
            Text(
              'Ngày hẹn nhắc lại: ${VnFormatters.dateFull(previewDate)}',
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
                labelText: 'Địa điểm / Phòng khám (không bắt buộc)',
              ),
            ),
            const SizedBox(height: PetCareSpacing.gutterLg),
            PetPrimaryButton(
              label: _submitting ? 'Đang lưu...' : 'Tạo lịch nhắc',
              expanded: true,
              onPressed: (_submitting || types.isEmpty) ? null : _submit,
            ),
          ],
        ),
      ),
    );
  }
}
