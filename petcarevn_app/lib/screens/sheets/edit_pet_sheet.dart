import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/backend_models.dart';
import '../../state/petcare_store.dart';
import '../../theme/petcare_colors.dart';
import '../../theme/petcare_tokens.dart';
import '../../theme/petcare_typography.dart';
import '../../utils/vn_formatters.dart';
import '../../widgets/pet_buttons.dart';

/// Modal sheet to edit an existing pet (`PUT /api/pets/{petId}`),
/// upload its avatar (`POST /api/pets/{petId}/avatar`), or delete it (`DELETE /api/pets/{petId}`).
class EditPetSheet extends StatefulWidget {
  const EditPetSheet({
    super.key,
    required this.store,
    required this.petId,
  });

  final PetCareStore store;
  final String petId;

  @override
  State<EditPetSheet> createState() => _EditPetSheetState();
}

class _EditPetSheetState extends State<EditPetSheet> {
  final ImagePicker _picker = ImagePicker();

  String? _selectedSpeciesId;
  String? _selectedBreedId;
  String _gender = 'Đực';
  DateTime? _birthDate;
  bool _isNeutered = false;
  bool _loadingCatalog = false;
  bool _uploadingAvatar = false;
  bool _submitting = false;
  bool _deleting = false;
  String? _error;

  late final TextEditingController _nameCtrl;
  late final TextEditingController _customBreedCtrl;
  late final TextEditingController _weightCtrl;
  late final TextEditingController _allergiesCtrl;
  late final TextEditingController _conditionsCtrl;

  @override
  void initState() {
    super.initState();
    final dto = widget.store.backendPetFor(widget.petId);
    final profile = widget.store.activePetOrNull;

    _nameCtrl = TextEditingController(text: dto?.name ?? profile?.name ?? '');
    _customBreedCtrl = TextEditingController(text: dto?.customBreedName ?? '');
    final initialWeight = dto?.weightKg ?? profile?.latestWeightKg ?? 0.0;
    _weightCtrl = TextEditingController(
      text: initialWeight > 0 ? initialWeight.toStringAsFixed(1) : '',
    );
    _allergiesCtrl = TextEditingController(text: dto?.allergies ?? '');
    _conditionsCtrl = TextEditingController(text: dto?.medicalConditions ?? '');

    _selectedSpeciesId = dto?.speciesId;
    _selectedBreedId = dto?.breedId;
    _birthDate = dto?.dateOfBirth ?? profile?.birthDate;
    _isNeutered = dto?.isNeutered ?? profile?.isNeutered ?? false;
    _gender = switch ((dto?.gender ?? '').toLowerCase()) {
      'male' => 'Đực',
      'female' => 'Cái',
      _ => profile?.gender ?? 'Chưa rõ',
    };

    _ensureCatalog();
  }

