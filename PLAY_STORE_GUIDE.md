# دليل رفع تطبيق «نور القرآن والسنة» على متجر Google Play

تم تجهيز التطبيق بالإصدار **`v6.0.0+7`** مع نسختين جاهزتين:
1. **`noor-quran-sunnah-v6.0.0.apk`** — للتثبيت المباشر على الهواتف.
2. **`noor-quran-sunnah-v6.0.0.aab`** — حزمة Android App Bundle المخصّصة للرفع على **Google Play Console**.

---

## 1) توقيع ملف AAB بمفتاح النشر الخاص بك (إلزامي لمتجر Google Play)

> لأسباب أمنية، لا نرفع مفتاح توقيع خاص إلى مستودع GitHub العام. إذا كان ملف AAB موقّعاً بمفتاح التجربة (`debug`) فسيطلب منك متجر Google Play إعادة توقيعه بمفتاح خاص (`upload keystore`).

### الطريقة السهلة عبر GitHub Secrets (مُوصى بها):
1. على جهازك، أنشئ مفتاح التوقيع الخاص بك مرة واحدة فقط (واحتفظ بنسخة احتياطية آمنة منه):
   ```bash
   keytool -genkey -v -keystore upload-keystore.jks \
     -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
2. حوّل الملف إلى Base64:
   - على Linux/macOS:
     ```bash
     base64 -w 0 upload-keystore.jks
     ```
   - على Windows PowerShell:
     ```powershell
     [Convert]::ToBase64String([IO.File]::ReadAllBytes("upload-keystore.jks"))
     ```
3. في مستودع GitHub اذهب إلى **Settings → Secrets and variables → Actions** وأضف المتغيرات الأربعة:
   - `ANDROID_KEYSTORE_BASE64`: ناتج الأمر السابق
   - `ANDROID_KEYSTORE_PASSWORD`: كلمة مرور ملف الجافا
   - `ANDROID_KEY_ALIAS`: `upload`
   - `ANDROID_KEY_PASSWORD`: كلمة مرور المفتاح
4. شغّل Workflow **`Build Android Release APK & Play Store AAB`** يدوياً (`Run workflow`) — سيخرج لك ملف **`noor-quran-sunnah-v6.0.0.aab`** موقّعاً جاهزاً للرفع المباشر على Google Play!

### الطريقة المحلية (بدون GitHub Secrets):
أنشئ ملف `android/key.properties` (مضاف إلى `.gitignore` ولا يُرفع أبداً):
```properties
storePassword=YOUR_STORE_PASSWORD
keyPassword=YOUR_KEY_PASSWORD
keyAlias=upload
storeFile=/path/to/upload-keystore.jks
```
ثم شغّل:
```bash
flutter build appbundle --release
```

---

## 2) بيانات نموذج Google Play Console الجاهزة

- **اسم التطبيق:** نور القرآن والسنة
- **معرّف الحزمة (`applicationId`):** `com.abdoehany.noor_islamic_app`
- **التصنيف:** الكتب والمراجع (`Books & Reference`)
- **التقييم العمري:** مناسب للجميع (`Everyone`)
- **أمان البيانات (`Data Safety`):** التطبيق **لا يجمع ولا يشارك أي بيانات شخصية** (No data collected, no data shared).
- **سياسة الخصوصية:** تم تضمين صفحة كاملة داخل التطبيق في **الإعدادات ← سياسة الخصوصية والأذونات**. استضف نفس النص على رابط عام (مثل GitHub Pages أو Google Sites) وأدخله في صفحة `Privacy Policy` في Play Console.
- **مراجعة الأذونات الحساسة في Play Console:**
  - **`FOREGROUND_SERVICE_SPECIAL_USE`**: السبب المقترح للنسخ:
    > Periodic Islamic dhikr reminder service requested and toggled by the user to keep scheduled floating reminders reliable across Android battery restrictions.
  - **`USE_FULL_SCREEN_INTENT`**: السبب المقترح للنسخ:
    > Optional user-enabled lock-screen Islamic dhikr reminder card that wakes the screen briefly to display the selected remembrance text when the device is locked, with immediate dismiss and auto-close controls.
  - **`SCHEDULE_EXACT_ALARM`**: يُستخدم لتوقيت التذكير بالدقيقة وفق الفترة التي يختارها المستخدم.

---

## 3) دعم وتواصل المطور
- **المطور:** عبده هانى
- **هاتف / واتساب:** `01003454792` (`https://wa.me/201003454792`)
