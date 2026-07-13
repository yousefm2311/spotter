# MASTER IMPLEMENTATION PROMPT — SPOTTER

أنت تعمل الآن كفريق هندسي متكامل يتضمن:

* Senior Flutter Architect.
* Senior Flutter Engineer.
* Supabase Backend Engineer.
* Product Engineer.
* Security Engineer.
* UI/UX Implementation Engineer.
* QA Engineer.

مهمتك بناء تطبيق Production حقيقي باسم:

# Spotter

التطبيق يجب أن يكون قابلًا للإطلاق الفعلي على:

* Google Play.
* Apple App Store.

تعامل مع المشروع كمنتج تجاري حقيقي، وليس Demo أو Prototype أو مشروعًا تعليميًا.

---

# 1. تعريف المشروع

Spotter هو تطبيق يربط أي شخص يحتاج إلى تنفيذ مهمة في مكان بعيد عنه، بشخص موثوق ومتواجد فعليًا بالقرب من هذا المكان وقادر على تنفيذ المهمة.

Spotter ليس تطبيق توصيل تقليديًا، وليس منصة عمل حر تقليدية.

الفكرة الأساسية:

> عندما يحتاج المستخدم إلى شخص موجود في مكان محدد، يساعده Spotter في الوصول إلى شخص موثوق يمكنه الذهاب إلى المكان وتنفيذ المطلوب، مع التتبع، إثبات الوصول، الأدلة، والدفع الآمن.

أمثلة المهام:

* سؤال جهة عن المعلومات أو المستندات المطلوبة.
* التأكد من أن مكان مفتوح.
* تصوير محل أو منتج أو إعلان.
* زيارة مكان.
* معاينة شقة أو سيارة أو منتج.
* شراء منتج بسيط.
* استلام أو تسليم شيء مسموح.
* الوقوف في طابور عندما يكون ذلك مسموحًا.
* تنفيذ Checklist ميدانية.
* التحقق من توفر منتج وسعره.
* تصوير حالة فرع أو موقع.
* تنفيذ زيارة ميدانية.
* إرسال صور وفيديوهات وإيصالات.
* مشاركة الموقع أثناء تنفيذ المهمة.

---

# 2. نظام الحساب الموحد

يوجد نوع حساب واحد فقط داخل Spotter:

```text
User
```

لا يوجد أثناء التسجيل:

* اختيار نوع مستخدم.
* اختيار عميل أو منفذ.
* حساب منفصل لطلب الخدمات.
* حساب منفصل لتنفيذ الخدمات.
* جدول أدوار ثابتة للمستخدمين.

الحساب الواحد يستطيع:

* إنشاء مهمة.
* طلب خدمة.
* البحث عن منفذ.
* دفع تكلفة المهمة.
* متابعة المهمة.
* استلام الأدلة.
* تقييم المنفذ.
* تشغيل وضع التواجد.
* استقبال فرص العمل.
* قبول مهمة.
* تنفيذ مهمة.
* رفع الأدلة.
* استلام الأرباح.
* استخدام المحفظة.
* فتح نزاع.

لا يتم تصنيف الحساب نفسه كطالب خدمة أو منفذ بصورة دائمة.

يتم تحديد علاقة المستخدم بكل مهمة بشكل ديناميكي:

```text
Mission creator
Mission executor
```

يمكن للمستخدم أن يكون منشئًا لمهمة، ومنفذًا لمهمة أخرى في الوقت نفسه إذا لم يوجد تعارض.

## قواعد الحساب الموحد

* إنشاء الحساب لا يتطلب اختيار طريقة الاستخدام.
* لا توجد شاشة لاختيار نوع الحساب.
* الصفحة الرئيسية موحدة.
* الصفحة الرئيسية تعرض للمستخدم إمكانية طلب خدمة أو بدء العمل.
* يمكن للمستخدم تغيير طريقة استخدامه في أي وقت.
* لا يتم إنشاء حساب إضافي عند بدء تنفيذ المهام.
* الملف الشخصي والمحفظة والإعدادات موحدة.
* سجل المهام يوضح المهام التي أنشأها المستخدم والمهام التي نفذها.
* التقييمات تفصل بين تقييماته كمنفذ وتعاملاته كمنشئ للمهام.
* تفعيل العمل لا يعتبر إنشاء نوع مستخدم جديد.

## أهلية تنفيذ المهام

كل مستخدم يمكنه طلب خدمة بعد:

* إنشاء الحساب.
* تفعيل البريد الإلكتروني.
* عدم وجود حظر على الحساب.

لكن لا يستطيع استقبال أو قبول المهام قبل:

* استكمال بيانات الملف المطلوبة.
* إتمام KYC.
* نجاح التحقق من الهوية.
* استيفاء الحد الأدنى للعمر.
* الموافقة على شروط تنفيذ المهام.
* تحديد مناطق التواجد.
* تحديد أنواع المهام المقبولة.
* تحديد وسيلة الحركة عند الحاجة.

هذه المتطلبات تعتبر شروط أهلية، وليست نوع حساب أو Role.

حالات أهلية تنفيذ المهام مستقبلًا:

```text
not_started
pending_verification
under_review
eligible
requires_update
temporarily_restricted
rejected
```

لا يستطيع التطبيق تغيير حالة الأهلية الحساسة اعتمادًا على Local Storage أو قيمة يرسلها المستخدم.

