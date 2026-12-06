import 'package:material_ui/material_ui.dart';

import '../../state/auth_store.dart';
import '../../theme/petcare_colors.dart';
import '../../theme/petcare_tokens.dart';
import '../../theme/petcare_typography.dart';
import '../../widgets/pet_buttons.dart';

/// Modal sheet wired to `POST /api/auth/change-password`.
class ChangePasswordSheet extends StatefulWidget {
  const ChangePasswordSheet({super.key, required this.authStore});

  final AuthStore authStore;

  @override
  State<ChangePasswordSheet> createState() => _ChangePasswordSheetState();
}

class _ChangePasswordSheetState extends State<ChangePasswordSheet> {
  final TextEditingController _currentCtrl = TextEditingController();
  final TextEditingController _newCtrl = TextEditingController();
  final TextEditingController _confirmCtrl = TextEditingController();
  bool _obscure = true;

  @override
  void initState() {
    super.initState();
    widget.authStore.clearErrors();
  }

  @override
  void dispose() {
    _currentCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final msg = await widget.authStore.changePassword(
      currentPassword: _currentCtrl.text,
      newPassword: _newCtrl.text,
      confirmNewPassword: _confirmCtrl.text,
    );
    if (!mounted) return;
    if (msg != null) {
      Navigator.of(context).pop(msg);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final semantic = context.semanticColors;

    return ListenableBuilder(
      listenable: widget.authStore,
      builder: (context, _) {
        final store = widget.authStore;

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
                  'Đổi mật khẩu',
                  style: PetCareTypography.headlineMd.copyWith(
                    color: colors.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Cập nhật mật khẩu mới để bảo vệ hồ sơ thú cưng của bạn.',
                  style: PetCareTypography.bodySm.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: PetCareSpacing.gutterMd),
                if (store.errorMessage != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: semantic.urgentSurface,
                      borderRadius: PetCareRadii.mdBorder,
                    ),
                    child: Text(
                      store.errorMessage!,
                      style: PetCareTypography.bodySm.copyWith(
                        color: semantic.urgentOnSurface,
                      ),
                    ),
                  ),
                  const SizedBox(height: PetCareSpacing.gutterMd),
                ],
                TextField(
                  controller: _currentCtrl,
                  obscureText: _obscure,
                  decoration: InputDecoration(
                    labelText: 'Mật khẩu hiện tại',
                    errorText: store.fieldError('currentPassword'),
                    suffixIcon: IconButton(
                      onPressed: () => setState(() => _obscure = !_obscure),
                      icon: Icon(
                        _obscure
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: PetCareSpacing.gutterMd),
                TextField(
                  controller: _newCtrl,
                  obscureText: _obscure,
                  decoration: InputDecoration(
                    labelText: 'Mật khẩu mới (tối thiểu 6 ký tự)',
                    errorText: store.fieldError('newPassword'),
                  ),
                ),
                const SizedBox(height: PetCareSpacing.gutterMd),
                TextField(
                  controller: _confirmCtrl,
                  obscureText: _obscure,
                  decoration: InputDecoration(
                    labelText: 'Xác nhận mật khẩu mới',
                    errorText: store.fieldError('confirmNewPassword'),
                  ),
                ),
                const SizedBox(height: PetCareSpacing.gutterLg),
                PetPrimaryButton(
                  label: store.isLoading ? 'Đang lưu...' : 'Cập nhật mật khẩu',
                  expanded: true,
                  onPressed: store.isLoading ? null : _submit,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
