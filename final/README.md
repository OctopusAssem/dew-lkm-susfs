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
