import 'package:flutter/material.dart';
import 'package:spotter/src/core/localization/app_localizations.dart';
import 'package:spotter/src/features/auth/domain/auth_models.dart';
import 'package:spotter/src/features/auth/presentation/auth_controller.dart';

final class AuthScreen extends StatelessWidget {
  const AuthScreen({
    required this.controller,
    required this.configurationErrors,
    super.key,
  });

  final AuthController controller;
  final List<String> configurationErrors;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        if (controller.gateStatus == AuthGateStatus.initializing) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (controller.gateStatus == AuthGateStatus.configurationError) {
          return _AuthScaffold(
            title: strings.text('auth.config.title'),
            subtitle: strings.text('auth.config.body'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final error in configurationErrors)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(error),
                  ),
              ],
            ),
          );
        }
        return switch (controller.view) {
          AuthView.signUp => _SignUpForm(controller: controller),
          AuthView.verifyEmail => _VerifyEmailView(controller: controller),
          AuthView.forgotPassword => _ForgotPasswordForm(
            controller: controller,
          ),
          AuthView.resetPassword => _ResetPasswordForm(controller: controller),
          AuthView.done => _AuthenticatedView(controller: controller),
          AuthView.login => _LoginForm(controller: controller),
        };
      },
    );
  }
}

final class _AuthScaffold extends StatelessWidget {
  const _AuthScaffold({
    required this.title,
    required this.subtitle,
    required this.child,
    this.banner,
  });

  final String title;
  final String subtitle;
  final String? banner;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.of(context).text('app.title')),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Text(title, style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 8),
                Text(subtitle, style: Theme.of(context).textTheme.bodyLarge),
                if (banner != null) ...[
                  const SizedBox(height: 16),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: scheme.errorContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        banner!,
                        style: TextStyle(color: scheme.onErrorContainer),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                child,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

final class _LoginForm extends StatefulWidget {
  const _LoginForm({required this.controller});

  final AuthController controller;

  @override
  State<_LoginForm> createState() => _LoginFormState();
}

final class _LoginFormState extends State<_LoginForm> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _rememberMe = true;
  bool _obscure = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return _AuthScaffold(
      title: strings.text('auth.login.title'),
      subtitle: strings.text('auth.login.subtitle'),
      banner: widget.controller.bannerKey == null
          ? null
          : strings.text(widget.controller.bannerKey!),
      child: Column(
        children: [
          _EmailField(controller: _email),
          const SizedBox(height: 12),
          _PasswordField(
            controller: _password,
            obscure: _obscure,
            onToggleObscure: () => setState(() => _obscure = !_obscure),
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: _rememberMe,
            onChanged: (value) => setState(() => _rememberMe = value ?? false),
            title: Text(strings.text('auth.rememberMe')),
          ),
          _SubmitButton(
            key: const Key('login-submit'),
            isLoading: widget.controller.isLoading,
            label: strings.text('auth.login.action'),
            onPressed: () => widget.controller.signIn(
              email: _email.text,
              password: _password.text,
              rememberMe: _rememberMe,
            ),
          ),
          TextButton(
            onPressed: widget.controller.showForgotPassword,
            child: Text(strings.text('auth.forgot.link')),
          ),
          TextButton(
            onPressed: widget.controller.showSignUp,
            child: Text(strings.text('auth.toSignup')),
          ),
        ],
      ),
    );
  }
}

final class _SignUpForm extends StatefulWidget {
  const _SignUpForm({required this.controller});

  final AuthController controller;

  @override
  State<_SignUpForm> createState() => _SignUpFormState();
}

final class _SignUpFormState extends State<_SignUpForm> {
  final _fullName = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  bool _acceptedTerms = false;
  bool _obscure = true;

  @override
  void dispose() {
    _fullName.dispose();
    _email.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return _AuthScaffold(
      title: strings.text('auth.signup.title'),
      subtitle: strings.text('auth.signup.subtitle'),
      banner: widget.controller.bannerKey == null
          ? null
          : strings.text(widget.controller.bannerKey!),
      child: Column(
        children: [
          TextField(
            key: const Key('signup-full-name'),
            controller: _fullName,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.name],
            decoration: InputDecoration(
              labelText: strings.text('auth.fullName'),
            ),
          ),
          const SizedBox(height: 12),
          _EmailField(controller: _email, keyValue: 'signup-email'),
          const SizedBox(height: 12),
          _PasswordField(
            keyValue: 'signup-password',
            controller: _password,
            obscure: _obscure,
            onToggleObscure: () => setState(() => _obscure = !_obscure),
          ),
          const SizedBox(height: 12),
          _PasswordField(
            keyValue: 'signup-confirm-password',
            controller: _confirmPassword,
            obscure: _obscure,
            onToggleObscure: () => setState(() => _obscure = !_obscure),
            labelKey: 'auth.confirmPassword',
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: _acceptedTerms,
            onChanged: (value) {
              setState(() => _acceptedTerms = value ?? false);
            },
            title: Text(strings.text('auth.terms')),
          ),
          _SubmitButton(
            key: const Key('signup-submit'),
            isLoading: widget.controller.isLoading,
            label: strings.text('auth.signup.action'),
            onPressed: () => widget.controller.signUp(
              fullName: _fullName.text,
              email: _email.text,
              password: _password.text,
              confirmPassword: _confirmPassword.text,
              acceptedTerms: _acceptedTerms,
            ),
          ),
          TextButton(
            onPressed: widget.controller.showLogin,
            child: Text(strings.text('auth.toLogin')),
          ),
        ],
      ),
    );
  }
}

