import 'package:material_ui/material_ui.dart';

import '../../models/backend_models.dart';
import '../../state/petcare_store.dart';
import '../../theme/petcare_colors.dart';
import '../../theme/petcare_tokens.dart';
import '../../theme/petcare_typography.dart';
import '../../utils/vn_formatters.dart';
import '../../widgets/pet_buttons.dart';
import '../../widgets/pet_cards.dart';

/// Opens the detail bottom sheet for a medical record (vaccine, deworming, checkup, etc.).
Future<void> showMedicalRecordDetailSheet(
  BuildContext context, {
  required PetCareStore store,
  required String petId,
  required String recordId,
}) async {
  final record = store.findBackendRecord(petId, recordId);
  if (record == null) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        const SnackBar(
          content: Text('Không tìm thấy dữ liệu chi tiết cho mốc y tế này.'),
        ),
      );
    return;
  }

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => MedicalRecordDetailSheet(
      store: store,
      petId: petId,
      record: record,
    ),
  );
}

class MedicalRecordDetailSheet extends StatefulWidget {
  const MedicalRecordDetailSheet({
    super.key,
    required this.store,
    required this.petId,
    required this.record,
  });

  final PetCareStore store;
  final String petId;
  final MedicalRecordDto record;

  @override
  State<MedicalRecordDetailSheet> createState() =>
      _MedicalRecordDetailSheetState();
}

class _MedicalRecordDetailSheetState extends State<MedicalRecordDetailSheet> {
  bool _deleting = false;
  String? _error;

  String? _resolveAttachmentUrl(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final trimmed = raw.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    final base = widget.store.api.baseUrl;
    final path = trimmed.startsWith('/') ? trimmed : '/$trimmed';
    return '$base$path';
  }

  String _formatVet(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return 'Chưa cập nhật';
    return trimmed.toLowerCase().startsWith('bs') ? trimmed : 'BS. $trimmed';
  }

  Future<void> _confirmAndDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: PetCareRadii.xlBorder),
          title: const Text('Xóa mốc y tế này?'),
          content: Text(
            'Bạn có chắc chắn muốn xóa "${widget.record.title}" khỏi hồ sơ sức khỏe?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Xóa'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _deleting = true;
      _error = null;
    });

    final err = await widget.store.deleteMedicalRecordAsync(
      petId: widget.petId,
      recordId: widget.record.id,
    );

    if (!mounted) return;
    if (err != null) {
      setState(() {
        _deleting = false;
        _error = err;
      });
      return;
    }

    Navigator.of(context).pop();
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(content: Text('Đã xóa "${widget.record.title}".')),
      );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final semantic = context.semanticColors;
    final rec = widget.record;
    final attachmentUrl = _resolveAttachmentUrl(rec.attachmentUrl);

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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: semantic.tealTint,
                          borderRadius: PetCareRadii.fullBorder,
                        ),
                        child: Text(
                          '${rec.recordTypeName} • ${rec.recordTypeCode.toUpperCase()}',
                          style: PetCareTypography.labelSm.copyWith(
                            color: colors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        rec.title,
                        style: PetCareTypography.headlineMd.copyWith(
                          color: colors.onSurface,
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

            PetElevatedCard(
              showBorder: true,
              child: Column(
                children: [
                  _DetailRow(
                    icon: Icons.event_available_rounded,
                    label: 'Ngày thực hiện',
                    value: VnFormatters.dateFull(rec.eventDate),
                  ),
                  const Divider(height: 20),
                  _DetailRow(
                    icon: Icons.event_repeat_rounded,
                    label: 'Ngày hẹn nhắc lại',
                    value: rec.nextDueDate != null
                        ? '${VnFormatters.dateFull(rec.nextDueDate!)} (${VnFormatters.relativeDue(rec.nextDueDate!, widget.store.now)})'
                        : 'Không có lịch nhắc',
                  ),
                  const Divider(height: 20),
                  _DetailRow(
                    icon: Icons.local_hospital_outlined,
                    label: 'Phòng khám / Địa điểm',
                    value: (rec.clinicName != null &&
                            rec.clinicName!.trim().isNotEmpty)
                        ? rec.clinicName!.trim()
                        : 'Chưa cập nhật',
                  ),
                  const Divider(height: 20),
                  _DetailRow(
                    icon: Icons.medical_services_outlined,
                    label: 'Bác sĩ thú y',
                    value: _formatVet(rec.veterinarianName ?? ''),
                  ),
                  const Divider(height: 20),
                  _DetailRow(
                    icon: Icons.notes_rounded,
                    label: 'Ghi chú / Số lô',
                    value: (rec.notes != null && rec.notes!.trim().isNotEmpty)
                        ? rec.notes!.trim()
                        : 'Không có ghi chú',
                  ),
                ],
              ),
            ),

            if (attachmentUrl != null) ...[
              const SizedBox(height: PetCareSpacing.gutterMd),
              Text(
                'Ảnh sổ tiêm / Chứng từ đính kèm',
                style: PetCareTypography.labelLg.copyWith(
                  color: colors.onSurface,
                ),
              ),
              const SizedBox(height: PetCareSpacing.gutterSm),
              ClipRRect(
                borderRadius: PetCareRadii.lgBorder,
                child: Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(maxHeight: 240),
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerLow,
                    border: Border.all(color: colors.outlineVariant),
                    borderRadius: PetCareRadii.lgBorder,
                  ),
                  child: Image.network(
                    attachmentUrl,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        'Không tải được ảnh đính kèm ($attachmentUrl).',
                        style: PetCareTypography.bodySm.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],

            const SizedBox(height: PetCareSpacing.gutterLg),
            Row(
              children: [
                Expanded(
                  child: PetOutlinedButton(
                    icon: Icons.delete_outline_rounded,
                    label: _deleting ? 'Đang xóa...' : 'Xóa mốc này',
                    onPressed: _deleting ? null : _confirmAndDelete,
                  ),
                ),
                const SizedBox(width: PetCareSpacing.gutterSm),
                Expanded(
                  child: PetPrimaryButton(
                    label: 'Đóng',
                    onPressed: _deleting
                        ? null
                        : () => Navigator.of(context).pop(),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: colors.primary),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: PetCareTypography.bodySm.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: PetCareTypography.bodyMd.copyWith(
                  color: colors.onSurface,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
