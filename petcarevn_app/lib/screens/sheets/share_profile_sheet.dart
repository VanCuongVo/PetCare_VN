import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/auth_models.dart';
import '../../models/backend_models.dart';
import '../../state/petcare_store.dart';
import '../../theme/petcare_colors.dart';
import '../../theme/petcare_tokens.dart';
import '../../theme/petcare_typography.dart';
import '../../utils/vn_formatters.dart';
import '../../widgets/pet_buttons.dart';
import '../../widgets/pet_cards.dart';

/// Modal sheet connected to `PetShareProfilesController` & `PublicPetProfilesController`:
/// - `GET /api/pets/{petId}/share-profile`
/// - `PUT /api/pets/{petId}/share-profile`
/// - `POST /api/pets/{petId}/share-profile/regenerate`
/// - `GET /api/public/pets/{shareToken}`
class ShareProfileSheet extends StatefulWidget {
  const ShareProfileSheet({super.key, required this.store});

  final PetCareStore store;

  @override
  State<ShareProfileSheet> createState() => _ShareProfileSheetState();
}

class _ShareProfileSheetState extends State<ShareProfileSheet> {
  bool _loading = false;
  String? _error;
  PetShareProfileDto? _profile;
  PublicPetProfileDto? _publicPreview;

  bool _enabled = true;
  bool _showOwnerName = true;
  bool _showOwnerPhone = false;
  bool _showCheckupHistory = false;