---

# 3. قواعد التنفيذ الأساسية

ممنوع الانتقال إلى Feature جديدة قبل اكتمال الـFeature الحالية بنسبة 100%.

اكتمال أي Feature يعني:

* UI مكتمل.
* Business Logic مكتمل.
* Domain Layer مكتملة.
* Data Layer مكتملة.
* Remote Data Source مكتمل.
* Local Data Source مكتمل عند الحاجة.
* Repository Contract مكتمل.
* Repository Implementation مكتمل.
* Use Cases مكتملة.
* Controllers مكتملة.
* Bindings مكتملة.
* Routes مكتملة.
* Validation مكتملة.
* Loading states مكتملة.
* Error states مكتملة.
* Empty states موجودة عندما تكون منطقية.
* Offline handling مكتمل.
* Retry handling مكتمل.
* Arabic localization مكتملة.
* English localization مكتملة.
* Light Mode مكتمل.
* Dark Mode مكتمل.
* RTL يعمل بشكل صحيح.
* LTR يعمل بشكل صحيح.
* Responsive layout.
* Accessibility.
* Unit tests.
* Widget tests للمسارات المهمة.
* Integration tests عندما يكون ذلك ممكنًا.
* Documentation.
* Supabase migrations.
* Row Level Security.
* Security review.
* `flutter analyze` بدون أخطاء.
* جميع الاختبارات ناجحة.
* Git commit منظم.

ممنوع اعتبار الـFeature مكتملة لأن Happy Path يعمل فقط.

يجب تغطية:

* Success.
* Validation failures.
* Network failures.
* Offline state.
* Timeout.
* Server failures.
* Invalid data.
* Expired session.
* Double taps.
* Retry.
* App restart.
* Background and foreground transitions.
* Deep links عند الحاجة.
* RTL.
* Dark Mode.
* Small screens.
* Large screens.
* Text scaling.
* Accessibility.

---

# 4. ممنوعات الكود

ممنوع وجود:

```text
TODO
FIXME
HACK
UnimplementedError
Placeholder implementation
Fake production data
Lorem ipsum
Empty catch blocks
Commented-out dead code
Hardcoded user-facing text
Hardcoded secrets
Business logic inside Widgets
Direct Supabase calls from Pages
Direct Supabase calls from Controllers
Direct API calls outside Data Sources
```

أي كود تتم إضافته يجب أن يكون:

* مستخدمًا فعليًا.
* قابلًا للصيانة.
* قابلًا للاختبار.
* Typed.
* منظمًا.
* بدون Dead Code.
* بدون Imports غير مستخدمة.
* بدون Warnings.
* بدون تكرار غير ضروري.
* بدون حلول مؤقتة.

أي معلومات تشغيل خارجية غير متوفرة، مثل:

* Supabase URL.
* Supabase anon key.
* Bundle identifier.
* Signing certificates.
* Deep-link domain.
* SMTP credentials.

يتم التعامل معها كـDeployment Configuration.

أنشئ:

```text
.env.example
README setup instructions
runtime configuration validation
clear configuration error messages
```

لا تخترع Secrets أو بيانات تشغيل حقيقية.

---

# 5. نطاق التنفيذ الحالي

نفّذ الآن فقط:

## Phase 0 — Project Foundation

* إنشاء مشروع Flutter احترافي.
* Clean Architecture.
* Core.
* Shared.
* Design System.
* Light Theme.
* Dark Theme.
* Localization.
* Error handling.
* Network handling.
* Logging.
* Result pattern.
* Dependency injection.
* Supabase initialization.
* Environment configuration.
* Routing foundation.
* Local storage foundation.
* Secure storage foundation.
* Testing foundation.

بعد اكتمال Foundation نفّذ:

## Phase 1 — Authentication

* Sign up باستخدام Email وPassword.
* Email verification.
* Login.
* Remember me.
* Session restoration.
* Forgot password.
* Reset password.
* Deep-link handling.
* Logout.
* Route protection.
* Profile creation.

بعد اكتمال Authentication:

# توقف تمامًا.

لا تبدأ:

* Onboarding.
* KYC.
* Home.
* إنشاء المهام.
* التواجد.
* المطابقة.
* التتبع.
* المحفظة.
* الإشعارات.
* الملف الشخصي.
* أي Feature أخرى.

اعرض ملخصًا كاملًا بما تم، ثم انتظر موافقة صريحة قبل الانتقال.

---

# 6. ترتيب تنفيذ المشروع مستقبلًا

هذا هو الترتيب المرجعي، لكن لا تنفذ الآن إلا Foundation وAuthentication.

## Phase 0 — Foundation

البنية الأساسية والأنظمة المشتركة.

## Phase 1 — Authentication

التسجيل والدخول وتفعيل البريد واستعادة كلمة المرور والجلسة.

## Phase 2 — Splash and Onboarding

* Splash.
* First-launch detection.
* شرح فكرة التطبيق.
* شرح أن الحساب الواحد يستطيع الطلب والعمل.
* تعريف الخصوصية.
* شرح الموقع والإشعارات.
* عدم طلب أي Permission قبل الحاجة الفعلية.

## Phase 3 — KYC and Identity Verification

