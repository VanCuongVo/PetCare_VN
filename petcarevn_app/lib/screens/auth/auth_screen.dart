import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:material_ui/material_ui.dart';

import '../../state/auth_store.dart';
import '../../theme/petcare_colors.dart';
import '../../theme/petcare_tokens.dart';
import '../../theme/petcare_typography.dart';
import '../../widgets/pet_buttons.dart';
import '../../widgets/pet_cards.dart';
import '../../widgets/pet_tabs.dart';
import 'forgot_password_sheet.dart';
import 'server_config_sheet.dart';

/// Warm Medical Pet Passport authentication screen connected to `PetCareVN_BE`.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.authStore});

  final AuthStore authStore;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  int _modeIndex = 0; // 0: Đăng nhập, 1: Đăng ký
  bool _obscurePassword = true;
  bool _googleLoginInProgress = false;
  static Future<void>? _googleInitialization;

  // Login controllers
  final TextEditingController _loginEmailCtrl = TextEditingController();
  final TextEditingController _loginPasswordCtrl = TextEditingController();

  // Register controllers
  final TextEditingController _regNameCtrl = TextEditingController();
  final TextEditingController _regEmailCtrl = TextEditingController();
  final TextEditingController _regPhoneCtrl = TextEditingController();
  final TextEditingController _regPasswordCtrl = TextEditingController();
  final TextEditingController _regConfirmCtrl = TextEditingController();

  @override
  void dispose() {
    _loginEmailCtrl.dispose();
    _loginPasswordCtrl.dispose();
    _regNameCtrl.dispose();
    _regEmailCtrl.dispose();
    _regPhoneCtrl.dispose();
    _regPasswordCtrl.dispose();
    _regConfirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (_googleLoginInProgress) return;
    final ok = await widget.authStore.login(
      email: _loginEmailCtrl.text,
      password: _loginPasswordCtrl.text,
    );
    if (!mounted || !ok) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Chào mừng ${widget.authStore.displayName} quay lại PetCare VN!',
          ),
        ),
      );
  }

  Future<void> _handleRegister() async {
    if (_googleLoginInProgress) return;
    final msg = await widget.authStore.register(
      fullName: _regNameCtrl.text,
      email: _regEmailCtrl.text,
      phoneNumber: _regPhoneCtrl.text,
      password: _regPasswordCtrl.text,
      confirmPassword: _regConfirmCtrl.text,
    );
    if (!mounted || msg == null) return;
    setState(() {
      _loginEmailCtrl.text = _regEmailCtrl.text.trim();
      _loginPasswordCtrl.clear();
      _modeIndex = 0;
    });
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _openForgotPassword() async {
    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (_) => ForgotPasswordSheet(
        authStore: widget.authStore,
        initialEmail: _loginEmailCtrl.text.trim(),
      ),
    );
    if (result != null && mounted) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(result)));
    }
  }

  Future<void> _handleGoogleLogin() async {
    if (_googleLoginInProgress || widget.authStore.isLoading) return;

    setState(() => _googleLoginInProgress = true);
    final authStore = widget.authStore;

    try {
      if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
        throw UnsupportedError(
          'Phiên bản này hỗ trợ đăng nhập Google trên Android.',
        );
      }

      if (Firebase.apps.isEmpty) await Firebase.initializeApp();
      final google = GoogleSignIn.instance;
      await (_googleInitialization ??= google.initialize());
      if (!mounted) return;

      final account = await google.authenticate();
      final googleIdToken = account.authentication.idToken;
      if (googleIdToken == null) {
        throw StateError('Google không trả về mã xác thực.');
      }

      final firebase = firebase_auth.FirebaseAuth.instance;
      final session = await firebase.signInWithCredential(
        firebase_auth.GoogleAuthProvider.credential(idToken: googleIdToken),
      );
      String? firebaseIdToken;
      try {
        firebaseIdToken = await session.user?.getIdToken();
      } finally {
        await firebase.signOut();
      }

      if (firebaseIdToken == null) {
        throw StateError('Firebase không trả về mã xác thực.');
      }
      if (mounted) await authStore.loginWithGoogle(idToken: firebaseIdToken);
    } on GoogleSignInException catch (error) {
      if (error.code != GoogleSignInExceptionCode.canceled) {
        _showGoogleLoginError(
          'Không thể đăng nhập Google (${error.code.name}).',
        );
      }
    } on FirebaseException catch (error) {
      _showGoogleLoginError('Không thể xác thực với Firebase (${error.code}).');
    } on UnsupportedError catch (error) {
      _showGoogleLoginError(
        error.message ?? 'Thiết bị chưa hỗ trợ đăng nhập Google.',
      );
    } catch (_) {
      _showGoogleLoginError('Không thể đăng nhập Google. Vui lòng thử lại.');
    } finally {
      if (mounted) setState(() => _googleLoginInProgress = false);
    }
  }

  void _showGoogleLoginError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openServerConfig() async {
    final updated = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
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
    final semantic = context.semanticColors;

    return ListenableBuilder(
      listenable: widget.authStore,
      builder: (context, _) {
        final store = widget.authStore;

        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: PetCareSpacing.maxMobileWidth,
                ),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    PetCareSpacing.pageMargin,
                    PetCareSpacing.gutterLg,
                    PetCareSpacing.pageMargin,
                    PetCareSpacing.gutterXl,
                  ),
                  children: [
                    // Top API server pill
                    Align(
                      alignment: Alignment.centerRight,
                      child: InkWell(
                        onTap: _openServerConfig,
                        borderRadius: PetCareRadii.fullBorder,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: colors.surface,
                            borderRadius: PetCareRadii.fullBorder,
                            border: Border.all(color: colors.outlineVariant),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.dns_outlined,
                                size: 14,
                                color: semantic.calmingTeal,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                store.baseUrl
                                    .replaceFirst('http://', '')
                                    .replaceFirst('https://', ''),
                                style: PetCareTypography.monoSm.copyWith(
                                  fontSize: 11,
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: PetCareSpacing.gutterLg),

                    // Brand emblem & welcome copy
                    Row(
                      children: [
                        Container(
                          width: 54,
                          height: 54,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [semantic.calmingTeal, colors.primary],
                            ),
                            borderRadius: PetCareRadii.lgBorder,
                            boxShadow: PetCareShadows.ocrFab,
                          ),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.pets_rounded,
                            color: Colors.white,
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: PetCareSpacing.gutterMd),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'PetCare VN',
                                style: PetCareTypography.headlineLg.copyWith(
                                  color: colors.onSurface,
                                ),
                              ),
                              Text(
                                'Hộ chiếu sức khỏe & nhắc lịch tiêm cho bé cưng',
                                style: PetCareTypography.bodySm.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: PetCareSpacing.section),

                    // Mode switcher (`tabs-with-icon`)
                    PetIconTabs(
                      selectedIndex: _modeIndex,
                      onSelected: (idx) {
                        store.clearErrors();
                        setState(() => _modeIndex = idx);
                      },
                      items: const [
                        PetIconTabItem(
                          label: 'Đăng nhập',
                          icon: Icons.login_rounded,
                        ),
                        PetIconTabItem(
                          label: 'Đăng ký',
                          icon: Icons.person_add_alt_1_rounded,
                        ),
                      ],
                    ),
                    const SizedBox(height: PetCareSpacing.gutterLg),

                    // Main Auth Card
                    PetElevatedCard(
                      radius: PetCareRadii.xl,
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (store.errorMessage != null) ...[
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: semantic.urgentSurface,
                                borderRadius: PetCareRadii.mdBorder,
                                border: Border.all(
                                  color: semantic.urgent.withValues(alpha: 0.3),
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    Icons.error_outline_rounded,
                                    size: 18,
                                    color: semantic.urgent,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      store.errorMessage!,
                                      style: PetCareTypography.bodySm.copyWith(
                                        color: semantic.urgentOnSurface,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: PetCareSpacing.gutterMd),
                          ],

                          if (_modeIndex == 0)
                            _buildLoginForm(context, store)
                          else
                            _buildRegisterForm(context, store),
                        ],
                      ),
                    ),
                    const SizedBox(height: PetCareSpacing.gutterLg),

                    // Quick guest preview button
                    Center(
                      child: TextButton.icon(
                        onPressed: store.isLoading
                            ? null
                            : store.continueAsGuest,
                        icon: const Icon(Icons.explore_outlined, size: 18),
                        label: const Text('Dùng thử nhanh không cần đăng nhập'),
                        style: TextButton.styleFrom(
                          foregroundColor: colors.onSurfaceVariant,
                          textStyle: PetCareTypography.labelSm,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildLoginForm(BuildContext context, AuthStore store) {
    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Chào mừng trở lại',
          style: PetCareTypography.headlineMd.copyWith(color: colors.onSurface),
        ),
        const SizedBox(height: 4),
        Text(
          'Đăng nhập để đồng bộ sổ tiêm và lịch nhắc của bé cưng.',
          style: PetCareTypography.bodySm.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: PetCareSpacing.gutterLg),
        TextField(
          key: const Key('login_email_field'),
          controller: _loginEmailCtrl,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: 'Email',
            hintText: 'ban@example.com',
            prefixIcon: const Icon(Icons.mail_outline_rounded, size: 20),
            errorText: store.fieldError('email'),
          ),
        ),
        const SizedBox(height: PetCareSpacing.gutterMd),
        TextField(
          key: const Key('login_password_field'),
          controller: _loginPasswordCtrl,
          obscureText: _obscurePassword,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => store.isLoading ? null : _handleLogin(),
          decoration: InputDecoration(
            labelText: 'Mật khẩu',
            prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
            errorText: store.fieldError('password'),
            suffixIcon: IconButton(
              onPressed: () =>
                  setState(() => _obscurePassword = !_obscurePassword),
              icon: Icon(
                _obscurePassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
              ),
            ),
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: store.isLoading ? null : _openForgotPassword,
            style: TextButton.styleFrom(
              foregroundColor: colors.primary,
              textStyle: PetCareTypography.labelSm,
            ),
            child: const Text('Quên mật khẩu?'),
          ),
        ),
        const SizedBox(height: PetCareSpacing.gutterSm),
        PetPrimaryButton(
          label: store.isLoading ? 'Đang đăng nhập...' : 'Đăng nhập',
          expanded: true,
          onPressed: store.isLoading ? null : _handleLogin,
        ),
        const SizedBox(height: PetCareSpacing.gutterMd),
        Row(
          children: [
            const Expanded(child: Divider()),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                'hoặc',
                style: PetCareTypography.bodySm.copyWith(color: colors.outline),
              ),
            ),
            const Expanded(child: Divider()),
          ],
        ),
        const SizedBox(height: PetCareSpacing.gutterMd),
        PetOutlinedButton(
          icon: Icons.g_mobiledata_rounded,
          label: _googleLoginInProgress
              ? 'Đang kết nối Google...'
              : 'Tiếp tục với Google',
          expanded: true,
          onPressed: store.isLoading || _googleLoginInProgress
              ? null
              : _handleGoogleLogin,
        ),
      ],
    );
  }

  Widget _buildRegisterForm(BuildContext context, AuthStore store) {
    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Tạo tài khoản mới',
          style: PetCareTypography.headlineMd.copyWith(color: colors.onSurface),
        ),
        const SizedBox(height: 4),
        Text(
          'Bắt đầu lưu trữ hộ chiếu y tế thú cưng an toàn trên PetCare VN.',
          style: PetCareTypography.bodySm.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: PetCareSpacing.gutterLg),
        TextField(
          key: const Key('reg_fullname_field'),
          controller: _regNameCtrl,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: 'Họ và tên',
            hintText: 'Nguyễn Minh Anh',
            prefixIcon: const Icon(Icons.person_outline_rounded, size: 20),
            errorText: store.fieldError('fullName'),
          ),
        ),
        const SizedBox(height: PetCareSpacing.gutterMd),
        TextField(
          key: const Key('reg_email_field'),
          controller: _regEmailCtrl,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: 'Email',
            hintText: 'ban@example.com',
            prefixIcon: const Icon(Icons.mail_outline_rounded, size: 20),
            errorText: store.fieldError('email'),
          ),
        ),
        const SizedBox(height: PetCareSpacing.gutterMd),
        TextField(
          key: const Key('reg_phone_field'),
          controller: _regPhoneCtrl,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: 'Số điện thoại (không bắt buộc)',
            hintText: '0901234567',
            prefixIcon: const Icon(Icons.phone_outlined, size: 20),
            errorText: store.fieldError('phoneNumber'),
          ),
        ),
        const SizedBox(height: PetCareSpacing.gutterMd),
        TextField(
          key: const Key('reg_password_field'),
          controller: _regPasswordCtrl,
          obscureText: _obscurePassword,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: 'Mật khẩu (tối thiểu 6 ký tự)',
            prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
            errorText: store.fieldError('password'),
            suffixIcon: IconButton(
              onPressed: () =>
                  setState(() => _obscurePassword = !_obscurePassword),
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
          key: const Key('reg_confirm_field'),
          controller: _regConfirmCtrl,
          obscureText: _obscurePassword,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => store.isLoading ? null : _handleRegister(),
          decoration: InputDecoration(
            labelText: 'Xác nhận mật khẩu',
            prefixIcon: const Icon(Icons.lock_reset_rounded, size: 20),
            errorText: store.fieldError('confirmPassword'),
          ),
        ),
        const SizedBox(height: PetCareSpacing.gutterLg),
        PetPrimaryButton(
          label: store.isLoading ? 'Đang tạo tài khoản...' : 'Đăng ký ngay',
          expanded: true,
          onPressed: store.isLoading ? null : _handleRegister,
        ),
      ],
    );
  }
}
