import 'package:material_ui/material_ui.dart';

import '../state/auth_store.dart';
import '../state/petcare_store.dart';
import '../theme/petcare_colors.dart';
import '../theme/petcare_tokens.dart';
import '../theme/petcare_typography.dart';
import '../widgets/pet_badges.dart';
import 'auth/change_password_sheet.dart';
import 'auth/server_config_sheet.dart';
import 'home_screen.dart';
import 'passport_screen.dart';
import 'schedule_screen.dart';
import 'settings_screen.dart';
import 'sheets/add_pet_sheet.dart';
import 'sheets/add_reminder_sheet.dart';
import 'sheets/add_visit_sheet.dart';
import 'sheets/add_weight_sheet.dart';
import 'sheets/ocr_scan_sheet.dart';
import 'sheets/share_profile_sheet.dart';

/// Root mobile-first shell with fixed 4-tab bottom bar and central floating OCR scan button.
class PetCareAppShell extends StatefulWidget {
  const PetCareAppShell({
    super.key,
    required this.store,
    required this.authStore,
  });

  final PetCareStore store;
  final AuthStore authStore;

  @override
  State<PetCareAppShell> createState() => _PetCareAppShellState();
}

class _PetCareAppShellState extends State<PetCareAppShell> {
  int _tabIndex = 0;

  static const _sheetAnimation = AnimationStyle(
    duration: PetCareMotion.surfaceEnter,
    reverseDuration: PetCareMotion.surfaceExit,
  );

