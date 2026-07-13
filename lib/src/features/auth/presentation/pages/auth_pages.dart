import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:spotter/src/core/network/network_status_controller.dart';
import 'package:spotter/src/core/routing/app_routes.dart';
import 'package:spotter/src/core/routing/deep_link_controller.dart';
import 'package:spotter/src/features/auth/domain/auth_models.dart';
import 'package:spotter/src/features/auth/presentation/controllers/auth_form_controller.dart';
import 'package:spotter/src/features/auth/presentation/controllers/auth_gate_controller.dart';
import 'package:spotter/src/features/auth/presentation/controllers/forgot_password_controller.dart';
import 'package:spotter/src/features/auth/presentation/controllers/login_controller.dart';
import 'package:spotter/src/features/auth/presentation/controllers/reset_password_controller.dart';
import 'package:spotter/src/features/auth/presentation/controllers/sign_up_controller.dart';
import 'package:spotter/src/features/auth/presentation/controllers/verify_email_controller.dart';

final class AuthGatePage extends GetView<AuthGateController> {
  const AuthGatePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.status.value == AuthGateStatus.configurationError) {
        return const ConfigurationPage();
      }
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    });
  }
}

final class ConfigurationPage extends StatelessWidget {
  const ConfigurationPage({super.key});

  @override
  Widget build(BuildContext context) {
    final errors = Get.find<List<String>>();
    return _AuthScaffold(
      title: 'auth.config.title'.tr,
      subtitle: 'auth.config.body'.tr,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final error in errors)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(error),
            ),
        ],
      ),
    );
  }
}

final class LoginPage extends GetView<LoginController> {
  LoginPage({super.key});

  final _email = TextEditingController();
  final _password = TextEditingController();
  final _obscure = true.obs;

  @override
  Widget build(BuildContext context) {
    return _AuthScaffold(
      title: 'auth.login.title'.tr,
      subtitle: 'auth.login.subtitle'.tr,
      formController: controller,
      child: Column(
        children: [
          _EmailField(controller: _email),
          const SizedBox(height: 12),
          Obx(
            () => _PasswordField(
              controller: _password,
              obscure: _obscure.value,
              onToggleObscure: () => _obscure.value = !_obscure.value,
            ),
          ),
          Obx(
            () => CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: controller.rememberMe.value,
              onChanged: (value) =>
                  controller.rememberMe.value = value ?? false,
              title: Text('auth.rememberMe'.tr),
            ),
          ),
          Obx(
            () => _SubmitButton(
              key: const Key('login-submit'),
              isLoading: controller.isLoading.value,
              label: 'auth.login.action'.tr,
              onPressed: () => controller.signIn(
                email: _email.text,
                password: _password.text,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Get.toNamed(AppRoutes.forgotPassword),
            child: Text('auth.forgot.link'.tr),
          ),
          TextButton(
            onPressed: () => Get.toNamed(AppRoutes.signUp),
            child: Text('auth.toSignup'.tr),
          ),
        ],
      ),
    );
  }
}

final class SignUpPage extends GetView<SignUpController> {
  SignUpPage({super.key});

  final _fullName = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  final _obscure = true.obs;

  @override
  Widget build(BuildContext context) {
    return _AuthScaffold(
      title: 'auth.signup.title'.tr,
      subtitle: 'auth.signup.subtitle'.tr,
      formController: controller,
      child: Column(
        children: [
          TextField(
            key: const Key('signup-full-name'),
            controller: _fullName,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.name],
            decoration: InputDecoration(labelText: 'auth.fullName'.tr),
          ),
          const SizedBox(height: 12),
          _EmailField(controller: _email, keyValue: 'signup-email'),
          const SizedBox(height: 12),
          Obx(
            () => _PasswordField(
              keyValue: 'signup-password',
              controller: _password,
              obscure: _obscure.value,
              onToggleObscure: () => _obscure.value = !_obscure.value,
            ),
          ),
          const SizedBox(height: 12),
          Obx(
            () => _PasswordField(
              keyValue: 'signup-confirm-password',
              controller: _confirmPassword,
              obscure: _obscure.value,
              onToggleObscure: () => _obscure.value = !_obscure.value,
              labelKey: 'auth.confirmPassword',
            ),
          ),
          Obx(
            () => CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: controller.acceptedTerms.value,
              onChanged: (value) {
                controller.acceptedTerms.value = value ?? false;
              },
              title: Text('auth.terms'.tr),
            ),
          ),
          Obx(
            () => _SubmitButton(
              key: const Key('signup-submit'),
              isLoading: controller.isLoading.value,
              label: 'auth.signup.action'.tr,
              onPressed: () => controller.signUp(
                fullName: _fullName.text,
                email: _email.text,
                password: _password.text,
                confirmPassword: _confirmPassword.text,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Get.offNamed(AppRoutes.login),
            child: Text('auth.toLogin'.tr),
          ),
        ],
      ),
    );
  }
}

final class VerifyEmailPage extends GetView<VerifyEmailController> {
  const VerifyEmailPage({super.key});

