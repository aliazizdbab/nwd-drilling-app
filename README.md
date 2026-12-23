# NWD Drilling Operations Suite (Android & Windows)

تطبيق هندسي ومتكامل لعمليات حفر وصيانة الآبار (NWD)، مبني بـ **Flutter** ليعمل بكفاءة عالية على **أندرويد وويندوز** مع دعم كامل للعمل بدون إنترنت (**Offline-First**)، والمزامنة مع **Firebase**، وتسجيل الدخول بحسابات **Google**، ونظام صلاحيات من **5 مستويات**، وتحديث تلقائي عبر **GitHub Releases**.

## المميزات والوحدات (14 وحدة متكاملة)
1. **النظرة العامة (Overview):** اختيار الحفارة والبئر، مراقبة جميع الحفارات والآبار، ملخص تسليم الوردية للواتساب، وتقرير PDF.
2. **حصر المواسير (Pipe Tally):** جدول حصر تفاعلي مع كتالوج API وتصدير Excel.
3. **مجموعة قاع البئر (BHA Builder):** مستشار نقطة التعادل (Neutral Point / WOB) + كتالوج IFP/Drillco.
4. **السعات والهيدروليكا (Hydraulics):** سعات المواسير والحلقي، الـ Washout، مضخات Triplex/Duplex، فوهات الدقاق (TFA, ΔP, HHP, HSI, Impact)، السرعة الحلقية (AV)، والـ ECD.
5. **جدول الرحلة (Trip Sheet):** مراقبة Trip Tank (POOH/RIH — Open/Closed End) وتنبيهات الانحراف.
6. **مؤقت الضخ وعداد الأشواط (Pump Timer):** مؤقت حي مع أهداف Bottoms-Up والدوران الكامل.
7. **شاشة الحفار (Driller HUD):** تحكم فوري بـ `+Stand / -Stand / +Joint / -Joint` وفحص التدفق `Flow Check`.
8. **مركز التنبيهات والأمان (Safety Alerts):** حدود الأمان والتنبيهات الصوتية والاهتزاز.
9. **مخطط البئر التفاعلي (Wellbore Schematic):** رسم حي للغلاف والحذاء والحفرة المفتوحة والـ BHA.
10. **يوميات الوردية (Shift Journal):** سجل الورديات النهارية والليلية.
11. **الحاسبات الهندسية المتقدمة (Engineering Suite):** ورقة القتل (Kill Sheet + جدول تدرج الضغط)، توازن سدادة الأسمنت، الاستعصاء (Free Point & Overpull)، تثقيل الطين والـ Slug، أسمنت الأغلفة، والمسح الاتجاهي (Minimum Curvature TVD/DLS).
12. **كتيب الحفار (Handbook):** محرك بحث في جداول API/IFP القياسية.
13. **التقرير التفاعلي (Live Report):** تصدير PDF، Excel، ونسخ احتياطي JSON.
14. **الإدارة والصلاحيات (Admin & RBAC):**
    - **الحفار (Driller):** صلاحية افتراضية فورية عند الدخول بحساب Google.
    - **التولبوشر (Toolpusher):** تعديل مواصفات البئر والـ BHA والمضخات.
    - **السبرفايزر (Supervisor):** الاطلاع على جميع الحفارات والآبار + اعتماد وقفل التقارير.
    - **الإدارة العامة (General Management):** متابعة جميع الحفارات والآبار + إدارة صلاحيات المستخدمين.
    - **المطورين (Developers):** تحكم كامل بالنظام والتحديثات الإجبارية وسجل التدقيق.

## خطوات ربط Firebase و GitHub Releases
1. **إنشاء وربط Firebase:**
   ```bash
   firebase login
   dart pub global activate flutterfire_cli
   flutterfire configure --platforms=android,windows
   firebase deploy --only firestore:rules
   ```
2. **تفعيل Google Sign-In:**
   - من Firebase Console → Authentication → Sign-in method → فعّل **Google**.
   - لنسخة ويندوز: مرّر معرف عميل OAuth Desktop عبر:
     `--dart-define=NWD_WINDOWS_GOOGLE_CLIENT_ID=<YOUR_CLIENT_ID>`
3. **الرفع إلى GitHub وإطلاق نسخة تلقائية:**
   ```bash
   git init && git add . && git commit -m "Initial NWD Drilling Suite v1.0.0"
   gh repo create nwd-drilling-app --public --source=. --push
   git tag v1.0.0 && git push origin v1.0.0
   ```
   سيقوم **GitHub Actions** تلقائياً ببناء ملف `NWD-Drilling-Android-v1.0.0.apk` ومثبت `NWD-Drilling-Windows-Setup-v1.0.0.exe` ونشرهما في **GitHub Releases** للتحديث التلقائي من داخل التطبيق.
