import 'package:material_ui/material_ui.dart';

import '../state/petcare_store.dart';
import '../theme/petcare_colors.dart';
import '../theme/petcare_tokens.dart';
import '../theme/petcare_typography.dart';
import '../utils/vn_formatters.dart';
import '../widgets/pet_buttons.dart';
import '../widgets/pet_cards.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.store,
    required this.onOpenAddPet,
  });

  final PetCareStore store;
  final VoidCallback onOpenAddPet;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final semantic = context.semanticColors;

    return SafeArea(
      bottom: false,
      child: ListView(
        key: const Key('settings_list'),
        padding: const EdgeInsets.fromLTRB(
          PetCareSpacing.pageMargin,
          PetCareSpacing.gutterLg,
          PetCareSpacing.pageMargin,
          PetCareSpacing.bottomNavClearance,
        ),
        children: [
          Text(
            'Cài đặt',
            style: PetCareTypography.headlineLg.copyWith(
              color: colors.onSurface,
            ),
          ),
          const SizedBox(height: PetCareSpacing.gutterMd),

          // Owner summary header card
          PetElevatedCard(
            radius: PetCareRadii.xl,
            child: Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: semantic.tealTint,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.person_rounded,
                    color: semantic.calmingTeal,
                    size: 26,
                  ),
                ),
                const SizedBox(width: PetCareSpacing.gutterMd),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Minh Anh',
                        style: PetCareTypography.titleMd.copyWith(
                          color: colors.onSurface,
                        ),
                      ),
                      Text(
                        '${store.pets.length} bé cưng • ${store.totalActionableAlerts} nhắc lịch cần chú ý',
                        style: PetCareTypography.bodySm.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: PetCareSpacing.section),

          // Family Pets Section
          _SectionTitle('Gia đình thú cưng (${store.pets.length})'),
          const SizedBox(height: PetCareSpacing.gutterSm),
          PetElevatedCard(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: [
                ...store.pets.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final pet = entry.value;
                  final isActive = pet.id == store.activePetId;
                  return Column(
                    children: [
                      ListTile(
                        onTap: () => store.selectPet(pet.id),
                        leading: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: pet.avatarBg,
                            borderRadius: PetCareRadii.mdBorder,
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            pet.species.icon,
                            color: pet.avatarAccent,
                          ),
                        ),
                        title: Text(
                          pet.name,
                          style: PetCareTypography.titleMd.copyWith(
                            color: colors.onSurface,
                          ),
                        ),
                        subtitle: Text(
                          '${pet.breed} • ${VnFormatters.weightKg(pet.latestWeightKg)}',
                          style: PetCareTypography.bodySm.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        trailing: isActive
                            ? Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: semantic.tealTint,
                                  borderRadius: PetCareRadii.fullBorder,
                                ),
                                child: Text(
                                  'Đang xem',
                                  style: PetCareTypography.labelSm.copyWith(
                                    color: colors.primary,
                                  ),
                                ),
                              )
                            : Icon(
                                Icons.chevron_right_rounded,
                                color: colors.outline,
                              ),
                      ),
                      if (idx < store.pets.length - 1) const Divider(),
                    ],
                  );
                }),
                const Divider(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                  child: PetIconLabelButton(
                    icon: Icons.add_rounded,
                    label: 'Thêm bé cưng mới',
                    tonal: true,
                    expanded: true,
                    compact: true,
                    onPressed: onOpenAddPet,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: PetCareSpacing.section),

          // Reminder Notification Preferences
          const _SectionTitle('Thông báo nhắc lịch'),
          const SizedBox(height: PetCareSpacing.gutterSm),
          PetElevatedCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                SwitchListTile(
                  value: store.remind7DaysBefore,
                  onChanged: store.setRemind7DaysBefore,
                  activeTrackColor: semantic.calmingTeal,
                  title: Text(
                    'Nhắc trước 7 ngày',
                    style: PetCareTypography.bodyMd.copyWith(
                      color: colors.onSurface,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  subtitle: Text(
                    'Chuẩn bị lịch hẹn với phòng khám thú y',
                    style: PetCareTypography.bodySm.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
                const Divider(),
                SwitchListTile(
                  value: store.remind3DaysBefore,
                  onChanged: store.setRemind3DaysBefore,
                  activeTrackColor: semantic.calmingTeal,
                  title: Text(
                    'Nhắc trước 3 ngày & đúng ngày tiêm',
                    style: PetCareTypography.bodyMd.copyWith(
                      color: colors.onSurface,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  subtitle: Text(
                    'Thông báo ưu tiên để không bỏ lỡ mũi nhắc',
                    style: PetCareTypography.bodySm.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
                const Divider(),
                SwitchListTile(
                  value: store.remindDewormingQuarterly,
                  onChanged: store.setRemindDewormingQuarterly,
                  activeTrackColor: semantic.calmingTeal,
                  title: Text(
                    'Tự động lặp lịch tẩy giun (3 tháng)',
                    style: PetCareTypography.bodyMd.copyWith(
                      color: colors.onSurface,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  subtitle: Text(
                    'Tạo lịch kế tiếp ngay khi bạn đánh dấu hoàn thành',
                    style: PetCareTypography.bodySm.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: PetCareSpacing.section),

          // Appearance Mode (custom tactile selector matching Warm Medical UI)
          const _SectionTitle('Giao diện hiển thị'),
          const SizedBox(height: PetCareSpacing.gutterSm),
          PetElevatedCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Chế độ màu sắc',
                  style: PetCareTypography.titleMd.copyWith(
                    color: colors.onSurface,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Mặc định sử dụng giao diện sáng ấm áp, thân thiện.',
                  style: PetCareTypography.bodySm.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: PetCareSpacing.gutterMd),
                Row(
                  children: [
                    Expanded(
                      child: _ThemeOptionTile(
                        icon: Icons.light_mode_rounded,
                        label: 'Sáng',
                        selected: store.themeMode == ThemeMode.light,
                        onTap: () => store.setThemeMode(ThemeMode.light),
                      ),
                    ),
                    const SizedBox(width: PetCareSpacing.gutterSm),
                    Expanded(
                      child: _ThemeOptionTile(
                        icon: Icons.dark_mode_rounded,
                        label: 'Tối',
                        selected: store.themeMode == ThemeMode.dark,
                        onTap: () => store.setThemeMode(ThemeMode.dark),
                      ),
                    ),
                    const SizedBox(width: PetCareSpacing.gutterSm),
                    Expanded(
                      child: _ThemeOptionTile(
                        icon: Icons.brightness_auto_rounded,
                        label: 'Hệ thống',
                        selected: store.themeMode == ThemeMode.system,
                        onTap: () => store.setThemeMode(ThemeMode.system),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: PetCareSpacing.section),

          // Export Passport Summary (`card-interactive-2`)
          const _SectionTitle('Chia sẻ với bác sĩ thú y'),
          const SizedBox(height: PetCareSpacing.gutterSm),
          PetMetricRowCard(
            icon: Icons.qr_code_2_rounded,
            iconBg: semantic.tealTint,
            iconColor: semantic.calmingTeal,
            title: 'Xuất tóm tắt hộ chiếu ${store.activePet.name}',
            subtitle: 'Chia sẻ nhanh lịch sử tiêm phòng & dị ứng khi đi khám',
            onTap: () => _showPassportExportDialog(context),
          ),
          const SizedBox(height: PetCareSpacing.gutterLg),
          Center(
            child: Text(
              'PetCare VN • Hộ chiếu sức khỏe thú cưng v1.0',
              style: PetCareTypography.bodySm.copyWith(
                color: colors.outline,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showPassportExportDialog(BuildContext context) {
    final pet = store.activePet;
    final vaccines = store.activePetVaccines;
    showDialog<void>(
      context: context,
      builder: (context) {
        final colors = context.colors;
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: PetCareRadii.xlBorder),
          title: Text(
            'Tóm tắt hộ chiếu ${pet.name}',
            style: PetCareTypography.headlineMd.copyWith(
              color: colors.onSurface,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Số hộ chiếu: ${pet.passportNumber}',
                style: PetCareTypography.monoSm.copyWith(
                  color: colors.primary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Microchip: ${pet.microchipId}',
                style: PetCareTypography.monoSm.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const Divider(height: 20),
              Text(
                'Giống: ${pet.breed} (${pet.gender})\n'
                'Cân nặng: ${VnFormatters.weightKg(pet.latestWeightKg)}\n'
                'Dị ứng: ${pet.allergies}\n'
                'Số mũi tiêm đã lưu: ${vaccines.length}',
                style: PetCareTypography.bodyMd.copyWith(
                  color: colors.onSurface,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Đóng'),
            ),
          ],
        );
      },
    );
  }
}

class _ThemeOptionTile extends StatelessWidget {
  const _ThemeOptionTile({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final semantic = context.semanticColors;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: PetCareMotion.stateChange,
        curve: PetCareMotion.stateChangeCurve,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: selected ? semantic.tealTint : colors.surfaceContainerLow,
          borderRadius: PetCareRadii.mdBorder,
          border: Border.all(
            color: selected ? semantic.calmingTeal : colors.outlineVariant,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              size: 20,
              color: selected ? colors.primary : colors.onSurfaceVariant,
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: PetCareTypography.labelSm.copyWith(
                color: selected ? colors.primary : colors.onSurfaceVariant,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: PetCareTypography.labelLg.copyWith(
        color: context.colors.onSurfaceVariant,
      ),
    );
  }
}