  Future<void> _openOcrScan() async {
    if (!widget.store.hasPets) {
      _promptAddPetFirst();
      return;
    }
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      sheetAnimationStyle: _sheetAnimation,
      builder: (_) => OcrScanSheet(store: widget.store),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Đã lưu mũi tiêm mới và tạo lịch nhắc cho ${widget.store.activePet.name}.',
            ),
          ),
        );
    }
  }

  Future<void> _openAddWeight() async {
    if (!widget.store.hasPets) {
      _promptAddPetFirst();
      return;
    }
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      sheetAnimationStyle: _sheetAnimation,
      builder: (_) => AddWeightSheet(store: widget.store),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Đã cập nhật cân nặng cho ${widget.store.activePet.name}.',
            ),
          ),
        );
    }
  }

  Future<void> _openAddReminder() async {
    if (!widget.store.hasPets) {
      _promptAddPetFirst();
      return;
    }
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      sheetAnimationStyle: _sheetAnimation,
      builder: (_) => AddReminderSheet(store: widget.store),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(content: Text('Đã thêm lịch nhắc mới.')),
        );
    }
  }

  Future<void> _openAddPet() async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      sheetAnimationStyle: _sheetAnimation,
      builder: (_) => AddPetSheet(store: widget.store),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Chào mừng ${widget.store.activePet.name} đến với PetCare VN!',
            ),
          ),
        );
    }
  }

  Future<void> _openAddVisit() async {
    if (!widget.store.hasPets) {
      _promptAddPetFirst();
      return;
    }
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      sheetAnimationStyle: _sheetAnimation,
      builder: (_) => AddVisitSheet(store: widget.store),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(content: Text('Đã lưu ghi chú khám bệnh mới.')),
        );
    }
  }

  Future<void> _openShareProfile() async {
    if (!widget.store.hasPets) {
      _promptAddPetFirst();
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      sheetAnimationStyle: _sheetAnimation,
      builder: (_) => ShareProfileSheet(store: widget.store),
    );
  }

  void _promptAddPetFirst() {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        const SnackBar(
          content: Text('Hãy thêm bé cưng đầu tiên trước khi thực hiện thao tác này.'),
        ),
      );
    _openAddPet();
  }

  Future<void> _openChangePassword() async {
    final msg = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      sheetAnimationStyle: _sheetAnimation,
      builder: (_) => ChangePasswordSheet(authStore: widget.authStore),
    );
    if (msg != null && mounted) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  Future<void> _openServerConfig() async {
    final updated = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      sheetAnimationStyle: _sheetAnimation,
      builder: (_) => ServerConfigSheet(authStore: widget.authStore),
    );
    if (updated == true && mounted) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text('Đã cập nhật API: ${widget.authStore.baseUrl}'),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return ListenableBuilder(
      listenable: Listenable.merge([widget.store, widget.authStore]),
      builder: (context, _) {
        final alertCount = widget.store.totalActionableAlerts;

        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          body: Stack(
            children: [
              // Responsive mobile-first single-column container
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: PetCareSpacing.maxMobileWidth,
                  ),
                  child: IndexedStack(
                    index: _tabIndex,
                    children: [
                      HomeScreen(
                        store: widget.store,
                        ownerName: widget.authStore.displayName,
                        onOpenOcrScan: _openOcrScan,
                        onOpenAddWeight: _openAddWeight,
                        onOpenAddReminder: _openAddReminder,
                        onOpenAddPet: _openAddPet,
                        onGoToPassport: () => setState(() => _tabIndex = 1),
                        onGoToSchedule: () => setState(() => _tabIndex = 2),
                      ),
                      PassportScreen(
                        store: widget.store,
                        onOpenOcrScan: _openOcrScan,
                        onOpenAddWeight: _openAddWeight,
                        onOpenAddPet: _openAddPet,
                        onOpenAddVisit: _openAddVisit,
                        onOpenShareProfile: _openShareProfile,
                      ),
                      ScheduleScreen(
                        store: widget.store,
                        onOpenAddReminder: _openAddReminder,
                        onOpenAddPet: _openAddPet,
                        onOpenOcrScan: _openOcrScan,
                      ),
                      SettingsScreen(
                        store: widget.store,
                        authStore: widget.authStore,
                        onOpenAddPet: _openAddPet,
                        onOpenChangePassword: _openChangePassword,
                        onOpenServerConfig: _openServerConfig,
                        onOpenShareProfile: _openShareProfile,
                      ),
                    ],
                  ),
                ),
              ),

              // Fixed 4-tab bottom navigation bar + floating center OCR button
              Align(
                alignment: Alignment.bottomCenter,
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: colors.surface,
                    border: Border(
                      top: BorderSide(
                        color: colors.outlineVariant.withValues(alpha: 0.7),
                      ),
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x0D0F172A),
                        blurRadius: 16,
                        offset: Offset(0, -4),
                      ),
                    ],
                  ),
                  child: SafeArea(
                    top: false,
                    child: Center(
                      heightFactor: 1,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: PetCareSpacing.maxMobileWidth,
                        ),
                        child: _PetCareBottomDock(
                          currentIndex: _tabIndex,
                          scheduleAlertCount: alertCount,
                          onSelect: (index) =>
                              setState(() => _tabIndex = index),
                          onOpenOcrScan: _openOcrScan,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _PetCareBottomDock extends StatelessWidget {
  const _PetCareBottomDock({
    required this.currentIndex,
    required this.scheduleAlertCount,
    required this.onSelect,
    required this.onOpenOcrScan,
  });

  final int currentIndex;
  final int scheduleAlertCount;
  final ValueChanged<int> onSelect;
  final VoidCallback onOpenOcrScan;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final semantic = context.semanticColors;

    return SizedBox(
      height: 70,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              children: [
                Expanded(
                  child: _NavTabButton(
                    icon: Icons.home_outlined,
                    activeIcon: Icons.home_rounded,
                    label: 'Trang chủ',
                    selected: currentIndex == 0,
                    onTap: () => onSelect(0),
                  ),
                ),
                Expanded(
                  child: _NavTabButton(
                    icon: Icons.badge_outlined,
                    activeIcon: Icons.badge_rounded,
                    label: 'Hồ sơ',
                    selected: currentIndex == 1,
                    onTap: () => onSelect(1),
                  ),
                ),
                // Spacer slot with subtle caption under floating OCR button
                SizedBox(
                  width: 72,
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(
                        'Quét sổ',
                        style: PetCareTypography.labelSm.copyWith(
                          fontSize: 10.5,
                          color: colors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: _NavTabButton(
                    icon: Icons.vaccines_outlined,
                    activeIcon: Icons.vaccines_rounded,
                    label: 'Lịch tiêm',
                    selected: currentIndex == 2,
                    badgeCount: scheduleAlertCount,
                    onTap: () => onSelect(2),
                  ),
                ),
                Expanded(
                  child: _NavTabButton(
                    icon: Icons.settings_outlined,
                    activeIcon: Icons.settings_rounded,
                    label: 'Cài đặt',
                    selected: currentIndex == 3,
                    onTap: () => onSelect(3),
                  ),
                ),
              ],
            ),
          ),

          // Central floating OCR scan button with lifted teal shadow
          Positioned(
            top: -18,
            child: Semantics(
              label: 'Quét sổ tiêm',
              button: true,
              child: GestureDetector(
                onTap: onOpenOcrScan,
                child: Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        semantic.calmingTeal,
                        colors.primary,
                      ],
                    ),
                    shape: BoxShape.circle,
                    boxShadow: PetCareShadows.ocrFab,
                    border: Border.all(
                      color: colors.surface,
                      width: 3,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.document_scanner_rounded,
                    color: Colors.white,
                    size: 25,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavTabButton extends StatelessWidget {
  const _NavTabButton({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badgeCount = 0,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final semantic = context.semanticColors;
    final activeColor = colors.primary;
    final inactiveColor = colors.onSurfaceVariant;

    return InkWell(
      onTap: onTap,
      borderRadius: PetCareRadii.mdBorder,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                AnimatedContainer(
                  duration: PetCareMotion.stateChange,
                  curve: PetCareMotion.stateChangeCurve,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: selected ? semantic.tealTint : Colors.transparent,
                    borderRadius: PetCareRadii.fullBorder,
                  ),
                  child: Icon(
                    selected ? activeIcon : icon,
                    size: 22,
                    color: selected ? activeColor : inactiveColor,
                  ),
                ),
                if (badgeCount > 0)
                  const Positioned(
                    top: 1,
                    right: 6,
                    child: PetBadgeDot(size: 8),
                  ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: PetCareTypography.labelSm.copyWith(
                fontSize: 11,
                color: selected ? activeColor : inactiveColor,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
