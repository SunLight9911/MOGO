import 'package:flutter/material.dart';

import '../../../app/navigation/mogo_router.dart';
import '../../../core/api/mogo_api_limits.dart';
import '../../../core/api/mogo_auth_scope.dart';
import '../../../core/constants/mogo_copy.dart';
import '../../../core/state/mogo_store.dart';
import '../../../core/theme/colors/mogo_palette.dart';
import '../../../core/theme/spacing/mogo_spacing.dart';
import '../../../core/theme/typography/mogo_typography.dart';
import '../../../shared/widgets/buttons/mogo_button.dart';
import '../../../shared/widgets/chrome/mogo_chrome.dart';
import '../../../shared/widgets/inputs/mogo_text_field.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _emailError;
  String? _passwordError;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _email.text.trim();
    final password = _password.text;
    setState(() {
      _emailError = mogoEmailWriteError(email);
      _passwordError = mogoLoginPasswordWriteError(password);
    });
    if (_emailError != null || _passwordError != null) {
      return;
    }
    final auth = MogoAuthScope.of(context);
    final ok = await auth.login(email: email, password: password);
    if (!mounted) {
      return;
    }
    if (!ok) {
      return;
    }
    await MogoSyncScope.maybeOf(context)?.syncAfterLogin();
    if (!mounted) {
      return;
    }
    await MogoStoreScope.read(context).reload();
    if (!mounted) {
      return;
    }
    MogoScope.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final auth = MogoAuthScope.of(context);
    final palette = MogoPalette.of(context);
    final pad = MogoSpacing.screenOf(context);
    return Scaffold(
      backgroundColor: palette.background,
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(pad, 8, pad, 24),
          children: [
            const MogoBackBar(title: MogoCopy.loginTitle),
            const SizedBox(height: 12),
            Text(
              MogoCopy.loginTitle,
              style: MogoTypography.h1.copyWith(color: palette.text),
            ),
            const SizedBox(height: 8),
            Text(
              'И-мэйл болон нууц үгээрээ нэвтэрнэ үү.',
              style: MogoTypography.body.copyWith(color: palette.textSecondary),
            ),
            const SizedBox(height: 20),
            MogoTextField(
              key: const Key('login-email'),
              controller: _email,
              label: MogoCopy.emailLabel,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              error: _emailError,
              maxLength: MogoApiLimits.emailMax,
            ),
            const SizedBox(height: 12),
            MogoTextField(
              key: const Key('login-password'),
              controller: _password,
              label: MogoCopy.passwordLabel,
              obscureText: true,
              textInputAction: TextInputAction.done,
              error: _passwordError,
              maxLength: MogoApiLimits.passwordMax,
              onSubmitted: (_) => _submit(),
            ),
            if (auth.message != null) ...[
              const SizedBox(height: 12),
              Text(
                auth.message!,
                key: const Key('login-error'),
                style: MogoTypography.caption.copyWith(color: palette.error),
              ),
            ],
            const SizedBox(height: 20),
            MogoPrimaryButton(
              key: const Key('login-submit'),
              label: MogoCopy.loginAction,
              expanded: true,
              isLoading: auth.busy,
              onPressed: auth.busy ? null : _submit,
            ),
            const SizedBox(height: 8),
            MogoTextButton(
              key: const Key('login-register'),
              label: '${MogoCopy.noAccount} ${MogoCopy.registerTitle}',
              expanded: true,
              onPressed: () {
                final router = MogoScope.of(context);
                router.pop();
                router.open(MogoPlace.register);
              },
            ),
          ],
        ),
      ),
    );
  }
}