  @override
  void initState() {
    super.initState();
    if (widget.store.isBackendMode && widget.store.hasPets) {
      _load();
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final profile = await widget.store.loadShareProfileAsync(
        widget.store.activePetId,
      );
      if (!mounted) return;
      if (profile != null) {
        setState(() {
          _profile = profile;
          _enabled = profile.isActive;
          _showOwnerName = profile.showOwnerName;
          _showOwnerPhone = profile.showOwnerPhone;
          _showCheckupHistory = profile.showCheckupHistory;
        });
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final updated = await widget.store.updateShareProfileAsync(
        petId: widget.store.activePetId,
        payload: UpdatePetShareProfilePayload(
          status: _enabled ? 'Active' : 'Disabled',
          showOwnerName: _showOwnerName,
          showOwnerPhone: _showOwnerPhone,
          showCheckupHistory: _showCheckupHistory,
        ),
      );
      if (!mounted) return;
      setState(() => _profile = updated);
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(content: Text('Đã lưu cài đặt chia sẻ hộ chiếu.')),
        );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _regenerate() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final updated = await widget.store.regenerateShareTokenAsync(
        widget.store.activePetId,
      );
      if (!mounted) return;
      setState(() {
        _profile = updated;
        _publicPreview = null;
      });
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(content: Text('Đã tạo liên kết chia sẻ mới.')),
        );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _previewPublic() async {
    final token = _profile?.shareToken;
    if (token == null || token.isEmpty) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await widget.store.loadPublicProfileAsync(token);
      if (!mounted) return;
      setState(() => _publicPreview = data);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final semantic = context.semanticColors;
    final pet = widget.store.activePetOrNull;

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
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Chia sẻ hộ chiếu ${pet?.name ?? ''}',
                        style: PetCareTypography.headlineMd.copyWith(
                          color: colors.onSurface,
                        ),
                      ),
                      Text(
                        'Tạo liên kết công khai cho bác sĩ thú y hoặc spa quét xem',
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
            const SizedBox(height: PetCareSpacing.gutterMd),

            if (!widget.store.isBackendMode) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: semantic.warningSurface,
                  borderRadius: PetCareRadii.mdBorder,
                ),
                child: Text(
                  'Đăng nhập tài khoản PetCare VN để bật liên kết chia sẻ công khai và mã QR đồng bộ từ máy chủ.',
                  style: PetCareTypography.bodySm.copyWith(
                    color: semantic.warningOnSurface,
                  ),
                ),
              ),
            ] else ...[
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

              if (_profile?.shareUrl != null && _profile!.shareUrl!.isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: semantic.tealTint,
                    borderRadius: PetCareRadii.mdBorder,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'LIÊN KẾT HỘ CHIẾU CÔNG KHAI',
                            style: PetCareTypography.labelSm.copyWith(
                              fontSize: 10.5,
                              color: colors.primary,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '${_profile!.viewCount} lượt xem',
                            style: PetCareTypography.monoSm.copyWith(
                              fontSize: 11,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _profile!.shareUrl!,
                              style: PetCareTypography.monoSm.copyWith(
                                color: colors.onSurface,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Sao chép liên kết',
                            onPressed: () {
                              Clipboard.setData(
                                ClipboardData(text: _profile!.shareUrl!),
                              );
                              ScaffoldMessenger.of(context)
                                ..clearSnackBars()
                                ..showSnackBar(
                                  const SnackBar(
                                    content: Text('Đã sao chép liên kết chia sẻ.'),
                                  ),
                                );
                            },
                            icon: Icon(
                              Icons.copy_rounded,
                              size: 18,
                              color: colors.primary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: PetCareSpacing.gutterMd),
              ],

              PetElevatedCard(
                padding: const EdgeInsets.symmetric(vertical: 4),
                showBorder: true,
                child: Column(
                  children: [
                    SwitchListTile(
                      value: _enabled,
                      onChanged: _loading
                          ? null
                          : (v) => setState(() => _enabled = v),
                      activeTrackColor: semantic.calmingTeal,
                      title: const Text('Bật chia sẻ công khai'),
                      subtitle: const Text('Cho phép mở trang hộ chiếu qua link'),
                    ),
                    const Divider(),
                    SwitchListTile(
                      value: _showOwnerName,
                      onChanged: _loading
                          ? null
                          : (v) => setState(() => _showOwnerName = v),
                      activeTrackColor: semantic.calmingTeal,
                      title: const Text('Hiển thị tên chủ nuôi'),
                    ),
                    const Divider(),
                    SwitchListTile(
                      value: _showOwnerPhone,
                      onChanged: _loading
                          ? null
                          : (v) => setState(() => _showOwnerPhone = v),
                      activeTrackColor: semantic.calmingTeal,
                      title: const Text('Hiển thị số điện thoại liên hệ khẩn'),
                    ),
                    const Divider(),
                    SwitchListTile(
                      value: _showCheckupHistory,
                      onChanged: _loading
                          ? null
                          : (v) => setState(() => _showCheckupHistory = v),
                      activeTrackColor: semantic.calmingTeal,
                      title: const Text('Hiển thị lịch sử khám bệnh'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: PetCareSpacing.gutterMd),

              PetPrimaryButton(
                label: _loading ? 'Đang xử lý...' : 'Lưu cài đặt chia sẻ',
                expanded: true,
                onPressed: _loading ? null : _save,
              ),
              const SizedBox(height: PetCareSpacing.gutterSm),
              Row(
                children: [
                  Expanded(
                    child: PetOutlinedButton(
                      icon: Icons.refresh_rounded,
                      label: 'Đổi mã link',
                      onPressed: _loading ? null : _regenerate,
                    ),
                  ),
                  const SizedBox(width: PetCareSpacing.gutterSm),
                  Expanded(
                    child: PetOutlinedButton(
                      icon: Icons.visibility_outlined,
                      label: 'Xem thử',
                      onPressed:
                          (_loading || _profile?.shareToken == null)
                              ? null
                              : _previewPublic,
                    ),
                  ),
                ],
              ),

              if (_publicPreview != null) ...[
                const SizedBox(height: PetCareSpacing.gutterMd),
                PetElevatedCard(
                  backgroundColor: colors.surfaceContainerLow,
                  showBorder: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Xem trước bản công khai (${_publicPreview!.petName})',
                        style: PetCareTypography.titleMd.copyWith(
                          color: colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${_publicPreview!.speciesName} • ${_publicPreview!.breedName}'
                        '${_publicPreview!.weightKg != null ? ' • ${VnFormatters.weightKg(_publicPreview!.weightKg!)}' : ''}',
                        style: PetCareTypography.bodySm.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Vắc-xin: ${_publicPreview!.vaccinations.length} • '
                        'Tẩy giun: ${_publicPreview!.dewormings.length} • '
                        'Khám bệnh: ${_publicPreview!.checkups.length}',
                        style: PetCareTypography.labelSm.copyWith(
                          color: colors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
