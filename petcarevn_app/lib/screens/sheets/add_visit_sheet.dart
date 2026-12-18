import 'package:material_ui/material_ui.dart';

import '../../models/pet_models.dart';
import '../../state/petcare_store.dart';
import '../../theme/petcare_colors.dart';
import '../../theme/petcare_tokens.dart';
import '../../theme/petcare_typography.dart';
import '../../widgets/pet_buttons.dart';

/// Modal sheet to log a veterinary clinic visit (`POST /api/pets/{petId}/medical-records`)
/// using dynamic `MedicalRecordTypes` from `PetCareVN_BE`.
class AddVisitSheet extends StatefulWidget {
  const AddVisitSheet({super.key, required this.store});

  final PetCareStore store;

  @override
  State<AddVisitSheet> createState() => _AddVisitSheetState();
}

class _AddVisitSheetState extends State<AddVisitSheet> {
  String? _selectedRecordTypeId;
  final TextEditingController _titleCtrl = TextEditingController();
  final TextEditingController _clinicCtrl = TextEditingController();
  final TextEditingController _vetCtrl = TextEditingController();
  final TextEditingController _summaryCtrl = TextEditingController();
  final TextEditingController _rxCtrl = TextEditingController();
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
          ReminderCategory.checkup,
        );
      });
    }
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

  Future<void> _submit() async {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'Vui lòng nhập lý do khám.');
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

    final notesText = [
      if (_summaryCtrl.text.trim().isNotEmpty) _summaryCtrl.text.trim(),
      if (_rxCtrl.text.trim().isNotEmpty) 'Đơn chăm sóc: ${_rxCtrl.text.trim()}',
    ].join('\n');

    final err = await widget.store.createMedicalRecordAsync(
      petId: widget.store.activePetId,
      category: ReminderCategory.checkup,
      recordTypeId: _selectedRecordTypeId,
      title: title,
      eventDate: widget.store.now,
      clinicName: _clinicCtrl.text.trim().isEmpty
          ? null
          : _clinicCtrl.text.trim(),
      veterinarianName: _vetCtrl.text.trim().isEmpty
          ? null
          : _vetCtrl.text.trim(),
      notes: notesText.isEmpty ? null : notesText,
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
              'Ghi nhận mốc y tế cho $petName',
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
            if (_loadingTypes) ...[
              const LinearProgressIndicator(minHeight: 2),
              const SizedBox(height: PetCareSpacing.gutterMd),
            ] else if (types.isNotEmpty) ...[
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
              ),
              const SizedBox(height: PetCareSpacing.gutterMd),
            ],
            TextField(
              controller: _titleCtrl,
              decoration: const InputDecoration(
                labelText: 'Lý do khám / Tiêu đề',
                hintText: 'Nhập nội dung thăm khám',
              ),
            ),
            const SizedBox(height: PetCareSpacing.gutterMd),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _clinicCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Phòng khám (không bắt buộc)',
                    ),
                  ),
                ),
                const SizedBox(width: PetCareSpacing.gutterMd),
                Expanded(
                  child: TextField(
                    controller: _vetCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Bác sĩ (không bắt buộc)',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: PetCareSpacing.gutterMd),
            TextField(
              controller: _summaryCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Kết luận / Ghi chú (không bắt buộc)',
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
              label: _submitting ? 'Đang lưu...' : 'Lưu ghi chú khám bệnh',
              expanded: true,
              onPressed: (_submitting || types.isEmpty) ? null : _submit,
            ),
          ],
        ),
      ),
    );
  }
}
