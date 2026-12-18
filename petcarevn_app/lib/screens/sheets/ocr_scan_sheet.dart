import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../models/auth_models.dart';
import '../../models/backend_models.dart';
import '../../models/pet_models.dart';
import '../../state/petcare_store.dart';
import '../../theme/petcare_colors.dart';
import '../../theme/petcare_tokens.dart';
import '../../theme/petcare_typography.dart';
import '../../utils/file_bytes_loader.dart';
import '../../utils/vn_formatters.dart';
import '../../widgets/pet_buttons.dart';
import '../../widgets/pet_illustrations.dart';

typedef OcrImageSelection = ({
  Uint8List bytes,
  String fileName,
  String mimeType,
});

/// Interactive OCR Vaccine Booklet Scanner sheet connected directly to `PetCareVN_BE`:
/// 1) `POST /api/pets/{petId}/medical-records/ocr-scan` (Gemini Vision OCR)
/// 2) `POST /api/pets/{petId}/medical-records/batch` (Batch save with optional attachment)
class OcrScanSheet extends StatefulWidget {
  const OcrScanSheet({
    super.key,
    required this.store,
    this.onPickImage,
  });

  final PetCareStore store;
  final Future<OcrImageSelection?> Function()? onPickImage;

  @override
  State<OcrScanSheet> createState() => _OcrScanSheetState();
}

class _OcrScanSheetState extends State<OcrScanSheet> {
  bool _isReviewStage = false;
  bool _scanning = false;
  bool _submitting = false;
  String? _error;
  List<String> _warnings = const [];
  Uint8List? _attachmentBytes;
  String? _attachmentFileName;

  String? _selectedRecordTypeId;
  final TextEditingController _filePathCtrl = TextEditingController();
  final TextEditingController _titleCtrl = TextEditingController();
  final TextEditingController _notesCtrl = TextEditingController();
  final TextEditingController _clinicCtrl = TextEditingController();
  final TextEditingController _vetCtrl = TextEditingController();
  late DateTime _eventDate;
  DateTime? _nextDueDate;

  @override
  void initState() {
    super.initState();
    final today = widget.store.now;
    _eventDate = DateTime(today.year, today.month, today.day);
    _nextDueDate = DateTime(today.year + 1, today.month, today.day);
    _initRecordTypes();
  }

  Future<void> _initRecordTypes() async {
    if (widget.store.recordTypes.isEmpty) {
      await widget.store.ensureCatalogsLoaded(forceRefresh: true);
    }
    if (!mounted) return;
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
    _filePathCtrl.dispose();
    _titleCtrl.dispose();
    _notesCtrl.dispose();
    _clinicCtrl.dispose();
    _vetCtrl.dispose();
    super.dispose();
  }

  Future<void> _runOcrScan() async {
    setState(() {
      _scanning = true;
      _error = null;
      _warnings = const [];
    });

    try {
      OcrImageSelection? selection;
      if (widget.onPickImage != null) {
        selection = await widget.onPickImage!();
        if (selection == null) {
          if (mounted) setState(() => _scanning = false);
          return;
        }
      } else {
        final path = _filePathCtrl.text.trim();
        if (path.isEmpty) {
          setState(() {
            _scanning = false;
            _error =
                'Vui lòng nhập đường dẫn tệp ảnh sổ tiêm để gửi lên Gemini OCR, hoặc chọn nhập thủ công.';
          });
          return;
        }
        selection = await loadImageFileFromPath(path);
      }

      final extracted = await widget.store.scanOcrAsync(
        petId: widget.store.activePetId,
        imageBytes: selection.bytes,
        fileName: selection.fileName,
        mimeType: selection.mimeType,
      );
      if (!mounted) return;

      _attachmentBytes = selection.bytes;
      _attachmentFileName = selection.fileName;
      _warnings = extracted.warnings;

      if (extracted.items.isNotEmpty) {
        final first = extracted.items.first;
        if (first.recordTypeId.isNotEmpty) {
          _selectedRecordTypeId = first.recordTypeId;
        }
        _titleCtrl.text = first.title;
        _eventDate = first.eventDate ?? _eventDate;
        _nextDueDate = first.nextDueDate;
        _clinicCtrl.text = first.clinicName ?? '';
        _vetCtrl.text = first.veterinarianName ?? '';
        _notesCtrl.text = first.notes ?? '';
      }

      setState(() {
        _scanning = false;
        _isReviewStage = true;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _scanning = false;
        _error = e.message;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _scanning = false;
        _error = '$e';
      });
    }
  }

  void _openManualEntry() {
    setState(() {
      _error = null;
      _warnings = const [];
      _isReviewStage = true;
    });
  }

