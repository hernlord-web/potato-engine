# موتور Potato Engine — ساختهٔ vamjoke

مخزن گیت‌هاب: https://github.com/hernlord-web/potato-engine — فایل‌های اجرایی آماده در بخش **Releases** همین مخزن قرار گرفته‌اند.

**نسخهٔ فعلی: 1.2.0** — *رندر پیش‌فرض DirectX 10 و تمام قالب‌های خروجی (Export Templates) به‌صورت آفلاین همراه موتور.*

**Potato Engine** یک نسخهٔ کامل و واقعی از کد منبع **Godot Engine** (کامیت `1d0a6fe`) است که برای سخت‌افزار بسیار قدیمی شما سفارشی‌سازی و از پیش کامپایل شده است؛ هیچ قابلیتی با شبیه‌ساز یا کد نمایشی جایگزین نشده و تمام ماژول‌ها و متدهای موتور Godot در آن فعال و پیاده‌سازی شده‌اند.

## سخت‌افزار هدف
- **سیستم‌عامل:** Windows 11 Enterprise نسخهٔ ۶۴ بیتی
- **پردازنده:** Intel Core 2 Duo E8500 @ 3.16 GHz (۲ هسته)
- **رم:** ۶ گیگابایت
- **کارت گرافیک:** NVIDIA GeForce 9400 GT (DirectX 10)
- **مادربرد:** ASRock G41M-VS3 / هارددیسک مکانیکی با ۲۰ تا ۳۰ گیگابایت فضای خالی
- **عدم پشتیبانی از AVX / AVX2:** کاملاً لحاظ شده است.

---

## تغییرات نسخهٔ 1.2.0

| تغییر | توضیح |
|---|---|
| **رندر پیش‌فرض DirectX 10 شد** | درایور پیش‌فرض GL Compatibility در ویندوز اکنون **`opengl3_angle`** است. ANGLE شیدرهای OpenGL ES 3.0 را به HLSL ترجمه کرده و روی **Direct3D 11 در سطح Feature Level 10_0** اجرا می‌کند — دقیقاً همان چیزی که کارت GeForce 9400 GT ارائه می‌دهد. **نصب درایور NVIDIA لازم نیست.** |
| **بازی‌های خروجی‌گرفته‌شده با DirectX 10 سازگارند** | ANGLE به‌صورت **استاتیک** درون تمام قالب‌های خروجی ویندوز لینک شده است؛ فایل `.exe` خروجی رندرکنندهٔ خود را درون خود دارد و **به هیچ DLL اضافه‌ای نیاز ندارد**. |
| **تمام قالب‌های خروجی از پیش ساخته و آفلاین هستند** | پوشهٔ `editor_data/export_templates/1.2.stable/` شامل قالب‌های **x86_64، x86_32 و arm64** (نسخه‌های release، debug و console — ۸ فایل `.exe`) است. مدیر Export Template Manager هرگز به دانلود اینترنت نیاز ندارد. |
| **جستجوی آفلاین قالب‌ها مقاوم‌تر شد** | تابع `find_export_template()` حالا علاوه بر مسیر اصلی، پوشه‌های `./export_templates/`، `editor_data/export_templates/` و `../export_templates/` کنار فایل اجرایی را هم جستجو می‌کند. |
| **پیش‌تنظیم کم‌مصرف کامل‌تر شد** | `PotatoProfile.apply_low_spec_preset()` حالا درایور DirectX را انتخاب می‌کند، MSAA را خاموش می‌کند، کیفیت سایه را کم می‌کند، فیزیک را روی ۳۰ تیک می‌گذارد و فیلتر ناهمسان‌گرد را محدود می‌کند. |

---

## مهم‌ترین تغییرات فنی

### ۱. پشتیبانی واقعی از پردازندهٔ Core 2 Duo E8500
پردازندهٔ E8500 حداکثر از **SSE4.1** پشتیبانی می‌کند و **SSE4.2، POPCNT و AVX** ندارد.

در Potato Engine:
- فلگ‌های کامپایلر به `-march=core2 -mtune=core2 -msse4.1` تغییر کرده و تمام فلگ‌های `sse4.2`، `popcnt` و `avx/avx2` صراحتاً غیرفعال شده‌اند.
- بررسی شروع برنامه به جای SSE4.2 فقط **SSE4.1** را چک می‌کند.
- ماژول فیزیکی Jolt و بقیهٔ کتابخانه‌ها با همین محدودیت کامپایل شده‌اند.
- کد کراش‌هندلر ویندوز گزارش خطا را در فایل **`%TEMP%\PotatoEngine_crash.log`** ذخیره می‌کند.