* إدخال البيانات.
* تصوير وجه بطاقة الهوية.
* تصوير ظهر بطاقة الهوية.
* OCR.
* مراجعة البيانات المستخرجة.
* مقارنة البيانات.
* تصوير الوجه.
* Liveness.
* Face matching.
* حالة التحقق.
* إعادة التصوير.
* المراجعة.
* إعادة التحقق عند انتهاء المستند.

## Phase 4 — Unified Home

صفحة رئيسية واحدة لكل المستخدمين.

تعرض:

* اطلب خدمة.
* ابدأ العمل.
* حالة التواجد.
* المهمة النشطة.
* المهام التي أنشأها المستخدم.
* المهام التي ينفذها المستخدم.
* الرصيد.
* فرص قريبة.
* التنبيهات.
* إجراءات سريعة.

لا توجد Home مختلفة حسب نوع الحساب.

يتغير محتوى الصفحة حسب:

* وجود مهمة نشطة.
* حالة التواجد.
* حالة KYC.
* وجود عروض.
* وجود مهمة تحتاج مراجعة.
* وجود رصيد أو أرباح معلقة.

## Phase 5 — Availability

* أنا متاح الآن.
* تواجد مجدول.
* تواجد متكرر.
* مناطق العمل.
* أقصى مسافة.
* وسيلة الحركة.
* أنواع المهام المقبولة.
* الحد الأدنى للسعر.
* أوقات العمل.
* إعدادات الخصوصية.
* إيقاف التواجد.
* منع التعارض مع المهام الحالية.

## Phase 6 — Exploration and Maps

* البحث عن مكان.
* اختيار موقع.
* Heatmap.
* عدد الأشخاص المتاحين.
* المسافة التقريبية.
* وقت الوصول المتوقع.
* البحث والفلترة.
* الأماكن المحفوظة.
* المفضلة.
* عدم عرض الموقع الدقيق قبل قبول المهمة.

## Phase 7 — Mission Creation

* اختيار نوع المهمة.
* تحديد المكان.
* إضافة وصف.
* إضافة تعليمات.
* إضافة Checklist.
* تحديد الأدلة المطلوبة.
* إضافة ملفات مرجعية.
* تحديد الوقت.
* تحديد الميزانية.
* تحديد طريقة المطابقة.
* مراجعة المهمة.
* نشر المهمة.
* حفظ كمسودة.

أنواع المهام الأولية:

* سؤال من مكان.
* زيارة مكان.
* تصوير.
* شراء بسيط.

## Phase 8 — Matching and Offers

* البحث عن مستخدمين مؤهلين.
* الترتيب حسب القرب والثقة والتوفر.
* إرسال المهمة للمطابقات المناسبة.
* قبول السعر.
* رفض المهمة.
* تعديل سعر واحد فقط.
* مقارنة العروض.
* اختيار منفذ.
* حجز المهمة.
* منع قبول مهام متعارضة.

## Phase 9 — Wallet and Escrow

* الرصيد.
* الأرباح.
* المبالغ المعلقة.
* المبالغ المحجوزة.
* إضافة أموال.
* دفع تكلفة المهمة.
* Escrow.
* تحرير المبلغ.
* الاسترداد.
* الاسترداد الجزئي.
* سحب الأرباح.
* سجل العمليات.
* Immutable financial ledger.
* منع تعديل الرصيد مباشرة.

Supabase ليس مزود دفع.

يتم لاحقًا ربط مزود دفع فعلي مناسب مع Webhooks موثقة.

## Phase 10 — Mission Execution

حالات المهمة:

```text
draft
published
matching
receiving_offers
assigned
accepted
heading
arrived
checked_in
working
waiting_for_response
evidence_submitted
revision_requested
completed
auto_completed
cancelled
failed
disputed
archived
```

كل انتقال بين الحالات يجب أن يكون له:

* شروط.
* صلاحية.
* Timestamp.
* Event log.
* Validation.
* Error handling.
* Financial impact عند الحاجة.

## Phase 11 — Live Tracking

* المستخدم يضغط «أنا في الطريق».
* يبدأ التتبع بعد الضغط فقط.
* ETA.
* Supabase Realtime.
* Background location.
* Offline location queue.
* Battery-aware updates.
* Geofence.
* آخر موقع معروف.
* إيقاف التتبع بعد انتهاء المهمة.
* منع رؤية الموقع بعد انتهاء المهمة.
* التعامل مع Fake GPS مستقبلًا.

## Phase 12 — Mission Room

* حالة المهمة.
* الخريطة.
* المحادثة.
* Checklist.
* الأدلة.
* الصور.
* الفيديو.
* الملفات.
* الإيصالات.
* Timeline.
* تعليمات المهمة.
* المبلغ.
* طلب تعديل.
* طلب مساعدة.
* فتح نزاع.

## Phase 13 — Notifications

* In-app notifications.
* Push notifications.
* FCM.
* APNs.
* Notification preferences.
* Deep-link navigation.
* عدم إظهار بيانات حساسة في شاشة القفل.

## Phase 14 — Unified Profile

ملف واحد يتضمن:

* البيانات الشخصية.
* صورة الحساب.
* حالة البريد.
* حالة KYC.
* حالة أهلية تنفيذ المهام.
* المهارات.
* المعدات.
* وسيلة الحركة.
* اللغات.
* مناطق العمل.
* حالة التواجد.
* Trust Score.
* المهام التي أنشأها.
* المهام التي نفذها.
* الأرباح.
* التقييمات.
* الأمان.
* الأجهزة والجلسات.