final class _VerifyEmailView extends StatelessWidget {
  const _VerifyEmailView({required this.controller});

  final AuthController controller;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return _AuthScaffold(
      title: strings.text('auth.verify.title'),
      subtitle: strings.text('auth.verify.subtitle'),
      banner: controller.bannerKey == null
          ? null
          : strings.text(controller.bannerKey!),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(controller.currentUser?.email ?? ''),
          const SizedBox(height: 16),
          _SubmitButton(
            isLoading: controller.isLoading,
            label: strings.text('auth.check'),
            onPressed: controller.checkVerification,
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: controller.canResendVerification
                ? controller.resendVerification
                : null,
            child: Text(strings.text('auth.resend')),
          ),
          TextButton(
            onPressed: controller.signOut,
            child: Text(strings.text('auth.useAnotherEmail')),
          ),
        ],
      ),
    );
  }
}

final class _ForgotPasswordForm extends StatefulWidget {
  const _ForgotPasswordForm({required this.controller});

  final AuthController controller;

  @override
  State<_ForgotPasswordForm> createState() => _ForgotPasswordFormState();
}

final class _ForgotPasswordFormState extends State<_ForgotPasswordForm> {
  final _email = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return _AuthScaffold(
      title: strings.text('auth.forgot.title'),
      subtitle: strings.text('auth.login.subtitle'),
      banner: widget.controller.bannerKey == null
          ? null
          : strings.text(widget.controller.bannerKey!),
      child: Column(
        children: [
          _EmailField(controller: _email),
          const SizedBox(height: 12),
          _SubmitButton(
            isLoading: widget.controller.isLoading,
            label: strings.text('auth.forgot.action'),
            onPressed: () => widget.controller.sendPasswordReset(_email.text),
          ),
          TextButton(
            onPressed: widget.controller.showLogin,
            child: Text(strings.text('auth.toLogin')),
          ),
        ],
      ),
    );
  }
}

final class _ResetPasswordForm extends StatefulWidget {
  const _ResetPasswordForm({required this.controller});

  final AuthController controller;

  @override
  State<_ResetPasswordForm> createState() => _ResetPasswordFormState();
}

final class _ResetPasswordFormState extends State<_ResetPasswordForm> {
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _password.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return _AuthScaffold(
      title: strings.text('auth.reset.title'),
      subtitle: strings.text('auth.login.subtitle'),
      banner: widget.controller.bannerKey == null
          ? null
          : strings.text(widget.controller.bannerKey!),
      child: Column(
        children: [
          _PasswordField(
            controller: _password,
            obscure: _obscure,
            onToggleObscure: () => setState(() => _obscure = !_obscure),
          ),
          const SizedBox(height: 12),
          _PasswordField(
            controller: _confirmPassword,
            obscure: _obscure,
            onToggleObscure: () => setState(() => _obscure = !_obscure),
            labelKey: 'auth.confirmPassword',
          ),
          const SizedBox(height: 12),
          _SubmitButton(
            isLoading: widget.controller.isLoading,
            label: strings.text('auth.reset.action'),
            onPressed: () => widget.controller.resetPassword(
              password: _password.text,
              confirmPassword: _confirmPassword.text,
            ),
          ),
        ],
      ),
    );
  }
}

final class _AuthenticatedView extends StatelessWidget {
  const _AuthenticatedView({required this.controller});

  final AuthController controller;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return _AuthScaffold(
      title: strings.text('auth.verified.title'),
      subtitle: strings.text('auth.verified.body'),
      child: FilledButton(
        onPressed: controller.signOut,
        child: Text(strings.text('auth.logout')),
      ),
    );
  }
}

final class _EmailField extends StatelessWidget {
  const _EmailField({required this.controller, this.keyValue});

  final TextEditingController controller;
  final String? keyValue;

  @override
  Widget build(BuildContext context) {
    return TextField(
      key: Key(keyValue ?? 'auth-email'),
      controller: controller,
      keyboardType: TextInputType.emailAddress,
      textInputAction: TextInputAction.next,
      autofillHints: const [AutofillHints.email],
      decoration: InputDecoration(
        labelText: AppLocalizations.of(context).text('auth.email'),
      ),
    );
  }
}

final class _PasswordField extends StatelessWidget {
  const _PasswordField({
    required this.controller,
    required this.obscure,
    required this.onToggleObscure,
    this.labelKey = 'auth.password',
    this.keyValue,
  });

  final TextEditingController controller;
  final bool obscure;
  final VoidCallback onToggleObscure;
  final String labelKey;
  final String? keyValue;

  @override
  Widget build(BuildContext context) {
    return TextField(
      key: Key(keyValue ?? labelKey),
      controller: controller,
      obscureText: obscure,
      textInputAction: TextInputAction.done,
      autofillHints: const [AutofillHints.password],
      decoration: InputDecoration(
        labelText: AppLocalizations.of(context).text(labelKey),
        suffixIcon: IconButton(
          onPressed: onToggleObscure,
          icon: Icon(obscure ? Icons.visibility : Icons.visibility_off),
        ),
      ),
    );
  }
}

final class _SubmitButton extends StatelessWidget {
  const _SubmitButton({
    required this.isLoading,
    required this.label,
    required this.onPressed,
    super.key,
  });

  final bool isLoading;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: isLoading ? null : onPressed,
      child: isLoading
          ? const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Text(label),
    );
  }
}
