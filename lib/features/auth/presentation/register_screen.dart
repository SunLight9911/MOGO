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

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  String? _emailError;
  String? _passwordError;
  String? _nameError;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _email.text.trim();
    final password = _password.text;
    setState(() {
      _emailError = mogoEmailWriteError(email);
      _passwordError = mogoRegisterPasswordWriteError(password);
      _nameError = mogoDisplayNameWriteError(_name.text);
    });
    if (_emailError != null || _passwordError != null || _nameError != null) {
      return;
    }
    final auth = MogoAuthScope.of(context);
    final ok = await auth.register(
      email: email,
      password: password,
      displayName: _name.text,
    );
    if (!mounted || !ok) {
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
            const MogoBackBar(title: MogoCopy.registerTitle),
            const SizedBox(height: 12),
            Text(
              MogoCopy.registerTitle,
              style: MogoTypography.h1.copyWith(color: palette.text),
            ),
            const SizedBox(height: 8),
            Text(
              'Шинэ бүртгэл үүсгээд жагсаалтаа хадгалаарай.',
              style: MogoTypography.body.copyWith(color: palette.textSecondary),
            ),
            const SizedBox(height: 20),
            MogoTextField(
              key: const Key('register-name'),
              controller: _name,
              label: MogoCopy.displayNameLabel,
              textInputAction: TextInputAction.next,
              error: _nameError,
              maxLength: MogoApiLimits.displayNameMax,
            ),
            const SizedBox(height: 12),
            MogoTextField(
              key: const Key('register-email'),
              controller: _email,
              label: MogoCopy.emailLabel,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              error: _emailError,
              maxLength: MogoApiLimits.emailMax,
            ),
            const SizedBox(height: 12),
            MogoTextField(
              key: const Key('register-password'),
              controller: _password,
              label: MogoCopy.passwordLabel,
              obscureText: true,
              helper: MogoCopy.passwordTooShort,
              textInputAction: TextInputAction.done,
              error: _passwordError,
              maxLength: MogoApiLimits.passwordMax,
              onSubmitted: (_) => _submit(),
            ),
            if (auth.message != null) ...[
              const SizedBox(height: 12),
              Text(
                auth.message!,
                key: const Key('register-error'),
                style: MogoTypography.caption.copyWith(color: palette.error),
              ),
            ],
            const SizedBox(height: 20),
            MogoPrimaryButton(
              key: const Key('register-submit'),
              label: MogoCopy.registerAction,
              expanded: true,
              isLoading: auth.busy,
              onPressed: auth.busy ? null : _submit,
            ),
            const SizedBox(height: 8),
            MogoTextButton(
              key: const Key('register-login'),
              label: '${MogoCopy.hasAccount} ${MogoCopy.loginTitle}',
              expanded: true,
              onPressed: () {
                final router = MogoScope.of(context);
                router.pop();
                router.open(MogoPlace.login);
              },
            ),
          ],
        ),
      ),
    );
  }
}
