import 'package:material_ui/material_ui.dart';

import '../../models/pet_models.dart';
import '../../state/petcare_store.dart';
import '../../theme/petcare_colors.dart';
import '../../theme/petcare_tokens.dart';
import '../../theme/petcare_typography.dart';
import '../../utils/vn_formatters.dart';
import '../../widgets/pet_buttons.dart';

/// Interactive OCR Vaccine Booklet Scanner sheet triggered by the central FAB.
class OcrScanSheet extends StatefulWidget {
  const OcrScanSheet({super.key, required this.store});

  final PetCareStore store;

  @override
  State<OcrScanSheet> createState() => _OcrScanSheetState();
}

class _OcrScanSheetState extends State<OcrScanSheet> {
  bool _hasScanned = false;
  late final TextEditingController _vaccineCtrl;
  late final TextEditingController _targetCtrl;
  late final TextEditingController _batchCtrl;
  late final TextEditingController _clinicCtrl;
  late DateTime _administeredDate;
  late DateTime _nextDueDate;

  @override
  void initState() {
    super.initState();
    final pet = widget.store.activePet;
    final today = widget.store.now;
    _administeredDate = DateTime(today.year, today.month, today.day);
    _nextDueDate = DateTime(today.year + 1, today.month, today.day);

    final isDog = pet.species == PetSpecies.dog;
    _vaccineCtrl = TextEditingController(
      text: isDog
          ? 'Nobivac DHPPi + RL (7 bệnh)'
          : 'Felocell 4 (4 bệnh mèo)',
    );
    _targetCtrl = TextEditingController(
      text: isDog
          ? 'Carre, Parvo, Viêm gan, Phó cúm, Lepto'
          : 'Giảm bạch cầu, Calici, Viêm mũi khí quản, Chlamydia',
    );
    _batchCtrl = TextEditingController(
      text: isDog ? 'NB-2026-4419K' : 'FC-2026-7102M',
    );
    _clinicCtrl = TextEditingController(text: pet.primaryClinic);
  }

  @override
  void dispose() {
    _vaccineCtrl.dispose();
    _targetCtrl.dispose();
    _batchCtrl.dispose();
    _clinicCtrl.dispose();
    super.dispose();
  }

  void _simulateCapture() {
    setState(() => _hasScanned = true);
  }

  void _saveRecord() {
    if (_vaccineCtrl.text.trim().isEmpty) return;
    widget.store.saveScannedVaccine(
      petId: widget.store.activePetId,
      vaccineName: _vaccineCtrl.text.trim(),
      diseaseTarget: _targetCtrl.text.trim(),
      administeredDate: _administeredDate,
      nextDueDate: _nextDueDate,
      clinicName: _clinicCtrl.text.trim(),
      batchNumber: _batchCtrl.text.trim(),
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final semantic = context.semanticColors;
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
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: semantic.tealTint,
                    borderRadius: PetCareRadii.mdBorder,
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.document_scanner_rounded,
                    color: semantic.calmingTeal,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Quét sổ tiêm giấy',
                        style: PetCareTypography.headlineMd.copyWith(
                          color: colors.onSurface,
                        ),
                      ),
                      Text(
                        'Lưu tự động vào hộ chiếu của ${pet.name}',
                        style: PetCareTypography.bodySm.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: PetCareSpacing.gutterLg),

            if (!_hasScanned) ...[
              // Camera viewfinder frame
              Container(
                width: double.infinity,
                height: 210,
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A),
                  borderRadius: PetCareRadii.xlBorder,
                  border: Border.all(
                    color: semantic.calmingTeal,
                    width: 2,
                  ),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Corner guides
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: PetCareRadii.mdBorder,
                          border: Border.all(
                            color: semantic.calmingTeal.withValues(alpha: 0.7),
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.menu_book_rounded,
                          size: 46,
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Đặt trang tem vắc-xin ngay ngắn trong khung',
                          style: PetCareTypography.labelLg.copyWith(
                            color: Colors.white,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Tự động đọc tên vắc-xin, số lô và ngày hẹn nhắc lại',
                          style: PetCareTypography.bodySm.copyWith(
                            color: Colors.white70,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: PetCareSpacing.gutterLg),
              PetIconLabelButton(
                icon: Icons.camera_alt_rounded,
                label: 'Chụp & nhận diện sổ tiêm',
                expanded: true,
                onPressed: _simulateCapture,
              ),
            ] else ...[
              // Extracted fields confirmation
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: semantic.safeSurface,
                  borderRadius: PetCareRadii.mdBorder,
                ),
                child: Row(
                  children: [
                    Icon(Icons.check_circle_rounded, color: semantic.safe),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Đã nhận diện thông tin tem vắc-xin. Bạn có thể kiểm tra lại trước khi lưu.',
                        style: PetCareTypography.bodySm.copyWith(
                          color: semantic.safeOnSurface,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: PetCareSpacing.gutterMd),
              TextField(
                controller: _vaccineCtrl,
                decoration: const InputDecoration(labelText: 'Tên vắc-xin'),
              ),
              const SizedBox(height: PetCareSpacing.gutterMd),
              TextField(
                controller: _targetCtrl,
                decoration: const InputDecoration(labelText: 'Phòng bệnh'),
              ),
              const SizedBox(height: PetCareSpacing.gutterMd),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _batchCtrl,
                      style: PetCareTypography.monoSm.copyWith(
                        color: colors.onSurface,
                      ),
                      decoration: const InputDecoration(labelText: 'Số lô (Lot)'),
                    ),
                  ),
                  const SizedBox(width: PetCareSpacing.gutterMd),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 11,
                      ),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainer,
                        borderRadius: PetCareRadii.mdBorder,
                        border: Border.all(color: colors.outlineVariant),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Ngày nhắc lại',
                            style: PetCareTypography.bodySm.copyWith(
                              fontSize: 11,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                          Text(
                            VnFormatters.dateFull(_nextDueDate),
                            style: PetCareTypography.monoSm.copyWith(
                              color: colors.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: PetCareSpacing.gutterMd),
              TextField(
                controller: _clinicCtrl,
                decoration: const InputDecoration(labelText: 'Phòng khám thú y'),
              ),
              const SizedBox(height: PetCareSpacing.gutterLg),
              Row(
                children: [
                  Expanded(
                    child: PetOutlinedButton(
                      label: 'Quét lại',
                      onPressed: () => setState(() => _hasScanned = false),
                    ),
                  ),
                  const SizedBox(width: PetCareSpacing.gutterMd),
                  Expanded(
                    flex: 2,
                    child: PetPrimaryButton(
                      label: 'Lưu vào sổ tiêm',
                      onPressed: _saveRecord,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
