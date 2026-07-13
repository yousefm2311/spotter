import 'package:spotter/src/features/auth/domain/auth_use_cases.dart';
import 'package:spotter/src/features/auth/domain/auth_validators.dart';
import 'package:spotter/src/features/auth/presentation/controllers/auth_form_controller.dart';

final class ForgotPasswordController extends AuthFormController {
  ForgotPasswordController(this._useCases);

  final AuthUseCases _useCases;

  Future<void> sendPasswordReset(String email) async {
    final validationKey = AuthValidators.email(email);
    if (validationKey != null) {
      setBanner(validationKey);
      return;
    }
    await submitVoid(() => _useCases.sendPasswordReset(email));
    setBanner('success.resetSent');
  }
}