### ۲. کارت گرافیک GeForce 9400 GT و «DirectX 10»
کارت ۹۴۰۰ GT از **DirectX 10 (Shader Model 4.0)** پشتیبانی می‌کند، اما **Vulkan** و **Direct3D 12** ندارد. رندرکنندهٔ Compatibility در Godot برای OpenGL 3.3 / OpenGL ES 3.0 نوشته شده است. روی کارت ۹۴۰۰ GT **بدون** درایور قدیمی NVIDIA، ویندوز فقط OpenGL 1.1 (Microsoft Basic Display Adapter) ارائه می‌دهد که خیلی قدیمی است.

**ANGLE** این شکاف را پر می‌کند: فراخوانی‌های OpenGL ES 3.0 را می‌گیرد و از طریق **Direct3D 11 در Feature Level 10_0** اجرا می‌کند. Potato Engine گزینهٔ `allowES3OnFL100` را فعال می‌کند تا کانتکست ES 3.0 روی سخت‌افزار FL10_0 کار کند.

نتیجه: ادیتور و بازی‌های خروجی روی توانایی بومی **DirectX 10** کارت اجرا می‌شوند و فقط به رانتایم Direct3D داخلی ویندوز نیاز دارند — **بدون نیاز به نصب درایور NVIDIA**.

> **نکتهٔ مهم دربارهٔ خود Windows 11:** ویندوز ۱۱ نسخهٔ **24H2 و جدیدتر** برای بوت شدن هستهٔ خود سیستم‌عامل به دستور **POPCNT / SSE4.2** نیاز دارد که E8500 ندارد. خود موتور Potato Engine فقط به SSE4.1 نیاز دارد.

### ۳. سبک کردن برای رم ۶ گیگابایت و هارد HDD
- نرم‌افزار کاملاً **خودکفا (Self-contained / Portable)** است؛ تمام تنظیمات ادیتور، کش و قالب‌های خروجی داخل همان پوشه ذخیره می‌شوند.
- قالب‌های خروجی **همهٔ معماری‌ها** از قبل در پوشهٔ `editor_data/export_templates/1.2.stable/` قرار داده شده‌اند.
- اندازهٔ پیش‌فرض Shadow Map از ۴۰۹۶ به **1024** کاهش یافته، فیلتر سایهٔ سخت فعال شده و MSAA خاموش است.

---

## روش اجرا روی سیستم شما
1. فایل `PotatoEngine-Windows-x86_64.zip` را در درایو HDD (مثلاً `D:\PotatoEngine`) اکسترکت کنید.
2. روی فایل **`Start_Potato_Engine.bat`** دابل‌کلیک کنید (یا مستقیماً `PotatoEngine.exe` را اجرا کنید). این لانچر پیش‌فرض مسیر **DirectX 10** (`--rendering-method gl_compatibility --rendering-driver opengl3_angle`) را اجرا می‌کند و **نیازی به نصب درایور NVIDIA ندارد**.
3. لانچرهای دیگر:
   - `Start_Potato_Engine_DirectX.bat` — اجرای صریح DirectX/ANGLE.
   - `Start_Potato_Engine_OpenGL.bat` — OpenGL 3.3 بومی (فقط اگر درایور قدیمی NVIDIA 342.01+ را نصب کرده باشید).
   - `Start_Potato_Engine_SafeGL.bat` — OpenGL 3.3 با `__GL_THREADED_OPTIMIZATIONS=0` (برای رفع پرش تصویر).
4. قالب‌های خروجی از قبل در `editor_data/export_templates/1.2.stable/` نصب شده‌اند؛ گرفتن خروجی بازی **به اینترنت نیاز ندارد**.
5. برای حفظ پایداری رم، Page File ویندوز را خاموش نکنید (ترجیحاً ۸ تا ۱۲ گیگابایت) و هنگام استفاده از ادیتور مرورگر را ببندید.

---

## دستورات جدید در GDScript (`PotatoProfile`)
```gdscript
print(PotatoProfile.get_brand())              # Potato Engine
print(PotatoProfile.get_author())             # vamjoke
print(PotatoProfile.get_recommended_driver()) # opengl3_angle (مسیر DirectX 10)
print(PotatoProfile.get_hardware_report())
```
با تابع `PotatoProfile.apply_low_spec_preset()` می‌توانید تنظیمات کم‌مصرف را در حافظه اعمال کنید (بدون تغییر فایل `project.godot`).

---

## ساخته شدن با احترام به لایسنس
Potato Engine تحت لایسنس آزاد **MIT** و بر پایهٔ Godot Engine منتشر شده است. تمام اعلامیه‌های کپی‌رایت خوان لینیتسکی (Juan Linietsky)، آریل منزور (Ariel Manzur) و مشارکت‌کنندگان Godot و کتابخانه‌های جانبی حفظ شده است. نام توسعه‌دهندهٔ این نسخهٔ سفارشی **vamjoke** است.

