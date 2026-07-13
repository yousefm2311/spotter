import 'package:spotter/src/core/result/result.dart';

abstract final class PasswordPolicy {
  static AppFailure? validate(String value) {
    final hasLetters = RegExp('[A-Za-z]').hasMatch(value);
    final hasNumbers = RegExp(r'\d').hasMatch(value);
    if (value.length >= 8 && hasLetters && hasNumbers) {
      return null;
    }
    return const AppFailure(
      kind: FailureKind.validation,
      messageKey: 'error.password',
    );
  }
}
