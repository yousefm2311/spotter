import 'package:flutter/widgets.dart';

final class AppLocalizations {
  const AppLocalizations(this.locale);

  final Locale locale;

  static const supportedLocales = [Locale('en'), Locale('ar')];

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  bool get isArabic => locale.languageCode == 'ar';

  String text(String key) =>
      (_localizedValues[locale.languageCode] ?? _localizedValues['en']!)[key] ??
      key;
}

final class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) {
    return AppLocalizations.supportedLocales
        .map((value) => value.languageCode)
        .contains(locale.languageCode);
  }

  @override
  Future<AppLocalizations> load(Locale locale) async {
    return AppLocalizations(locale);
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

const _localizedValues = <String, Map<String, String>>{
  'en': {
    'app.title': 'Spotter',
    'auth.config.title': 'Configuration required',
    'auth.config.body':
        'Set the Supabase runtime configuration before using authentication.',
    'auth.login.title': 'Sign in',
    'auth.login.subtitle': 'Use your unified Spotter account.',
    'auth.signup.title': 'Create account',
    'auth.signup.subtitle': 'One account can request and perform services.',
    'auth.verify.title': 'Verify email',
    'auth.verify.subtitle': 'Open the verification link sent to your email.',
    'auth.forgot.title': 'Reset password',
    'auth.reset.title': 'Choose a new password',
    'auth.email': 'Email',
    'auth.fullName': 'Full name',
    'auth.password': 'Password',
    'auth.confirmPassword': 'Confirm password',
    'auth.rememberMe': 'Remember me',
    'auth.terms': 'I agree to the terms and privacy policy',
    'auth.login.action': 'Sign in',
    'auth.signup.action': 'Create account',
    'auth.forgot.action': 'Send reset link',
    'auth.reset.action': 'Update password',
    'auth.logout': 'Sign out',
    'auth.resend': 'Resend verification',
    'auth.check': 'Check verification',
    'auth.useAnotherEmail': 'Use another email',
    'auth.toSignup': 'Create account',
    'auth.toLogin': 'Back to sign in',
    'auth.forgot.link': 'Forgot password?',
    'auth.verified.title': 'Authentication complete',
    'auth.verified.body':
        'The account is verified. Onboarding is intentionally not implemented in this phase.',
    'error.email': 'Enter a valid email address.',
    'error.password':
        'Password must be at least 8 characters and include letters and numbers.',
    'error.confirmPassword': 'Passwords must match.',
    'error.fullName': 'Enter your full name.',
    'error.terms': 'Terms and privacy consent is required.',
    'error.offline': 'You appear to be offline.',
    'error.generic': 'Something went wrong. Try again.',
    'error.rateLimited': 'Too many attempts. Try again later.',
    'success.resetSent':
        'If this email can receive password reset instructions, a link will be sent.',
    'success.verificationSent': 'Verification email sent.',
    'success.passwordUpdated': 'Password updated.',
  },
  'ar': {
    'app.title': 'سبوتر',
    'auth.config.title': 'إعدادات مطلوبة',
    'auth.config.body':
        'اضبط إعدادات Supabase وقت التشغيل قبل استخدام تسجيل الدخول.',
    'auth.login.title': 'تسجيل الدخول',
    'auth.login.subtitle': 'استخدم حساب Spotter الموحد.',
    'auth.signup.title': 'إنشاء حساب',
    'auth.signup.subtitle': 'حساب واحد يمكنه طلب الخدمات وتنفيذها.',
    'auth.verify.title': 'تفعيل البريد الإلكتروني',
    'auth.verify.subtitle': 'افتح رابط التفعيل المرسل إلى بريدك.',
    'auth.forgot.title': 'استعادة كلمة المرور',
    'auth.reset.title': 'اختيار كلمة مرور جديدة',
    'auth.email': 'البريد الإلكتروني',
    'auth.fullName': 'الاسم الكامل',
    'auth.password': 'كلمة المرور',
    'auth.confirmPassword': 'تأكيد كلمة المرور',
    'auth.rememberMe': 'تذكرني',
    'auth.terms': 'أوافق على الشروط وسياسة الخصوصية',
    'auth.login.action': 'دخول',
    'auth.signup.action': 'إنشاء الحساب',
    'auth.forgot.action': 'إرسال رابط الاستعادة',
    'auth.reset.action': 'تحديث كلمة المرور',
    'auth.logout': 'تسجيل الخروج',
    'auth.resend': 'إعادة إرسال التفعيل',
    'auth.check': 'فحص التفعيل',
    'auth.useAnotherEmail': 'استخدام بريد آخر',
    'auth.toSignup': 'إنشاء حساب',
    'auth.toLogin': 'العودة لتسجيل الدخول',
    'auth.forgot.link': 'نسيت كلمة المرور؟',
    'auth.verified.title': 'اكتمل تسجيل الدخول',
    'auth.verified.body':
        'الحساب مفعل. لم يتم تنفيذ Onboarding في هذه المرحلة عمدا.',
    'error.email': 'أدخل بريدا إلكترونيا صحيحا.',
    'error.password':
        'كلمة المرور يجب ألا تقل عن 8 أحرف وأن تحتوي حروفا وأرقاما.',
    'error.confirmPassword': 'كلمتا المرور غير متطابقتين.',
    'error.fullName': 'أدخل الاسم الكامل.',
    'error.terms': 'الموافقة على الشروط وسياسة الخصوصية مطلوبة.',
    'error.offline': 'يبدو أنك غير متصل بالإنترنت.',
    'error.generic': 'حدث خطأ. حاول مرة أخرى.',
    'error.rateLimited': 'محاولات كثيرة. حاول لاحقا.',
    'success.resetSent':
        'إذا كان هذا البريد يمكنه استقبال تعليمات الاستعادة، سيتم إرسال رابط.',
    'success.verificationSent': 'تم إرسال بريد التفعيل.',
    'success.passwordUpdated': 'تم تحديث كلمة المرور.',
  },
};