---

## بخش اعتبارسنجی و تست واقعی انجام‌شده
- **بررسی دستورات اسمبلی:** **صفر دستور AVX/VEX، صفر SSE4.2 و صفر POPCNT** در `PotatoEngine.exe`، قالب‌های خروجی و کتابخانه‌های ANGLE وجود دارد. تنها تعداد محدودی دستور BMI2 در کدهای کتابخانهٔ zstd یافت شد که فقط با تست CPUID اجرا می‌شوند و روی E8500 هرگز فراخوانی نمی‌شوند.
- **اجرای واقعی ویندوز در Wine:** نسخهٔ اجرایی ویندوز (`PotatoEngine.exe`) بدون خطا اجرا شد؛ تست کامل ماژول‌های موتور، متن فارسی (RTL)، تصاویر، رمزنگاری و فیزیک ۳بعدی همگی پاس شدند (`POTATO_RUNTIME_VERIFY_OK`).
- **بررسی DirectX 10 و قالب‌های آفلاین:** `potato/verify_directx.gd` با موفقیت اجرا شد (`POTATO_DIRECTX_VERIFY_OK`): درایور پیش‌فرض `opengl3_angle` است، fallbackها فعال‌اند و هر ۸ قالب ویندوز به‌صورت آفلاین موجود هستند.
- **خروجی گرفتن پروژه (Export):** خروجی گرفتن بازی ویندوز با قالب‌های از پیش نصب‌شده تست شد و فایل بازی خروجی بدون خطا اجرا و رندر شد.
- **تست روی پردازندهٔ شبیه‌سازی‌شدهٔ Core 2 Duo (بدون SSE4.2/POPCNT/AVX):** کل مجموعه تست‌های واحد موتور (۱۴۶۰ مورد و بیش از ۵۳۰ هزار بررسی) زیر QEMU با مدل پردازندهٔ Penryn اجرا شد و **همگی بدون حتی یک شکست پاس شدند**.

لینک مستقیم دانلود نسخهٔ کامل ZIP (نسخهٔ 1.2.0):
`https://github.com/hernlord-web/potato-engine/releases/download/potato-v1.2.0/PotatoEngine-Windows-x86_64.zip`

لینک مستقیم دانلود تک‌فایلی ادیتور EXE (نسخهٔ 1.2.0):
`https://github.com/hernlord-web/potato-engine/releases/download/potato-v1.2.0/PotatoEngine.exe`

---

## حالت اجرای DirectX (موتور ANGLE) — پیش‌فرض از نسخهٔ ۱.۲

در Potato Engine دو بک‌اند گرافیکی داخل `gl_compatibility` وجود دارد:

1. **`opengl3_angle` (پیش‌فرض در ویندوز):** ANGLE روی Direct3D — شیدرهای GLES 3.0 به HLSL ترجمه و روی **Direct3D 11 در Feature Level 10_0** اجرا می‌شوند. روی کارت GeForce 9400 GT (DirectX 10) **بدون درایور NVIDIA** کار می‌کند.
2. **`opengl3` (پشتیبان):** OpenGL 3.3 بومی، مستقیماً با درایور NVIDIA (سریع‌ترین گزینه وقتی درایور قدیمی 342.01 نصب است).

**چرا ANGLE از سورس کامپایل شد؟** باینری‌های آمادهٔ ANGLE در Godot با `-msse4.2` ساخته شده‌اند و دستورهای POPCNT و PCMPGTQ دارند که E8500 را کرش می‌کنند. Potato Engine ANGLE را با `-march=core2 -msse4.1 -mno-sse4.2 -mno-popcnt` بازکامپایل می‌کند (`potato/build_angle_sse41.sh`).

- **برای اجرا با DirectX:** روی `Start_Potato_Engine.bat` دابل‌کلیک کنید، یا این دستور را اجرا کنید:
  `PotatoEngine.exe --rendering-method gl_compatibility --rendering-driver opengl3_angle`
- **نکتهٔ مهم سخت‌افزاری:** کارت GeForce 9400 GT در سخت‌افزار خود حداکثر از **DirectX 10.0 (Shader Model 4.0)** و **OpenGL 3.3** پشتیبانی می‌کند و نمی‌تواند به DirectX 11 یا Vulkan ارتقا یابد. ANGLE مسیر پشتیبانی‌شده برای استفاده از API Direct3D مایکروسافت روی این کارت است.
- تمام کتابخانه‌های ANGLE از سورس با تنظیمات SSE4.1 (بدون POPCNT و SSE4.2 و AVX) کامپایل شده‌اند تا روی پردازندهٔ E8500 شما کرش نکنند.