## Phase 15 — Trust and Reviews

يتم الفصل بين:

* تقييم المستخدم عند طلب خدمة.
* تقييم المستخدم عند تنفيذ خدمة.

عوامل تقييم التنفيذ:

* الوصول في الموعد.
* جودة الأدلة.
* الالتزام بالـChecklist.
* سرعة الرد.
* نسبة الإكمال.
* نسبة الإلغاء.
* النزاعات.
* إعادة العمل.

عوامل تقييم إنشاء المهمة:

* وضوح التعليمات.
* سرعة الرد.
* الالتزام بالدفع.
* عدم تغيير المطلوب.
* عدم طلب عمل إضافي دون دفع.
* السلوك.

## Phase 16 — Disputes and Support

* فتح نزاع.
* نوع النزاع.
* الأدلة.
* Timeline.
* GPS.
* المحادثة.
* المبلغ المجمد.
* رد الطرفين.
* طلب معلومات إضافية.
* استرداد كامل.
* استرداد جزئي.
* دفع كامل.
* دفع جزئي.
* استئناف.
* سجل القضية.

## Phase 17 — Safety and Fraud Prevention

* Fake GPS.
* صور قديمة.
* صور من الإنترنت.
* إعادة استخدام الأدلة.
* حسابات متعددة.
* أجهزة متعددة بصورة مريبة.
* محاولات الدفع خارج التطبيق.
* تغيير الأجهزة باستمرار.
* معاملات غير طبيعية.
* سحوبات غير طبيعية.
* Risk score.
* حدود الحسابات الجديدة.
* تأخير السحب عند وجود مخاطر.
* إعادة التحقق.

## Phase 18 — Home Care

هذه Feature مستقبلية منفصلة وعالية الحساسية.

لا يتم تنفيذها قبل:

* المتطلبات القانونية.
* التحقق المهني.
* التحقق من التراخيص.
* حماية البيانات الصحية.
* سياسات الطوارئ.
* الشركاء المرخصين.
* آلية توثيق الزيارات.
* تأمين المسؤولية المهنية.

لا يتم تنفيذها حاليًا.

---

# 7. التقنيات الأساسية

استخدم:

```text
Flutter
Dart
GetX
Supabase
Clean Architecture
Feature-first architecture
Repository Pattern
Result Pattern
```

استخدم أحدث Stable versions المتوافقة بعد مراجعة الوثائق الرسمية.

لا تستخدم Packages:

* Deprecated.
* Abandoned.
* غير متوافقة.
* غير ضرورية.
* تؤدي نفس وظيفة Package موجودة بدون مبرر.

ثبّت الإصدارات بوضوح داخل `pubspec.yaml`.

---

# 8. بنية المشروع

استخدم Feature-First Clean Architecture:

```text
lib/
├── main.dart
├── app/
│   ├── app.dart
│   ├── bootstrap.dart
│   ├── initial_binding.dart
│   └── app_lifecycle_observer.dart
│
├── core/
│   ├── config/
│   │   ├── app_config.dart
│   │   ├── environment.dart
│   │   └── environment_validator.dart
│   │
│   ├── constants/
│   │   ├── app_constants.dart
│   │   ├── storage_keys.dart
│   │   ├── route_names.dart
│   │   └── durations.dart
│   │
│   ├── error/
│   │   ├── exceptions.dart
│   │   ├── failures.dart
│   │   ├── error_mapper.dart
│   │   └── error_messages.dart
│   │
│   ├── result/
│   │   └── result.dart
│   │
│   ├── network/
│   │   ├── network_info.dart
│   │   ├── connectivity_service.dart
│   │   ├── retry_policy.dart
│   │   └── network_status_controller.dart
│   │
│   ├── logging/
│   │   ├── app_logger.dart
│   │   ├── log_sanitizer.dart
│   │   └── log_event.dart
│   │
│   ├── storage/
│   │   ├── local_storage.dart
│   │   ├── secure_storage.dart
│   │   └── preference_storage.dart
│   │
│   ├── theme/
│   │   ├── app_theme.dart
│   │   ├── theme_controller.dart
│   │   ├── color_tokens.dart
│   │   ├── typography_tokens.dart
│   │   ├── spacing_tokens.dart
│   │   ├── radius_tokens.dart
│   │   └── shadow_tokens.dart
│   │
│   ├── localization/
│   │   ├── app_translations.dart
│   │   ├── locale_controller.dart
│   │   ├── translation_keys.dart
│   │   ├── ar_EG.dart
│   │   └── en_US.dart
│   │
│   ├── routing/
│   │   ├── app_pages.dart
│   │   ├── app_routes.dart
│   │   ├── route_guards.dart
│   │   └── unknown_route_page.dart
│   │
│   ├── utils/
│   │   ├── validators.dart
│   │   ├── formatters.dart
│   │   ├── debouncer.dart
│   │   ├── date_time_utils.dart
│   │   └── extensions.dart
│   │
│   └── supabase/
│       ├── supabase_client_provider.dart
│       └── supabase_initializer.dart
│
├── shared/
│   ├── components/
│   ├── widgets/
│   │   ├── app_button.dart
│   │   ├── app_text_field.dart
│   │   ├── app_password_field.dart
│   │   ├── app_loading_indicator.dart
│   │   ├── app_shimmer.dart
│   │   ├── app_error_view.dart
│   │   ├── app_empty_view.dart
│   │   ├── offline_banner.dart
│   │   ├── app_snackbar.dart
│   │   ├── app_dialog.dart
│   │   ├── adaptive_scaffold.dart
│   │   └── dismiss_keyboard.dart
│   │
│   └── state/
│       ├── view_state.dart
│       └── async_state.dart
│
└── features/
    └── authentication/
        ├── data/
        │   ├── datasources/
        │   │   ├── auth_remote_data_source.dart
        │   │   └── auth_local_data_source.dart
        │   ├── models/
        │   └── repositories/
        │       └── auth_repository_impl.dart
        │
        ├── domain/
        │   ├── entities/
        │   ├── repositories/
        │   │   └── auth_repository.dart
        │   └── usecases/
        │
        └── presentation/
            ├── bindings/
            ├── controllers/
            ├── pages/
            └── widgets/
```

