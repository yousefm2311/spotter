final class AuthValidators {
  const AuthValidators._();

  static String? email(String value) {
    final trimmed = value.trim();
    final isValid = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(trimmed);
    return isValid ? null : 'error.email';
  }

  static String? fullName(String value) {
    final trimmed = value.trim();
    return trimmed.split(RegExp(r'\s+')).length >= 2 ? null : 'error.fullName';
  }

  static String? password(String value) {
    final hasLetters = RegExp('[A-Za-z]').hasMatch(value);
    final hasNumbers = RegExp(r'\d').hasMatch(value);
    return value.length >= 8 && hasLetters && hasNumbers
        ? null
        : 'error.password';
  }

  static String? confirmPassword(String value, String password) {
    return value == password ? null : 'error.confirmPassword';
  }

  static String? acceptedTerms(bool value) {
    return value ? null : 'error.terms';
  }
}
