# VoiceToTextApp (iOS — Local WhisperKit)

اپلیکیشن iOS تبدیل ویس به متن **کاملاً لوکال و آفلاین** با استفاده از **WhisperKit** (اجرای مدل‌های OpenAI Whisper روی CoreML و Neural Engine آیفون).

## امکانات
- پشتیبانی از **فارسی و انگلیسی** (تشخیص خودکار یا انتخاب دستی زبان)
- انتخاب فایل صوتی از Files / آیفون (`m4a`, `mp3`, `wav`, `ogg`) و باز کردن مستقیم فایل‌های صوتی در اپ
- دانلود یک‌باره‌ی مدل روی گوشی در اولین اجرا و اجرای کاملاً آفلاین پس از آن
- امکان تغییر مدل (`Small` پیشنهادی برای فارسی، `Large v3 Turbo` برای بالاترین دقت، `Base` و `Tiny`)
- نمایش زمان‌بندی جملات (Timestamps)، کپی سریع، اشتراک‌گذاری و ذخیره تاریخچه روی دستگاه

## دانلود فایل `.ipa` از GitHub Actions
با هر Push روی شاخه `main`، ورک‌فلو `.github/workflows/build-ipa.yml` روی سرور macOS گیت‌هاب پروژه را بیلد می‌گیرد و فایل `VoiceToTextApp-unsigned.ipa` را در بخش **Actions -> Artifacts** قرار می‌دهد تا بتوانید با ابزارهای نصب لوکال (مثل Sideloadly، AltStore یا TrollStore) روی آیفون نصب و تست کنید.

## مسیر پروژه روی سیستم
`/Users/mohamadrahi/VoiceToTextApp`