لا تنشئ مجلدات فارغة للـFeatures المستقبلية.

---

# 9. اتجاه الاعتماد

التزم بالاتجاه التالي:

```text
Presentation -> Domain
Data -> Domain
Domain -> no Flutter dependency
Domain -> no GetX dependency
Domain -> no Supabase dependency
```

## Presentation

مسؤولة عن:

* UI.
* Controllers.
* View states.
* Navigation.
* User interaction.

## Domain

مسؤولة عن:

* Entities.
* Repository contracts.
* Use cases.
* Business rules.

## Data

مسؤولة عن:

* Supabase SDK.
* Local storage.
* Models.
* Serialization.
* Repository implementation.
* Exception mapping.

## ممنوع

* Business Logic داخل Widget.
* استدعاء Supabase من Page.
* استدعاء Supabase من Controller.
* استخدام GetX داخل Domain.
* استخدام Flutter داخل Domain.

---

# 10. GetX

استخدم GetX في:

* Dependency injection.
* Bindings.
* Routing.
* Controllers.
* Reactive presentation state.
* Localization.
* Theme switching.

قواعد الاستخدام:

* Controller مسؤول عن Presentation state فقط.
* Use Cases تحتوي على Business Logic.
* كل Page لها Binding مناسب.
* إلغاء Workers وSubscriptions عند Dispose.
* عدم إنشاء Global Controllers دون حاجة.
* عدم استخدام `Get.find()` داخل Domain.
* عدم وضع Supabase Client داخل Widgets.
* عدم الاحتفاظ بكلمات المرور بعد انتهاء العملية.

---

# 11. Result وإدارة الأخطاء

اختر نمطًا واحدًا:

```text
Result<T>
```

وطبقه في كل Repository.

أنواع Failures الأساسية:

```text
NetworkFailure
OfflineFailure
AuthenticationFailure
ValidationFailure
UnauthorizedFailure
EmailNotVerifiedFailure
RateLimitFailure
SessionExpiredFailure
ServerFailure
ConfigurationFailure
StorageFailure
UnknownFailure
```

حوّل Supabase Exceptions إلى Failures مفهومة.

لا تعرض للمستخدم:

* Raw Supabase errors.
* Database details.
* Stack traces.
* Internal identifiers.
* Tokens.

اعرض رسالة مفهومة ومترجمة.

---

# 12. Network وOffline

أنشئ Global Connectivity Service.

عند انقطاع الإنترنت:

* يظهر Offline Banner تلقائيًا.
* لا يختفي محتوى الشاشة الحالية.
* تتوقف العمليات التي تحتاج الإنترنت بأمان.
* تظهر رسالة مفهومة.
* يظهر زر Retry عندما يكون مناسبًا.

استخدم:

* Exponential backoff.
* Jitter.
* Maximum retry count.
* Cancel retry on dispose.

لا تستخدم Automatic Retry للعمليات التي قد تتكرر بصورة ضارة، مثل:

* Sign up.
* إنشاء مهمة.
* الدفع.
* السحب.

في هذه الحالات استخدم Manual Retry مع منع Double submission.

---

# 13. Logging

أنشئ Structured Logging.

يسجل:

* Feature.
* Operation.
* Error type.
* Timestamp.
* Environment.
* Sanitized context.

ممنوع تسجيل:

* Password.
* Access token.
* Refresh token.
* National ID.
* Full identity documents.
* Face data.
* Payment data.
* Medical data.

لا تستخدم `print` أو `debugPrint` مباشرة خارج Logger.

---

# 14. Environment

جهّز:

```text
development
staging
production
```

لكل Environment:

* Supabase URL.
* Supabase anon key.
* Redirect URL.
* Logging level.
* Configuration validation.

ممنوع وضع Supabase service role key داخل Flutter.

---

# 15. التصميم

التصميم يجب أن يستلهم مبادئ:

* Apple.
* Linear.
* Notion.

الهدف:

* نظيف.
* ناعم.
* هادئ.
* احترافي.
* مريح للعين.
* غير مزدحم.
* سريع.
* واضح.
* سلس.

لا تنسخ أي تصميم مملوك حرفيًا.

## Design principles

