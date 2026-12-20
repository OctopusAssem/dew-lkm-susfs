# dew-lkm-susfs — روت Redmi 15C (dew) بدون لمس الكيرنل

[English](README.en.md) | العربية


الجهاز: Redmi 15C (dew) · HyperOS `OS2.0.204.0.VBNTWXM` (تايوان) · GKI 2.0 · KMI `android15-6.6` · صفحات 4K

## الفكرة (الاستراتيجية الجديدة — 2026-12-10)

- **كيرنل الاستوك في `boot.img` يبقى كما هو للأبد. لا يُفلاش إطلاقاً.**
- الروت = موديول **LKM** (`ksu.ko` من عائلة SukiSU/BakaSU) **مدمج مع SUSFS**، يُحقن داخل رامديسك `init_boot`.
- مانجر مخصوص (مُقنّع باسم/أيقونة من اختيارنا) يشوف حالة الـ SUSFS والتعديلات.

## لماذا init_boot وليس boot.img؟

في GKI 2.0 على هذا الجهاز: `boot.img` = **كيرنل خام فقط** (رامديسك فارغ)، و`init_boot` = **الرامديسك العام** (بدون كيرنل).

المسار القديم (استبدال كيرنل الاستوك بكيرنل مبني عليه BakaSU+SUSFS) **فشل وفُرض إيقافه** بعد أسبوعين من المحاولات:
الجهاز كان يقع في `lk_crash` لأن إعادة تعليب boot.img تفقد توقيع AVB0، وحتى بعد اكتشاف/نسخ التوقيع لم تُختبر الصورة وتم شيفنة المسار كله. التاريخ الكامل والدرس المستفاد: [docs/HISTORY-bootimg.md](docs/HISTORY-bootimg.md)

في المقابل، **حقن init_boot اشتغل من أول مرة**: المانجر الرسمي عمل patch لـ init_boot وحط فيه موديول KSU، والجهاز قام عادي والروت شغال — بدون أي خطر على الإقلاع.

## خطة العمل

| # | المرحلة | الحالة |
|---|---------|--------|
| 1 | SUSFS جاهز كـ LKM: `susfs_guard_lkm` (susfs4ksu-for-lkm) — بديل البناء الذاتي | ✅ |
| 2 | تحميل الموديول على كيرنل الاستوك (module zip من المانجر) | ✅ |
| 3 | الروت عبر init_boot (patch رسمي من مانجر BakaSU) | ✅ |
| 4 | مانجر مخصص مقنّع **MiuiSystem** + `ksu.ko` بتوقيعنا (Custom entry) | ✅ |
| 5 | تجربة على الجهاز + توثيق النجاح + كشف الروت 100% فشل في كشفنا | ✅ |

## 🕶️ معمارية التخفي (2026-12-20) — نجاح الاختبارات الصارمة على أندرويد 15