  Future<void> _pickDate({required bool isDueDate}) async {
    final today = widget.store.now;
    final initial = isDueDate ? (_nextDueDate ?? today) : _eventDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(today.year - 20),
      lastDate: DateTime(today.year + 15),
    );
    if (picked != null && mounted) {
      setState(() {
        if (isDueDate) {
          _nextDueDate = picked;
        } else {
          _eventDate = picked;
        }
      });
    }
  }

  Future<void> _saveRecord() async {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'Vui lòng nhập tên vắc-xin hoặc mốc y tế.');
      return;
    }

    final typeId = _selectedRecordTypeId ??
        widget.store.resolveRecordTypeIdForCategory(ReminderCategory.vaccine);
    if (typeId == null || typeId.isEmpty) {
      setState(
        () => _error = 'Không tìm thấy phân loại mốc y tế trên máy chủ.',
      );
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    final err = await widget.store.batchSaveMedicalRecordsAsync(
      petId: widget.store.activePetId,
      attachmentBytes: _attachmentBytes,
      attachmentFileName: _attachmentFileName,
      items: [
        CreateMedicalRecordPayload(
          recordTypeId: typeId,
          title: title,
          eventDate: _eventDate,
          nextDueDate: _nextDueDate,
          clinicName: _clinicCtrl.text.trim().isEmpty
              ? null
              : _clinicCtrl.text.trim(),
          veterinarianName:
              _vetCtrl.text.trim().isEmpty ? null : _vetCtrl.text.trim(),
          notes:
              _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
        ),
      ],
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
                        'Trích xuất qua Gemini OCR cho $petName',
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

            if (!_isReviewStage) ...[
              const PetIllustrationCard(
                assetPath: PetCareAssets.vetClinic,
                height: 148,
                fullBleed: true,
                radius: PetCareRadii.xl,
              ),
              const SizedBox(height: PetCareSpacing.gutterMd),
              Text(
                'Tải ảnh trang tem vắc-xin lên Gemini OCR',
                style: PetCareTypography.titleMd.copyWith(
                  color: colors.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Máy chủ PetCareVN_BE sẽ nhận diện mốc tiêm, phòng khám và ngày nhắc lại.',
                style: PetCareTypography.bodySm.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: PetCareSpacing.gutterMd),
              if (widget.onPickImage == null) ...[
                TextField(
                  key: const Key('ocr_file_path_field'),
                  controller: _filePathCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Đường dẫn tệp ảnh sổ tiêm (.jpg, .png, .webp)',
                    prefixIcon: Icon(Icons.image_outlined, size: 20),
                  ),
                ),
                const SizedBox(height: PetCareSpacing.gutterMd),
              ],
              PetIconLabelButton(
                icon: Icons.document_scanner_rounded,
                label: _scanning
                    ? 'Đang phân tích bằng Gemini OCR...'
                    : 'Chụp & nhận diện sổ tiêm',
                expanded: true,
                onPressed: _scanning ? null : _runOcrScan,
              ),
              const SizedBox(height: PetCareSpacing.gutterSm),
              PetOutlinedButton(
                label: 'Nhập thông tin sổ tiêm thủ công',
                expanded: true,
                onPressed: _scanning ? null : _openManualEntry,
              ),
            ] else ...[
              if (_warnings.isNotEmpty) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: semantic.warningSurface,
                    borderRadius: PetCareRadii.mdBorder,
                  ),
                  child: Text(
                    _warnings.join('\n'),
                    style: PetCareTypography.bodySm.copyWith(
                      color: semantic.warningOnSurface,
                    ),
                  ),
                ),
                const SizedBox(height: PetCareSpacing.gutterMd),
              ],
              if (types.isNotEmpty) ...[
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
                key: const Key('ocr_title_field'),
                controller: _titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Tên vắc-xin / Mốc y tế',
                ),
              ),
              const SizedBox(height: PetCareSpacing.gutterMd),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickDate(isDueDate: false),
                      icon: const Icon(Icons.event_rounded, size: 16),
                      label: Text('Tiêm: ${VnFormatters.dateShort(_eventDate)}'),
                    ),
                  ),
                  const SizedBox(width: PetCareSpacing.gutterSm),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickDate(isDueDate: true),
                      icon: const Icon(Icons.event_repeat_rounded, size: 16),
                      label: Text(
                        _nextDueDate != null
                            ? 'Nhắc: ${VnFormatters.dateShort(_nextDueDate!)}'
                            : 'Chưa hẹn nhắc',
                      ),
                    ),
                  ),
                ],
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
                controller: _notesCtrl,
                decoration: const InputDecoration(
                  labelText: 'Ghi chú / Số lô (không bắt buộc)',
                ),
              ),
              const SizedBox(height: PetCareSpacing.gutterLg),
              Row(
                children: [
                  Expanded(
                    child: PetOutlinedButton(
                      label: 'Quay lại',
                      onPressed: _submitting
                          ? null
                          : () => setState(() => _isReviewStage = false),
                    ),
                  ),
                  const SizedBox(width: PetCareSpacing.gutterMd),
                  Expanded(
                    flex: 2,
                    child: PetPrimaryButton(
                      label: _submitting ? 'Đang lưu...' : 'Lưu vào sổ tiêm',
                      onPressed: _submitting ? null : _saveRecord,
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
