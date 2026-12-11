# 🎯 الملفات الجاهزة — روت Redmi 15C (dew) كامل

آخر تحديث: 2026-12-11 · الفيرموير: HyperOS `OS2.0.204.0.VBNTWXM` (تايوان، أندرويد 15)

## الخلاصة

الروت على هذا الجهاز = **موديول LKM جوه init_boot** (الكيرنل الاستوك في boot.img لم يُلمس — صفر بوتلوب):
`init_boot` المعدل فيه لودر `ksuinit` بيحمّل موديول **BakaSU/KernelSU** بتوقيعنا، وبعده موديول **SUSFS** يخفي الروت. النتيجة: **100% بدون كشف** في كل تطبيقات كشف الروت، والمانجر الوحيد المقبول = نسختنا المقنّعة **MiuiSystem**.

## الملفات (كلها هنا وفي [الريليز](https://github.com/OctopusAssem/MiuiSystem/releases/tag/v1.0.1-miui))

| الملف | ما هو |
|---|---|
| `init_boot2-miuisig-device-verified.img` | init_boot المعدل — **دامب حقيقي من جهاز شغال** (مُدقق بايت-بايت) — **ده الملف الرئيسي** |
| `miuisystem-v1.0.1.apk` | المانجر المقنّع (اسمه MiuiSystem — عادي جداً على الشاشة) |
| `ksu-miuisig-android15-6.6.ko` | موديول الـ LKM بتوقيعنا (مدموج بالفعل جوه الصورة الجاهزة) |

## الاستخدام (جهاز جديد أو مفرومت — 3 خطوات)

```
fastboot flash init_boot init_boot2-miuisig-device-verified.img
fastboot reboot
```
ثم ثبت `miuisystem-v1.0.1.apk` → الروت **Working على طول**.
اختياري: موديول SUSFS (`susfs_guard_lkm`) من Modules → reboot.

- بدون OrangeFox، بدون مانجر رسمي، بدون باتش — الطويل (9 خطوات) في [README.md الرئيسي](../README.md).
- **ممنوع OTA نهائياً** · استوك تايوان 204 فقط · الرجوع الآمن = فلاش init_boot الاستوك.
- صفحة الدليل: https://octopusassem.github.io/dew.html

---
[English](README.en.md)

## 📊 الإمكانيات المضافة — نتائج حية من الجهاز (2026-12-11)

| # | القدرة | الدليل الحي |
|---|--------|------------|
| 1 | روت LKM كامل | `uid=0(root)` بسياق `u:r:ksu:s0` |
| 2 | كيرنل استوك سليم | `6.6.89-android15-8-g5a0ffb447c1d-ab13771415-4k` — لم يُفلاش |
| 3 | تقاطع su حي | dmesg: `KernelSU: sys_execve su found → su->ksud!` |
| 4 | 5 هوكات syscalls مثبتة | openat/openat2 + compat — 282,844 نداء مراقَب |
| 5 | طبقة stat شاملة | 511,000+ عملية stat مسجلة، rewrites=0 |
| 6 | إخفاء /data/adb | mount prefix `/data/adb/` (1/64) |
| 7 | إخفاء الموديول نفسه | `susfs_guard_lkm` مختفي من /sys/module (1/16) |
| 8 | حماية ذاتية لعقد /proc | العقد الـ 11 كلها `[ours: clear/del refuse it]` |
| 9 | hide_from_apps=1 | كل المسارات المحمية غير مرئية للتطبيقات |
| 10 | خريطة رموز مخصصة | `SUSFSMAP.6.6.89-android15-8-...-4k` — مبنية للكيرنل بالظبط |
| 11 | AVC spoof مسلّح | su_sid=83 / priv_app_sid=1387 |
| 12 | فلتر UIDs جاهز | `susfs_priority_uid` — حماية التطبيقات المرخصة |

**النتيجة: صفر بوتلوب من أول يوم + 100% بدون كشف — كله موديول على كيرنل استوك.**