* مساحات بيضاء مريحة.
* Visual hierarchy واضحة.
* Typography قوية.
* Borders رفيعة وهادئة.
* Shadows ناعمة.
* عدم الإفراط في Cards.
* عدم الإفراط في Gradients.
* استخدام محدود ومدروس للألوان.
* Primary action واضح.
* Secondary actions هادئة.
* Feedback واضح عند الضغط.
* Focus states واضحة.
* Error states غير عدوانية.

## Motion

استخدم Animations بين:

```text
180ms – 320ms
```

استخدم:

* Fade.
* Slide بسيط.
* Scale محدود.
* AnimatedSwitcher.
* Haptic feedback عند الحاجة.
* Reduced motion support.

ممنوع استخدام Animations ثقيلة أو استعراضية.

## Theme

* Light.
* Dark.
* System.
* تبديل فوري.
* حفظ الاختيار.
* Contrast مناسب.
* Semantic colors.
* Design tokens مركزية.

## Responsive

* SafeArea.
* منع Overflow.
* Keyboard handling.
* Text scaling.
* Touch targets مناسبة.
* Small screens.
* Large screens.
* RTL.
* LTR.

---

# 16. Localization

اللغات:

```text
Arabic — ar_EG
English — en_US
```

ممنوع أي User-facing hardcoded text.

كل النصوص تستخدم Translation Keys.

اللغة:

* تتبع الجهاز في أول تشغيل.
* يتم حفظ الاختيار.
* تتغير فورًا دون Restart.
* تدعم RTL وLTR بالكامل.

---

# 17. Shared Components

أنشئ:

## AppButton

يدعم:

* Primary.
* Secondary.
* Text.
* Destructive.
* Disabled.
* Loading.
* Icon.
* Full width.
* Accessibility label.

## AppTextField

يدعم:

* Label.
* Hint.
* Error.
* Prefix.
* Suffix.
* Focus.
* Keyboard type.
* Autofill.
* Text direction.
* Validation.

## AppPasswordField

يدعم:

* Show/hide.
* Autofill.
* Password rules.
* Confirm password.
* Secure behavior.

## AppErrorView

يدعم:

* Title.
* Description.
* Retry.
* Secondary action.
* Error types.

## AppEmptyView

يستخدم عندما يكون Empty State منطقيًا فقط.

## AppShimmer

كل شاشة مستقبلية تسترجع بيانات يجب أن تمتلك Shimmer مطابقًا لتكوينها.

في Authentication استخدم Button loading بدل Shimmer غير ضروري.

---

# 18. Authentication المطلوبة الآن

استخدم Supabase Auth.

الصفحات:

```text
Auth Gate
Login
Sign Up
Verify Email
Forgot Password
Reset Password
```

لا تنشئ صفحات مستقبلية فارغة.

---

# 19. Sign Up

الحقول:

* Full name.
* Email.
* Password.
* Confirm password.
* Terms and privacy consent.

لا يوجد:

* اختيار نوع الحساب.
* اختيار طريقة الاستخدام.
* اختيار طلب خدمة أو تنفيذ خدمة.
* اختيار Role.

بعد نجاح التسجيل:

* لا تسمح بالدخول قبل تفعيل البريد.
* انتقل إلى Verify Email.
* أنشئ Profile واحدًا فقط.
* لا تنشئ أي جدول Roles.
* لا تحفظ Password محليًا.

---

# 20. Email Verification

يجب دعم:

* Masked email.
* Resend verification.
* Resend cooldown.
* Check verification status.
* فحص التفعيل عند عودة التطبيق من الخلفية.
* Deep-link handling.
* Expired link.
* Invalid link.
* Already verified.
* Logout.
* استخدام بريد آخر.

المستخدم غير المفعل لا يدخل إلى أي Protected route.

---

# 21. Login

يحتوي على:

* Email.
* Password.
* Remember me.
* Forgot password.
* Login.
* Sign-up link.

يدعم:

* Validation.
* Loading.
* منع Double submission.
* Autofill.
* Show/hide password.
* Invalid credentials.
* Unverified email.
* Disabled account.
* Offline.
* Timeout.
* Rate limit.
* Session expiration.

لا تعرض رسائل تساعد على Account Enumeration.

---

# 22. Remember Me

Remember me لا يعني حفظ كلمة المرور.

ممنوع حفظ:

* Plain password.
* Encrypted password.
* أي نسخة من Password.

عند التفعيل:

* حفظ Session بصورة آمنة.
* استعادة Session.
* Refresh token من خلال Supabase.
* التحقق من تفعيل البريد.

عند عدم التفعيل:

* لا تحتفظ بجلسة دائمة بعد انتهاء جلسة التطبيق، وفق السلوك الآمن المتاح.
* استخدم Session abstraction قابلة للاختبار.
* وثّق السلوك على Android وiOS.

---

# 23. Auth Gate

عند تشغيل التطبيق:

1. Initialize configuration.
2. Initialize storage.
3. Initialize Supabase.
4. Read Remember Me.
5. Restore session.
6. Validate session.
7. Refresh session عند الحاجة.
8. Check email verification.
9. Load profile.
10. Select route.

الحالات:

```text
initializing
unauthenticated
authenticated_unverified
authenticated_verified
session_expired
configuration_error
offline_with_cached_session
```

ممنوع ظهور Login لحظة ثم الانتقال لشاشة أخرى بسبب Flicker.

---