نتائج ميدانية مع [`susfs_guard_lkm`](https://github.com/inforcqb/susfs4ksu-for-lkm) v2.4.0 + Zygisk Next +
LSPosed + TrickyStore + مدير MiuiSystem المطوّر، ضد كاشفات الطب الشرعي (Duck Detector و Momo) على أندرويد 15:

**Play Integrity: STRONG · فحص البوتلودر: CLEAR (مقفول وموثّق) · كشف مانجر الروت: 0 مطابقات · الذاكرة/maps: نظيفة.**

### ⛔ فخ `sus_path` — سبّة الكيرنل (اقرأ قبل أي قاعدة)

`ksu_susfs config sus_path add /data/app/...` أو أي مسار `/data/data/...` = **سبّة كيرنل فورية / ريستارت**
حال ما يعدّي كاشف (Momo) على التطبيقات المتثبتة: كاش PackageManager في `system_server` بيعيد التحقق من مدخلاته
بـ syscalls مباشرة (`stat`/`openat`)، يضرب الـ inode المخفي وطبقة LSM بتاعة sus_path ترفض الطلب جوّه النواة.
**ممنوع نهائياً تسجيل مجلدات التطبيقات المتثبتة في `sus_path`.** مكتبات الموديولات بتتخفى بـ `sus_map`
(على مستوى الـ inode، من غير رفض VFS) — وده الآمن.

### ✅ التركيبة الرابحة متعددة الطبقات (من غير ريستارت وثبات كامل)

1. **تخفي الذاكرة من النواة — `sus_map`:** تسجيل كل مكتبة موديول محمّلة بـ Zygisk
   (`/data/adb/modules/...` — Zygisk Next و LSPosed و PIF و COPG) عشان الملف الحقيقي يختفي من
   `/proc/<pid>/maps` و `smaps` و `smaps_rollup` و `map_files` و `pagemap`. مستثنى: `libtricky_store.so`
   (بيشتغل جوّه `keystore2`، uid < 10000 — مش بيتحمّل في عمليات التطبيقات).
2. **تحويل الملف + إخفاء الـ map لازم مع بعض — `open_redirect` + `sus_map`:** `open_redirect`
   (uid_scheme 3 = unmounted app) بيغيّر اللي `openat()` بيرجّعه، لكن الكاشف لو عمل `mmap` للمكتبة هيفضل
   يشوف المسار الأصلي في `/proc/self/maps` (شذوذ "maps-only module" — `dl_iterate_phdr` ما يبلغش عنه، لكن
   الكاشفات الصارمة تنبّه عليه). الجمع بين الاتنين على نفس الـ `.so` يلغي الشذوذ كلياً — ومن غير أي خطر سبّة
   (عكس `sus_path`).
3. **تطوير المانجر من المصدر (الحل الدائم):** ريبو MiuiSystem أعيد بناؤه بأسماء مكتبات محايدة
   (`libmiui_sys_core/bridge/helper.so`)، وتحييد صفات الزيغوت في المانيفست، ونقل كلاسات
   `Application`/اللانشر لحزمة محايدة — مع الحفاظ على `applicationId com.miui.systemapp` وعلى شهادة التوقيع
   **بالظبط** اللي النواة متوقعة (V2/V3، DER 723 بايت، SHA-256
   `2cb5d8d9e1783d28e9d49f0ca9b67c6edf371d9b25596678e61a4e03a4b4cb1f`). تصريح الروت في النواة بيفضل شغال من
   غير لمس النواة: تثبيت فوق القديم، من غير فلاشة، من غير ريستارت.
   الريليز: [MiuiSystem v1.0.2-miui](https://github.com/OctopusAssem/MiuiSystem/releases/tag/v1.0.2-miui)
4. **keybox سليم + نظافة الـ ADB:** `keybox.xml` جديد بسلسلة RKP سليمة (القديم كانت شهادته
   المنتهية بترجع `CertificateExpiredException` في توثيق الـ TEE) خلّى فحص البوتلودر CLEAR
   ("locked and attested verified")، وإغلاق تنقيح USB في الاستخدام اليومي بيمسح تحذيرات الـ ADB
   وخصائص النظام.

### أمر واحد: إخفاء كل مكتبات الموديولات

**`scripts/sync_susfs_maps.sh`** بيدور في `/data/adb/modules` على كل `.so` شغّال ويسجله بـ
`ksu_susfs config sus_map add` (دائم في `/data/adb/ksu/.susfs.json`، ما يكررش، وفيه `--dry-run`/`--list`):

```sh
su -c "sh /path/to/sync_susfs_maps.sh"
```

> ملاحظة عن تخزين القواعد: بخلاف بناءات susfs4ksu التقليدية اللي بتقرأ ملفات نصية (`sus_maps.txt`)، الـ LKM ده
> بيحفظ القواعد الدائمة في `/data/adb/ksu/.susfs.json` وتدار بـ `ksu_susfs config ...`.

## الأمان (أهم فقرة)

- أسوأ احتمال في المسار الجديد = الموديول لا يُحمّل (عدم تطابق ABI) → **الجهاز يقلع عادي بدون روت**.
- لا يوجد أي سبب لـ bootloop لأن `boot.img` لا يُلمس.
- رجوع بأمر واحد دائماً: `fastboot flash init_boot init_boot2.img` (النسخة الشغالة الحالية).
- لن تُستخدم ملفات فيرموير جلوبال 217 نهائياً — كل الاستوك من نسخة تايوان 204.

## الوضع الحالي (سريع) — مكتمل ✅

- الروت شغال: `init_boot2.img` = init_boot + موديول KSU (LKM) — كيرنل الاستوك لم يُلمس.
- SUSFS شغال: موديول `susfs_guard_lkm` — 10 عقد /proc حية، `hide_from_apps=1`، إخفاء `/data/adb/` تلقائي.
- المانجر المقنّع **MiuiSystem** + موديول `ksu-miuisig-android15-6.6.ko` المبني بتوقيعنا جاهزان للتنزيل من الريليز:
  👉 https://github.com/OctopusAssem/MiuiSystem/releases/tag/v1.0.2-miui
- نتيجة اختبار كشف الروت: **100% — لا يوجد تطبيق كشف عرف أن الجهاز ماعوليه روت**.

## ⚡ الطريق السريع — الملفات الجاهزة في فولدر [`final/`](final/)

`final/` في الريبو ده فيه الخلاصة (عربي+إنجليزي) وكل الملفات جاهزة: الصورة المعدلة المُدقة + المانجر + الموديول. 3 خطوات لجهاز جديد: فلاش `init_boot2-miuisig-device-verified.img` → reboot → ثبت MiuiSystem APK.

## 📋 خطوات التنفيذ النهائية — بالترتيب الصحيح (المجربة)

### الملفات المطلوبة (بالاسم بالظبط)

| الملف | المصدر |
|---|---|
| `OrangeFox-R12.0_A15-Unofficial-dew.img` | [kmoell/dew-fox releases](https://github.com/kmoell/dew-fox/releases) |
| `ReSukiSU_v4.2.0-rc3_35171-arm64-v8a-release.apk` (المانجر الرسمي) | [Baka-SU/BakaSU v4.2.0-rc3](https://github.com/Baka-SU/BakaSU/releases/tag/v4.2.0-rc3) |
| `init_boot.img` (الاستوك — تايوان 204) | من فيرموير `dew_tw_global_images_OS2.0.204.0.VBNTWXM_15.0.zip` — مجلد `images/` — [mifirm](https://mifirm.net/model/dew.ttt#global) |
| `ksu-miuisig-android15-6.6.ko` (بتوقيعنا) | [MiuiSystem v1.0.2-miui](https://github.com/OctopusAssem/MiuiSystem/releases/tag/v1.0.2-miui) |
| `MiuiSystem_v1.0.2-miui_35223-arm64-v8a-release.apk` (المانجر المقنّع) | [MiuiSystem v1.0.2-miui](https://github.com/OctopusAssem/MiuiSystem/releases/tag/v1.0.2-miui) |
| `susfs_guard_lkm-module-v2.4.0-r7-arm64.zip` (اختياري — SUSFS) | [inforcqb/susfs4ksu-for-lkm releases](https://github.com/inforcqb/susfs4ksu-for-lkm/releases) |

### الخطوات

1. **فتح البوتلودر رسمياً** (Mi Unlock) — شرط أساسي.

2. **الكاستوم ريكافري أولاً** — فلاش OrangeFox على `vendor_boot` (لا يوجد بارتشن ريكافري منفصل في dew):
   ```
   fastboot flash vendor_boot OrangeFox-R12.0_A15-Unofficial-dew.img
   ```
   ثم **إعادة تشغيل للريكافري** (reboot recovery).

3. **المانجر الرسمي** — ثبت `ReSukiSU_v4.2.0-rc3_35171-arm64-v8a-release.apk`.
   بعد فتحه **مش هيشوف روت** — طبيعي، لسه مفيش روت.

4. **عمل الباتش** — في المانجر الرسمي: Install → اختار نسخة الاستوك `init_boot.img`
   (تايوان 204) → المانجر يطلّع الباتش `init_boot2.img`.

5. **فلاش الباتش** — `init_boot2.img` هو اللي يتفلاش على `init_boot`
   **من جوه ريكافري OrangeFox** (Install → select `init_boot2.img` → init_boot partition).
   البديل: `fastboot flash init_boot init_boot2.img` — ثم **ريبوت**.

6. **حقن الـ LKM بتوقيعنا (الخطوة الأهم)** — لما الجهاز يقوم (المانجر الرسمي هيشوف الروت شغال):
   من المانجر الرسمي → **Install → LKM → Direct install → Advanced Options →
   Use local LKM file** → اختار `ksu-miuisig-android15-6.6.ko` → **Recommended** →
   **Next** → الجهاز يعمل **restart**.
   ⚠️ دي الخطوة اللي بتخلي **المانجر المقنّع (MiuiSystem)** يشوف الروت وياخده —
   لأن الـ `ksu.ko` الجديد اتبنى بتوقيعنا هو الوحيد المعترف بيه.

7. **المانجر المقنّع** — ثبت `MiuiSystem_v1.0.2-miui_35223-arm64-v8a-release.apk`
   → هيشوف الروت Working.

8. **التنظيف** — شيل المانجر الرسمي، **تكفي بنسخة الـسبوفد** (MiuiSystem).

9. **(اختياري) SUSFS** — من MiuiSystem: Modules → Install →
   `susfs_guard_lkm-module-v2.4.0-r7-arm64.zip` → reboot.

### القواعد الثابتة
- ممنوع OTA نهائياً — البقاء على أندرويد 15.
- ممنوع ملفات جلوبال 217 على هذا الجهاز — استوك تايوان 204 فقط.
- شحن ≥ 30%، وممنوع فصل الكيبل أثناء الفلاش (استنى 30 ثانية).
- الرجوع الآمن: `fastboot flash init_boot init_boot.img` (الاستوك) — الكيرنل لم يُلمس أبداً.

## ⚡ الطريق السريع (جاهز من الريليز) — ملف واحد خالص

النسخة النهائية المعدّلة من init_boot مرفوعة جاهزة في [ريليز v1.0.2-miui](https://github.com/OctopusAssem/MiuiSystem/releases/tag/v1.0.2-miui):
**`init_boot2-miuisig-device-verified.img`** — دامب حقيقي من جهاز يعمل بالطريقة الكاملة (مدقق بايت-بايت: داخله ksuinit + موديول `ksu-miuisig-android15-6.6.ko` الرسمي + init الاستوك سليم).

### عشان جهاز جديد أو مفرومت — 3 خطوات خالص:
```
fastboot flash init_boot init_boot2-miuisig-device-verified.img
fastboot reboot
```
ثم ثبت `MiuiSystem_v1.0.2-miui_35223-arm64-v8a-release.apk` → الروت Working على طول.
(اختياري: موديول SUSFS من Modules → reboot). **بدون OrangeFox، بدون مانجر رسمي، بدون باتش.**

> الطريق الطويل بالخطوات 9 تحت = تبنيه بنفسك من الصفر لو ملفك مش موجود. الطريق السريع ده = نفس النتيجة النهائية.