  @override
  Widget build(BuildContext context) {
    return _AuthScaffold(
      title: 'auth.verify.title'.tr,
      subtitle: 'auth.verify.subtitle'.tr,
      formController: controller,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Obx(() => Text(controller.verificationEmail ?? '')),
          const SizedBox(height: 16),
          Obx(
            () => _SubmitButton(
              isLoading: controller.isLoading.value,
              label: 'auth.check'.tr,
              onPressed: controller.checkVerification,
            ),
          ),
          const SizedBox(height: 8),
          Obx(
            () => OutlinedButton(
              onPressed: controller.canResendVerification
                  ? controller.resendVerification
                  : null,
              child: Text('auth.resend'.tr),
            ),
          ),
          TextButton(
            onPressed: controller.useAnotherEmail,
            child: Text('auth.useAnotherEmail'.tr),
          ),
        ],
      ),
    );
  }
}

final class ForgotPasswordPage extends GetView<ForgotPasswordController> {
  ForgotPasswordPage({super.key});

  final _email = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return _AuthScaffold(
      title: 'auth.forgot.title'.tr,
      subtitle: 'auth.login.subtitle'.tr,
      formController: controller,
      child: Column(
        children: [
          _EmailField(controller: _email),
          const SizedBox(height: 12),
          Obx(
            () => _SubmitButton(
              isLoading: controller.isLoading.value,
              label: 'auth.forgot.action'.tr,
              onPressed: () => controller.sendPasswordReset(_email.text),
            ),
          ),
          TextButton(
            onPressed: () => Get.offNamed(AppRoutes.login),
            child: Text('auth.toLogin'.tr),
          ),
        ],
      ),
    );
  }
}

final class ResetPasswordPage extends GetView<ResetPasswordController> {
  ResetPasswordPage({super.key});

  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  final _obscure = true.obs;

  @override
  Widget build(BuildContext context) {
    return _AuthScaffold(
      title: 'auth.reset.title'.tr,
      subtitle: 'auth.login.subtitle'.tr,
      formController: controller,
      extraBannerKey: Get.find<DeepLinkController>().invalidLinkKey,
      child: Column(
        children: [
          Obx(
            () => _PasswordField(
              controller: _password,
              obscure: _obscure.value,
              onToggleObscure: () => _obscure.value = !_obscure.value,
            ),
          ),
          const SizedBox(height: 12),
          Obx(
            () => _PasswordField(
              controller: _confirmPassword,
              obscure: _obscure.value,
              onToggleObscure: () => _obscure.value = !_obscure.value,
              labelKey: 'auth.confirmPassword',
            ),
          ),
          const SizedBox(height: 12),
          Obx(
            () => _SubmitButton(
              isLoading: controller.isLoading.value,
              label: 'auth.reset.action'.tr,
              onPressed: () => controller.resetPassword(
                password: _password.text,
                confirmPassword: _confirmPassword.text,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

final class AuthCompletePage extends StatelessWidget {
  const AuthCompletePage({super.key});

  @override
  Widget build(BuildContext context) {
    final gate = Get.find<AuthGateController>();
    return _AuthScaffold(
      title: 'auth.verified.title'.tr,
      subtitle: 'auth.verified.body'.tr,
      child: FilledButton(
        onPressed: gate.signOut,
        child: Text('auth.logout'.tr),
      ),
    );
  }
}

final class _AuthScaffold extends StatelessWidget {
  const _AuthScaffold({
    required this.title,
    required this.subtitle,
    required this.child,
    this.formController,
    this.extraBannerKey,
  });

  final String title;
  final String subtitle;
  final AuthFormController? formController;
  final RxnString? extraBannerKey;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text('app.title'.tr)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const _OfflineBanner(),
                Text(title, style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 8),
                Text(subtitle, style: Theme.of(context).textTheme.bodyLarge),
                if (formController != null)
                  Obx(() {
                    final banner = formController!.bannerKey.value;
                    if (banner == null) {
                      return const SizedBox.shrink();
                    }
                    return Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: scheme.errorContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Text(
                            banner.tr,
                            style: TextStyle(color: scheme.onErrorContainer),
                          ),
                        ),
                      ),
                    );
                  }),
                if (extraBannerKey != null)
                  Obx(() {
                    final banner = extraBannerKey!.value;
                    if (banner == null) {
                      return const SizedBox.shrink();
                    }
                    return Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: scheme.errorContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Text(
                            banner.tr,
                            style: TextStyle(color: scheme.onErrorContainer),
                          ),
                        ),
                      ),
                    );
                  }),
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

final class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner();

  @override
  Widget build(BuildContext context) {
    final network = Get.find<NetworkStatusController>();
    final scheme = Theme.of(context).colorScheme;
    return Obx(() {
      if (network.isOnline.value) {
        return const SizedBox.shrink();
      }
      return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: scheme.tertiaryContainer,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              'auth.offline'.tr,
              style: TextStyle(color: scheme.onTertiaryContainer),
            ),
          ),
        ),
      );
    });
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
      decoration: InputDecoration(labelText: 'auth.email'.tr),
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
        labelText: labelKey.tr,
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
