import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../../core/config/env_config.dart';
import '../../../../core/error/app_failure.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/extensions/context_extensions.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../providers/auth_providers.dart';

class LoginForm extends ConsumerStatefulWidget {
  const LoginForm({super.key});

  @override
  ConsumerState<LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends ConsumerState<LoginForm> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _googleLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _onSubmit() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    await ref.read(loginControllerProvider.notifier).submit(
          email: _emailController.text,
          password: _passwordController.text,
        );
  }

  Future<void> _onGoogleSignIn() async {
    if (_googleLoading) return;
    final env = ref.read(envConfigProvider);
    setState(() => _googleLoading = true);
    try {
      final googleSignIn = GoogleSignIn(
        scopes: const ['email', 'profile'],
        serverClientId:
            env.googleWebClientId.isEmpty ? null : env.googleWebClientId,
      );
      final account = await googleSignIn.signIn();
      if (account == null) return;
      final auth = await account.authentication;
      final idToken = auth.idToken;
      if (idToken == null || idToken.isEmpty) {
        if (mounted) {
          context.showSnackBar(
            'Không lấy được Google ID token. Hãy kiểm tra GOOGLE_WEB_CLIENT_ID và SHA-1 Android trên Google Cloud.',
            isError: true,
          );
        }
        return;
      }
      await ref.read(loginControllerProvider.notifier).submitGoogle(idToken);
    } on PlatformException catch (e) {
      final raw = '${e.code} ${e.message ?? ''}';
      if (raw.contains('12501') || e.code == 'sign_in_canceled') {
        return;
      }
      if (mounted) {
        final message = raw.contains('ApiException: 10') || raw.contains('10:')
            ? 'Ứng dụng Android chưa được khai báo SHA-1 trên Google Cloud Console (lỗi 10).'
            : raw.contains('ApiException: 7') || e.code == 'network_error'
                ? 'Lỗi kết nối mạng khi đăng nhập Google. Vui lòng thử lại.'
                : 'Đăng nhập Google thất bại (${e.code}). Vui lòng thử lại.';
        context.showSnackBar(message, isError: true);
      }
    } catch (_) {
      if (mounted) {
        context.showSnackBar(
          'Đăng nhập Google thất bại. Vui lòng thử lại.',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _googleLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<void>>(loginControllerProvider, (_, next) {
      next.whenOrNull(
        error: (error, _) {
          final message = error is AppFailure
              ? error.message
              : 'Đăng nhập thất bại. Vui lòng thử lại.';
          context.showSnackBar(message, isError: true);
        },
      );
    });

    final loginState = ref.watch(loginControllerProvider);
    final isLoading = loginState.isLoading || _googleLoading;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            controller: _emailController,
            label: 'Email',
            hintText: 'ban@inviteme.app',
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            validator: Validators.email,
            enabled: !isLoading,
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            controller: _passwordController,
            label: 'Mật khẩu',
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.done,
            validator: Validators.password,
            enabled: !isLoading,
            suffixIcon: IconButton(
              onPressed: () {
                setState(() => _obscurePassword = !_obscurePassword);
              },
              icon: Icon(
                _obscurePassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppButton(
            label: 'Đăng nhập',
            isLoading: isLoading,
            onPressed: _onSubmit,
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton.icon(
            onPressed: isLoading ? null : _onGoogleSignIn,
            icon: const Icon(Icons.g_mobiledata_rounded, size: 24),
            label: const Text('Đăng nhập bằng Google'),
          ),
        ],
      ),
    );
  }
}
