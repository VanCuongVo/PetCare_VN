import 'package:material_ui/material_ui.dart';

import '../models/module3_models.dart';
import '../services/module3_service.dart';
import '../state/petcare_store.dart';
import '../theme/petcare_colors.dart';
import '../theme/petcare_tokens.dart';
import '../theme/petcare_typography.dart';
import 'symptom_triage_screen.dart';

/// Offline-first lookup screen for safe, restricted, and toxic foods & plants.
class ToxicityLookupScreen extends StatefulWidget {
  const ToxicityLookupScreen({
    super.key,
    required this.store,
  });

  final PetCareStore store;

  @override
  State<ToxicityLookupScreen> createState() => _ToxicityLookupScreenState();
}

class _ToxicityLookupScreenState extends State<ToxicityLookupScreen> {
  late final Module3Service _service;
  final TextEditingController _searchCtrl = TextEditingController();

  List<ToxicityItemModel> _allItems = const [];
  bool _loading = true;
  bool _syncedFromServer = false;
  String _categoryFilter = 'ALL'; // ALL | FOOD | PLANT
  String _riskFilter = 'ALL'; // ALL | TOXIC | CAUTION | SAFE
  String _speciesFilter = 'ALL'; // ALL | DOG | CAT

  @override
  void initState() {
    super.initState();
    _service = Module3Service(baseUrlProvider: () => widget.store.api.baseUrl);
    _loadOfflineThenSync();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadOfflineThenSync() async {
    final local = await _service.loadLocalToxicityItems();
    if (!mounted) return;
    setState(() {
      _allItems = local;
      _loading = false;
    });

    final remote = await _service.syncToxicityFromBackend();
    if (!mounted || remote == null) return;
    setState(() {
      _allItems = remote;
      _syncedFromServer = true;
    });
  }

  List<ToxicityItemModel> get _filteredItems {
    final q = normalizeViSearch(_searchCtrl.text);
    final result = _allItems.where((item) {
      if (_categoryFilter != 'ALL' && item.category != _categoryFilter) {
        return false;
      }
      if (_riskFilter != 'ALL') {
        if (_speciesFilter == 'DOG' && item.dogRiskLevel != _riskFilter) {
          return false;
        }
        if (_speciesFilter == 'CAT' && item.catRiskLevel != _riskFilter) {
          return false;
        }
        if (_speciesFilter == 'ALL' &&
            item.dogRiskLevel != _riskFilter &&
            item.catRiskLevel != _riskFilter) {
          return false;
        }
      }
      if (q.isEmpty) return true;
      return normalizeViSearch(item.nameVi).contains(q) ||
          normalizeViSearch(item.nameEn).contains(q) ||
          normalizeViSearch(item.aliases ?? '').contains(q);
    }).toList();
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final items = _filteredItems;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tra cứu An toàn / Độc hại'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFCCFBF1),
                  borderRadius: PetCareRadii.fullBorder,
                ),
                child: Text(
                  _syncedFromServer ? 'Đã đồng bộ' : 'Offline sẵn sàng',
                  style: PetCareTypography.labelSm.copyWith(
                    color: const Color(0xFF00685F),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Tìm nho, socola, hành tây, hoa ly, bơ...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() {});
                        },
                      )
                    : null,
                filled: true,
                fillColor: colors.surfaceContainerLow,
                border: OutlineInputBorder(
                  borderRadius: PetCareRadii.lgBorder,
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                _FilterChip(
                  label: 'Tất cả nhóm',
                  selected: _categoryFilter == 'ALL',
                  onTap: () => setState(() => _categoryFilter = 'ALL'),
                ),
                _FilterChip(
                  label: 'Thực phẩm',
                  selected: _categoryFilter == 'FOOD',
                  onTap: () => setState(() => _categoryFilter = 'FOOD'),
                ),
                _FilterChip(
                  label: 'Cây trồng',
                  selected: _categoryFilter == 'PLANT',
                  onTap: () => setState(() => _categoryFilter = 'PLANT'),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: 'Chó',
                  selected: _speciesFilter == 'DOG',
                  onTap: () => setState(() =>
                      _speciesFilter = _speciesFilter == 'DOG' ? 'ALL' : 'DOG'),
                ),
                _FilterChip(
                  label: 'Mèo',
                  selected: _speciesFilter == 'CAT',
                  onTap: () => setState(() =>
                      _speciesFilter = _speciesFilter == 'CAT' ? 'ALL' : 'CAT'),
                ),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                _FilterChip(
                  label: 'Mọi mức độ',
                  selected: _riskFilter == 'ALL',
                  onTap: () => setState(() => _riskFilter = 'ALL'),
                ),
                _FilterChip(
                  label: 'Độc hại',
                  selected: _riskFilter == 'TOXIC',
                  onTap: () => setState(() => _riskFilter = 'TOXIC'),
                  activeColor: const Color(0xFFDC2626),
                ),
                _FilterChip(
                  label: 'Hạn chế',
                  selected: _riskFilter == 'CAUTION',
                  onTap: () => setState(() => _riskFilter = 'CAUTION'),
                  activeColor: const Color(0xFFB45309),
                ),
                _FilterChip(
                  label: 'An toàn',
                  selected: _riskFilter == 'SAFE',
                  onTap: () => setState(() => _riskFilter = 'SAFE'),
                  activeColor: const Color(0xFF15803D),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : items.isEmpty
                    ? Center(
                        child: Text(
                          'Không tìm thấy mục phù hợp.',
                          style: PetCareTypography.bodyMd.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, idx) {
                          final item = items[idx];
                          return _ToxicityCard(
                            item: item,
                            onTap: () => _showDetail(context, item),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  void _showDetail(BuildContext context, ToxicityItemModel item) {
    final colors = context.colors;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(item.nameVi, style: PetCareTypography.headlineMd),
              Text(
                item.nameEn,
                style: PetCareTypography.bodySm
                    .copyWith(color: colors.onSurfaceVariant),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _RiskPill(prefix: 'Chó', level: item.dogRiskLevel),
                  const SizedBox(width: 8),
                  _RiskPill(prefix: 'Mèo', level: item.catRiskLevel),
                ],
              ),
              const SizedBox(height: 14),
              Text(item.summary, style: PetCareTypography.bodyMd),
              if (item.symptoms != null && item.symptoms!.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text('Triệu chứng thường gặp',
                    style: PetCareTypography.titleMd),
                const SizedBox(height: 4),
                Text(item.symptoms!, style: PetCareTypography.bodySm),
              ],
              if (item.firstAidSteps != null &&
                  item.firstAidSteps!.isNotEmpty) ...[
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    borderRadius: PetCareRadii.lgBorder,
                    border: Border.all(color: const Color(0xFFFECACA)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Hướng dẫn xử trí ban đầu',
                        style: PetCareTypography.titleMd.copyWith(
                          color: const Color(0xFFB91C1C),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        item.firstAidSteps!,
                        style: PetCareTypography.bodySm.copyWith(
                          color: const Color(0xFF7F1D1D),
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => SymptomTriageScreen(
                          store: widget.store,
                          initialSymptoms:
                              'Bé lỡ ăn/tiếp xúc với ${item.nameVi}, cần đánh giá nguy cơ khẩn cấp.',
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.health_and_safety_outlined),
                  label: const Text('Bé đã ăn phải? Hỏi AI sàng lọc ngay'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.activeColor,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? activeColor;

  @override
  Widget build(BuildContext context) {
    final bg = selected
        ? (activeColor ?? const Color(0xFF00685F))
        : context.colors.surfaceContainer;
    final fg = selected ? Colors.white : context.colors.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: PetCareRadii.fullBorder,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: PetCareRadii.fullBorder,
          ),
          child: Text(
            label,
            style: PetCareTypography.labelSm.copyWith(
              color: fg,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _ToxicityCard extends StatelessWidget {
  const _ToxicityCard({required this.item, required this.onTap});

  final ToxicityItemModel item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: colors.surface,
      borderRadius: PetCareRadii.lgBorder,
      elevation: 0,
      child: InkWell(
        onTap: onTap,
        borderRadius: PetCareRadii.lgBorder,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: PetCareRadii.lgBorder,
            border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.6)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      item.nameVi,
                      style: PetCareTypography.titleMd.copyWith(
                        color: colors.onSurface,
                      ),
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded,
                      color: colors.onSurfaceVariant),
                ],
              ),
              Text(
                '${item.nameEn} • ${item.category == 'PLANT' ? 'Cây trồng' : 'Thực phẩm'}',
                style: PetCareTypography.bodySm
                    .copyWith(color: colors.onSurfaceVariant),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _RiskPill(prefix: 'Chó', level: item.dogRiskLevel),
                  const SizedBox(width: 8),
                  _RiskPill(prefix: 'Mèo', level: item.catRiskLevel),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                item.summary,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: PetCareTypography.bodySm
                    .copyWith(color: colors.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RiskPill extends StatelessWidget {
  const _RiskPill({required this.prefix, required this.level});

  final String prefix;
  final String level;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, label) = switch (level) {
      'TOXIC' => (const Color(0xFFFEE2E2), const Color(0xFFDC2626), 'Độc hại'),
      'CAUTION' => (
          const Color(0xFFFEF3C7),
          const Color(0xFFB45309),
          'Hạn chế'
        ),
      _ => (const Color(0xFFDCFCE7), const Color(0xFF15803D), 'An toàn'),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: PetCareRadii.fullBorder),
      child: Text(
        '$prefix: $label',
        style: PetCareTypography.labelSm.copyWith(
          color: fg,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
