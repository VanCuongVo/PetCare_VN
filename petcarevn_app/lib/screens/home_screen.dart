import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/pet_models.dart';
import '../state/petcare_store.dart';
import '../theme/petcare_colors.dart';
import '../theme/petcare_tokens.dart';
import '../theme/petcare_typography.dart';
import '../utils/vn_formatters.dart';
import '../widgets/pet_badges.dart';
import '../widgets/pet_buttons.dart';
import '../widgets/pet_cards.dart';
import '../widgets/pet_illustrations.dart';
import '../widgets/pet_switcher.dart';
import '../widgets/reminder_card.dart';
import '../widgets/weight_chart.dart';
import 'sheets/medical_record_detail_sheet.dart';
import 'symptom_triage_screen.dart';
import 'toxicity_lookup_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.store,
    required this.ownerName,
    required this.onOpenOcrScan,
    required this.onOpenAddWeight,
    required this.onOpenAddReminder,
    required this.onOpenAddPet,
    required this.onGoToPassport,
    required this.onGoToSchedule,
  });

  final PetCareStore store;
  final String ownerName;
  final VoidCallback onOpenOcrScan;
  final VoidCallback onOpenAddWeight;
  final VoidCallback onOpenAddReminder;
  final VoidCallback onOpenAddPet;
  final VoidCallback onGoToPassport;
  final VoidCallback onGoToSchedule;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final PageController _bannerCtrl = PageController();
  int _bannerIndex = 0;

  @override
  void dispose() {
    _bannerCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final ownerName = widget.ownerName;
    final colors = context.colors;
    final semantic = context.semanticColors;
    final pet = store.activePetOrNull;
    final pendingReminders = store.activePetPendingReminders;
    final vaccines = store.activePetVaccines;
    final overallStatus = store.activePetOverallStatus();
    final alertCount = store.totalActionableAlerts;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          PetCareSpacing.pageMargin,
          PetCareSpacing.gutterLg,
          PetCareSpacing.pageMargin,
          PetCareSpacing.bottomNavClearance,
        ),
        children: [
          // Header brand badge + greeting + date + sync & notification badges
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const PetBrandLogoBadge(width: 54, height: 46),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ownerName.trim().isNotEmpty
                          ? '${VnFormatters.greetingForHour(store.now.hour)}, ${ownerName.trim()}'
                          : VnFormatters.greetingForHour(store.now.hour),
                      style: PetCareTypography.bodySm.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'PetCare VN',
                      style: PetCareTypography.headlineLg.copyWith(
                        color: colors.onSurface,
                      ),
                    ),
                    Text(
                      VnFormatters.weekdayDate(store.now),
                      style: PetCareTypography.monoSm.copyWith(
                        fontSize: 11,
                        color: colors.outline,
                      ),
                    ),
                  ],
                ),
              ),
              if (store.isBackendMode) ...[
                PetIconButton(
                  icon: Icons.sync_rounded,
                  tooltip: 'Đồng bộ từ máy chủ PetCareVN_BE',
                  onPressed: store.isSyncing ? null : store.syncWithBackend,
                ),
                const SizedBox(width: 8),
              ],
              PetIconButton(
                icon: Icons.notifications_none_rounded,
                tooltip: 'Thông báo nhắc lịch',
                onPressed: widget.onGoToSchedule,
                badge: alertCount > 0 ? PetBadgeNumeric(count: alertCount) : null,
              ),
            ],
          ),
          const SizedBox(height: PetCareSpacing.gutterLg),

          if (store.isSyncing) ...[
            const LinearProgressIndicator(minHeight: 2),
            const SizedBox(height: PetCareSpacing.gutterMd),
          ],

          if (store.syncError != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: semantic.urgentSurface,
                borderRadius: PetCareRadii.mdBorder,
              ),
              child: Text(
                store.syncError!,
                style: PetCareTypography.bodySm.copyWith(
                  color: semantic.urgentOnSurface,
                ),
              ),
            ),
            const SizedBox(height: PetCareSpacing.gutterMd),
          ],

          if (pet == null) ...[
            PetElevatedCard(
              radius: PetCareRadii.xl,
              child: Column(
                children: [
                  const PetIllustrationCard(
                    assetPath: PetCareAssets.homeCare,
                    height: 168,
                  ),
                  const SizedBox(height: PetCareSpacing.gutterMd),
                  Text(
                    'Chưa có bé cưng nào',
                    style: PetCareTypography.headlineMd.copyWith(
                      color: colors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Tạo hộ chiếu thú cưng đầu tiên để theo dõi lịch tiêm phòng, cân nặng và chia sẻ với bác sĩ thú y.',
                    style: PetCareTypography.bodySm.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: PetCareSpacing.gutterLg),
                  PetIconLabelButton(
                    icon: Icons.add_rounded,
                    label: 'Thêm bé cưng đầu tiên',
                    expanded: true,
                    onPressed: widget.onOpenAddPet,
                  ),
                ],
              ),
            ),
          ] else ...[
            // Pet switcher pills
            PetSwitcherBar(
              pets: store.pets,
              activePetId: store.activePetId,
              onSelectPet: store.selectPet,
              onAddPet: widget.onOpenAddPet,
            ),
            const SizedBox(height: PetCareSpacing.gutterMd),

            // Top Swipeable Brand Illustration Carousel (uses all uploaded artworks)
            _HomeIllustrationCarousel(
              controller: _bannerCtrl,
              currentIndex: _bannerIndex,
              petName: pet.name,
              onPageChanged: (idx) => setState(() => _bannerIndex = idx),
              onTapOcr: widget.onOpenOcrScan,
              onTapPassport: widget.onGoToPassport,
              onTapSchedule: widget.onGoToSchedule,
            ),
            const SizedBox(height: PetCareSpacing.gutterLg),

            // Warm Medical Pet Passport Hero Card (390px-safe, zero overflow)
            _PetHealthHeroCard(
              pet: pet,
              baseUrl: store.api.baseUrl,
              referenceDate: store.now,
              overallStatus: overallStatus,
              pendingCount: pendingReminders.length,
              vaccineCount: vaccines.length,
              nextReminder:
                  pendingReminders.isEmpty ? null : pendingReminders.first,
              onViewPassport: widget.onGoToPassport,
            ),
            const SizedBox(height: PetCareSpacing.gutterMd),

            // Module 3: Offline Toxicity Lookup & AI Symptom Triage shortcuts
            Row(
              children: [
                Expanded(
                  child: _QuickUtilityCard(
                    icon: Icons.warning_amber_rounded,
                    iconBg: const Color(0xFFFEE2E2),
                    iconColor: const Color(0xFFDC2626),
                    title: 'Tra cứu độc hại',
                    subtitle: 'Thực phẩm & cây • Offline',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ToxicityLookupScreen(store: store),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _QuickUtilityCard(
                    icon: Icons.health_and_safety_outlined,
                    iconBg: const Color(0xFFCCFBF1),
                    iconColor: const Color(0xFF00685F),
                    title: 'AI Sàng lọc',
                    subtitle: 'Triệu chứng • Xanh/Vàng/Đỏ',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => SymptomTriageScreen(store: store),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: PetCareSpacing.gutterLg),

            // Upcoming reminders section (Apple Health priority first)
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Lịch tiêm sắp tới',
                    style: PetCareTypography.headlineMd.copyWith(
                      color: colors.onSurface,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: widget.onGoToSchedule,
                  style: TextButton.styleFrom(
                    foregroundColor: colors.primary,
                    textStyle: PetCareTypography.labelSm,
                  ),
                  child: const Text('Xem tất cả'),
                ),
              ],
            ),
            const SizedBox(height: PetCareSpacing.gutterSm),
            if (pendingReminders.isEmpty)
              PetElevatedCard(
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: semantic.safeSurface,
                        borderRadius: PetCareRadii.mdBorder,
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.verified_rounded,
                        color: semantic.safe,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: PetCareSpacing.gutterMd),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${pet.name} đã hoàn thành mọi lịch nhắc!',
                            style: PetCareTypography.titleMd.copyWith(
                              color: colors.onSurface,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Tất cả mũi tiêm và lịch tẩy giun đều đã được cập nhật.',
                            style: PetCareTypography.bodySm.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              )
            else
              ...pendingReminders.take(2).map(
                (reminder) => Padding(
                  padding: const EdgeInsets.only(bottom: PetCareSpacing.gutterMd),
                  child: ReminderCard(
                    reminder: reminder,
                    referenceDate: store.now,
                    onTap: () => showMedicalRecordDetailSheet(
                      context,
                      store: store,
                      petId: reminder.petId,
                      recordId: reminder.id,
                    ),
                    onToggleDone: () => _completeWithUndo(context, reminder),
                  ),
                ),
              ),
            const SizedBox(height: PetCareSpacing.gutterMd),

            // Quick actions 2x2 grid (`card-action`)
            Text(
              'Thao tác nhanh',
              style: PetCareTypography.headlineMd.copyWith(
                color: colors.onSurface,
              ),
            ),
            const SizedBox(height: PetCareSpacing.gutterMd),
            Row(
              children: [
                Expanded(
                  child: PetActionCard(
                    icon: Icons.document_scanner_rounded,
                    title: 'Quét sổ tiêm',
                    subtitle: 'Nhận diện tự động',
                    iconBg: semantic.tealTint,
                    iconColor: semantic.calmingTeal,
                    onTap: widget.onOpenOcrScan,
                  ),
                ),
                const SizedBox(width: PetCareSpacing.gutterMd),
                Expanded(
                  child: PetActionCard(
                    icon: Icons.monitor_weight_outlined,
                    title: 'Thêm cân nặng',
                    subtitle: VnFormatters.weightKg(pet.latestWeightKg),
                    iconBg: semantic.warningSurface,
                    iconColor: semantic.warmAmber,
                    onTap: widget.onOpenAddWeight,
                  ),
                ),
              ],
            ),
            const SizedBox(height: PetCareSpacing.gutterMd),
            Row(
              children: [
                Expanded(
                  child: PetActionCard(
                    icon: Icons.notification_add_outlined,
                    title: 'Thêm nhắc lịch',
                    subtitle: 'Vắc-xin, tẩy giun',
                    iconBg: semantic.safeSurface,
                    iconColor: semantic.safe,
                    onTap: widget.onOpenAddReminder,
                  ),
                ),
                const SizedBox(width: PetCareSpacing.gutterMd),
                Expanded(
                  child: PetActionCard(
                    icon: Icons.badge_outlined,
                    title: 'Hộ chiếu bé',
                    subtitle: pet.passportNumber,
                    iconBg: colors.surfaceContainer,
                    iconColor: colors.primary,
                    onTap: widget.onGoToPassport,
                  ),
                ),
              ],
            ),
            const SizedBox(height: PetCareSpacing.section),

            // Weight Trend Card
            PetElevatedCard(
              radius: PetCareRadii.xl,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Biểu đồ cân nặng',
                              style: PetCareTypography.titleMd.copyWith(
                                color: colors.onSurface,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Theo dõi thể trạng của ${pet.name}',
                              style: PetCareTypography.bodySm.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            VnFormatters.weightKg(pet.latestWeightKg),
                            style: PetCareTypography.headlineMd.copyWith(
                              color: colors.primary,
                            ),
                          ),
                          if (pet.weightDeltaKg != null)
                            Text(
                              '${VnFormatters.weightDelta(pet.weightDeltaKg!)} gần đây',
                              style: PetCareTypography.bodySm.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: PetCareSpacing.gutterMd),
                  PetWeightChart(entries: pet.weightHistory, height: 132),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _completeWithUndo(BuildContext context, CareReminder reminder) {
    widget.store.toggleReminderCompleted(reminder.id);
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 3),
          persist: false,
          content: Text('Đã ghi nhận hoàn thành "${reminder.title}".'),
          action: SnackBarAction(
            label: 'Hoàn tác',
            onPressed: () => widget.store.toggleReminderCompleted(reminder.id),
          ),
        ),
      );
  }
}

class _HomeIllustrationCarousel extends StatelessWidget {
  const _HomeIllustrationCarousel({
    required this.controller,
    required this.currentIndex,
    required this.petName,
    required this.onPageChanged,
    required this.onTapOcr,
    required this.onTapPassport,
    required this.onTapSchedule,
  });

  final PageController controller;
  final int currentIndex;
  final String petName;
  final ValueChanged<int> onPageChanged;
  final VoidCallback onTapOcr;
  final VoidCallback onTapPassport;
  final VoidCallback onTapSchedule;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final semantic = context.semanticColors;

    final slides = [
      (
        asset: PetCareAssets.vetClinic,
        fullBleed: true,
        badge: 'GEMINI AI OCR',
        title: 'Quét sổ tiêm giấy trong 3 giây',
        subtitle: 'Tự đọc tem vắc-xin, số lô & hẹn ngày tái chủng.',
        cta: 'Quét ngay',
        onTap: onTapOcr,
      ),
      (
        asset: PetCareAssets.homeCare,
        fullBleed: false,
        badge: 'HỘ CHIẾU ĐIỆN TỬ',
        title: 'Hồ sơ sức khỏe của $petName',
        subtitle: 'Cân nặng, dị ứng, bệnh lý nền & mã QR bác sĩ.',
        cta: 'Xem hồ sơ',
        onTap: onTapPassport,
      ),
      (
        asset: PetCareAssets.groomingCare,
        fullBleed: false,
        badge: 'CHĂM SÓC ĐỊNH KỲ',
        title: 'Không bỏ lỡ lịch tiêm & tẩy giun',
        subtitle: 'Theo dõi hạn sắp tới và đánh dấu hoàn thành nhanh.',
        cta: 'Xem lịch',
        onTap: onTapSchedule,
      ),
    ];

    return Column(
      children: [
        SizedBox(
          height: 158,
          child: PageView.builder(
            controller: controller,
            itemCount: slides.length,
            onPageChanged: onPageChanged,
            itemBuilder: (context, index) {
              final s = slides[index];
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 1),
                child: Material(
                  color: colors.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: PetCareRadii.xlBorder,
                    side: BorderSide(
                      color: colors.outlineVariant.withValues(alpha: 0.75),
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: s.onTap,
                    child: Row(
                      children: [
                        Expanded(
                          flex: 11,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: semantic.tealTint,
                                    borderRadius: PetCareRadii.fullBorder,
                                  ),
                                  child: Text(
                                    s.badge,
                                    style: PetCareTypography.labelSm.copyWith(
                                      fontSize: 10,
                                      color: colors.primary,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  s.title,
                                  style: PetCareTypography.titleMd.copyWith(
                                    color: colors.onSurface,
                                    height: 1.2,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Expanded(
                                  child: Text(
                                    s.subtitle,
                                    style: PetCareTypography.bodySm.copyWith(
                                      color: colors.onSurfaceVariant,
                                      fontSize: 12,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                Row(
                                  children: [
                                    Text(
                                      s.cta,
                                      style: PetCareTypography.labelSm.copyWith(
                                        color: colors.primary,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(width: 3),
                                    Icon(
                                      Icons.arrow_forward_rounded,
                                      size: 14,
                                      color: colors.primary,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 9,
                          child: Container(
                            height: double.infinity,
                            color: s.fullBleed
                                ? const Color(0xFFFAF3E8)
                                : Colors.white,
                            padding: s.fullBleed
                                ? EdgeInsets.zero
                                : const EdgeInsets.all(6),
                            child: Image.asset(
                              s.asset,
                              fit: s.fullBleed ? BoxFit.cover : BoxFit.contain,
                              filterQuality: FilterQuality.medium,
                              errorBuilder: (_, _, _) => Icon(
                                Icons.pets_rounded,
                                color: colors.primary,
                                size: 32,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(slides.length, (i) {
            final active = i == currentIndex;
            return AnimatedContainer(
              duration: PetCareMotion.stateChange,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: active ? 20 : 6,
              height: 6,
              decoration: BoxDecoration(
                color: active ? colors.primary : colors.outlineVariant,
                borderRadius: PetCareRadii.fullBorder,
              ),
            );
          }),
        ),
      ],
    );
  }
}

class _PetHealthHeroCard extends StatelessWidget {
  const _PetHealthHeroCard({
    required this.pet,
    required this.baseUrl,
    required this.referenceDate,
    required this.overallStatus,
    required this.pendingCount,
    required this.vaccineCount,
    required this.nextReminder,
    required this.onViewPassport,
  });

  final PetProfile pet;
  final String baseUrl;
  final DateTime referenceDate;
  final HealthStatus overallStatus;
  final int pendingCount;
  final int vaccineCount;
  final CareReminder? nextReminder;
  final VoidCallback onViewPassport;

  String? get _resolvedAvatarUrl {
    final raw = pet.avatarUrl?.trim();
    if (raw == null || raw.isEmpty) return null;
    if (raw.startsWith('http://') || raw.startsWith('https://')) return raw;
    return '$baseUrl${raw.startsWith('/') ? raw : '/$raw'}';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final semantic = context.semanticColors;

    final statusSummary = switch (overallStatus) {
      HealthStatus.safe => 'Đã bảo vệ',
      HealthStatus.warning => '$pendingCount lịch sắp tới',
      HealthStatus.urgent => 'Cần tiêm sớm',
    };

    final nextDueShort = nextReminder == null
        ? 'Ổn định'
        : VnFormatters.relativeDue(nextReminder!.dueDate, referenceDate);

    return PetInteractiveCard(
      onTap: onViewPassport,
      radius: PetCareRadii.xl,
      padding: const EdgeInsets.all(PetCareSpacing.gutterLg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top identity row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: pet.avatarBg,
                  borderRadius: PetCareRadii.lgBorder,
                  border: Border.all(
                    color: pet.avatarAccent.withValues(alpha: 0.2),
                    width: 1.5,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                alignment: Alignment.center,
                child: _resolvedAvatarUrl != null
                    ? Image.network(
                        _resolvedAvatarUrl!,
                        width: 56,
                        height: 56,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Icon(
                          pet.species.icon,
                          size: 30,
                          color: pet.avatarAccent,
                        ),
                      )
                    : Icon(
                        pet.species.icon,
                        size: 30,
                        color: pet.avatarAccent,
                      ),
              ),
              const SizedBox(width: PetCareSpacing.gutterMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            pet.name,
                            style: PetCareTypography.headlineLg.copyWith(
                              color: colors.onSurface,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        HealthStatusPill(
                          status: overallStatus,
                          labelOverride: statusSummary,
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${pet.breed} • ${pet.gender}',
                      style: PetCareTypography.bodySm.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      pet.birthDate != null
                          ? VnFormatters.petAge(pet.birthDate!, referenceDate)
                          : 'Chưa cập nhật ngày sinh',
                      style: PetCareTypography.bodySm.copyWith(
                        color: colors.outline,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: colors.outline),
            ],
          ),
          const SizedBox(height: PetCareSpacing.gutterLg),

          // 3-column nested metrics strip (12px radius inside 20px parent)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
            decoration: BoxDecoration(
              color: colors.surfaceContainerLow,
              borderRadius: PetCareRadii.mdBorder,
            ),
            child: Row(
              children: [
                Expanded(
                  child: _HeroMetric(
                    label: 'Cân nặng',
                    value: VnFormatters.weightKg(pet.latestWeightKg),
                    valueColor: colors.onSurface,
                  ),
                ),
                Container(
                  width: 1,
                  height: 28,
                  color: colors.outlineVariant,
                ),
                Expanded(
                  child: _HeroMetric(
                    label: 'Mũi đã tiêm',
                    value: '$vaccineCount mũi',
                    valueColor: semantic.calmingTeal,
                  ),
                ),
                Container(
                  width: 1,
                  height: 28,
                  color: colors.outlineVariant,
                ),
                Expanded(
                  child: _HeroMetric(
                    label: 'Nhắc tiếp theo',
                    value: nextDueShort,
                    valueColor: switch (overallStatus) {
                      HealthStatus.safe => semantic.safeOnSurface,
                      HealthStatus.warning => semantic.warningOnSurface,
                      HealthStatus.urgent => semantic.urgentOnSurface,
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: PetCareSpacing.gutterMd),

          // Full-width Microchip ID bar (zero truncation on 390px)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: semantic.tealTint,
              borderRadius: PetCareRadii.mdBorder,
            ),
            child: Row(
              children: [
                Icon(
                  Icons.memory_rounded,
                  size: 16,
                  color: semantic.calmingTeal,
                ),
                const SizedBox(width: 8),
                Text(
                  'Microchip',
                  style: PetCareTypography.labelSm.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    pet.microchipId,
                    style: PetCareTypography.monoSm.copyWith(
                      color: colors.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.right,
                  ),
                ),
                const SizedBox(width: 4),
                InkWell(
                  borderRadius: PetCareRadii.fullBorder,
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: pet.microchipId));
                    ScaffoldMessenger.of(context)
                      ..clearSnackBars()
                      ..showSnackBar(
                        SnackBar(
                          content: Text(
                            'Đã sao chép mã microchip ${pet.microchipId}',
                          ),
                        ),
                      );
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(
                      Icons.copy_rounded,
                      size: 15,
                      color: colors.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroMetric extends StatelessWidget {
  const _HeroMetric({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: PetCareTypography.bodySm.copyWith(
            fontSize: 11.5,
            color: context.colors.onSurfaceVariant,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: PetCareTypography.labelLg.copyWith(color: valueColor),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

class _QuickUtilityCard extends StatelessWidget {
  const _QuickUtilityCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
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
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: PetCareRadii.lgBorder,
            border: Border.all(
              color: colors.outlineVariant.withValues(alpha: 0.6),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: PetCareRadii.mdBorder,
                ),
                alignment: Alignment.center,
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: PetCareTypography.labelLg.copyWith(
                        color: colors.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      subtitle,
                      style: PetCareTypography.bodySm.copyWith(
                        fontSize: 11,
                        color: colors.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
