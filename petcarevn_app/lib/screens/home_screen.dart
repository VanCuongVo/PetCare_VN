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
import '../widgets/pet_switcher.dart';
import '../widgets/reminder_card.dart';
import '../widgets/weight_chart.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.store,
    this.ownerName = 'Minh Anh',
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
  Widget build(BuildContext context) {
    final colors = context.colors;
    final semantic = context.semanticColors;
    final pet = store.activePet;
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
          // Header greeting + date + notification badge
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${VnFormatters.greetingForHour(store.now.hour)}, $ownerName',
                      style: PetCareTypography.bodySm.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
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
              PetIconButton(
                icon: Icons.notifications_none_rounded,
                tooltip: 'Thông báo nhắc lịch',
                onPressed: onGoToSchedule,
                badge: alertCount > 0 ? PetBadgeNumeric(count: alertCount) : null,
              ),
            ],
          ),
          const SizedBox(height: PetCareSpacing.gutterLg),

          // Pet switcher pills
          PetSwitcherBar(
            pets: store.pets,
            activePetId: store.activePetId,
            onSelectPet: store.selectPet,
            onAddPet: onOpenAddPet,
          ),
          const SizedBox(height: PetCareSpacing.gutterLg),

          // Warm Medical Pet Passport Hero Card (390px-safe, zero overflow)
          _PetHealthHeroCard(
            pet: pet,
            referenceDate: store.now,
            overallStatus: overallStatus,
            pendingCount: pendingReminders.length,
            vaccineCount: vaccines.length,
            nextReminder: pendingReminders.isEmpty ? null : pendingReminders.first,
            onViewPassport: onGoToPassport,
          ),
          const SizedBox(height: PetCareSpacing.gutterMd),

          // Warm Amber Care Streak Banner (Duolingo-inspired encouragement)
          _CareStreakBanner(
            petName: pet.name,
            streakDays: pet.careStreakDays,
            onLogWeight: onOpenAddWeight,
          ),
          const SizedBox(height: PetCareSpacing.section),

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
                onPressed: onGoToSchedule,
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
                  onTap: onOpenOcrScan,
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
                  onTap: onOpenAddWeight,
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
                  onTap: onOpenAddReminder,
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
                  onTap: onGoToPassport,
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
      ),
    );
  }

  void _completeWithUndo(BuildContext context, CareReminder reminder) {
    store.toggleReminderCompleted(reminder.id);
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text('Đã ghi nhận hoàn thành "${reminder.title}".'),
          action: SnackBarAction(
            label: 'Hoàn tác',
            onPressed: () => store.toggleReminderCompleted(reminder.id),
          ),
        ),
      );
  }
}

class _PetHealthHeroCard extends StatelessWidget {
  const _PetHealthHeroCard({
    required this.pet,
    required this.referenceDate,
    required this.overallStatus,
    required this.pendingCount,
    required this.vaccineCount,
    required this.nextReminder,
    required this.onViewPassport,
  });

  final PetProfile pet;
  final DateTime referenceDate;
  final HealthStatus overallStatus;
  final int pendingCount;
  final int vaccineCount;
  final CareReminder? nextReminder;
  final VoidCallback onViewPassport;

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
                alignment: Alignment.center,
                child: Icon(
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
                      VnFormatters.petAge(pet.birthDate, referenceDate),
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

class _CareStreakBanner extends StatelessWidget {
  const _CareStreakBanner({
    required this.petName,
    required this.streakDays,
    required this.onLogWeight,
  });

  final String petName;
  final int streakDays;
  final VoidCallback onLogWeight;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    const days = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: semantic.warningSurface,
        borderRadius: PetCareRadii.lgBorder,
        border: Border.all(color: semantic.warmAmber.withValues(alpha: 0.28)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: semantic.warmAmber.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.local_fire_department_rounded,
                  color: semantic.warmAmber,
                  size: 21,
                ),
              ),
              const SizedBox(width: PetCareSpacing.gutterMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Chuỗi chăm sóc $streakDays ngày',
                      style: PetCareTypography.labelLg.copyWith(
                        color: semantic.warningOnSurface,
                      ),
                    ),
                    Text(
                      'Bạn đang theo dõi sức khỏe $petName rất đều đặn.',
                      style: PetCareTypography.bodySm.copyWith(
                        color: semantic.warningOnSurface.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: onLogWeight,
                style: TextButton.styleFrom(
                  foregroundColor: semantic.warningOnSurface,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  textStyle: PetCareTypography.labelSm,
                ),
                child: const Text('Ghi nhanh'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(days.length, (i) {
              final completed = i < 6;
              return Column(
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: completed
                          ? semantic.warmAmber
                          : semantic.warmAmber.withValues(alpha: 0.16),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      completed ? Icons.check_rounded : Icons.circle_outlined,
                      size: completed ? 15 : 12,
                      color: completed
                          ? Colors.white
                          : semantic.warningOnSurface.withValues(alpha: 0.5),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    days[i],
                    style: PetCareTypography.labelSm.copyWith(
                      fontSize: 10.5,
                      color: semantic.warningOnSurface.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }
}