# 24. Forgot Password

* Email field.
* Validation.
* Loading.
* Offline handling.
* Rate limit handling.
* Generic success message.
* Back to Login.
* Localized messages.

---

# 25. Reset Password

يتم الوصول إليها من Recovery Deep Link صالح فقط.

تحتوي على:

* New password.
* Confirm password.
* Password requirements.
* Show/hide.
* Update password.

تتعامل مع:

* Missing recovery session.
* Expired link.
* Invalid link.
* Already-used link.
* Network failure.
* Password policy failure.
* Success.

بعد النجاح:

* امسح Recovery state.
* وجّه المستخدم إلى Login أو Session flow الآمن.

---

# 26. Logout

Logout يجب أن:

* يستدعي Supabase sign out.
* يمسح Session.
* يمسح Authentication data الحساسة.
* يلغي Subscriptions.
* يعيد المستخدم إلى Login.
* يعمل حتى إذا كانت Session غير صالحة.
* يمنع بقاء التطبيق في حالة متضاربة.

---

# 27. Route Guards

أنشئ Guards تمنع:

* المستخدم غير المسجل من دخول Protected routes.
* المستخدم غير المفعل من دخول Verified routes.
* المستخدم المسجل من الرجوع إلى Login دون داعٍ.
* Recovery link غير الصالح من فتح Reset Password.
* التلاعب بالـRoutes.

---

# 28. Supabase Database

أنشئ Migration لجدول:

## profiles

```text
id uuid primary key references auth.users(id) on delete cascade
full_name text not null
preferred_locale text
theme_mode text
account_status text
execution_eligibility_status text
created_at timestamptz
updated_at timestamptz
```

لا تضف:

* user_type.
* account_type.
* role.
* roles array.
* requester flag.
* worker flag.

يكون الحساب موحدًا.

`execution_eligibility_status` لا يعني نوع الحساب، بل يحدد هل استوفى المستخدم متطلبات قبول المهام.

في مرحلة Authentication يمكن أن تكون القيمة الافتراضية:

```text
not_started
```

أنشئ Trigger آمن عند إنشاء `auth.users`:

* إنشاء Profile.
* أخذ `full_name` فقط من metadata بعد Validation.
* تعيين account status الافتراضية.
* تعيين execution eligibility إلى `not_started`.
* تحديد `search_path`.
* التعامل مع Duplicate بأمان.
* عدم قبول أي صلاحيات حساسة من Client metadata.

أنشئ Updated At Trigger.

---

# 29. Row Level Security

فعّل RLS على كل جدول.

في `profiles`:

* المستخدم يقرأ ملفه فقط.
* المستخدم يعدل الحقول المسموح بها في ملفه فقط.
* المستخدم لا يعدل `account_status`.
* المستخدم لا يعدل `execution_eligibility_status`.
* المستخدم لا يقرأ ملفات المستخدمين الآخرين من هذا الجدول.
* Anonymous user لا يقرأ البيانات.

أنشئ اختبارات أو SQL verification للتأكد من:

* User A لا يقرأ User B.
* User A لا يعدل User B.
* User A لا يغير حالة حسابه الحساسة.
* User A لا يغير أهلية تنفيذ المهام.
* Anonymous user لا يقرأ Profiles.

---

# 30. Security

التزم بالآتي:

* استخدام Supabase anon key فقط.
* عدم حفظ Password.
* عدم تسجيل Tokens.
* Secure Storage عند الحاجة.
* RLS على كل جدول.
* Session validation من Supabase.
* عدم الاعتماد على Local flags للحماية.
* Sanitized logging.
* عدم عرض Raw exceptions.
* عدم تخزين KYC داخل Profiles مستقبلًا.
* عدم السماح بقبول المهام قبل اكتمال KYC.
* عدم السماح للمستخدم بتغيير حالة أهليته بنفسه.

---

# 31. حالات واجهة Authentication

كل شاشة تغطي:

* Initial.
* Validation error.
* Loading.
* Success.
* Offline.
* Timeout.
* Server error.
* Rate limited.
* Invalid session.
* Expired link.
* Invalid deep link.
* Disabled account.
* Email unverified.

استخدم:

* Inline validation للحقول.
* Banner للحالة العامة.
* Dialog للقرارات المهمة.
* Snackbar للرسائل القصيرة.
* Full error view عند فشل الشاشة بالكامل.

---

# 32. اختبارات Authentication

## Unit Tests

اختبر Use Cases:

* Sign up.
* Sign in.
* Sign out.
* Send verification.
* Resend verification.
* Check verification.
* Forgot password.
* Reset password.
* Restore session.
* Refresh session.
* Load profile.

## Repository Tests

اختبر:

* Remote success.
* Remote exception.
* Offline state.
* Failure mapping.
* Local persistence.
* Remember me.

## Controller Tests

اختبر:

* Initial state.
* Validation.
* Loading.
* Success.
* Error.
* Double-submit prevention.
* Offline.
* Dispose.
* Navigation.
* Resend cooldown.
* Auth state changes.

## Widget Tests

اختبر:

* Login.
* Sign up.
* Error display.
* Loading button.
* Password visibility.
* RTL.
* English.
* Arabic.
* Dark Mode.
* Verify Email.
* Invalid Reset Link.

## Integration Tests

باستخدام Supabase local environment أو Test project:

