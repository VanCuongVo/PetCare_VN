import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../models/auth_models.dart';
import '../models/module3_models.dart';
import '../services/module3_service.dart';
import '../state/petcare_store.dart';
import '../theme/petcare_colors.dart';
import '../theme/petcare_tokens.dart';
import '../theme/petcare_typography.dart';
import 'ai_packages_screen.dart';

class SymptomTriageScreen extends StatefulWidget {
  const SymptomTriageScreen({
    super.key,
    required this.store,
    this.initialSymptoms,
  });

  final PetCareStore store;
  final String? initialSymptoms;

  @override
  State<SymptomTriageScreen> createState() => _SymptomTriageScreenState();
}

class _SymptomTriageScreenState extends State<SymptomTriageScreen> {
  static const List<String> _quickChips = [
    'Bỏ ăn',
    'Nôn ói',
    'Tiêu chảy',
    'Ngứa / rụng lông',
    'Ho / khó thở',
    'Chảy nước mắt / mũi',
    'Lờ đờ, mệt mỏi',
    'Vết thương ngoài da',
  ];

  final ImagePicker _picker = ImagePicker();
  late final Module3Service _service;
  late final TextEditingController _symptomsCtrl;

  SymptomTriageQuotaModel? _quota;
  SymptomTriageResultModel? _latestResult;
  List<SymptomTriageResultModel> _history = const [];
  Uint8List? _imageBytes;
  String? _imageFileName;
  String _imageMime = 'image/jpeg';
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _service = Module3Service(baseUrlProvider: () => widget.store.api.baseUrl);
    _symptomsCtrl = TextEditingController(text: widget.initialSymptoms ?? '');
    _loadQuotaAndHistory();
  }

  @override
  void dispose() {
    _symptomsCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadQuotaAndHistory() async {
    final auth = widget.store.authStore;
    if (auth == null || !auth.isAuthenticated) return;
    try {
      final quotaRes = await auth.runAuthenticated(
        (token) => _service.getQuota(accessToken: token),
      );
      final petId = widget.store.activePetId;
      List<SymptomTriageResultModel> hist = const [];
      if (petId.isNotEmpty) {
        final histRes = await auth.runAuthenticated(
          (token) => _service.getHistory(accessToken: token, petId: petId),
        );
        hist = histRes.data ?? const [];
      }
      if (!mounted) return;
      setState(() {
        _quota = quotaRes.data;
        _history = hist;
      });
    } catch (_) {
      // Silent refresh error on screen open
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1280,
        imageQuality: 80,
      );
      if (picked == null || !mounted) return;
      final bytes = await picked.readAsBytes();
      setState(() {
        _imageBytes = bytes;
        _imageFileName = picked.name.isNotEmpty ? picked.name : 'symptom.jpg';
        _imageMime = picked.mimeType ?? 'image/jpeg';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Không thể mở ảnh: $e');
    }
  }

  Future<void> _submit() async {
    final auth = widget.store.authStore;
    if (auth == null || !auth.isAuthenticated) {
      setState(() => _error = 'Vui lòng đăng nhập để dùng AI sàng lọc triệu chứng.');
      return;
    }
    final petId = widget.store.activePetId;
    if (petId.isEmpty) {
      setState(() => _error = 'Vui lòng tạo ít nhất 1 hồ sơ thú cưng trước.');
      return;
    }
    final text = _symptomsCtrl.text.trim();
    if (text.length < 10) {
      setState(() => _error = 'Vui lòng mô tả triệu chứng tối thiểu 10 ký tự.');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final res = await auth.runAuthenticated(
        (token) => _service.analyzeSymptoms(
          accessToken: token,
          petId: petId,
          symptoms: text,
          imageBytes: _imageBytes,
          imageFileName: _imageFileName,
          imageMimeType: _imageMime,
        ),
      );
      if (!mounted) return;
      final data = res.data;
      setState(() {
        _latestResult = data;
        if (data != null) {
          _history = [data, ..._history];
          _quota = SymptomTriageQuotaModel(
            periodKey: _quota?.periodKey ?? '',
            usedCount: data.monthlyQuotaLimit - data.remainingQuota,
            monthlyQuotaLimit: data.monthlyQuotaLimit,
            remainingQuota: data.remainingQuota,
            freeRemaining: data.remainingQuota,
            bonusCredits: data.bonusCredits,
            totalAvailableCredits: data.totalAvailableCredits,
            isUnlimited: data.isUnlimited,
            resetDate: data.resetDate,
          );
        }
        _submitting = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = e.message;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = 'Có lỗi xảy ra khi gửi yêu cầu AI: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final petName = widget.store.activePetOrNull?.name ?? 'chưa chọn bé';
    final totalAvail = _quota?.totalAvailableCredits;
    final isUnlimited = _quota?.isUnlimited == true;
    final outOfQuota =
        !isUnlimited && totalAvail != null && totalAvail <= 0;

    return Scaffold(
      appBar: AppBar(title: const Text('AI Sàng lọc triệu chứng')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Mandatory Disclaimer Banner (never dismissible)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBEB),
                borderRadius: PetCareRadii.lgBorder,
                border: Border.all(color: const Color(0xFFFDE68A)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline_rounded,
                      color: Color(0xFFB45309), size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      SymptomTriageResultModel.defaultDisclaimer,
                      style: PetCareTypography.bodySm.copyWith(
                        color: const Color(0xFF92400E),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Pet & Quota Row
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Đánh giá cho: $petName',
                    style: PetCareTypography.titleMd,
                  ),
                ),
                if (_quota != null)
                  InkWell(
                    onTap: () => Navigator.of(context)
                        .push(MaterialPageRoute<void>(
                          builder: (_) => AiPackagesScreen(store: widget.store),
                        ))
                        .then((_) => _loadQuotaAndHistory()),
                    borderRadius: PetCareRadii.fullBorder,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: outOfQuota
                            ? const Color(0xFFFEE2E2)
                            : const Color(0xFFCCFBF1),
                        borderRadius: PetCareRadii.fullBorder,
                      ),
                      child: Text(
                        isUnlimited
                            ? 'Plus • Không giới hạn'
                            : 'Còn $totalAvail lượt (Mua thêm)',
                        style: PetCareTypography.labelSm.copyWith(
                          color: outOfQuota
                              ? const Color(0xFFDC2626)
                              : const Color(0xFF00685F),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),

            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _quickChips.map((chip) {
                return ActionChip(
                  label: Text(chip),
                  onPressed: () {
                    final cur = _symptomsCtrl.text.trim();
                    _symptomsCtrl.text =
                        cur.isEmpty ? chip : '$cur, $chip';
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 12),

            TextField(
              controller: _symptomsCtrl,
              maxLines: 4,
              maxLength: 1000,
              decoration: InputDecoration(
                labelText: 'Mô tả triệu chứng của bé',
                hintText:
                    'VD: Bé bỏ ăn từ sáng, nôn 2 lần dịch vàng, vùng da tai hơi đỏ...',
                filled: true,
                fillColor: colors.surfaceContainerLow,
                border: OutlineInputBorder(
                  borderRadius: PetCareRadii.lgBorder,
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 8),

            // Optional image attachment
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickImage(ImageSource.camera),
                    icon: const Icon(Icons.camera_alt_outlined),
                    label: const Text('Chụp ảnh da/vết thương'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickImage(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_outlined),
                    label: const Text('Chọn từ thư viện'),
                  ),
                ),
              ],
            ),
            if (_imageBytes != null) ...[
              const SizedBox(height: 10),
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: PetCareRadii.lgBorder,
                    child: Image.memory(
                      _imageBytes!,
                      height: 140,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                  Positioned(
                    right: 8,
                    top: 8,
                    child: IconButton.filled(
                      onPressed: () => setState(() {
                        _imageBytes = null;
                        _imageFileName = null;
                      }),
                      icon: const Icon(Icons.close_rounded, size: 18),
                    ),
                  ),
                ],
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEE2E2),
                  borderRadius: PetCareRadii.mdBorder,
                ),
                child: Text(
                  _error!,
                  style: PetCareTypography.bodySm
                      .copyWith(color: const Color(0xFFB91C1C)),
                ),
              ),
            ],
            const SizedBox(height: 14),

            FilledButton.icon(
              onPressed: _submitting
                  ? null
                  : outOfQuota
                      ? () => Navigator.of(context)
                          .push(MaterialPageRoute<void>(
                            builder: (_) =>
                                AiPackagesScreen(store: widget.store),
                          ))
                          .then((_) => _loadQuotaAndHistory())
                      : _submit,
              icon: _submitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : Icon(outOfQuota
                      ? Icons.add_shopping_cart_rounded
                      : Icons.auto_awesome_rounded),
              label: Text(
                _submitting
                    ? 'Đang phân tích bằng AI...'
                    : outOfQuota
                        ? 'Hết lượt • Mua thêm lượt ngay'
                        : 'Đánh giá triệu chứng sơ bộ',
              ),
            ),

            if (_latestResult != null) ...[
              const SizedBox(height: 20),
              _TriageResultCard(result: _latestResult!),
            ],

            if (_history.isNotEmpty) ...[
              const SizedBox(height: 24),
              Text('Lịch sử sàng lọc gần đây',
                  style: PetCareTypography.headlineMd),
              const SizedBox(height: 10),
              ..._history.take(5).map(
                    (h) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _TriageResultCard(result: h, compact: true),
                    ),
                  ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TriageResultCard extends StatelessWidget {
  const _TriageResultCard({required this.result, this.compact = false});

  final SymptomTriageResultModel result;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final (bg, border, accent, icon) = switch (result.riskLevel) {
      'GREEN' => (
          const Color(0xFFF0FDF4),
          const Color(0xFFBBF7D0),
          const Color(0xFF15803D),
          Icons.check_circle_rounded,
        ),
      'RED' => (
          const Color(0xFFFEF2F2),
          const Color(0xFFFECACA),
          const Color(0xFFDC2626),
          Icons.emergency_rounded,
        ),
      _ => (
          const Color(0xFFFFFBEB),
          const Color(0xFFFDE68A),
          const Color(0xFFB45309),
          Icons.warning_amber_rounded,
        ),
    };

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: PetCareRadii.lgBorder,
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: accent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  result.riskLabel,
                  style: PetCareTypography.titleMd.copyWith(color: accent),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(result.summary, style: PetCareTypography.bodyMd),
          if (!compact) ...[
            if (result.possibleCauses.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text('Nguyên nhân có thể', style: PetCareTypography.titleMd),
              ...result.possibleCauses
                  .map((c) => Text('• $c', style: PetCareTypography.bodySm)),
            ],
            if (result.homeCareTips.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text('Hướng dẫn chăm sóc / theo dõi',
                  style: PetCareTypography.titleMd),
              ...result.homeCareTips
                  .map((c) => Text('• $c', style: PetCareTypography.bodySm)),
            ],
            if (result.redFlags.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text('Dấu hiệu cần đi cấp cứu ngay',
                  style: PetCareTypography.titleMd
                      .copyWith(color: const Color(0xFFB91C1C))),
              ...result.redFlags.map((c) => Text('• $c',
                  style: PetCareTypography.bodySm
                      .copyWith(color: const Color(0xFF7F1D1D)))),
            ],
            if (result.matchedToxicityItems.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text('Tham chiếu từ dữ liệu Admin',
                  style: PetCareTypography.titleMd),
              const SizedBox(height: 4),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: result.matchedToxicityItems
                    .map(
                      (m) => Chip(
                        avatar: Icon(
                          Icons.warning_amber_rounded,
                          size: 16,
                          color: m.riskLevelForPet == 'TOXIC'
                              ? const Color(0xFFDC2626)
                              : const Color(0xFFB45309),
                        ),
                        label: Text('${m.nameVi} (${m.riskLevelForPet})'),
                      ),
                    )
                    .toList(),
              ),
            ],
          ],
          const SizedBox(height: 8),
          Text(
            result.disclaimer,
            style: PetCareTypography.labelSm.copyWith(
              color: context.colors.onSurfaceVariant,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }
}