  Future<void> _ensureCatalog() async {
    if (widget.store.catalogSpecies.isEmpty) {
      setState(() => _loadingCatalog = true);
      await widget.store.ensureCatalogsLoaded(forceRefresh: true);
      if (!mounted) return;
      setState(() => _loadingCatalog = false);
    }
    final catalog = widget.store.catalogSpecies;
    if (catalog.isNotEmpty) {
      setState(() {
        if (_selectedSpeciesId == null ||
            !catalog.any((s) => s.id == _selectedSpeciesId)) {
          _selectedSpeciesId = catalog.first.id;
        }
        final sp = catalog.firstWhere((s) => s.id == _selectedSpeciesId);
        if (_selectedBreedId == null ||
            !sp.breeds.any((b) => b.id == _selectedBreedId)) {
          _selectedBreedId =
              sp.breeds.isNotEmpty ? sp.breeds.first.id : null;
        }
      });
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _customBreedCtrl.dispose();
    _weightCtrl.dispose();
    _allergiesCtrl.dispose();
    _conditionsCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickBirthDate() async {
    final today = widget.store.now;
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? today,
      firstDate: DateTime(today.year - 30),
      lastDate: today,
    );
    if (picked != null && mounted) {
      setState(() => _birthDate = picked);
    }
  }

  Future<void> _pickAndUploadAvatar(ImageSource source) async {
    try {
      final XFile? picked = await _picker.pickImage(
        source: source,
        imageQuality: 82,
        maxWidth: 1024,
      );
      if (picked == null || !mounted) return;

      setState(() {
        _uploadingAvatar = true;
        _error = null;
      });

      final bytes = await picked.readAsBytes();
      final name = picked.name.isNotEmpty ? picked.name : 'avatar.jpg';
      final lower = name.toLowerCase();
      final mime = lower.endsWith('.png')
          ? 'image/png'
          : lower.endsWith('.webp')
              ? 'image/webp'
              : 'image/jpeg';

      final err = await widget.store.uploadPetAvatarAsync(
        petId: widget.petId,
        bytes: bytes,
        fileName: name,
        mimeType: mime,
      );

      if (!mounted) return;
      setState(() {
        _uploadingAvatar = false;
        _error = err;
      });

      if (err == null) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            const SnackBar(content: Text('Đã cập nhật ảnh đại diện cho bé!')),
          );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _uploadingAvatar = false;
        _error = 'Không thể chọn ảnh đại diện ($e).';
      });
    }
  }

  Future<void> _submit() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Vui lòng nhập tên bé cưng.');
      return;
    }
    if (_selectedBreedId == null || _selectedBreedId!.isEmpty) {
      setState(() => _error = 'Vui lòng chọn giống từ danh mục.');
      return;
    }

    double? weight;
    final rawWeight = _weightCtrl.text.trim().replaceAll(',', '.');
    if (rawWeight.isNotEmpty) {
      weight = double.tryParse(rawWeight);
      if (weight == null || weight <= 0 || weight > 150) {
        setState(
          () => _error = 'Cân nặng không hợp lệ (từ 0,1 đến 150 kg).',
        );
        return;
      }
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    final err = await widget.store.updatePetAsync(
      petId: widget.petId,
      name: name,
      breedId: _selectedBreedId!,
      gender: _gender,
      birthDate: _birthDate,
      weightKg: weight,
      isNeutered: _isNeutered,
      customBreedName: _customBreedCtrl.text.trim().isNotEmpty
          ? _customBreedCtrl.text.trim()
          : null,
      allergies: _allergiesCtrl.text.trim().isNotEmpty
          ? _allergiesCtrl.text.trim()
          : null,
      medicalConditions: _conditionsCtrl.text.trim().isNotEmpty
          ? _conditionsCtrl.text.trim()
          : null,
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

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: PetCareRadii.xlBorder),
        title: const Text('Xóa hồ sơ thú cưng?'),
        content: Text(
          'Bạn có chắc chắn muốn xóa hồ sơ của "${_nameCtrl.text.trim()}" không?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Xóa hồ sơ'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _deleting = true;
      _error = null;
    });

    final err = await widget.store.deletePetAsync(widget.petId);
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _deleting = false;
        _error = err;
      });
      return;
    }
    Navigator.of(context).pop(true);
  }

  String? _resolveAvatarUrl(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final trimmed = raw.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    final path = trimmed.startsWith('/') ? trimmed : '/$trimmed';
    return '${widget.store.api.baseUrl}$path';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final semantic = context.semanticColors;
    final catalog = widget.store.catalogSpecies;
    final currentCatalogSpecies = catalog.isEmpty
        ? null
        : catalog.firstWhere(
            (s) => s.id == _selectedSpeciesId,
            orElse: () => catalog.first,
          );
    final breeds = currentCatalogSpecies?.breeds ?? const <PetBreedDto>[];
    final currentAvatarUrl = _resolveAvatarUrl(
      widget.store.backendPetFor(widget.petId)?.avatarUrl,
    );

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
                  child: Text(
                    'Chỉnh sửa hồ sơ thú cưng',
                    style: PetCareTypography.headlineMd.copyWith(
                      color: colors.onSurface,
                    ),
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

            // Pet Avatar Picker Row
            Row(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: semantic.tealTint,
                    borderRadius: PetCareRadii.lgBorder,
                    border: Border.all(color: colors.outlineVariant),
                  ),
                  clipBehavior: Clip.antiAlias,
                  alignment: Alignment.center,
                  child: currentAvatarUrl != null
                      ? Image.network(
                          currentAvatarUrl,
                          width: 64,
                          height: 64,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Icon(
                            Icons.pets_rounded,
                            size: 28,
                            color: colors.primary,
                          ),
                        )
                      : Icon(
                          Icons.pets_rounded,
                          size: 28,
                          color: colors.primary,
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      PetOutlinedButton(
                        icon: Icons.photo_library_outlined,
                        label: _uploadingAvatar ? 'Đang tải...' : 'Đổi ảnh đại diện',
                        onPressed: _uploadingAvatar
                            ? null
                            : () => _pickAndUploadAvatar(ImageSource.gallery),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: PetCareSpacing.gutterMd),

            if (_loadingCatalog) ...[
              const LinearProgressIndicator(minHeight: 2),
              const SizedBox(height: PetCareSpacing.gutterMd),
            ] else if (catalog.isNotEmpty) ...[
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: catalog.map((sp) {
                  final selected = sp.id == currentCatalogSpecies?.id;
                  return ChoiceChip(
                    label: Text(sp.name),
                    selected: selected,
                    onSelected: (_) {
                      setState(() {
                        _selectedSpeciesId = sp.id;
                        _selectedBreedId =
                            sp.breeds.isNotEmpty ? sp.breeds.first.id : null;
                      });
                    },
                  );
                }).toList(),
              ),
              if (breeds.isNotEmpty) ...[
                const SizedBox(height: PetCareSpacing.gutterMd),
                DropdownButtonFormField<String>(
                  key: ValueKey('edit_breed_${currentCatalogSpecies?.id}'),
                  initialValue: breeds.any((b) => b.id == _selectedBreedId)
                      ? _selectedBreedId
                      : breeds.first.id,
                  decoration: const InputDecoration(labelText: 'Chọn giống'),
                  items: breeds
                      .map(
                        (b) => DropdownMenuItem<String>(
                          value: b.id,
                          child: Text(b.name),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _selectedBreedId = v),
                ),
              ],
              const SizedBox(height: PetCareSpacing.gutterMd),
            ],

            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(labelText: 'Tên bé cưng'),
            ),
            const SizedBox(height: PetCareSpacing.gutterMd),
            TextField(
              controller: _customBreedCtrl,
              decoration: const InputDecoration(
                labelText: 'Tên giống tuỳ chỉnh (không bắt buộc)',
              ),
            ),
            const SizedBox(height: PetCareSpacing.gutterMd),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _weightCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Cân nặng',
                      suffixText: 'kg',
                    ),
                  ),
                ),
                const SizedBox(width: PetCareSpacing.gutterMd),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickBirthDate,
                    icon: const Icon(Icons.cake_outlined, size: 18),
                    label: Text(
                      _birthDate != null
                          ? VnFormatters.dateFull(_birthDate!)
                          : 'Ngày sinh',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: PetCareSpacing.gutterMd),
            TextField(
              controller: _allergiesCtrl,
              decoration: const InputDecoration(
                labelText: 'Lưu ý dị ứng (không bắt buộc)',
              ),
            ),
            const SizedBox(height: PetCareSpacing.gutterMd),
            TextField(
              controller: _conditionsCtrl,
              decoration: const InputDecoration(
                labelText: 'Bệnh lý nền (không bắt buộc)',
              ),
            ),
            const SizedBox(height: PetCareSpacing.gutterMd),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ChoiceChip(
                  label: const Text('Đực'),
                  selected: _gender == 'Đực',
                  onSelected: (_) => setState(() => _gender = 'Đực'),
                ),
                ChoiceChip(
                  label: const Text('Cái'),
                  selected: _gender == 'Cái',
                  onSelected: (_) => setState(() => _gender = 'Cái'),
                ),
                ChoiceChip(
                  label: const Text('Chưa rõ'),
                  selected: _gender == 'Chưa rõ',
                  onSelected: (_) => setState(() => _gender = 'Chưa rõ'),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Checkbox(
                      value: _isNeutered,
                      onChanged: (v) => setState(() => _isNeutered = v ?? false),
                    ),
                    Text(
                      'Đã triệt sản',
                      style: PetCareTypography.bodySm.copyWith(
                        color: colors.onSurface,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: PetCareSpacing.gutterLg),
            Row(
              children: [
                Expanded(
                  child: PetOutlinedButton(
                    icon: Icons.delete_outline_rounded,
                    label: _deleting ? 'Đang xóa...' : 'Xóa hồ sơ',
                    onPressed: (_submitting || _deleting) ? null : _confirmDelete,
                  ),
                ),
                const SizedBox(width: PetCareSpacing.gutterSm),
                Expanded(
                  flex: 2,
                  child: PetPrimaryButton(
                    label: _submitting ? 'Đang lưu...' : 'Lưu thay đổi',
                    onPressed: (_submitting || _deleting) ? null : _submit,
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