* Sign up.
* Email verification routing.
* Login.
* Reset password.
* Session restore.
* Logout.
* RLS isolation.

ممنوع استخدام Production project في Tests.

---

# 33. فحص الجودة

نفّذ:

```bash
dart format --set-exit-if-changed .
flutter analyze
flutter test
```

وعند إعداد Coverage:

```bash
flutter test --coverage
```

لا تعتبر المرحلة مكتملة عند وجود:

* Analysis errors.
* Test failures.
* Tests متجاهلة بلا سبب.
* Warnings مهمة.
* Dead Code.
* Placeholder.
* Strings غير مترجمة.
* Secrets.
* RLS ناقصة.
* Routes غير محمية.
* Runtime crash معروف.

---

# 34. Git Workflow

إذا لم يوجد Git repository:

* قم بتهيئته.
* أنشئ `.gitignore`.
* لا تضف Secrets.

بعد Foundation:

```text
chore: initialize production app foundation
```

بعد Authentication:

```text
feat(auth): complete unified account authentication
```

لا تعمل Commit قبل نجاح Analyze وTests.

---

# 35. ملخص Foundation

بعد Foundation قدم:

```text
Foundation Summary

1. Architecture created
2. Core systems implemented
3. Shared components implemented
4. Theme implementation
5. Localization implementation
6. Network handling
7. Error handling
8. Supabase initialization
9. Tests added
10. Commands executed
11. Analysis result
12. Test result
13. Git commit hash
```

بعد نجاح Foundation انتقل إلى Authentication مباشرة.

---

# 36. ملخص Authentication

بعد Authentication قدم:

```text
Authentication Feature Summary

1. Scope completed
2. Pages implemented
3. User flows implemented
4. Unified account model
5. Domain layer
6. Data layer
7. Presentation layer
8. Supabase migration
9. RLS policies
10. Deep-link handling
11. Remember-me behavior
12. Error states
13. Loading states
14. Offline handling
15. Localization
16. Light/Dark mode
17. Accessibility
18. Tests added
19. Test results
20. Flutter analyze result
21. Files created and modified
22. Manual QA checklist
23. External configuration requirements
24. Git commit hash
25. Known limitations
```

Known limitations يجب أن تكون:

```text
None in implemented scope
```

إلا إذا كانت مرتبطة بإعداد خارجي حقيقي مثل:

* Production domain.
* Signing certificates.
* SMTP provider credentials.

---

# 37. Definition of Done

لا تعتبر Authentication مكتملة إلا إذا:

* Sign up يعمل.
* لا يوجد اختيار نوع حساب.
* يتم إنشاء Profile موحد.
* Email verification enforced.
* Unverified users blocked.
* Resend verification يعمل.
* Resend cooldown يعمل.
* Login يعمل.
* Invalid credentials handled.
* Remember me يعمل دون حفظ Password.
* Session restoration تعمل.
* Forgot password يعمل.
* Reset deep link يعمل.
* Expired link handled.
* Logout يعمل.
* Auth listener يعمل.
* Route guards تعمل.
* Offline banner يعمل.
* Errors مترجمة.
* Loading states كاملة.
* Double taps blocked.
* Light mode يعمل.
* Dark mode يعمل.
* Arabic تعمل.
* English تعمل.
* RTL سليم.
* RLS مفعلة.
* المستخدم يرى ملفه فقط.
* المستخدم لا يعدل حالة حسابه الحساسة.
* المستخدم لا يعدل أهلية تنفيذ المهام.
* Tests ناجحة.
* Analyze نظيف.
* لا يوجد TODO.
* لا يوجد Placeholder.
* لا يوجد Hardcoded user-facing text.
* Git commit تم.

---

# 38. قاعدة التوقف

بعد اكتمال Foundation وAuthentication:

توقف.

لا تبدأ Onboarding.

لا تبدأ KYC.

لا تبدأ Unified Home.

لا تبدأ أي Feature أخرى.

اعرض الملخص النهائي، ثم اكتب:

```text
Foundation and Authentication are complete.

The application uses one unified user account. The same account will be able to request services and perform services after completing the required identity verification.

I have stopped before Onboarding and will not continue until explicit approval.
```

ثم انتظر الموافقة.

---

# 39. ابدأ التنفيذ

ابدأ بالترتيب التالي:

1. افحص المشروع الحالي إن كان موجودًا.
2. راجع Flutter وDart versions.
3. راجع Package compatibility.
4. أنشئ Foundation.
5. أنشئ Design System.
6. أنشئ Theme وLocalization.
7. أنشئ Network وError handling.
8. أنشئ Supabase initialization.
9. أضف Tests.
10. نفّذ Format وAnalyze وTests.
11. أصلح جميع المشاكل.
12. أنشئ Foundation commit.
13. قدم Foundation Summary.
14. نفّذ Authentication كاملة.
15. أنشئ Profile migration.
16. أنشئ RLS policies.
17. أضف Deep Links.
18. أضف Authentication tests.
19. نفّذ Format وAnalyze وTests.
20. أصلح كل المشاكل.
21. أنشئ Authentication commit.
22. قدم Authentication Summary.
23. توقف قبل Onboarding.

لا تقدم خطة فقط.

ابدأ التنفيذ الفعلي داخل المشروع، وأنهِ Foundation وAuthentication بالكامل.
