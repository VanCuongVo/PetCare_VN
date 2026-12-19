import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/auth_models.dart';
import '../models/module3_models.dart';
import '../services/module3_service.dart';
import '../state/petcare_store.dart';
import '../theme/petcare_colors.dart';
import '../theme/petcare_tokens.dart';
import '../theme/petcare_typography.dart';

/// Wallet, Credit Packs, and Subscription Plans screen for AI Symptom Triage.
class AiPackagesScreen extends StatefulWidget {
  const AiPackagesScreen({super.key, required this.store});

  final PetCareStore store;

  @override
  State<AiPackagesScreen> createState() => _AiPackagesScreenState();
}

class _AiPackagesScreenState extends State<AiPackagesScreen> {
  late final Module3Service _service;
  SymptomTriageQuotaModel? _quota;
  List<AiPackageModel> _packages = const [];
  List<AiPackageOrderModel> _orders = const [];
  bool _loading = true;
  bool _creatingOrder = false;

  @override
  void initState() {
    super.initState();
    _service = Module3Service(baseUrlProvider: () => widget.store.api.baseUrl);
    _loadAll();
  }

  String _formatVnd(double v) {
    final s = v.toStringAsFixed(0);
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      final pos = s.length - i;
      buf.write(s[i]);
      if (pos > 1 && pos % 3 == 1) buf.write('.');
    }
    return '${buf.toString()} đ';
  }

  Future<void> _loadAll() async {
    setState(() => _loading = true);
    try {
      final pkgRes = await _service.getAiPackages();
      final auth = widget.store.authStore;
      SymptomTriageQuotaModel? quota;
      List<AiPackageOrderModel> orders = const [];
      if (auth != null && auth.isAuthenticated) {
        final qRes = await auth.runAuthenticated(
          (t) => _service.getQuota(accessToken: t),
        );
        final oRes = await auth.runAuthenticated(
          (t) => _service.getMyAiOrders(accessToken: t),
        );
        quota = qRes.data;
        orders = oRes.data ?? const [];
      }
      if (!mounted) return;
      setState(() {
        _packages = pkgRes.data ?? const [];
        _quota = quota;
        _orders = orders;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _payWithVnPay(AiPackageModel pkg) async {
    final auth = widget.store.authStore;
    if (auth == null || !auth.isAuthenticated) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng đăng nhập để thanh toán VNPay.')),
      );
      return;
    }

    setState(() => _creatingOrder = true);
    try {
      final res = await auth.runAuthenticated(
        (t) => _service.createVnPayUrl(accessToken: t, packageId: pkg.id),
      );
      if (!mounted) return;
      setState(() => _creatingOrder = false);
      final paymentUrl = res.data?['paymentUrl'] as String?;
      if (paymentUrl == null || paymentUrl.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Không nhận được link thanh toán VNPay.')),
        );
        return;
      }
      final uri = Uri.parse(paymentUrl);
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Không mở được trình duyệt để thanh toán VNPay.')),
        );
      }
      if (mounted) await _loadAll();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _creatingOrder = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _buyPackage(AiPackageModel pkg) async {
    final auth = widget.store.authStore;
    if (auth == null || !auth.isAuthenticated) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng đăng nhập để mua gói.')),
      );
      return;
    }

    setState(() => _creatingOrder = true);
    try {
      final res = await auth.runAuthenticated(
        (t) => _service.createAiOrder(accessToken: t, packageId: pkg.id),
      );
      final order = res.data;
      if (!mounted || order == null) return;
      setState(() {
        _creatingOrder = false;
        _orders = [order, ..._orders];
      });
      _showPaymentSheet(order);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _creatingOrder = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  void _showPaymentSheet(AiPackageOrderModel order) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Thông tin thanh toán VietQR',
                style: PetCareTypography.headlineMd),
            const SizedBox(height: 8),
            Text('Gói: ${order.packageName}', style: PetCareTypography.titleMd),
            Text('Số tiền: ${_formatVnd(order.amountVnd)}',
                style: PetCareTypography.titleMd
                    .copyWith(color: const Color(0xFF00685F))),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDFA),
                borderRadius: PetCareRadii.lgBorder,
                border: Border.all(color: const Color(0xFF99F6E4)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Nội dung chuyển khoản (bắt buộc)',
                            style: PetCareTypography.labelSm),
                        Text(order.orderCode,
                            style: PetCareTypography.headlineMd
                                .copyWith(color: const Color(0xFF0F766E))),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: order.orderCode));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            duration: Duration(seconds: 2),
                            content: Text('Đã sao chép mã đơn!')),
                      );
                    },
                    icon: const Icon(Icons.copy_rounded),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Sau khi chuyển khoản, Admin sẽ duyệt đơn trong mục "Đơn mua gói AI" và hệ thống tự động cộng lượt cho tài khoản của bạn.',
              style: PetCareTypography.bodySm
                  .copyWith(color: context.colors.onSurfaceVariant),
            ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                _loadAll();
              },
              child: const Text('Đã hiểu & Làm mới trạng thái'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final q = _quota;
    final colors = context.colors;

    return Scaffold(
      appBar: AppBar(title: const Text('Gói cước & Ví lượt AI')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadAll,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                children: [
                  if (q != null)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF00685F), Color(0xFF0D9488)],
                        ),
                        borderRadius: PetCareRadii.lgBorder,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Ví lượt AI của bạn',
                            style: PetCareTypography.labelSm
                                .copyWith(color: Colors.white70),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            q.isUnlimited
                                ? 'Không giới hạn (PetCare Plus)'
                                : '${q.totalAvailableCredits} lượt khả dụng',
                            style: PetCareTypography.headlineMd
                                .copyWith(color: Colors.white),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Miễn phí tháng: ${q.freeRemaining}/${q.monthlyQuotaLimit}  •  Mua lẻ: ${q.bonusCredits} lượt',
                            style: PetCareTypography.bodySm
                                .copyWith(color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 18),
                  Text('Chọn gói nâng cấp / mua thêm lượt',
                      style: PetCareTypography.headlineMd),
                  const SizedBox(height: 10),
                  ..._packages.map(
                    (pkg) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: colors.surface,
                          borderRadius: PetCareRadii.lgBorder,
                          border: Border.all(
                            color: pkg.packageType == 'SUBSCRIPTION'
                                ? const Color(0xFF0D9488)
                                : colors.outlineVariant.withValues(alpha: 0.7),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(pkg.name,
                                      style: PetCareTypography.titleMd),
                                  const SizedBox(height: 2),
                                  Text(
                                    pkg.description ??
                                        (pkg.isUnlimited
                                            ? 'Không giới hạn trong ${pkg.durationDays} ngày'
                                            : '+${pkg.creditsAmount} lượt'),
                                    style: PetCareTypography.bodySm.copyWith(
                                        color: colors.onSurfaceVariant),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _formatVnd(pkg.priceVnd),
                                    style: PetCareTypography.titleMd.copyWith(
                                        color: const Color(0xFF00685F)),
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              children: [
                                FilledButton(
                                  onPressed: _creatingOrder
                                      ? null
                                      : () => _payWithVnPay(pkg),
                                  child: const Text('VNPay'),
                                ),
                                const SizedBox(height: 4),
                                TextButton(
                                  onPressed: _creatingOrder
                                      ? null
                                      : () => _buyPackage(pkg),
                                  child: const Text('VietQR'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (_orders.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    Text('Lịch sử đơn hàng',
                        style: PetCareTypography.headlineMd),
                    const SizedBox(height: 8),
                    ..._orders.map(
                      (o) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text('${o.packageName} • ${o.orderCode}'),
                        subtitle: Text(_formatVnd(o.amountVnd)),
                        trailing: Text(
                          o.status,
                          style: PetCareTypography.labelSm.copyWith(
                            color: o.status == 'PAID'
                                ? const Color(0xFF15803D)
                                : const Color(0xFFB45309),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        onTap: o.status == 'PENDING'
                            ? () => _showPaymentSheet(o)
                            : null,
                      ),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}
