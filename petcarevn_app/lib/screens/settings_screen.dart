import 'package:material_ui/material_ui.dart';

import '../state/auth_store.dart';
import '../state/petcare_store.dart';
import '../theme/petcare_colors.dart';
import '../theme/petcare_tokens.dart';
import '../theme/petcare_typography.dart';
import '../utils/vn_formatters.dart';
import '../widgets/pet_buttons.dart';
import '../widgets/pet_cards.dart';
import '../widgets/pet_illustrations.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.store,
    required this.authStore,
    required this.onOpenAddPet,
    required this.onOpenChangePassword,
    required this.onOpenServerConfig,
    required this.onOpenShareProfile,
  });

  final PetCareStore store;
  final AuthStore authStore;
  final VoidCallback onOpenAddPet;
  final VoidCallback onOpenChangePassword;
  final VoidCallback onOpenServerConfig;
  final VoidCallback onOpenShareProfile;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final semantic = context.semanticColors;
    final user = authStore.currentUser;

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

          // Owner profile card connected to `GET /api/auth/me`
          PetElevatedCard(
            radius: PetCareRadii.xl,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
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
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  authStore.displayName,
                                  style: PetCareTypography.titleMd.copyWith(
                                    color: colors.onSurface,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (user != null) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: semantic.tealTint,
                                    borderRadius: PetCareRadii.fullBorder,
                                  ),
                                  child: Text(
                                    user.role,
                                    style: PetCareTypography.labelSm.copyWith(
                                      fontSize: 10.5,
                                      color: colors.primary,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            user?.email ?? '',
                            style: PetCareTypography.bodySm.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (user?.phoneNumber != null &&
                              user!.phoneNumber!.isNotEmpty)
                            Text(
                              user.phoneNumber!,
                              style: PetCareTypography.monoSm.copyWith(
                                fontSize: 11,
                                color: colors.outline,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (user != null)
                      IconButton(
                        tooltip: 'Đồng bộ hồ sơ từ máy chủ',
                        onPressed: authStore.isLoading
                            ? null
                            : () async {
                                final ok = await authStore.fetchProfile();
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context)
                                  ..clearSnackBars()
                                  ..showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        ok
                                            ? 'Đã cập nhật hồ sơ từ PetCareVN_BE.'
                                            : (authStore.errorMessage ??
                                                'Không thể đồng bộ hồ sơ.'),
                                      ),
                                    ),
                                  );
                              },
                        icon: Icon(
                          Icons.sync_rounded,
                          color: colors.primary,
                          size: 20,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: PetCareSpacing.section),

          // Account & Backend API section
          const _SectionTitle('Tài khoản & máy chủ API'),
          const SizedBox(height: PetCareSpacing.gutterSm),
          if (authStore.isAuthenticated) ...[
            PetMetricRowCard(
              icon: Icons.lock_reset_rounded,
              iconBg: semantic.tealTint,
              iconColor: semantic.calmingTeal,
              title: 'Đổi mật khẩu',
              subtitle: 'Cập nhật mật khẩu tài khoản PetCare VN',
              onTap: onOpenChangePassword,
            ),
            const SizedBox(height: PetCareSpacing.gutterSm),
          ],
          PetMetricRowCard(
            icon: Icons.dns_outlined,
            iconBg: colors.surfaceContainer,
            iconColor: colors.primary,
            title: 'Máy chủ PetCareVN_BE',
            subtitle: authStore.baseUrl,
            onTap: onOpenServerConfig,
          ),
          if (authStore.isAuthenticated) ...[
            const SizedBox(height: PetCareSpacing.gutterSm),
            PetMetricRowCard(
              icon: Icons.logout_rounded,
              iconBg: semantic.urgentSurface,
              iconColor: semantic.urgent,
              title: 'Đăng xuất',
              subtitle: 'Kết thúc phiên đăng nhập trên thiết bị này hoặc tất cả',
              onTap: () => _showLogoutDialog(context),
            ),
          ],
          const SizedBox(height: PetCareSpacing.section),

          // Family Pets Section
          _SectionTitle('Gia đình thú cưng (${store.pets.length})'),
          const SizedBox(height: PetCareSpacing.gutterSm),
          PetIllustratedBanner(
            assetPath: PetCareAssets.homeCare,
            badgeText: 'NGÔI NHÀ THÚ CƯNG',
            title: 'Quản lý cả gia đình bé cưng',
            subtitle:
                'Lưu trữ hồ sơ sức khỏe, cân nặng và sổ tiêm cho từng bé.',
            onTap: onOpenAddPet,
          ),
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
                const Divider(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (store.scheduledNotificationCount > 0) ...[
                        Text(
                          'Đang lên lịch ${store.scheduledNotificationCount} thông báo trên thiết bị',
                          style: PetCareTypography.bodySm.copyWith(
                            color: semantic.calmingTeal,
                            fontWeight: FontWeight.w600,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                      ],
                      PetIconLabelButton(
                        icon: Icons.notifications_active_outlined,
                        label: 'Gửi thông báo thử ngay',
                        tonal: true,
                        expanded: true,
                        compact: true,
                        onPressed: () async {
                          final ok = await store.sendTestNotification();
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context)
                            ..clearSnackBars()
                            ..showSnackBar(
                              SnackBar(
                                content: Text(
                                  ok
                                      ? 'Đã gửi thông báo thử! Kiểm tra thanh thông báo của máy.'
                                      : 'Thiết bị chưa cấp quyền hoặc không hỗ trợ thông báo cục bộ.',
                                ),
                              ),
                            );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: PetCareSpacing.section),

          // Appearance Mode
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

          // Export & Share Public Passport Summary (`card-interactive-2`)
          if (store.hasPets) ...[
            const _SectionTitle('Chia sẻ với bác sĩ thú y'),
            const SizedBox(height: PetCareSpacing.gutterSm),
            PetMetricRowCard(
              icon: Icons.qr_code_2_rounded,
              iconBg: semantic.tealTint,
              iconColor: semantic.calmingTeal,
              title: 'Chia sẻ hộ chiếu ${store.activePet.name}',
              subtitle: 'Bật link công khai & tùy chỉnh thông tin hiển thị',
              onTap: onOpenShareProfile,
            ),
            const SizedBox(height: PetCareSpacing.gutterLg),
          ],
          const Center(
            child: PetBrandLogoBadge(
              width: 88,
              height: 58,
              radius: PetCareRadii.lg,
            ),
          ),
          const SizedBox(height: PetCareSpacing.gutterSm),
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

  void _showLogoutDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final colors = dialogContext.colors;
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: PetCareRadii.xlBorder),
          title: Text(
            'Đăng xuất tài khoản',
            style: PetCareTypography.headlineMd.copyWith(
              color: colors.onSurface,
            ),
          ),
          content: Text(
            'Bạn muốn đăng xuất khỏi thiết bị này hay toàn bộ các thiết bị đang đăng nhập?',
            style: PetCareTypography.bodyMd.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Hủy'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                authStore.logout(logoutAllDevices: true);
              },
              child: const Text('Tất cả thiết bị'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                authStore.logout(logoutAllDevices: false);
              },
              child: const Text('Thiết bị này'),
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
