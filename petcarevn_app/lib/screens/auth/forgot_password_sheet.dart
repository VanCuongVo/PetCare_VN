import 'package:material_ui/material_ui.dart';

import '../../state/auth_store.dart';
import '../../theme/petcare_colors.dart';
import '../../theme/petcare_tokens.dart';
import '../../theme/petcare_typography.dart';
import '../../widgets/pet_buttons.dart';

/// 3-step password recovery sheet calling:
/// 1) `POST /api/auth/forgot-password`
/// 2) `POST /api/auth/verify-otp`
/// 3) `POST /api/auth/reset-password`
class ForgotPasswordSheet extends StatefulWidget {
  const ForgotPasswordSheet({
    super.key,
    required this.authStore,
    this.initialEmail = '',
  });

  final AuthStore authStore;
  final String initialEmail;

  @override
  State<ForgotPasswordSheet> createState() => _ForgotPasswordSheetState();
}

class _ForgotPasswordSheetState extends State<ForgotPasswordSheet> {
  int _step = 0; // 0: Email, 1: OTP, 2: New password
  late final TextEditingController _emailCtrl;
  final TextEditingController _otpCtrl = TextEditingController();
  final TextEditingController _newPasswordCtrl = TextEditingController();
  final TextEditingController _confirmCtrl = TextEditingController();
  bool _obscurePassword = true;
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    _emailCtrl = TextEditingController(text: widget.initialEmail);
    widget.authStore.clearErrors();
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _otpCtrl.dispose();
    _newPasswordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    final msg = await widget.authStore.forgotPassword(email: _emailCtrl.text);
    if (!mounted) return;
    if (msg != null) {
      setState(() {
        _statusMessage = msg;
        _step = 1;
      });
    }
  }

  Future<void> _verifyOtp() async {
    final msg = await widget.authStore.verifyOtp(
      email: _emailCtrl.text,
      otp: _otpCtrl.text,
    );
    if (!mounted) return;
    if (msg != null) {
      setState(() {
        _statusMessage = msg;
        _step = 2;
      });
    }
  }

  Future<void> _resetPassword() async {
    final msg = await widget.authStore.resetPassword(
      email: _emailCtrl.text,
      otp: _otpCtrl.text,
      newPassword: _newPasswordCtrl.text,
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
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Quên mật khẩu',
                            style: PetCareTypography.headlineMd.copyWith(
                              color: colors.onSurface,
                            ),
                          ),
                          Text(
                            switch (_step) {
                              0 => 'Bước 1/3 • Nhập email nhận mã OTP',
                              1 => 'Bước 2/3 • Xác thực mã OTP 6 chữ số',
                              _ => 'Bước 3/3 • Tạo mật khẩu mới',
                            },
                            style: PetCareTypography.bodySm.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: PetCareSpacing.gutterMd),

                if (_statusMessage != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: semantic.safeSurface,
                      borderRadius: PetCareRadii.mdBorder,
                    ),
                    child: Text(
                      _statusMessage!,
                      style: PetCareTypography.bodySm.copyWith(
                        color: semantic.safeOnSurface,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(height: PetCareSpacing.gutterMd),
                ],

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
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(height: PetCareSpacing.gutterMd),
                ],

                if (_step == 0) ...[
                  TextField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      labelText: 'Email tài khoản',
                      hintText: 'ban@example.com',
                      errorText: store.fieldError('email'),
                    ),
                  ),
                  const SizedBox(height: PetCareSpacing.gutterLg),
                  PetPrimaryButton(
                    label: store.isLoading ? 'Đang gửi OTP...' : 'Gửi mã OTP',
                    expanded: true,
                    onPressed: store.isLoading ? null : _sendOtp,
                  ),
                ] else if (_step == 1) ...[
                  TextField(
                    controller: _otpCtrl,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    style: PetCareTypography.monoSm.copyWith(
                      fontSize: 18,
                      letterSpacing: 6,
                      color: colors.onSurface,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Mã OTP (6 chữ số)',
                      hintText: '123456',
                      counterText: '',
                      errorText: store.fieldError('otp'),
                    ),
                  ),
                  const SizedBox(height: PetCareSpacing.gutterLg),
                  Row(
                    children: [
                      Expanded(
                        child: PetOutlinedButton(
                          label: 'Gửi lại',
                          onPressed: store.isLoading ? null : _sendOtp,
                        ),
                      ),
                      const SizedBox(width: PetCareSpacing.gutterMd),
                      Expanded(
                        flex: 2,
                        child: PetPrimaryButton(
                          label: store.isLoading
                              ? 'Đang xác thực...'
                              : 'Xác thực OTP',
                          onPressed: store.isLoading ? null : _verifyOtp,
                        ),
                      ),
                    ],
                  ),
                ] else ...[
                  TextField(
                    controller: _newPasswordCtrl,
                    obscureText: _obscurePassword,
                    decoration: InputDecoration(
                      labelText: 'Mật khẩu mới (tối thiểu 6 ký tự)',
                      errorText: store.fieldError('newPassword'),
                      suffixIcon: IconButton(
                        onPressed: () => setState(
                          () => _obscurePassword = !_obscurePassword,
                        ),
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: PetCareSpacing.gutterMd),
                  TextField(
                    controller: _confirmCtrl,
                    obscureText: _obscurePassword,
                    decoration: InputDecoration(
                      labelText: 'Xác nhận mật khẩu mới',
                      errorText: store.fieldError('confirmNewPassword'),
                    ),
                  ),
                  const SizedBox(height: PetCareSpacing.gutterLg),
                  PetPrimaryButton(
                    label: store.isLoading
                        ? 'Đang cập nhật...'
                        : 'Đặt lại mật khẩu',
                    expanded: true,
                    onPressed: store.isLoading ? null : _resetPassword,
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
