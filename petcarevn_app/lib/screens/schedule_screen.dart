import 'package:material_ui/material_ui.dart';

import '../models/pet_models.dart';
import '../state/petcare_store.dart';
import '../theme/petcare_colors.dart';
import '../theme/petcare_tokens.dart';
import '../theme/petcare_typography.dart';
import '../widgets/pet_buttons.dart';
import '../widgets/pet_cards.dart';
import '../widgets/pet_illustrations.dart';
import '../widgets/pet_switcher.dart';
import '../widgets/pet_tabs.dart';
import '../widgets/reminder_card.dart';
import 'sheets/medical_record_detail_sheet.dart';

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({
    super.key,
    required this.store,
    required this.onOpenAddReminder,
    required this.onOpenAddPet,
    required this.onOpenOcrScan,
  });

  final PetCareStore store;
  final VoidCallback onOpenAddReminder;
  final VoidCallback onOpenAddPet;
  final VoidCallback onOpenOcrScan;

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  int _filterIndex = 0;

  static const _filters = [
    'Tất cả',
    'Vắc-xin',
    'Tẩy giun',
    'Đã hoàn thành',
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final semantic = context.semanticColors;
    final pet = widget.store.activePetOrNull;
    if (pet == null) {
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
            Text(
              'Lịch tiêm & nhắc lịch',
              style: PetCareTypography.headlineLg.copyWith(
                color: colors.onSurface,
              ),
            ),
            const SizedBox(height: PetCareSpacing.gutterLg),
            PetElevatedCard(
              radius: PetCareRadii.xl,
              child: Column(
                children: [
                  const PetIllustrationCard(
                    assetPath: PetCareAssets.groomingCare,
                    height: 164,
                  ),
                  const SizedBox(height: PetCareSpacing.gutterMd),
                  Text(
                    'Chưa có bé cưng để lập lịch tiêm',
                    style: PetCareTypography.titleMd.copyWith(
                      color: colors.onSurface,
                    ),
                  ),
                  const SizedBox(height: PetCareSpacing.gutterMd),
                  PetIconLabelButton(
                    icon: Icons.add_rounded,
                    label: 'Thêm bé cưng mới',
                    expanded: true,
                    onPressed: widget.onOpenAddPet,
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }
    final allReminders = widget.store.activePetReminders;
    final refDate = widget.store.now;

    final urgentCount = allReminders
        .where(
          (r) => !r.isCompleted && r.statusAt(refDate) == HealthStatus.urgent,
        )
        .length;
    final warningCount = allReminders
        .where(
          (r) => !r.isCompleted && r.statusAt(refDate) == HealthStatus.warning,
        )
        .length;
    final doneCount = allReminders.where((r) => r.isCompleted).length;

    final vaccinePendingCount = allReminders
        .where(
          (r) => !r.isCompleted && r.category == ReminderCategory.vaccine,
        )
        .length;
    final dewormPendingCount = allReminders
        .where(
          (r) => !r.isCompleted && r.category == ReminderCategory.deworming,
        )
        .length;

    final filtered = allReminders.where((r) {
      return switch (_filterIndex) {
        1 => !r.isCompleted && r.category == ReminderCategory.vaccine,
        2 => !r.isCompleted && r.category == ReminderCategory.deworming,
        3 => r.isCompleted,
        _ => true,
      };
    }).toList();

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
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Lịch tiêm & nhắc lịch',
                      style: PetCareTypography.headlineLg.copyWith(
                        color: colors.onSurface,
                      ),
                    ),
                    Text(
                      'Theo dõi định kỳ cho ${pet.name}',
                      style: PetCareTypography.bodySm.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              PetIconButton(
                icon: Icons.add_rounded,
                tooltip: 'Thêm lịch nhắc mới',
                backgroundColor: colors.primaryContainer,
                iconColor: colors.onPrimaryContainer,
                onPressed: widget.onOpenAddReminder,
              ),
            ],
          ),
          const SizedBox(height: PetCareSpacing.gutterMd),
          PetSwitcherBar(
            pets: widget.store.pets,
            activePetId: widget.store.activePetId,
            onSelectPet: widget.store.selectPet,
            onAddPet: widget.onOpenAddPet,
          ),
          const SizedBox(height: PetCareSpacing.gutterLg),

          // Interactive status summary trio
          Row(
            children: [
              Expanded(
                child: _StatusCounterCard(
                  count: urgentCount,
                  label: 'Quá hạn',
                  color: semantic.urgent,
                  surface: semantic.urgentSurface,
                  onSurface: semantic.urgentOnSurface,
                  onTap: () => setState(() => _filterIndex = 0),
                ),
              ),
              const SizedBox(width: PetCareSpacing.gutterSm),
              Expanded(
                child: _StatusCounterCard(
                  count: warningCount,
                  label: 'Sắp tới',
                  color: semantic.warning,
                  surface: semantic.warningSurface,
                  onSurface: semantic.warningOnSurface,
                  onTap: () => setState(() => _filterIndex = 0),
                ),
              ),
              const SizedBox(width: PetCareSpacing.gutterSm),
              Expanded(
                child: _StatusCounterCard(
                  count: doneCount,
                  label: 'Đã tiêm',
                  color: semantic.safe,
                  surface: semantic.safeSurface,
                  onSurface: semantic.safeOnSurface,
                  onTap: () => setState(() => _filterIndex = 3),
                ),
              ),
            ],
          ),
          const SizedBox(height: PetCareSpacing.gutterLg),

          // Horizontal pill tabs (`tabs-horizontal`) with counts
          PetHorizontalTabs(
            tabs: _filters,
            counts: [
              allReminders.length,
              vaccinePendingCount,
              dewormPendingCount,
              doneCount,
            ],
            selectedIndex: _filterIndex,
            onSelected: (index) => setState(() => _filterIndex = index),
          ),
          const SizedBox(height: PetCareSpacing.gutterLg),

          if (filtered.isEmpty)
            PetElevatedCard(
              child: Column(
                children: [
                  const PetIllustrationCard(
                    assetPath: PetCareAssets.groomingCare,
                    height: 148,
                  ),
                  const SizedBox(height: PetCareSpacing.gutterMd),
                  Text(
                    'Chưa có mục nào trong "${_filters[_filterIndex]}"',
                    style: PetCareTypography.titleMd.copyWith(
                      color: colors.onSurface,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Bạn có thể quét sổ tiêm giấy hoặc tạo nhắc lịch mới cho ${pet.name}.',
                    style: PetCareTypography.bodySm.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: PetCareSpacing.gutterMd),
                  Wrap(
                    spacing: PetCareSpacing.gutterSm,
                    runSpacing: PetCareSpacing.gutterSm,
                    alignment: WrapAlignment.center,
                    children: [
                      PetIconLabelButton(
                        icon: Icons.document_scanner_rounded,
                        label: 'Quét sổ tiêm',
                        compact: true,
                        onPressed: widget.onOpenOcrScan,
                      ),
                      PetOutlinedButton(
                        label: 'Thêm lịch',
                        onPressed: widget.onOpenAddReminder,
                      ),
                    ],
                  ),
                ],
              ),
            )
          else
            ...filtered.map(
              (reminder) => Padding(
                padding: const EdgeInsets.only(bottom: PetCareSpacing.gutterMd),
                child: ReminderCard(
                  reminder: reminder,
                  referenceDate: refDate,
                  onTap: () => showMedicalRecordDetailSheet(
                    context,
                    store: widget.store,
                    petId: reminder.petId,
                    recordId: reminder.id,
                  ),
                  onToggleDone: () {
                    final wasDone = reminder.isCompleted;
                    widget.store.toggleReminderCompleted(reminder.id);
                    ScaffoldMessenger.of(context)
                      ..clearSnackBars()
                      ..showSnackBar(
                        SnackBar(
                          duration: const Duration(seconds: 3),
                          content: Text(
                            wasDone
                                ? 'Đã chuyển "${reminder.title}" về danh sách sắp tới.'
                                : 'Đã đánh dấu hoàn thành "${reminder.title}".',
                          ),
                        ),
                      );
                  },
                ),
              ),
            ),
          if (filtered.isNotEmpty) ...[
            const SizedBox(height: PetCareSpacing.gutterSm),
            PetIllustratedBanner(
              assetPath: PetCareAssets.groomingCare,
              badgeText: 'CHĂM SÓC ĐỊNH KỲ',
              title: 'Chăm sóc & phòng bệnh đúng hẹn',
              subtitle:
                  'Thêm nhắc lịch tiêm phòng, tẩy giun và vệ sinh định kỳ cho ${pet.name}.',
              onTap: widget.onOpenAddReminder,
            ),
          ],
        ],
      ),
    );
  }
}

class _StatusCounterCard extends StatelessWidget {
  const _StatusCounterCard({
    required this.count,
    required this.label,
    required this.color,
    required this.surface,
    required this.onSurface,
    required this.onTap,
  });

  final int count;
  final String label;
  final Color color;
  final Color surface;
  final Color onSurface;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: surface,
      shape: RoundedRectangleBorder(
        borderRadius: PetCareRadii.lgBorder,
        side: BorderSide(color: color.withValues(alpha: 0.22)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
          child: Column(
            children: [
              Text(
                '$count',
                style: PetCareTypography.headlineLg.copyWith(color: onSurface),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: PetCareTypography.labelSm.copyWith(
                  color: onSurface.withValues(alpha: 0.85),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
