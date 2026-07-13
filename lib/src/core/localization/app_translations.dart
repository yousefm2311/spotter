import 'package:get/get.dart';

final class AppTranslations extends Translations {
  @override
  Map<String, Map<String, String>> get keys => _localizedValues;
}

const _localizedValues = <String, Map<String, String>>{
  'en_US': {
    'app.name': 'Spotter',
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
        'Your account is verified. Spotter will keep this as the post-auth destination until the next approved feature adds the unified home.',
    'auth.offline': 'Offline',
    'launch.logoLabel': 'Spotter app mark',
    'launch.loading': 'Preparing Spotter',
    'launch.error': 'Spotter could not finish startup.',
    'launch.errors.timeout':
        'Spotter is taking longer than expected to start. Try again.',
    'onboarding.page1.title': 'Someone there when you need them',
    'onboarding.page1.body':
        'Ask a trusted nearby person to visit a place, check details, take photos, or confirm what you need without traveling yourself.',
    'onboarding.page2.title': 'One account, two possibilities',
    'onboarding.page2.body':
        'Use the same Spotter account to request help now and, after identity verification, perform services and earn later.',
    'onboarding.page3.title': 'Follow the mission with confidence',
    'onboarding.page3.body':
        'Spotter is being built to support live progress, arrival checks, evidence, protected payments, and location sharing only when needed.',
    'onboarding.actions.skip': 'Skip',
    'onboarding.actions.next': 'Next',
    'onboarding.actions.back': 'Back',
    'onboarding.actions.getStarted': 'Get started',
    'onboarding.actions.retry': 'Retry',
    'onboarding.progress': 'Page @current of @total',
    'onboarding.errors.storage':
        'Could not save onboarding. Check storage access and try again.',
    'onboarding.errors.read':
        'Could not check onboarding status. Check storage access and try again.',
    'error.email': 'Enter a valid email address.',
    'error.password':
        'Password must be at least 8 characters and include letters and numbers.',
    'error.confirmPassword': 'Passwords must match.',
    'error.fullName': 'Enter your full name.',
    'error.terms': 'Terms and privacy consent is required.',
    'error.offline': 'You appear to be offline.',
    'error.generic': 'Something went wrong. Try again.',
    'error.rateLimited': 'Too many attempts. Try again later.',
    'error.invalidLink': 'This authentication link is invalid or expired.',
    'success.resetSent':
        'If this email can receive password reset instructions, a link will be sent.',
    'success.verificationSent': 'Verification email sent.',
    'success.passwordUpdated': 'Password updated.',
  },
  'ar_EG': {
    'app.name': 'Spotter',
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
        'حسابك مفعّل. سيبقى هذا هو المسار بعد تسجيل الدخول إلى أن تتم إضافة الصفحة الرئيسية الموحدة في مرحلة لاحقة معتمدة.',
    'auth.offline': 'غير متصل',
    'launch.logoLabel': 'علامة تطبيق Spotter',
    'launch.loading': 'يتم تجهيز Spotter',
    'launch.error': 'تعذر إكمال تشغيل Spotter.',
    'onboarding.page1.title': 'شخص يصل للمكان عندما تحتاج',
    'onboarding.page1.body':
        'اطلب من شخص موثوق قريب أن يزور مكانًا، يتأكد من التفاصيل، يلتقط صورًا، أو يؤكد ما تحتاجه دون أن تذهب بنفسك.',
    'onboarding.page2.title': 'حساب واحد بإمكانيتين',
    'onboarding.page2.body':
        'استخدم حساب Spotter نفسه لطلب المساعدة الآن، وبعد التحقق من هويتك يمكنك تنفيذ خدمات وتحقيق دخل لاحقًا.',
    'onboarding.page3.title': 'تابع المهمة بثقة',
    'onboarding.page3.body':
        'يتم بناء Spotter لدعم متابعة التقدم، التحقق من الوصول، الأدلة، المدفوعات المحمية، ومشاركة الموقع فقط عند الحاجة.',
    'onboarding.actions.skip': 'تخطي',
    'onboarding.actions.next': 'التالي',
    'onboarding.actions.back': 'رجوع',
    'onboarding.actions.getStarted': 'ابدأ',
    'onboarding.actions.retry': 'إعادة المحاولة',
    'onboarding.progress': 'الصفحة @current من @total',
    'onboarding.errors.storage':
        'تعذر حفظ التعريف بالتطبيق. تحقق من التخزين وحاول مرة أخرى.',
    'error.email': 'أدخل بريدًا إلكترونيًا صحيحًا.',
    'error.password':
        'كلمة المرور يجب ألا تقل عن 8 أحرف وأن تحتوي حروفًا وأرقامًا.',
    'error.confirmPassword': 'كلمتا المرور غير متطابقتين.',
    'error.fullName': 'أدخل الاسم الكامل.',
    'error.terms': 'الموافقة على الشروط وسياسة الخصوصية مطلوبة.',
    'error.offline': 'يبدو أنك غير متصل بالإنترنت.',
    'error.generic': 'حدث خطأ. حاول مرة أخرى.',
    'error.rateLimited': 'محاولات كثيرة. حاول لاحقًا.',
    'error.invalidLink': 'رابط المصادقة غير صالح أو منتهي.',
    'success.resetSent':
        'إذا كان هذا البريد يمكنه استقبال تعليمات الاستعادة، سيتم إرسال رابط.',
    'success.verificationSent': 'تم إرسال بريد التفعيل.',
    'success.passwordUpdated': 'تم تحديث كلمة المرور.',
    'launch.errors.timeout':
        'استغرق تشغيل Spotter وقتا أطول من المتوقع. حاول مرة أخرى.',
    'onboarding.errors.read':
        'تعذر فحص حالة التعريف بالتطبيق. تحقق من التخزين وحاول مرة أخرى.',
  },
};
