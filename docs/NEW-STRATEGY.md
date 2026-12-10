# الاستراتيجية النهائية: SUSFS كموديول LKM فوق الكيرنل الاستوك

## الحقيقة التقنية المثبتة (مسح 2026-12-10)

1. **جوهر SUSFS = كود جوه الكيرنل** (`fs/susfs.c` + تعديلات fs/stat.c, fs/namei.c... من simonpunk/susfs4ksu).
   - ريبو BakaSU (`Baka-SU/BakaSU`, انتقل من ReSukiSU) في Kconfig فيه `CONFIG_KSU_SUSFS` لكن الـ Kbuild
     يفشل عمداً لو الكيرنل الهدف مفيهوش `fs/susfs.c`: `$(error You should integrate susfs in your kernel.)`
2. **بناء LKM الرسمي (BakaSU وSukiSU-Nova الاثنين) بدون SUSFS**:
   - BakaSU: `ddk-lkm.yml` — `CONFIG_KSU=m CONFIG_KSU_MULTI_MANAGER_SUPPORT=y CONFIG_KSU_TRACEPOINT_HOOK=y`
   - SukiSU-Nova: `ddk-lkm.yml` — `CONFIG_KSU=m CONFIG_KPM=y`
   - وده بالضبط سبب إن موديول الروت الحالي على الجهاز (init_boot2.img) مفيهوش susfs.
3. **المانجر الرسمي بيقبل ملف .ko مخصوص** (`LkmSelection.LkmUri` — Install → LKM → Select file) — مفيد لو احتجنا نبني ksu.ko بنفسنا.

## الحل المطبق: susfs4ksu-for-lkm (susfs_guard_lkm)

ريبو **`inforcqb/susfs4ksu-for-lkm`** = نقل (port) كامل لـ susfs4ksu **كموديول LKM** شغال
**فوق كيرنل استوك بدون إعادة كومبايل**، بـ:
- inline hooks عبر `patch_memory` (من SukiSU-Ultra) + حل الرموز عبر **KallRecon** (kallsyms بدون رموز مصدّرة)
- ريليزات جاهزة لكل KMI — **`susfs_guard_lkm-android15-6.6.ko`** (4.9MB، آخر إصدار v2.4.0-r7)
- **موديول KernelSU جاهز للفلاش**: `susfs_guard_lkm-module-<tag>-arm64.zip` — يُفلاش من المانجر،
  يقرأ `/proc/sys/kernel/osrelease` ويحمل الـ `.ko` المناسب عند post-fs-data (أو early_load)،
  ويتخطى الحمل لو susfs موجود أصلاً، ويُلغي بنقل الموديول من المانجر = **صفر خطر**.
- واجهة التحكم = عقد `/proc/susfs_*` (القواعد sus_path/sus_mount/sus_kstat... تنزل من خلالها).

## خطة التجربة على الجهاز (صفر مخاطر)

| # | خطوة | فشلها يعني |
|---|------|-----------|
| 1 | نزّل `susfs_guard_lkm-module-v2.4.0-r7-arm64.zip` من الريليز | — |
| 2 | مانجر BakaSU → Modules → Install from storage → اختر الزيب | — |
| 3 | إعادة تشغيل | — |
| 4 | فحص: `su -c "dmesg | grep -i susfs"` + `ls /proc/susfs_*` + شاشة SUSFS في المانجر | لو الـ insmod فشل (عدم تطابق ABI/صفحات) = الجهاز يقلع عادي بدون روت فقط؛ امسح الموديول وانتهى |
| 5 | لو شغال: نضبط قواعد الإخفاء (sus_path لـ /data/adb، mounts، uname spoof...) | — |
| 6 | لو شاشة SUSFS في المانجر ما اشتغلتش: التحكم عبر `/proc/susfs_*` مباشرة | — |

## بناء خاص بنا (احتياطي — لاحقاً عند الحاجة)

- ksu.ko خاص = نفس وصفة `ddk-lkm.yml` الرسمية داخل حاوية `ghcr.io/ylarod/ddk-min:android15-6.6-20260828`
  (هناك تعلمنا درس: علامات الـ choice ما توصلش للـ preprocessor عبر أمر make — انظر run فاشل 48520545004:
  `#error Unsupported hook type` في preinit/init — يلزم حلها بكتابة .config أو KCFLAGS).
- susfs LKM خاص = ممكن نبني من سورس susfs4ksu-for-lkm نفسه (ريبو مفتوح GPL-2.0).

> القرار: **نبدأ بالموديول الجاهز** — أسرع طريق لروت + SUSFS كامل على كيرنل الاستوك.
