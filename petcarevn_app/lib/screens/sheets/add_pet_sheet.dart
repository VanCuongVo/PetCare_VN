import 'package:material_ui/material_ui.dart';

import '../../models/backend_models.dart';
import '../../state/petcare_store.dart';
import '../../theme/petcare_colors.dart';
import '../../theme/petcare_tokens.dart';
import '../../theme/petcare_typography.dart';
import '../../utils/vn_formatters.dart';
import '../../widgets/pet_buttons.dart';
import '../../widgets/pet_illustrations.dart';

/// Modal sheet to register a new pet via `POST /api/pets` using the live
/// Admin-managed `PetSpecies` -> `PetBreeds` catalog from `PetCareVN_BE`.
class AddPetSheet extends StatefulWidget {
  const AddPetSheet({super.key, required this.store});

  final PetCareStore store;

  @override
  State<AddPetSheet> createState() => _AddPetSheetState();
}

class _AddPetSheetState extends State<AddPetSheet> {
  String? _selectedSpeciesId;
  String? _selectedBreedId;
  String _gender = 'Đực';
  DateTime? _birthDate;
  bool _isNeutered = false;
  bool _loadingCatalog = false;
  bool _submitting = false;
  String? _error;

  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _customBreedCtrl = TextEditingController();
  final TextEditingController _weightCtrl = TextEditingController();
  final TextEditingController _allergiesCtrl = TextEditingController();
  final TextEditingController _conditionsCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _initCatalogSelection();
  }

  Future<void> _initCatalogSelection() async {
    if (widget.store.catalogSpecies.isEmpty) {
      setState(() => _loadingCatalog = true);
      await widget.store.ensureCatalogsLoaded(forceRefresh: true);
      if (!mounted) return;
      setState(() => _loadingCatalog = false);
    }
    final catalog = widget.store.catalogSpecies;
    if (catalog.isNotEmpty && _selectedSpeciesId == null) {
      setState(() {
        _selectedSpeciesId = catalog.first.id;
        _selectedBreedId =
            catalog.first.breeds.isNotEmpty ? catalog.first.breeds.first.id : null;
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

  Future<void> _submit() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Vui lòng nhập tên bé cưng.');
      return;
    }
    if (_selectedBreedId == null || _selectedBreedId!.isEmpty) {
      setState(() => _error = 'Vui lòng chọn giống từ danh mục máy chủ.');
      return;
    }

    double? weight;
    final rawWeight = _weightCtrl.text.trim().replaceAll(',', '.');
    if (rawWeight.isNotEmpty) {
      weight = double.tryParse(rawWeight);
      if (weight == null || weight <= 0 || weight > 150) {
        setState(
          () => _error = 'Cân nặng không hợp lệ (nhập từ 0,1 đến 150 kg).',
        );
        return;
      }
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    final err = await widget.store.createPetAsync(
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
              'Thêm bé cưng mới',
              style: PetCareTypography.headlineMd.copyWith(
                color: colors.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Hồ sơ sẽ được lưu trực tiếp lên PetCareVN_BE theo danh mục Loài & Giống.',
              style: PetCareTypography.bodySm.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: PetCareSpacing.gutterMd),
            const PetIllustrationCard(
              assetPath: PetCareAssets.homeCare,
              height: 120,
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

            if (_loadingCatalog) ...[
              const LinearProgressIndicator(minHeight: 2),
              const SizedBox(height: PetCareSpacing.gutterMd),
            ] else if (catalog.isEmpty) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: semantic.warningSurface,
                  borderRadius: PetCareRadii.mdBorder,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Chưa tải được danh mục Loài & Giống từ máy chủ.',
                        style: PetCareTypography.bodySm.copyWith(
                          color: semantic.warningOnSurface,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: _initCatalogSelection,
                      child: const Text('Tải lại'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: PetCareSpacing.gutterMd),
            ] else ...[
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
              const SizedBox(height: PetCareSpacing.gutterMd),
              if (breeds.isNotEmpty)
                DropdownButtonFormField<String>(
                  key: ValueKey('breed_dropdown_${currentCatalogSpecies?.id}'),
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
                )
              else
                Text(
                  'Loài này hiện chưa có danh mục Giống nào được kích hoạt.',
                  style: PetCareTypography.bodySm.copyWith(
                    color: semantic.warningOnSurface,
                  ),
                ),
              const SizedBox(height: PetCareSpacing.gutterMd),
            ],

            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Tên bé cưng',
                hintText: 'Nhập tên bé cưng',
              ),
            ),
            const SizedBox(height: PetCareSpacing.gutterMd),
            TextField(
              controller: _customBreedCtrl,
              decoration: const InputDecoration(
                labelText: 'Tên giống tuỳ chỉnh (không bắt buộc)',
                hintText: 'Nhập nếu giống cụ thể chưa có trong danh sách',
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
                      labelText: 'Cân nặng (không bắt buộc)',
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
                labelText: 'Dị ứng (không bắt buộc)',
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
            PetPrimaryButton(
              label: _submitting ? 'Đang tạo hồ sơ...' : 'Tạo hộ chiếu cho bé',
              expanded: true,
              onPressed: (_submitting || catalog.isEmpty || breeds.isEmpty)
                  ? null
                  : _submit,
            ),
          ],
        ),
      ),
    );
  }
}
