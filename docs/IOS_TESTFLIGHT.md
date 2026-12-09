# تجربة التطبيق على الآيفون عبر TestFlight

البناء يتمّ تلقائياً على أجهزة Mac لدى GitHub Actions (ملف `.github/workflows/ios.yml`)، فلا تحتاج جهاز Mac.

- كل دفعة (push) تبني التطبيق دون توقيع للتأكد من أنه يُترجَم بلا أخطاء.
- الرفع إلى TestFlight يحدث عند الدمج في `main` أو عند التشغيل اليدوي، بشرط إضافة المفاتيح أدناه.

## 1. حساب Apple Developer
1. سجّل في https://developer.apple.com/programs/enroll (‏99 دولاراً سنوياً، يحتاج Apple ID مفعّل عليه التحقق بخطوتين).
2. الموافقة قد تأخذ حتى 48 ساعة.

## 2. معرّف التطبيق (Bundle ID)
1. في https://developer.apple.com/account/resources/identifiers اضغط **+** ← **App IDs** ← **App**.
2. اكتب الوصف `Hassala` والمعرّف بصيغة **Explicit**، مثلاً `com.اسمك.hassala` (بأحرف إنكليزية، ويجب أن يكون فريداً عالمياً).
3. في GitHub: **Settings ← Secrets and variables ← Actions ← Variables** أضف متغيراً باسم `IOS_BUNDLE_ID` وقيمته المعرّف نفسه.

## 3. سجل التطبيق في App Store Connect
1. في https://appstoreconnect.apple.com ← **Apps** ← **+** ← **New App**.
2. المنصة iOS، الاسم مثلاً «حصّالة - مصاريفي» (يجب أن يكون غير مستخدم في المتجر)، اللغة الأساسية العربية، واختر الـ Bundle ID من الخطوة 2، و SKU أي نص مثل `hassala`.

## 4. مفتاح App Store Connect API
1. App Store Connect ← **Users and Access** ← **Integrations** ← **App Store Connect API** ← **Team Keys** ← **+**.
2. الاسم `GitHub CI` والصلاحية **Admin** (مطلوبة ليُنشئ شهادة التوقيع تلقائياً).
3. نزّل ملف `.p8` (يُنزَّل مرة واحدة فقط) واحفظ **Key ID** و **Issuer ID** الظاهرين في الصفحة.
4. **Team ID** تجده في https://developer.apple.com/account ← **Membership details**.

## 5. الأسرار في GitHub
في **Settings ← Secrets and variables ← Actions ← Secrets** أضف (لا تضعها في أي ملف أو رسالة):

| الاسم | القيمة |
|---|---|
| `ASC_KEY_ID` | Key ID |
| `ASC_ISSUER_ID` | Issuer ID |
| `ASC_PRIVATE_KEY` | محتوى ملف `.p8` كاملاً (افتحه بمحرر نصوص وانسخ كل الأسطر) |
| `APPLE_TEAM_ID` | Team ID |

## 6. البناء والرفع
- **Actions ← iOS ← Run workflow** (يظهر الزر بعد دمج الفرع في `main`)، أو ادمج في `main`.
- بعد نجاح البناء بنحو 10–30 دقيقة تظهر النسخة في App Store Connect ← **TestFlight**.

## 7. التنصيب على الآيفون
1. في App Store Connect ← TestFlight ← **Internal Testing** أنشئ مجموعة وأضف بريدك.
2. نزّل تطبيق **TestFlight** من App Store على الآيفون، وافتح الدعوة من بريدك، ثم **Install**.
3. كل نسخة صالحة 90 يوماً، وكل بناء جديد يظهر تلقائياً للتحديث.
