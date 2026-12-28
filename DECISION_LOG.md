# DECISION_LOG.md

هر تصمیم مهم معماری/محصول اینجا با دلیل ثبت می‌شود. تصمیم‌های زیر **پیشنهادی** هستند و تا تأیید صریح، قطعی نیستند.

**نکته مهم برای تفسیر درست وضعیت «Proposed» (طبق Task 5 بازبینی مستقل):** وضعیت `Proposed` روی یک تصمیم، به‌معنای «خودِ الزام زیربنایی اختیاری است» **نیست**. باید بین دو چیز متفاوت تمایز قائل شد:

1. **الزام محصول/امنیتی که از قبل توسط Master Prompt تأیید‌شده تحمیل شده** — مثلاً «Credit Ledger باید Append-only باشد» (بخش ۱۰/۴۵ Master Prompt) یا «Core هرگز نباید به Vendor خاص وابسته شود» (بخش ۱۱/۶۶) یا «هیچ Counselor نباید به داده Tenant دیگر دسترسی داشته باشد» (بخش ۳) — این‌ها از ابتدای پروژه **غیرقابل‌مذاکره و از قبل تحمیل‌شده‌اند**؛ ثبت‌شان در این فایل، تصمیم‌گیری درباره «آیا این الزام برقرار باشد یا نه» نیست.
2. **مکانیزم فنی پیشنهادی برای برآورده‌کردن همان الزام** — مثلاً D-002 درباره «آیا Ledger باید Append-only باشد یا نه» تصمیم نمی‌گیرد (آن از قبل مشخص است)؛ بلکه یک **روش فنی خاص** (محاسبه موجودی از SUM تراکنش‌ها، یا Event Sourcing) را برای برآورده‌کردن آن الزام پیشنهاد می‌دهد. وضعیت `Proposed` این‌جا یعنی: «این روش خاصِ پیاده‌سازی هنوز توسط مالک محصول/Architect نهایی تأیید نشده»، نه این‌که خودِ الزام Append-only بودن مشکوک باشد.

به‌طور خلاصه: **الزامات زیربنایی تثبیت‌شده‌اند؛ مکانیزم‌های فنیِ برآورده‌کردن آن‌ها، تا تأیید صریح، Proposed باقی می‌مانند.** D-001 تا D-005 زیر همگی از این نوع دوم‌اند — مکانیزم پیشنهادی، نه خودِ الزام. هیچ‌کدام بدون تأیید صریح مالک محصول به Accepted تغییر نمی‌کند، و هیچ‌کدام نباید به‌معنای تضعیف الزام زیربنایی (مثلاً Tenant Isolation یا Ledger Auditability) خوانده شود — آن الزامات مستقل از وضعیت Proposed/Accepted این تصمیمات، برقرارند.

---

## D-001 — جداسازی Counselor Account / Subscription / Student Credit
**تصمیم:** این سه مفهوم Entityهای کاملاً مجزا خواهند بود، نه فیلدهایی روی یک جدول.
**دلیل:** بخش ۹ Master Prompt صراحتاً این جداسازی را الزامی کرده؛ تغییر مدل کسب‌وکار (مثلاً اضافه‌شدن Package) نباید نیاز به migration ساختاری داشته باشد.
**وضعیت:** Proposed

## D-002 — Credit Ledger به‌صورت Append-only
**تصمیم:** `CreditTransaction` هرگز UPDATE/DELETE نمی‌شود؛ موجودی از SUM تراکنش‌ها محاسبه می‌شود (یا با snapshot + event sourcing سبک).
**دلیل:** بخش ۱۰ و ۴۵ — تاریخچه مالی باید قابل‌ردیابی و غیرقابل دستکاری باشد.
**وضعیت:** Proposed

## D-003 — Payment/Telegram/SMS/AI به‌صورت Adapter پشت Interface
**تصمیم:** `PaymentProvider`, `NotificationAdapter`, `AIProvider` به‌عنوان Interfaceهای Core تعریف می‌شوند؛ پیاده‌سازی مشخص (Zarinpal، Telegram Bot API، Kavenegar و...) در لایه Infrastructure قرار می‌گیرد.
**دلیل:** بخش ۱۱، ۴۲، ۴۳، ۶۶ — Core نباید به Vendor خاص وابسته شود؛ Integration failure نباید Core را متوقف کند.
**وضعیت:** Proposed

## D-004 — استراتژی Tenant Isolation (نیازمند تصمیم‌گیری در Phase 1)
**گزینه‌های مطرح:**
1. Row-Level: یک دیتابیس مشترک + ستون `counselor_id`/`tenant_id` روی تمام جداول + Postgres Row-Level Security (RLS) به‌عنوان لایه دفاعی دوم.
2. Schema-per-tenant: هر Counselor یک schema در همان DB.
3. Database-per-tenant: کامل‌ترین ایزوله‌سازی، سخت‌ترین عملیات (migration، backup، scaling).

**توصیه اولیه:** گزینه ۱ (Row-Level + RLS) برای MVP، به دلیل سادگی عملیاتی و مقیاس‌پذیری کافی برای تعداد متوسط Counselor؛ امکان Migration به گزینه ۲/۳ در آینده برای Tenantهای بزرگ حفظ می‌شود.
**وضعیت:** **Accepted — 2026-10-12؛ مکانیزم انتخابی در D-009 ثبت شده است.** الزام Tenant Isolation از ابتدا غیرقابل‌مذاکره بوده؛ این تصمیم فقط مکانیزم MVP را تعیین می‌کند. جزئیات policyها، constraints، runtime role و تست‌ها باید در فازهای مربوطه طراحی و آزمون شوند؛ این ثبت مستندی اثبات امنیت runtime نیست.

## D-005 — RBAC باز برای افزودن نقش‌های جدید
**تصمیم:** نقش‌ها به‌صورت جدول (نه Enum ثابت در کد) + Policy-based permission، تا Teacher و نقش‌های آینده بدون تغییر Schema اضافه شوند.
**دلیل:** بخش ۴ — "در آینده ممکن است Roleهای دیگری اضافه شوند."
**وضعیت:** Proposed

## D-006 — تداخل نام‌گذاری "Plan" (Commercial vs Study)
**تصمیم پیشنهادی:** در Schema واقعی، Plan تجاری (Billing tier) با نام `BillingPlan` و Plan مطالعاتی (روزانه/هفتگی) با نام `Plan`/`StudyPlan` از هم متمایز شوند، چون Master Prompt هر دو را با همین واژه به کار برده (بخش ۴۵ در مقابل بخش ۷۲) و این ابهام می‌تواند در کد و مستندات باعث خطا شود.
**دلیل:** جلوگیری از ابهام در Domain Model؛ این یک تصمیم نام‌گذاری فنی است، نه تغییر در نیازمندی کسب‌وکار.
**وضعیت:** Proposed — نیازمند تأیید در Phase 2 هنگام نهایی‌شدن DATABASE.md.

## D-007 — عدم Push به GitHub بدون دسترسی/Credential
**وضعیت: RESOLVED / HISTORICAL** (این تصمیم دیگر فعال نیست؛ برای حفظ تاریخچه حذف نشده است.)

**تصمیم اصلی (در زمان ثبت):** در آن Session، فایل‌ها فقط به‌صورت محلی commit شدند؛ Push واقعی به Repository گیت‌هاب انجام نشد چون هیچ ابزار متصل به GitHub یا Credential در دسترس Claude نبود.
**دلیل اصلی:** اصل صداقت عملیاتی — ادعای انجام کاری که واقعاً ممکن نشده، ممنوع است.

**به‌روزرسانی (همان Session قدیمی):** مالک پروژه خودش Repository را متصل کرد، با Personal Access Token شخصی Push را انجام داد، و Commit واقعی زیر در گیت‌هاب تأیید شد:
```
commit: bd24cf8de6e836eea5602fd504530f34343e80fa
message: docs: establish Phase 0 project foundation
```

**اصلاح مهم (این Session — طبق یافته Task 4 بازبینی مستقل):** جمله قبلی این بخش («محدودیت Git/GitHub Access به‌عنوان یک مانع فعال، منتفی شده است») **گمراه‌کننده بود و اصلاح می‌شود.** آن جمله صرفاً به این واقعیت محدود اشاره داشت که *یک* Push موفق با Token موقت دستی انجام شد — نه این‌که مشکل دسترسی به‌طور کلی یا به‌صورت پایدار حل شده باشد. بررسی‌های بعدی (مستند در `OPEN_QUESTIONS.md` Q-011) نشان داد **هیچ دسترسی پایدار و قابل‌اتکا (از طریق Connector/GitHub App) هرگز برقرار نشد** — تمام Pushهای بعدی هم، بدون استثنا، از همان مسیر Token موقت دستی انجام شدند، نه یک اتصال دائمی. بنابراین:
- این D-007، از این پس، **فقط یک رکورد تاریخی از یک رویداد مشخص** (نخستین Push موفق، در تاریخ ثبت‌شده بالا) است.
- **سؤال عملیاتی فعلی و واقعی درباره دسترسی پایدار GitHub، منحصراً در `OPEN_QUESTIONS.md` Q-011 دنبال می‌شود** — همان‌جا Open و دقیق (با Read/Write و محیط Claude/Supervisor تفکیک‌شده) نگه داشته شده و باید همان‌جا مرجع قرار گیرد، نه این‌جا.
- این سند **هیچ ادعایی نمی‌کند** که اتصال پایدار اکنون کار می‌کند؛ چنین ادعایی تنها زمانی درست خواهد بود که مستقیماً آزموده و تأیید شود (طبق همان اصل صداقت عملیاتی که در بالای همین تصمیم ثبت شده).

اصل حاکم بر این تصمیم (Claude هرگز بدون Credential واقعی ادعای Push/Commit روی Repository واقعی نمی‌کند) همچنان به‌عنوان یک قاعده دائمی کاری معتبر است.
**وضعیت نهایی:** Resolved/Historical — صرفاً رکورد یک رویداد گذشته مشخص است؛ **برای وضعیت فعلی و باز دسترسی GitHub، به `OPEN_QUESTIONS.md` Q-011 مراجعه کنید، نه به این بخش.**

## D-008 — MVP Versioning Policy برای Program Template و Student Plan
**وضعیت: ACCEPTED — تأیید صریح مالک محصول در گفتگو در تاریخ 2026-10-10.**

**زمینه:** بازبینی مستقل Supervisor یک تناقض در اسناد فاز ۰ شناسایی کرد: `PROJECT_SCOPE.md` در یک بند می‌گفت «هیچ Versioning کاملی در MVP نیست؛ Versioning رسماً از Phase 15 شروع می‌شود» و در بند دیگری (لیست Out-of-Scope) می‌گفت «نسخه ساده در MVP، نسخه کامل در Phase 15» — این دو با هم همخوان نبودند. هم‌زمان، `ARCHITECTURE.md` و `DATABASE.md` مفهوم Versioning را به‌عنوان یک اصل معماری پایه (بدون قید فاز) توصیف کرده بودند، در حالی که `ROADMAP.md` کلمه «Versioning» را فقط زیر Phase 15 لیست کرده بود.

**تصمیم مصوب مالک محصول (Policy):**

MVP باید حداقل سطح ممکن از Versioning قابل‌ممیزی (Minimum Viable, Auditable Versioning) را برای Student Plan و Program Template داشته باشد؛ ویژگی‌های پیشرفته مدیریت نسخه می‌تواند به بعد از MVP موکول شود.

**Student Plan — الزامی در MVP:**
1. هر Plan منتشرشده یا فعال‌شده باید یک شناسه پایدار (Stable Identity) و یک شناسه نسخه صریح (Version Identifier) داشته باشد.
2. تغییر یک Plan نباید به‌صورت بی‌صدا، نسخه منتشرشده قبلی را بازنویسی کند.
3. تاریخچه کافی باید حفظ شود تا مشخص باشد چه چیزی، چه زمانی، و توسط کدام Actor تغییر کرده است.
4. هر نسخه از Plan باید به Tenant و Student خودش قابل‌انتساب باشد؛ Authorization باید برای هر عملیات Read و Write اعمال شود.
5. مشخص شود کدام وضعیت‌های Plan قابل‌ویرایش مستقیم‌اند و کدام نیازمند ساخت نسخه جدیدند.
6. نسخه‌های قبلی Plan، هنگام فعال‌شدن نسخه جدید، حفظ شوند (نه حذف).
7. مشخص شود وقتی یک Program Template به‌روزرسانی می‌شود، با Planهای موجودی که بر پایه نسخه قبلی Template ساخته شده‌اند چه رفتاری انجام می‌شود.
8. ساخت و فعال‌سازی نسخه Plan باید Transaction-safe باشد و هنگام پیاده‌سازی، با تست خودکار پوشش داده شود.

**Program Template — الزامی در MVP:**
1. هر Template باید شناسه پایدار و شناسه نسخه داشته باشد.
2. به‌روزرسانی یک Template نباید به‌صورت بی‌صدا، یک Plan دانش‌آموزی که از قبل ساخته یا فعال شده را تغییر دهد.
3. مشخص شود ویرایش Template، نسخه منتشرشده غیرقابل‌تغییر جدید می‌سازد یا یک Draft قابل‌ویرایش که بعداً Publish می‌شود.
4. ثبت شود کدام نسخه از Template برای ساخت هر Plan دانش‌آموزی استفاده شده است.
5. تاریخچه کافی برای توضیح منشأ هر Plan موجود حفظ شود.
6. در MVP، قوانین مالکیت Tenant و Authorization برای Templateها و نسخه‌های Tenant-owned مشخص و اجراپذیر طراحی شوند؛ هر Template یا Version سطح‌پلتفرم در آینده خارج از MVP است و به تصمیم معماری جداگانه نیاز دارد (D-012 / Q-013).

**ویژگی‌های پیشرفته — قابل‌موکول‌شدن به بعد از MVP** (مگر این‌که یک نیازمندی تأییدشده دیگر صراحتاً آن‌ها را بخواهد):
- مقایسه بصری نسخه‌به‌نسخه (Visual version-to-version comparison)
- رابط کاربری پیشرفته Rollback/Restoration
- مرور گسترده تاریخچه نسخه‌ها
- Branching یا نسخه‌های موازی Template
- گزارش‌های پیشرفته Diff و تحلیل اثر تغییر

**این موکول‌شدن به معنای حذف الزامات حداقلی قابلیت‌ممیزی و تاریخچه بالا نیست.**

**اثر این تصمیم روی سایر اسناد:** `PROJECT_SCOPE.md`، `ARCHITECTURE.md`، `DATABASE.md`، `ROADMAP.md`، `API.md`، `SECURITY.md`، `TEST_PLAN.md`، `PRODUCT_REQUIREMENTS.md` بر همین اساس به‌روزرسانی شده‌اند تا با این Policy هماهنگ باشند. مالک محصول این Policy را صریحاً تأیید کرده است؛ این تأیید فقط D-008/Q-012 را تعیین تکلیف می‌کند و هیچ سؤال باز دیگری را نمی‌بندد.

**دلیل:** درخواست مستقیم Supervisor Review برای رفع تناقض Template/Plan Versioning؛ اصل کلی‌تر این است که تصمیمات معماری/محصول باید صریحاً ثبت شوند، نه این‌که به‌صورت ضمنی و ناهماهنگ در چند سند مختلف حل شوند.
**وضعیت:** **Accepted — صریحاً توسط Product Owner در گفتگو تأیید شد؛ 2026-10-10.**


## Product Owner decisions recorded on 2026-10-12
See `OPEN_QUESTIONS.md` Q-001, Q-002, and Q-010 for the accepted decisions.


## D-009 — Tenant Isolation برای MVP
**وضعیت: ACCEPTED در 2026-10-12؛ مکانیزم قبلی با D-019 در 2026-10-23 برای بازطراحی مجدداً OPEN شد.** الزام Tenant Isolation همچنان غیرقابل‌مذاکره است؛ D-009 قبلاً مکانیزم MVP را تعیین می‌کرد، اما D-019 آن مکانیزم را برای ارزیابی مجدد باز کرده است. تا حل Q-022، این بخش سابقه تصمیم قبلی است و مجوز اجرای shared-database/Option C نیست.

**تصمیم:** یک PostgreSQL database/schema مشترک؛ ستون مستقیم، indexed و `NOT NULL` به نام `tenant_id` روی همه ردیف‌های tenant-scoped؛ authorization در Application/API layer و PostgreSQL RLS به‌عنوان defense in depth. قیدها و روابط composite یا سازوکار معادل باید سازگاری tenant والد/فرزند را enforce کنند. دسترسی cross-tenant برای Platform Admin فقط با مجوز صریح، محدود و audit‌شده مجاز است.

**الزامات اجرا:** tenant context از هویت احراز‌شده مشتق شود؛ IDهای path/body به‌تنهایی مجوز نیستند؛ هر resource و عملیات object-level بررسی شود؛ نقش runtime نباید مالک جدول‌های tenant یا دارای دسترسی privileged برای bypass کردن RLS باشد؛ policyها و رفتار owner/privileged roles بررسی شوند و در صورت اقتضا RLS اجباری یا کنترل معادل اعمال شود. تست‌های منفی cross-tenant برای API، repository، background jobs، reports/exports، files و notifications الزامی‌اند. RLS به‌تنهایی کافی نیست.

**دلیل:** سادگی عملیاتی برای MVP همراه با دفاع چندلایه در برابر نشت tenant. Schema-per-tenant و database-per-tenant برای MVP انتخاب نشدند. این تصمیم مستندی، پیاده‌سازی یا اثبات امنیت runtime نیست.

## D-010 — محدوده کنترل‌شده MVP
**وضعیت: ACCEPTED — تصمیم صریح مالک محصول در 2026-10-12؛ پاسخ Q-002.**

**تصمیم:** `PROJECT_SCOPE.md` مرجع محدوده MVP است. MVP باید حلقه ارزش «برنامه‌ریزی → اجرا و ثبت → تحلیل → اصلاح برنامه» را با امکانات پایه واقعی پوشش دهد: Auth/RBAC پایه؛ رابطه مشاور–دانش‌آموز و پروفایل/دروس؛ برنامه روزانه/هفتگی و حداقل versioning قابل‌ممیزی برای Program Template و Student Plan طبق D-008؛ فعالیت‌های اولیه Study Session/Test/Review، تکالیف و کلاس‌های لازم؛ تحلیل خطا و عملکرد پایه، کارهای عقب‌افتاده، اعلان درون‌برنامه‌ای و StudentCredit/CreditTransaction ledger قابل‌ممیزی. Billing MVP به Mock/manual flow محدود است.

**خارج از MVP:** native mobile app؛ Telegram/SMS عملیاتی؛ درگاه واقعی پرداخت؛ AI/planning black box؛ analytics و risk engine پیشرفته؛ ابزارهای پیشرفته versioning؛ پنل کامل والد. گسترش محدوده فقط با تصمیم صریح و ثبت‌شده Product Owner مجاز است. Q-007 درباره دسترسی والد همچنان باز می‌ماند.

## D-011 — هدف میزبانی Pilot و قابلیت انتقال
**وضعیت: ACCEPTED به‌عنوان هدف محصولی/قابلیت انتقال (2026-10-12); TOPOLOGY COMPATIBILITY OPEN تحت Q-023 پس از D-020 (2026-10-23).**

**تصمیم اصلی مالک محصول:** هدف اولیه Pilot، میزبانی داخل ایران، قابلیت انتقال و هزینه/پیچیدگی آغازین پایین است؛ Docker Compose گزینه اولیه برای بسته‌بندی و استقرار بوده است. هنوز Vendor یا پلن مشخصی انتخاب نشده است. PostgreSQL باید در شبکه خصوصی باشد؛ HTTPS، مدیریت امن secrets، لاگ بدون secrets/اطلاعات حساس، backup رمزگذاری‌شده خارج از دامنه خرابی اصلی و آزمون restore الزامی‌اند. Redis فقط در صورت توجیه فنی/عملکردی وارد پیکربندی می‌شود.

**اثر D-020:** هدف محصولیِ میزبانی و قابلیت انتقال حفظ می‌شود، اما فرض قبلی «یک VPS برای کل سامانه» را نمی‌توان بدون بازبینی با Alt-5 سازگار دانست. Alt-5 نیازمند مرز شبکه و PostgreSQL cluster/instance مستقل برای هر cell است. چند container، چند database یا چند PostgreSQL container روی یک host مشترک، مرز امنیتی در برابر compromise میزبان/root محسوب نمی‌شود. Docker Compose می‌تواند ابزار بسته‌بندی/استقرار باشد، اما به‌خودی‌خود مرز جداسازی cell نیست.

**وضعیت فعلی:** هیچ Vendor، توپولوژی میزبان/VM، جداسازی حساب ابری، یا مدل استقرار نهایی برای cellها انتخاب نشده است. گزینه‌ها و پیشنهاد فنی در docs/phase1/HOSTING_CELL_COMPATIBILITY_REVIEW.md آمده‌اند. تصمیم مالک محصول درباره توپولوژی استقرار و مرزهای اشتراک زیر Q-023 باز است. تا زمان تصمیم، نباید «یک VPS مشترک» را معماری پذیرفته‌شده Alt-5 فرض کرد.

**قید:** Core/Domain نباید به Vendor وابسته شود. Docker Compose انتخاب اولیه برای قابلیت انتقال است، نه تضمین High Availability، جداسازی tenant یا Production Readiness. دسترسی به سرویس‌های خارجی باید برای هر Adapter جداگانه بررسی شود.

**دلیل:** حفظ هدف هزینه/قابلیت انتقال بدون ادعای امنیتی فراتر از مرز واقعی زیرساخت. این به‌روزرسانی تصمیم جدیدی به‌جای Product Owner نمی‌گیرد و Phase 1 یا پایلوت را تأیید نمی‌کند.

## D-012 — مالکیت Tenant-only برای ProgramTemplate و ProgramVersion در MVP
**وضعیت: ACCEPTED — تصمیم صریح مالک محصول در 2026-10-13؛ Q-013 حل شد.**

**تصمیم مصوب (گزینه A):**
1. در MVP، هر `ProgramTemplate` متعلق به یک Tenant است و `tenant_id` آن `NOT NULL` خواهد بود.
2. در MVP، هر `ProgramVersion` نیز متعلق به همان Tenant صاحب Template منبع است. روابط و constraints دیتابیس باید مانع اتصال Version به Template متعلق به Tenant دیگر شوند.
3. قالب‌های عمومی/سطح‌پلتفرم و `ProgramVersion`های وابسته به آن‌ها خارج از MVP هستند. هیچ مدل nullable-tenant، جدول مشترک با مالکیت مختلط، یا دسترسی عمومی read-only برای این قابلیت در MVP انتخاب نشده است.
4. افزودن کتابخانه قالب‌های سطح‌پلتفرم در آینده نیازمند تصمیم معماری و تعریف جداگانه مالکیت، انتشار، کپی/مصرف، نسخه‌بندی و Authorization پیش از پیاده‌سازی است.
5. این تصمیم فقط به catalog قالب‌ها و نسخه‌هایشان مربوط است. `StudentProgramEnrollment`، `Plan` و `PlanVersion` همیشه tenant- و student-scoped باقی می‌مانند. هر عملیات خواندن/نوشتن/انتشار/فعال‌سازی روی Template یا Version باید Authorization را اعمال کند.

**دلیل:** این مدل برای MVP ساده‌تر است، با قاعده `tenant_id NOT NULL` برای ردیف‌های tenant-owned سازگار می‌ماند و از معرفی زودهنگام الگوی مالکیت مختلط یا استثنای دسترسی جلوگیری می‌کند. این تصمیم به‌تنهایی پیاده‌سازی یا امنیت runtime را اثبات نمی‌کند.

---

## D-013 — دسترسی مدیر پلتفرم به داده Tenantها (پاسخ Q-015): Option A
**وضعیت: ACCEPTED — تصمیم صریح مالک محصول، 2026-10-15؛ پاسخ Q-015.**

**تصمیم:** دسترسی بین‌مستأجری مدیر پلتفرم فقط‌خواندنی است، فقط از مسیرهای مشخص و محدود Application انجام می‌شود، مستأجر هدف و دلیل را صراحتاً دارد، زمان‌بندی انقضا دارد، و قبل از ارائه داده ثبت حسابرسی الزامی است. دسترسی‌های موفق و ناموفق هر دو ثبت می‌شوند؛ اگر ثبت حسابرسی شکست بخورد، درخواست رد می‌شود.

**ممنوعیت‌ها:**
- ایجاد نقش `platform_ops` با `BYPASSRLS` برای این قابلیت در MVP ممنوع است.
- هیچ عملیات نوشتن، ویرایش یا حذف داده توسط مدیر پلتفرم در MVP مجاز نیست.
- هیچ دسترسی نامحدود، خروجی انبوه یا دورزدن کنترل‌های عادی مجاز نیست.
- نقش runtime نباید مالک جدول‌های tenant یا دارای `BYPASSRLS` باشد.

**دلیل:** کمترین سطح دسترسی برای پشتیبانی و عملیات، و جلوگیری از ایجاد مسیر دورزدن RLS که اثر آن در برابر خطای برنامه و ریسک T4 بزرگ‌تر است.

**محدوده این تصمیم:** این تصمیم محصول است. پیاده‌سازی و اجرای آزمون‌های TI-PLAT مربوط هنوز انجام نشده و تأیید فاز ۱ را به‌تنهایی نتیجه نمی‌دهد.

**اثر بر اسناد:** `docs/phase1/TENANT_ISOLATION_DESIGN.md` (§5.1، §8)، `docs/phase1/TENANT_ISOLATION_TEST_CONTRACTS.md` (TI-PLAT-06، 08، 09، 10)، `docs/phase1/TENANT_PATH_INVENTORY.md` (P-25، P-26)، `OPEN_QUESTIONS.md` (Resolved).

---

## D-014 — جهت‌گیری امنیتی Tenant Context و سیاست داده Pilot (پاسخ Q-019)
**وضعیت: جهت‌گیری ACCEPTED — تصمیم صریح مالک محصول، 2026-10-15. سازوکار فنی: OPEN.**

**تصمیم جهت‌گیری:** مرز امنیتی Tenant Context باید پیش از هر Pilot دارای داده واقعی دانش‌آموزان تقویت شود. صرف پذیرش ریسک T4 در چارچوب D-009 کافی شمرده نمی‌شود.

**سیاست داده (الزامی):** تا تکمیل همه‌ی موارد زیر، ورود داده واقعی دانش‌آموزان به Pilot ممنوع است:
1. بازبینی امنیتی مستقل انجام شده باشد؛
2. آزمون‌های امنیتی لازم برای سازوکار انتخابی اجرا و موفق شده باشند؛
3. موارد مسدودکننده رفع شده باشند؛
4. مالک محصول دروازه Pilot را صریحاً و کتباً تأیید کرده باشد.

**آنچه این تصمیم نیست:**
- انتخاب خودکار Option C یا Option D نیست.
- تأیید `SECURITY DEFINER` نیست.
- اثبات رفع T4 نیست.
- تغییر D-009 نیست؛ D-009 بدون تغییر باقی می‌ماند.

**گزینه‌های فنی پیشنهادی برای بازبینی مستقل (غیرقطعی):** Option C (هویت پایگاه‌داده جدا برای هر Tenant، بدون عضویت متقابل یا عضویت در نقش پلتفرم) به‌عنوان کاندیدای فنی برای مقیاس Pilot؛ Option D (توکن امضاشده و تابع SECURITY DEFINER با جدول context، بدون اتکا به GUC در policy) به‌عنوان گزینه جایگزین. هر دو طبق `docs/phase1/TENANT_ISOLATION_DESIGN.md` §2.3.1 و §2.4 بررسی می‌شوند.

**وضعیت Phase 1:** با Q-019 در حالت mechanism-open، Phase 1 نمی‌تواند به‌عنوان دارای مرز امنیتی در برابر T4 تأیید شود.

**اثر بر اسناد:** `OPEN_QUESTIONS.md` (Q-019)، `docs/phase1/TENANT_ISOLATION_DESIGN.md`، `docs/phase1/TENANT_ISOLATION_TEST_CONTRACTS.md` (TI-CONN-01..03، TI-CTX-15..18)، `docs/phase1/TENANT_PATH_INVENTORY.md` (P-32، P-33)، `SUPERVISOR_REVIEW.md`.

---

## D-015 — پذیرش تفکیک معیار انتخاب طراحی و معیار اعتبارسنجی پایلوت (پاسخ بن‌بست C-01)
**وضعیت: ACCEPTED — تصمیم صریح مالک محصول، 2026-10-17.**

**تصمیم:** معیار بررسی و تصمیم‌گیری درباره‌ی طراحی Phase 1 با معیار اعتبارسنجی پایلوت جدا است، طبق `docs/phase1/Q019_MECHANISM_EVALUATION.md` §۶.۱:

1. **معیار انتخاب طراحی** (قابل بررسی و تصمیم‌گیری بدون اجرای آزمون): مکانیزم به‌اندازه‌ی کافی دقیق تعریف شده باشد؛ پیامد هر مدل مهاجم و هر کلاس اعتبارنامه (K-L، K-T، K-S، K-O) ثبت شده باشد؛ باقی‌مانده‌ی ریسک‌ها با کنترل پیشنهادی ثبت شده باشند؛ و قراردادهای آزمون با نتیجه‌ی مورد انتظار برای هر گزینه، در وضعیت NOT-RUN نوشته شده باشند.
2. **معیار اعتبارسنجی پایلوت** (پیش‌شرط ورود داده‌ی واقعی طبق D-014، نه پیش‌شرط تصمیم طراحی): اجرای آزمون‌های خصمانه روی مکانیزم پیاده‌سازی‌شده، اندازه‌گیری ظرفیت، بازبینی مستقل پیاده‌سازی، و تأیید کتبی دروازه‌ی پایلوت.

**پیامد:** اجرای آزمون‌هایی که متعلق به مراحل بعد هستند، پیش‌شرط تصمیم‌گیری درباره‌ی طراحی Phase 1 یا پیش‌شرط شروع Phase 2 نیست.

**آنچه این تصمیم نیست:**
- تأیید Phase 1 نیست. تأیید نیازمند بازبینی مستقل روی commit جدید و تصمیم شما در گیت فاز است.
- انتخاب Q-019 نیست. سازوکار C، D یا پذیرش ریسک هنوز تصمیم داده نشده است.
- تغییر D-009 یا D-014 نیست. D-014 بدون تغییر است: داده‌ی واقعی دانش‌آموزان همچنان تا تکمیل معیار اعتبارسنجی پایلوت ممنوع است.
- تأیید قاعده‌ی ظرفیت (§۶.۲) نیست؛ آن موضوع جدا است و هنوز پذیرفته نشده است.

**اثر بر اسناد:** `OPEN_QUESTIONS.md` (بن‌بست C-01 بسته‌شده به‌عنوان تصمیم؛ Q-019 همچنان باز)، `SUPERVISOR_REVIEW.md` (پذیرش مالک محصول ثبت شد)، `docs/phase1/PHASE1_REPORT.md` (§۱۸).

---

## D-016 — تصمیم مالک محصول درباره‌ی سازوکار Q-019 و شرایط Option C
**وضعیت: ACCEPTED — تصمیم صریح مالک محصول، 2026-10-17. این تصمیم امنیت runtime را اثبات نمی‌کند و مجوز استفاده از داده‌ی واقعی پایلوت نیست.**

1. **Q-019 (جهت طراحی):** Option C به‌عنوان جهت ترجیحی طراحی انتخاب شد، مشروط به تکمیل بازبینی طراحی.
2. **Option D:** فعلاً انتخاب نشده و وضعیت NOT SELECTION-READY دارد تا هر هفت نکته‌ی طراحی‌کلیدی حل و به‌طور مستقل بازبینی شوند.
3. **امضا و کنترل بازپخش در D (در صورت بازگشت به آن):** ابتدا امضای نامتقارن (asymmetric) ارزیابی شود. سیاست توکن یک‌بارمصرف یا قابل‌استفاده‌ی مجدد و سیاست `jti` باید صراحتاً تصمیم گرفته شوند. انتخاب نهایی فعلاً به تعویق افتاده است.
4. **A1، اندازه‌ی پایلوت:** سقف موقت ۱۰ تنانت، مشروط به تحلیل ظرفیت و تأیید مالک محصول پیش از پایلوت.
5. **استراتژی Pool در C:** pool/اتصال **محدود، تنبل (lazy) و هر تنانت** استفاده شود. حالت pooler باید مستند شود و رفتار تراکنش/زمینه، محدودیت اتصال و مدیریت خطا پیش از پایلوت اعتبارسنجی شوند. **یادداشت:** مالک محصول حالت pooler را مشخص نکرده است؛ این موضوع زیر Q-016 باز می‌ماند.
6. **چرخه‌ی عمر نقش تنانت:** با تعلیق یا خروج تنانت، ورود نقش فوراً غیرفعال شود؛ دسترسی‌های مرتبط لغو شوند؛ نشست‌ها و اتصال‌های فعال pool پایان یابند یا پاک شوند؛ شواهد حسابرسی نگه داشته شوند؛ و نقش فقط پس از بررسی مالکیت، وابستگی‌ها و الزامات نگهداری داده حذف شود. نقش‌های تنانت نباید مالک هیچ شیء مشترک اپلیکیشن باشند.
7. **Fallback با نقش مشترک:** صراحتاً ممنوع است. گروه‌بندی چند تنانت زیر یک هویت runtime مشترک به‌عنوان راهکار ظرفیت مجاز نیست.
8. **قاعده‌ی ظرفیت (§6.2):** به‌عنوان محدودیت طراحی پذیرفته شد. برآورد، اندازه‌گیری نیست؛ ظرفیت باید پیش از هر پایلوت با داده‌ی واقعی در محیط هدف اندازه‌گیری شود. اگر ظرفیت کافی نبود، دامنه‌ی پایلوت کاهش یابد یا طراحی بازبینی شود.
9. **دروازه‌ی امنیتی (D-014):** بدون تغییر. داده‌ی واقعی دانش‌آموزان تا اجرای واقعی آزمون‌های امنیتی لازم و موفقیت آن‌ها، تکمیل بازبینی مستقل پیاده‌سازی، رفع موارد مسدودکننده و تأیید کتبی مالک محصول مجاز نیست.
10. **وضعیت فاز:** Phase 1 تأیید نشده می‌ماند تا یافته‌های باز بازبین اصلاح و تصمیم طراحی به‌طور یکسان ثبت شود. Phase 2 تا تحقق گیت بازبین شروع نمی‌شود.

**آنچه این تصمیم نیست:**
- اثبات امنیت runtime نیست.
- اجازه‌ی پایلوت با داده‌ی واقعی نیست.
- تأیید Phase 1 نیست.
- انتخاب C به‌عنوان راهکار پیاده‌سازی‌شده یا آزمون‌شده نیست.

**اثر بر اسناد:** `docs/phase1/Q019_MECHANISM_EVALUATION.md` (§6.2، §6.3)، `docs/phase1/TENANT_ISOLATION_DESIGN.md` (§2.4، §5.5)، `docs/phase1/TENANT_ISOLATION_TEST_CONTRACTS.md`، `OPEN_QUESTIONS.md` (Q-016، Q-019، Q-020)، `SUPERVISOR_REVIEW.md`، `PROJECT_STATE.md`.

---

## D-017 — تصمیم مالک محصول: حالت pooler (Q-016)، سیاست نگهداری و حذف نقش تنانت (Q-020)، و سقف اولیه‌ی پایلوت (A1)
**وضعیت: ACCEPTED — تصمیم صریح مالک محصول، 2026-10-17.**
**این تصمیم امنیت runtime را اثبات نمی‌کند، شرط‌های D-014 را کامل نمی‌کند و مجوز ورود داده‌ی واقعی دانش‌آموزان نیست.**

### بند ۱ — حالت اتصال (Q-016)
1. برای پایلوت از **اتصال مستقیم PostgreSQL با pool محدود** استفاده می‌شود.
2. اندازه‌ی pool هر تنانت در هر فرایند **۱** است (ESTIMATE تاریخیِ topology قبلی: با ۱۰ تنانت، ۶ فرایند و pool ۱، حدود ۷۰ اتصال؛ با pool ۲ حدود ۱۳۰ اتصال که از سقف پیش‌فرض ۱۰۰ بیشتر است). این اعداد **ظرفیت Alt-5 نیستند** و نباید برای هر cell یا کل سامانه به‌عنوان ظرفیت تأییدشده استفاده شوند. پس از انتخاب topology در Q-023، تعداد worker/process و poolها، اتصال‌های migration/admin/monitoring/recovery و سقف حافظه/اتصال باید برای هر PostgreSQL instance جداگانه محاسبه و در محیط هدف اندازه‌گیری شود. افزایش pool فقط پس از اندازه‌گیری و تأیید جداگانه مجاز است.
3. **Transaction Pooling** (مثلاً PgBouncer) فعلاً پیش‌شرط پایلوت نیست. پذیرش آن بعداً فقط پس از تعریف و قبولی آزمون‌های سازگاریِ مخصوص transaction pooling و تصمیم جداگانه‌ی مالک محصول ممکن است. شناسه‌های قدیمی TI-CONN-04 و TI-CTX-11/12 متعلق به کاتالوگ پیش از Alt-5 هستند و معیار پذیرش فعال محسوب نمی‌شوند؛ قرارداد فعال TI-CELL-15 فقط لغو اعتبارنامه و پایان نشست/اتصال‌های pool را پوشش می‌دهد و سازگاری transaction pooling را اثبات نمی‌کند.
4. اگر prepared statements در حالت Transaction استفاده شوند، باید صراحتاً آزموده شوند؛ در غیر این صورت غیرفعال هستند.

### بند ۲ — نگهداری داده و حذف نقش (Q-020)
1. **اصل سیاست پذیرفته شد:** حذف خودکار نقش تنانت هنگام پایان اشتراک یا غیرفعال‌شدن مشاور ممنوع است. چرخه‌ی اجرایی: (الف) غیرفعال‌سازی فوری ورود و دسترسی؛ (ب) لغو مجوزها و پایان نشست‌ها و اتصال‌های pool؛ (ج) نگهداری شواهد حسابرسی و اطلاعات لازم برای بررسی رخدادها؛ (د) بررسی مالکیت اشیا، وابستگی‌ها، نسخه‌های پشتیبان و تعهدات نگهداری؛ (ه) حذف نقش فقط پس از تأیید چک‌لیست.
2. **مدت نگهداری دقیق تعیین نشد.** تعیین آن پیش از پایلوت الزامی است و به تعهدات حقوقی، مالیاتی و حریم خصوصی وابسته است.
3. **پیش از پایلوت** باید یک جدول سیاست نگهداری شامل داده‌ی دانش‌آموز، سوابق حسابرسی، صورت‌حساب‌ها و نسخه‌های پشتیبان تهیه شود، و سیاست حذف در نسخه‌های پشتیبان نیز مشخص باشد.
4. **مسئول تهیه‌ی جدول و مشاور حقوقی/حریم خصوصی:** [مالک محصول تعیین می‌کند؛ هنوز تعیین نشده است].

### بند ۳ — سقف اولیه‌ی پایلوت (A1)
1. سقف **۱۰ تنانت** به‌عنوان سقف شروع پایلوت پذیرفته شد.
2. این سقف **ظرفیت اثبات‌شده نیست**. هر افزایش آن نیازمند شواهد اندازه‌گیری‌شده و تأیید جداگانه‌ی مالک محصول است.
3. **شرط‌های پیش از ورود داده‌ی واقعی:**
   - آزمون بار و اتصال روی محیط هدف (D-011) با نتیجه‌ی ثبت‌شده؛
   - اندازه‌گیری حافظه، CPU، اتصال‌ها و زمان پاسخ؛
   - قبولی آزمون‌های جداسازی تنانت و دسترسی غیرمجاز (مطابق قرارداد مربوط، پس از اجرا)؛
   - آماده‌بودن روش توقف اضطراری و بازگشت از پایلوت؛
   - تأیید کتبی مالک محصول پس از دیدن شواهد.
4. اگر ظرفیت کمتر از انتظار باشد، سقف کاهش می‌یابد.

### آنچه این تصمیم نیست
- اثبات امنیت runtime یا جداسازی تنانت نیست.
- انجام آزمون‌ها یا CI نیست؛ هیچ آزمونی اجرا یا قبول نشده است.
- جایگزین شرط‌های D-014 نیست. D-014 بدون تغییر است.
- انتخاب Option D نیست؛ Option D همچنان NOT SELECTED است.

**اثر بر اسناد:** `OPEN_QUESTIONS.md` (Q-016، Q-020، A1)، `PROJECT_STATE.md`، `docs/phase1/TENANT_ISOLATION_DESIGN.md` (§5.5 pool)، `docs/phase1/Q019_MECHANISM_EVALUATION.md` (§6.2، پیش‌فرض pool).

---

## D-018 — تصمیم مالک محصول: رویکرد پیش از پایلوت (نگهداری داده، بازبینی حقوقی، میزبان، بازبینی امنیتی، توقف اضطراری)
**وضعیت: ACCEPTED — تصمیم صریح مالک محصول، 2026-10-17.**
**این تصمیم فاز ۱ را تأیید نمی‌کند، شرط‌های D-014 را کامل نمی‌کند و مجوز ورود داده‌ی واقعی نیست. تأیید Phase 1 جداگانه و توسط بازبین مستقل انجام می‌شود.**

### بند ۱ — نگهداری داده (Q-020)
1. **رویکرد پذیرفته شد:** حداقل‌سازی داده، یک قاعده‌ی نگهداری برای هر دسته‌ی داده (R1 تا R9 در `DATA_RETENTION_SCHEDULE_DRAFT.md`)، مدت‌های کوتاه و صریح، و تمدید فقط با تصمیم ثبت‌شده.
2. **مدت‌های نگهداری هنوز تعیین نشده‌اند.** هیچ مدت قانونی یا مالیاتی در این تصمیم وجود ندارد. تعیین مدت‌ها پس از بررسی حقوقی و مالیاتی انجام می‌شود.
3. **نقش‌های بررسی (تصمیم برای اقدام):** یک وکیل متخصص داده‌ی کودکان و حریم خصوصی، با دامنه‌ی کتبی فقط برای جدول نگهداری؛ و برای R4 یک حسابدار. خروجی هر کدام یک یادداشت امضاشده است که پس از پذیرش مالک در این گزارش ثبت می‌شود.
4. **تأییدکننده‌ی حذف نقش تنانت:** مالک محصول، پس از دیدن شواهد چک‌لیست. مسئول فنی شواهد را آماده می‌کند.

### بند ۲ — میزبان و آزمون بار (A1 و L-01 تا L-11)
1. **پروفایل میزبان تست:** یک ماشین مجازی اختصاصی لینوکسی، PostgreSQL ۱۵ یا بالاتر، `max_connections` صریح و ثبت‌شده، دیتابیس فقط از میزبان اپلیکیشن قابل دسترس، دیسک رمزگذاری‌شده، و پایش از اولین اجرا.
2. **اندازه‌ی CPU و RAM** پس از اجرای L-01 با اندازه‌گیری تعیین می‌شود، نه پیش از آن.
3. **سقف ۱۰ تنانت** همچنان سقف شروع است و ظرفیت اثبات‌شده نیست (D-017).

### بند ۳ — بازبینی امنیتی پیاده‌سازی (گیت c)
یک بازبین مستقل که کد را ننوشته، با گزارش کتبی. یافته‌های مسدودکننده پیش از پایلوت رفع و دوباره آزمون می‌شوند. این بازبینی برای تأیید طراحی Phase 1 لازم نیست.

### بند ۴ — توقف اضطراری و بازگشت
1. Runbook (`EMERGENCY_STOP_AND_ROLLBACK_RUNBOOK.md`) به‌عنوان **پیش‌نویس پذیرفته شد**.
2. پیش از پایلوت باید تمرین شود (L-11) و زمان‌بندی ثبت شود.
3. بازگردانی نباید تنانت‌های معلق را دوباره فعال کند؛ این مکانیزم پیش از پایلوت ساخته و آزموده شود.
4. **هماهنگ‌کننده‌ی حادثه و جانشین او:** مالک محصول به‌صورت کتبی تعیین می‌کند. این بند تا تعیین نام باز است.
5. **مسئول اعلان داده‌ی شخصی در حادثه:** مالک محصول با مشورت حقوقی تعیین می‌کند. این بند تا تعیین باز است.

### آنچه این تصمیم نیست
- تأیید Phase 1.
- اثبات هیچ کنترل امنیتی.
- اجرای هیچ آزمونی.
- تعیین هیچ مدت نگهداری.
- مجوز داده‌ی واقعی دانش‌آموزان (D-014 بدون تغییر).

**اثر بر اسناد:** `OPEN_QUESTIONS.md` (Q-020)، `PROJECT_STATE.md` (جدول موارد پیش از پایلوت)، `docs/phase1/PHASE1_REPORT.md` (§۲۱).



## D-019 — Require stronger tenant-isolation architecture before Phase 1 approval
**Status: ACCEPTED — explicit Product Owner decision, 2026-10-23.**

**Decision:** The Product Owner selected option B under Q-021. The project will not accept the current Option C residual risks for broad compromise of tenant login credentials (K-L-N) and the owner/migrator boundary (K-O) as the basis for Phase 1 approval. A stronger architecture must be designed and independently reviewed before Phase 1 can be approved.

**Scope of this decision:** This selects the requirement to redesign, not a specific database topology. It does not select database-per-tenant, separate clusters, a hybrid, or any other final mechanism. The alternatives must be compared in `docs/phase1/STRONGER_TENANT_ISOLATION_OPTIONS.md`, then the Product Owner must explicitly approve the resulting architecture before implementation.

**Consequences:**
1. Existing Option C remains a historical/preferred prior direction only; it is not approved as sufficient for the newly stated risk tolerance.
2. D-009's shared-database MVP mechanism is reopened for architecture evaluation. Its underlying non-negotiable requirement—no counselor may access another tenant's data—remains unchanged.
3. No implementation, migration, infrastructure change, Phase 2 work, or real-data pilot is authorized by D-019.
4. **Historical gate status (superseded by D-024, 2026-10-24):** when D-019 was recorded, Phase 1 remained NOT READY pending independent review of the revised design. D-020 subsequently selected Alt-5, and D-024 later approved the provider-neutral design/documentation gate only.

**Reason:** The Product Owner prefers not to accept a design whose stated compromise paths can expose multiple tenants. Stronger isolation must be assessed honestly against process, credential, privileged-role, operational, and cost boundaries; merely splitting databases without addressing shared credentials/administrators is not sufficient.


## D-020 — Q-022 architecture selection: Alt-5 hybrid isolation cells
**Status: ACCEPTED — explicit Product Owner decision, 2026-10-23.** This records the Product Owner's explicit selection of Q-022 option A.

**Decision:** Select **Alt-5 hybrid isolation cells** as the target architecture for the revised Phase 1 design. Use Alt-4 (dedicated operational isolation per tenant) as the security comparison/reference architecture. For the initial pilot proposal capped at 10 tenants, set a **maximum of two tenants per cell** (up to five cells) as a provisional blast-radius limit, subject to documented cost and capacity evaluation. This is not a measured capacity result and does not authorize a pilot.

**Minimum design requirements:**
1. Each cell has its own PostgreSQL cluster/instance and network boundary. A different database/schema or container on one shared host is not equivalent to this boundary.
2. Each tenant has a separate database and tenant-specific runtime credential within its cell. Runtime workers and secret access are scoped to one tenant or one cell under an explicitly documented boundary; no ordinary worker may hold reusable credentials for both tenants, and no ordinary worker or secret policy can enumerate credentials for other cells.
3. Each cell has cell-scoped migration identities. No routine standing global owner/migrator may read or write all tenant data.
4. Backup access and encryption keys are scoped by cell; restore controls must preserve tenant suspension/offboarding state.
5. Deployment authority is separated from routine data-read authority. Global host/cloud/root compromise remains an explicit high-trust residual and must be mitigated, monitored, and disclosed.
6. Cross-cell break-glass requires dual approval, a ticket/reason, short-lived access, immutable audit evidence, session termination, and post-incident review.
7. The two-tenant cell limit and provisional ten-tenant pilot cap may not be raised without measured capacity/cost evidence and a separate explicit Product Owner decision.
8. The revised design, authorization contract, test catalog, hosting assumption D-011, and pool/capacity assumptions D-017 must be reconciled and independently reviewed before Phase 1 approval.

**Within-cell boundary:** the two tenants in a cell must not share a tenant-content database or routine runtime credential. A normal tenant credential must not access the other tenant in the same cell. A shared cluster/host/root compromise may affect both tenants and is a separate residual.

**Residual-risk statement:** If all valid tenant credentials are independently stolen and usable from an attacker-controlled network, or a global host/cloud administrator controlling every cell and key is compromised, the architecture cannot guarantee zero broad exposure. Controls must prevent a single routine worker, secret-distribution policy, or migration identity from becoming a universal access path. Global-root risk remains subject to explicit pre-pilot risk review; this decision does not silently accept it.

**Historical gate status (superseded by D-024, 2026-10-24):** at the time D-020 was recorded, Q-022 was resolved as an architecture direction, not as proof of implementation or capacity, and Phase 1 remained NOT READY pending independent review. D-024 later approved the provider-neutral Phase 1 design/documentation gate only. No code, migration, infrastructure, Phase 2 work, or real-data pilot is authorized by D-020; D-014 remains in force.

**Affected artifacts:** `OPEN_QUESTIONS.md`, `docs/phase1/TENANT_ISOLATION_DESIGN.md`, `docs/phase1/AUTHORIZATION_CONTRACT.md`, `docs/phase1/TENANT_ISOLATION_TEST_CONTRACTS.md`, `PROJECT_STATE.md`, `ROADMAP.md`, `docs/phase1/PHASE1_REPORT.md`.


## D-021 — Local laptop development first; server deployment later
**Status: ACCEPTED — explicit Product Owner direction (2026-10-23).**

**Decision:** For the current development period, the project is to run on the Product Owner's own laptop so implementation can progress without prematurely selecting or paying for a remote server. When the product reaches an agreed demonstrable stage, server deployment will be planned and reviewed separately.

**Local environment constraints:** Prefer reproducible local setup; keep development services bound to loopback/local interfaces; use synthetic/test data only; do not expose database, cache, debug or admin services to the public internet; do not commit or reuse production secrets. Local containers on one laptop are not a security boundary against compromise of the laptop/host administrator.

**Relationship to Alt-5:** D-020 remains in force as the selected isolation direction for the proposed pilot. D-021 does not replace Alt-5 with a weaker hosted architecture, and does not claim that laptop containers prove tenant isolation. Q-023 remains OPEN for the eventual server topology. The proposed maximum of two tenants per cell remains provisional pending measured cost/capacity.

**Transition gate:** Before server deployment, resolve Q-023, evaluate target hosting and itemized cost/capacity, define operations and recovery controls, rehearse migration/restore with synthetic data, and complete applicable independent security and phase gates. D-014's real-data pilot prohibition remains in force until all required gates and explicit Product Owner approval.

**Scope:** This decision records a development strategy only. It does not authorize Phase 2, create infrastructure or code, approve Phase 1, or authorize real student data. See `docs/phase1/LOCAL_DEVELOPMENT_AND_LATER_DEPLOYMENT.md`.


## D-022 — Q-023 deferral: local development first, hosting decision later (historical gate wording superseded by D-024)
**Status: ACCEPTED — explicit Product Owner decision, 2026-10-23.**

**Decision:** Defer selection of the eventual hosted topology/provider until hosted deployment planning. Continue only the local-development strategy under D-021, using synthetic data and local-only services. Q-023 remains OPEN; this decision does not select Q-023 topology option B/C/Alt-4 and does not amend D-020's Alt-5 security requirements.

**Independent gate disposition:** The deferral is accepted as a scheduling decision, not as a security waiver. The exact provider, instance sizes, pricing and measured capacity need not be selected merely to continue local development. However, Phase 1 approval still requires the Alt-5 target architecture's host/network/admin trust boundaries and global-compromise residual to be sufficiently specified and independently accepted. Since Q-023 currently leaves the cell hosting/administrative compromise boundary unresolved, this reviewer does **not** remove it from the Phase 1 gate. A later explicit, documented Product Owner decision may change the gate only after a review establishes that doing so does not weaken D-020/D-014; this decision does not do so.

**Unchanged constraints:** D-020 remains normative; each cell needs its own PostgreSQL cluster/instance and network boundary; no shared-host container arrangement may be represented as independent against host/root compromise. The proposed maximum of two tenants per cell and ten tenants total remains provisional pending measured cost/capacity. D-014 remains in force: no real student data until all applicable security, implementation, operational, capacity, independent-review and written-approval gates pass.

**Consequences as recorded on 2026-10-23 (historical gate status, superseded by D-024):** local development may proceed only when separately authorized by the phase plan. At that time Phase 1 remained NOT READY / NOT APPROVED. D-024 subsequently approved only the provider-neutral design/documentation gate; Phase 2 remains NOT STARTED / NOT AUTHORIZED, hosting is not approved, and real student data remains prohibited.

**Affected artifacts:** OPEN_QUESTIONS.md (Q-023), PROJECT_STATE.md, docs/phase1/PHASE1_REPORT.md, SUPERVISOR_REVIEW.md, docs/phase1/LOCAL_DEVELOPMENT_AND_LATER_DEPLOYMENT.md.


## D-023 — Production isolation target: Level 3 cells with Level 4 independent critical backups (historical gate status superseded by D-024)
**Status: ACCEPTED — explicit Product Owner decision, 2026-10-23.**

**Decision:** The target for the production architecture is **Level 3 administrative and infrastructure independence for production isolation cells**, combined with **Level 4 independence for critical backups/recovery**. These labels are project-specific security targets, not a claim that a provider or deployment already satisfies them.

**Level 3 target for production cells:**
1. A compromise of one cell's routine administrative credentials must not automatically grant administrative control over other cells.
2. Each cell must have a distinct host/VM and network boundary, its own PostgreSQL cluster/instance, tenant-specific databases and runtime credentials, and cell-scoped workers, secrets and migration identities.
3. Separate cloud accounts/projects or a demonstrably equivalent independent administrative boundary must be evaluated; multiple VMs or Compose stacks inside one shared administrative/root boundary are not sufficient evidence by themselves.
4. Shared deployment/control-plane access must not become a routine universal path to tenant data or enumerate all usable tenant credentials. Any global/break-glass access must be constrained, time-limited, dual-approved where applicable, and auditable.
5. Provider control-plane compromise and compromise of a genuinely global organization/root identity remain explicit residual risks; no absolute-immunity claim is made.

**Level 4 target for critical backups/recovery:**
1. Critical backups must be held outside the production account's ordinary administrative control, using a separate provider or a demonstrably independent account/administrative boundary.
2. Backup encryption keys and deletion/retention controls must be independent of routine production credentials; production compromise alone should not permit deletion or replacement of all recovery copies.
3. Backup integrity, retention/immutability options, restoration permissions and recovery procedures must be validated, and restore drills must preserve tenant suspension/offboarding state.
4. The backup target and control model must be verified before claiming Level 4; if the selected provider cannot supply the required separation, an alternative provider/account or equivalent control must be evaluated.

**Scope and unresolved work:** This decision sets the required security target, not the final provider, vendor, plan, price, account topology, or implementation. Q-023 remains OPEN until the hosting compatibility review establishes that a real candidate can meet the target and the architecture-level trust boundaries/residuals are independently reviewed. Exact pricing and measured capacity may remain deferred until hosted deployment planning; no security condition is waived.

**Unchanged constraints as recorded on 2026-10-23 (historical gate status, superseded by D-024):** D-020 Alt-5 remains the selected isolation direction; D-014 continues to prohibit real student data until required implementation, security, operations, capacity and independent-review gates pass and the Product Owner gives explicit written approval. At that time Phase 1 remained NOT READY / NOT APPROVED. D-024 later approved the provider-neutral design/documentation gate only; Phase 2 remains NOT STARTED / NOT AUTHORIZED. No code, infrastructure, migration or executable test is authorized or claimed by this decision.

**Affected artifacts:** OPEN_QUESTIONS.md (Q-023), PROJECT_STATE.md, ROADMAP.md, SECURITY.md, TEST_PLAN.md, docs/phase1/PHASE1_REPORT.md, SUPERVISOR_REVIEW.md, docs/phase1/TENANT_ISOLATION_DESIGN.md, docs/phase1/AUTHORIZATION_CONTRACT.md, docs/phase1/TENANT_ISOLATION_TEST_CONTRACTS.md, docs/phase1/HOSTING_CELL_COMPATIBILITY_REVIEW.md, CHANGELOG.md.


## D-024 — Separate Phase 1 design approval from provider-specific deployment validation
**Status: ACCEPTED — Product Owner direction recorded from the explicit instruction to defer hosting-provider comparison, 2026-10-24.**

**Decision:** Phase 1 is a documentation/design phase. Its gate evaluates whether the provider-neutral Alt-5 architecture, trust boundaries, residual risks, authorization contract, and planned acceptance contracts are sufficiently specified and independently reviewed. Selecting a hosting provider, proving a provider's account/admin capabilities, pricing, capacity measurements, and running environment-only tests are deferred to hosted-deployment planning and are not prerequisites to approving the Phase 1 design documentation.

**Hard deployment/pilot gate:** Q-023 remains OPEN. Before any hosted deployment, the selected candidate and topology must be checked against D-020/D-023; Level 3 cell infrastructure/administrative independence and Level 4 independent critical-backup administration must be evidenced; cost/capacity and restore/failure-containment tests must be completed. Before any real student data, all D-014 implementation, security, operational, capacity, incident-drill, independent-review, and written Product Owner approval conditions remain mandatory.

**Security boundary unchanged:** this decision does not select a provider/topology, waive Q-023 for deployment, weaken D-020/D-023, claim that the architecture is implemented, treat planned tests as passed, authorize Phase 2 automatically, or permit real student data. The current phase may receive a design-only APPROVED verdict only after the independent documentation review finds no remaining Phase 1 design blocker.

**Affected artifacts:** OPEN_QUESTIONS.md (Q-023), PROJECT_STATE.md, ROADMAP.md, docs/phase1/TENANT_ISOLATION_DESIGN.md, docs/phase1/AUTHORIZATION_CONTRACT.md, docs/phase1/TENANT_ISOLATION_TEST_CONTRACTS.md, docs/phase1/PHASE1_REPORT.md, docs/phase1/HOSTING_CELL_COMPATIBILITY_REVIEW.md, SUPERVISOR_REVIEW.md, CHANGELOG.md.


---

## Product Owner decision consolidation — 2026-11-07

This section records Product Owner decisions confirmed in the 2026-11-05 to 2026-11-07 architecture decision sessions and reconciles them with the existing open PRs. It is a decision record, not evidence of implementation, test execution, security verification, phase approval, or real-data authorization.

### Workspace-centric product and domain decisions (35 decisions; source: PR #9)

The following 35 Product Owner choices are accepted at product/architecture-policy level. Their exact detailed rationale and source wording remain in PR #9 and its decision register; this index is not a substitute for the detailed crosswalk or technical contracts.

1. Student lifecycle: controlled archival; preserve history, restrict access, and apply legal/policy deletion; transfers remain separate.
2. Parent access: per-child and per-permission; counselor-private notes and confidential communications hidden by default; law and student rights prevail.
3. Capacity: independent Workspace/Counselor/Branch capacity; archived students do not consume active capacity; capacity is separate from credits; checks are atomic.
4. Counselor assignment: one active responsible counselor and at most one active primary branch; counselors may serve multiple branches; changes are formal/audited; collaboration requires scoped permission.
5. Organization governance: one primary owner and multiple managers with separated permissions; ownership, management, membership, and permissions are distinct.
6. Identity: stable Platform User ID; mobile is changeable login/contact data; changes require re-authentication, verification, and audit.
7. Enrollment lifecycle: explicit state machine (requested, awaiting consent/approval, active, suspended, ended, archived) with transition history.
8. Transfer initiation and approvals: parent/guardian, current counselor, or destination Workspace may initiate; no initiator can finalize alone; valid guardian consent, prior counselor fee-receipt confirmation, and destination acceptance are cumulative.
9. Organization Manager: explicit limited scope; global scope only through a specific permission and audit.
10. Guardian authority: relationship and legal authority must be verified according to age/law; consent scope, expiry, revocation, and audit are required; mobile number or assertion alone is insufficient.
11. Counselor/branch assignment changes: authorized owner/manager with explicit permission and destination counselor acceptance; cross-Workspace transfer is separate.
12. Archived reactivation: permitted owner/manager; recheck capacity, credit, contract, and assignment; a new Enrollment is preferred for a new period.
13. Retention/deletion: category-based legal/contractual retention and legal hold; durations must not be guessed.
14. Commercial entitlements, Student Credit ledger, and capacity/quota have separate lifecycles.
15. Credit debit: only after successful activation; activation and debit atomic/idempotent; renewals have separate policy; reversals use compensating ledger entries.
16. Content ownership: Platform reference/curriculum, Organization content, and counselor-personal content have explicit ownership/licensing and versioning; reconcile with D-012.
17. MVP versioning: minimum auditable versioning for ProgramTemplate and StudentPlan; published versions immutable; changes create new versions.
18. Object disclosure: cross-tenant and nonexistent resources return the same 404; 403 only when the object is visible but the action is forbidden.
19. Background jobs: each job is scoped to one Workspace/tenant, with immutable tenant identity, ownership/membership validation, and idempotent retry safety.
20. File storage: private S3-compatible storage, tenant namespace, server-side authorization before short-lived signed URLs; provider remains open.
21. Time: UTC canonical timestamps; Jalali default display and optional Gregorian display; scheduled events retain local date/time and timezone.
22. Risk engine: deterministic, explainable, versioned, configurable; AI is assistive; counselor override is audited.
23. Sessions/MFA: risk-based session controls; MFA mandatory for high-risk roles; session inventory, revocation, expiry, and renewal.
24. Audit: security, finance, sensitive access, transfer, permission changes, and critical events are protected/append-only; no secrets or unnecessary confidential content.
25. Notifications: provider-neutral Notification Core with In-App MVP; SMS/Telegram/Email later; template versioning, preferences/consent, delivery/retry/rate limits.
26. Import/export: scoped exports, data minimization, audit, rate limits; imports use staging, validation, and preview; export authorization is separate.
27. Planning: deterministic, explainable, testable planning; counselor approval; AI recommendations only; published plans never auto-change; inputs/rule version/explanation recorded.
28. Test analysis/mastery: subject/chapter/topic granularity; correct/wrong/blank, timing, error reasons; incremental mastery model.
29. Backlog: explicit prioritization; no unbounded automatic carry-over; review/approval before rescheduling.
30. Hosting/capacity: provider-neutral until benchmark, threat model, cost, backup/restore, and capacity evidence; Alt-5 hybrid isolation; maximum two Workspaces per cell for initial pilot; provisional ten-tenant pilot cap pending measurement.
31. Backup/recovery: layered independent encrypted immutable backups and restore drills; RPO/RTO/retention values require business/legal/cost analysis; replication is not backup.
32. Platform Admin: least privilege, time-bound, approved, audited; MVP read-only; no BYPASSRLS or runtime table-owner role; emergency write requires a separate future decision/dual control.
33. Public results: public release limited to aggregate/anonymized statistics; no public individual rankings/results; internal Workspace ranking remains permission/privacy-controlled.
34. Exam scoring: negative marking configurable per exam and ON by default; scoring-policy snapshot preserves historical results.
35. Real-data gate: no real student/customer data until independent tenant-isolation, authorization/RLS, migration, backup/restore, file/API tests and review pass and the Product Owner gives written approval.

### Transfer and global identity decisions previously recorded in PR #8 / PR #11

- D-025 business rule remains: at most one active enrollment globally per canonical E.164 mobile + academic grade. **Implementation authority is the central Control Plane registry**, not a Workspace-local database table. Workspace-local registries cannot enforce global uniqueness across isolated databases.
- D-026 fee confirmation remains cumulative: the previous counselor must personally confirm receipt from their authenticated account for the exact prior enrollment; this is an auditable assertion, not independent proof of payment.
- D-027 guardian consent remains cumulative: explicit, scoped, auditable consent from one registered parent or a legally authorized guardian; default requirement is not consent from both parents.
- Destination Workspace acceptance is an additional cumulative prerequisite.
- Transfer architectural direction (accepted 2026-11-06; recorded in PR #11): central Control Plane ownership registry is authoritative for current Workspace owner and monotonically increasing ownership generation; durable recoverable Saga; atomic ownership switch in the Control Plane; generation fencing; idempotent outbox/inbox or equivalent; fail-closed when ownership cannot be validated; prior counselor-private notes/confidential communications are not automatically transferred.
- Workspace-local enrollment rows are projections/operational records, not global ownership authority.

### Additional Product Owner decisions confirmed 2026-11-07

These identifiers are deliberately OQ labels pending the collision-free D-number crosswalk required by OQ-C.

**OQ-A — Platform Admin as transfer initiator: ACCEPTED, Option A**
- Platform Admin cannot initiate a student transfer.
- Platform Admin may create a support/administrative review request only; that request is not a transfer request and cannot bypass guardian consent, prior counselor fee confirmation, or destination acceptance.
- Eligible initiators remain: verified parent/legal guardian, current counselor, or destination Workspace.

**OQ-B — Control Plane mobile-number protection: ACCEPTED, Option K**
- Normalize mobile numbers to canonical E.164.
- Store the recoverable mobile value encrypted in the Control Plane.
- Use a keyed deterministic HMAC index for lookup/global uniqueness; HMAC is not a substitute for encryption.
- Platform Security infrastructure owns management of encryption and HMAC keys. Keys must not be stored in database rows, source code, or Git.
- Key rotation, recovery, versioning, dual-index migration, and access/audit controls require detailed design and tests.

**OQ-C — Decision numbering/replacement: ACCEPTED, Option A**
- Perform a collision-free crosswalk across PRs #8, #9, #10, and #11 before assigning D-028 onward.
- Each decision is individually approved; a proposed number is not approval.
- Preserve superseded decisions with SUPERSEDED status and a reference to the replacement; do not silently delete history.
- Keep unresolved items in OPEN_QUESTIONS.md.

**OQ-D — Control Plane topology/recovery: ACCEPTED, Option A**
- Independent Control Plane infrastructure.
- Primary database plus a replica for availability.
- Encrypted backups independently controlled from the primary infrastructure and periodic restore drills.
- Student-data access is fail-closed if registry ownership cannot be validated.
- Replica is not a substitute for independent backup. RPO, RTO, retention, failover consistency, split-brain prevention, and measured capacity/cost remain open.

**OQ-E — Transfer cutover: ACCEPTED, Option B**
- MVP uses controlled write freeze at source followed by a final snapshot, destination staging/import, integrity validation, and only then the atomic Control Plane ownership switch.
- Destination access is enabled only after required checks and ownership switch.
- Freeze duration, precise freeze boundary, failure recovery, and acceptance thresholds require detailed design and tests.
- Snapshot + final-delta is not selected for MVP.

**OQ-F1 — Legal jurisdiction: ACCEPTED, Option A**
- MVP legal workflow is designed for Iran only.
- Architecture remains extensible to additional jurisdictions.
- Specific evidence requirements must be validated against applicable Iranian law; no unsupported document rule is presumed.

**OQ-F2 — Retention/deletion: ACCEPTED, Option A**
- Category-based retention with independently determined durations.
- Durations are set only after legal, contractual, operational, and cost analysis.
- Support deletion or anonymization at expiry and legal hold where required.
- Retention policies are versioned and auditable; no numeric duration is approved yet.

**OQ-F3 — Capacity: ACCEPTED, Option A**
- Independently configurable capacity for Workspace, counselor, branch, concurrency, and cell resources.
- Active students consume active capacity; archived students do not.
- Capacity checks are atomic and separate from Student Credits.
- Provisional initial pilot cap: at most 10 Workspaces total and at most 2 Workspaces per cell; neither is measured capacity evidence or pilot authorization.
- Per-counselor, branch, concurrency, and cell limits require benchmark evidence.

**OQ-G — General parent access / Q-007: HIGH-LEVEL POLICY ACCEPTED, Option A**
- Parent access is independently configurable per child and per information/action scope.
- Relationship and legal authority must be verified; age and applicable law govern.
- Consent/permission supports scope, expiry, change, revocation, and audit.
- Counselor-private notes and confidential communications are hidden by default; sensitive/financial/test data require separate permissions.
- Student rights and applicable law prevail over ordinary settings.
- Q-007 remains OPEN for the detailed age-based permission matrix, legal evidence, exceptions, and executable authorization tests.

### Precedence and status rules

1. OQ-A supersedes only the former D-026 statement that Platform Admin may initiate transfer. D-026's prior counselor fee confirmation remains required; D-027 guardian consent and destination acceptance remain cumulative.
2. OQ-B chooses encrypted mobile plus keyed HMAC index; it does not approve key-management implementation or define key rotation.
3. OQ-D/OQ-E settle architectural direction only; they do not approve schema, code, deployment, tests, or production readiness.
4. OQ-G settles the high-level parent-access policy only; Q-007 must remain open for detailed legal and technical rules.
5. All decisions above are product/architecture decisions, not proof of implementation or test success. Phase 2 remains NOT READY until independent review of reconciled artifacts and evidence. D-014 real-data prohibition remains in force.

## 2026-11-09 — Phase 2 reconciliation status (no new D-number assigned)

PR #12 branch work adds technical proposals for Workspace DB, Control Plane, transfer workflow, API authorization, HMAC rotation and idempotency. These are not Product Owner decisions and are not assigned D-identifiers. OQ-A through OQ-F3 and OQ-G remain recorded under their approved labels pending the collision-free crosswalk required by OQ-C. The earlier proposed D-028…D-062 sequence is withdrawn as unapproved. See `docs/phase2/architecture/RECONCILIATION_CROSSWALK.md`.

Technical status: Control Plane and Workspace SQL are drafts; revised tests NOT RUN; HMAC rotation enforcement, KMS/HSM, authenticated approval verification, dedicated role/grant design, full Workspace schema and Saga runtime remain incomplete. Phase 2 NOT READY. D-014 remains in force.

## Phase 2 — Product Owner Clarification (2026-11-14)

**Authority:** explicit Product Owner clarification in the 2026-11-14 conversation, relayed with the
Supervisor's final review corrections. Recorded without a D-number, in accordance with OQ-C. It is a policy
clarification, not evidence of implementation quality and not gate approval.

### OQ-CRD-1 — credit reversal window: exact 168-hour interval, inclusive boundary (RESOLVED)
- The 7-calendar-day reversal window of PD-2026-11-13-D is an **exact 168-hour interval** measured from the
  stored activation timestamp.
- The boundary is **inclusive**: an archive at exactly `activation + 168 hours` qualifies for the
  compensating credit return.
- The interval form is deliberate: the verdict does not depend on the session time zone. Local
  calendar-day boundaries in Asia/Tehran were considered and not chosen.
- This clarification resolves OQ-CRD-1 only. **OQ-CRD-2** (disposition of a reserved entitlement after its
  original period ends) and **OQ-CRD-3** (the authoritative source of the entitlement duration) remain
  OPEN, and the production-intended activation path stays fail-closed until OQ-CRD-3 is decided.
- Nothing else is approved by this clarification. Q-007, Q-020, PS-1..PS-8, the transfer exception approval
  authority and the OQ-D/OQ-E numeric objectives remain open. D-014 remains in force. Phase 2 remains
  NOT READY and Phase 3 remains unauthorized.

---

## Phase 2 — Product Owner Decision Supplement (2026-11-13)

**Authority:** Explicit Product Owner decisions and clarifications in the 2026-11-13 conversation. These decisions are recorded without assigning D-numbers, in accordance with OQ-C. They are policy decisions, not evidence of implementation or gate approval.

### PD-2026-11-13-A — Assessment semantics: fixed immutable question set (Option A)
- MVP uses a fixed question set and fixed order per published TestDefinitionVersion.
- The published version must persist immutable question membership and order; a question_count alone is insufficient.
- Add/require a version-question relation (e.g. test_definition_version_questions) and enforce response-to-version-question consistency with database constraints.
- Per-attempt/adaptive delivery is not enabled in MVP. A future variable-delivery mode requires a separate Product Owner decision; the schema may reserve a safe extension point.
- Existing scoring policy snapshots remain immutable and must be derived from the published version, not caller-supplied attempt data.

### PD-2026-11-13-B — Activity model: specialized domain entities plus shared Activity layer (Option B)
- Activity is the shared scheduling/tracking/execution layer.
- Test, Exam, Class/ClassSession, Assignment and Review remain specialized authoritative domain entities with typed, referentially valid links.
- An unrestricted polymorphic source_type/source_id is not an acceptable substitute for referential integrity.

### PD-2026-11-13-C — Transfer approval conflict: default separation with a narrow, disabled exception
- Default rule: one person may not satisfy incompatible transfer approval kinds.
- The only proposed exception case is where the source counselor and the owner of the destination Workspace are the same person.
- This exception is **not enabled for execution**. Its independent approval authority and exact authority boundary are deferred; no Platform Admin authority is implied or granted by this decision.
- Until a separate authority decision and trusted enforcement are approved, the transfer must fail closed if the exception would be required.
- Guardian/legal-authority approval, source counselor fee-receipt confirmation and destination Workspace acceptance remain cumulative requirements, subject to this narrow unresolved exception policy.

### PD-2026-11-13-D — Student Credit archive/reactivation: 7-calendar-day reversal window
- Archiving within 7 calendar days from the original activation timestamp qualifies for the approved credit-return path; after that window no automatic credit return is allowed.
- Reactivation of the same student without a new debit is allowed only within the original entitlement period. Archive/reactivation does not restart or extend that period.
- A returned credit used to support free reactivation must be represented as a student-bound reserved entitlement, not as simultaneously spendable general-wallet balance. It cannot fund another student's activation while reserved.
- The ledger remains append-only: debit and compensating reversal are separate immutable entries. Reversal must be idempotent and tied to the exact original debit and student/entitlement.
- Any case where the original entitlement period has expired requires a new credit debit/entitlement under the applicable policy.
- This decision does not approve commercial checkout, payment provider or full refund/chargeback implementation.

### PD-2026-11-13-E — Control Plane HA clarification (OQ-D remains Option A)
- Previously accepted OQ-D Option A is preserved: independent Control Plane infrastructure, primary plus replica, independently controlled encrypted backups and restore drills.
- Manual promotion may be used as the conservative pilot operational procedure, but it does not replace or remove the replica or independent backups.
- Promotion requires verified fencing of the old primary, replica consistency/replay-position assessment, single-writer assurance, audit, and quarantine of the old primary.
- RPO/RTO, replication mode/lag, promotion thresholds, fencing implementation and split-brain drills remain unresolved and require Platform Security/Operations evidence and Product Owner approval where business objectives are involved.

### PD-2026-11-13-F — Phase 2 MEDIUM scope allocation
- Keep schema/domain foundations in Phase 2: Transfer Saga and Outbox/Inbox; exam and per-subject result structures; versioned test analysis; base Plan/PlanItem and versioning; Curriculum/Subtopic; Activity/Class/ClassParticipant; Student Credit ledger and entitlement; base file and notification security contracts.
- Defer provider/operational implementations: checkout/payment/refund execution, malware scanning/quarantine operations, SMS/Telegram providers, hosting/provider selection, production verifier cryptography and key lifecycle.
- Deferral does not remove required base schema, tenant ownership, authorization, audit, idempotency or security contracts.

**Status note:** These decisions do not close Q-007, Q-020, PS-1..PS-8, transfer exception approval authority, numeric OQ-D objectives, or any implementation/test finding. D-014 synthetic-only restriction remains. Phase 2 remains NOT READY.


## 2026-11-18 — Product Owner decisions: WS-PLAN-01 and WS-DOM-05

**Authority:** Explicit Product Owner approval in the 2026-11-18 conversation. These are product/domain decisions, not evidence of implementation quality and not Phase 2 gate approval. No D-number is assigned pending the collision-free crosswalk required by OQ-C.

### WS-PLAN-01 — Normalized PlanItem data model (Option B; Phase 2)
- **Gate impact: BLOCKING until implementation and verification pass.** Phase 2 must define the normalized PlanItem data model; scheduling/generation logic remains out of scope.
- Permitted typed sources: `topic`, `subtopic`, `activity`, `exam`, `review`, `assignment`.
- Every PlanItem references exactly one source using typed nullable foreign keys and an exactly-one-source constraint. Unrestricted polymorphic `source_type/source_id` is prohibited.
- Status vocabulary: `planned`, `in_progress`, `completed`, `partially_completed`, `deferred`, `skipped`, `cancelled`.
- Deferral-reason vocabulary: `insufficient_time`, `schedule_conflict`, `prerequisite_not_mastered`, `difficulty`, `illness_or_absence`, `resource_unavailable`, `higher_priority_task`, `student_requested`, `counselor_adjustment`, `other`. A `deferred` item requires a reason; `other` may carry an explanatory note.
- Normalized PlanItem is authoritative for new plan versions. Legacy `plan_content` JSON may remain only for historical compatibility/migration; it must not be a second independently editable source of truth. JSON needed for printing/output must be derived from normalized data.
- Published PlanVersions remain immutable. Item changes and status transitions must be auditable with actor, timestamp and reason.

### WS-DOM-05 — Curriculum Book/Edition and ownership (Option A; Phase 7)
- **Gate impact: LATER_PHASE; not a Phase 2 blocker.** Defer Book/Edition, explicit curriculum-version successor mapping, and platform-versus-Workspace content ownership metadata to Phase 7 (Curriculum). Do not implement these structures in Phase 2.
- Four governance questions remain OPEN and require explicit Product Owner decisions before Phase 7: (1) source of reference-content ingestion; (2) Workspace fork versus overlay; (3) authority approving curriculum changes; (4) whether subtopic-level mastery is mandatory in MVP.
- This decision does not approve proposed defaults for those questions. Until separately decided, do not invent content licensing/ownership policy; Topic-level mastery remains the MVP requirement and subtopic mastery is not mandatory by this decision.

**Status note:** WS-PLAN-01 remains implementation-pending and blocking until its schema, constraints, audit semantics and tests are evidenced. WS-DOM-05 is deferred to Phase 7, with the four governance questions still open. Neither decision approves Phase 2, authorizes Phase 3, or relaxes D-014 synthetic-only restrictions.


## 2026-11-20 — Product Owner decisions: WS-PLAN-01 (A–E) and WS-ISO-01 caller binding

**Authority:** Explicit Product Owner decisions in the 2026-11-20 conversation, recorded verbatim in substance. Not
evidence of implementation quality and not Phase 2 gate approval. No D-number is allocated.

### WS-PLAN-01 — status transitions and legacy plans
- **A2:** Students may record `in_progress`, `completed` and `partially_completed`. Only the authorized responsible
  counselor may record `deferred`, `skipped` and `cancelled`.
- **B1:** Status transitions are prohibited on unpublished/draft PlanVersions.
- **C1:** An empty PlanVersion cannot be published.
- **D1:** `completed`, `skipped` and `cancelled` are terminal and cannot be reversed. Corrections are made through
  a new PlanVersion.
- **E1:** Legacy JSON-based plans remain read-only. A counselor may explicitly create a new normalized PlanVersion
  from legacy content when needed.
- **Instruction:** do not infer or invent additional transition rules. Transitions these decisions do not determine
  stay documented as open and fail-closed. Enforce actor authorization, student ownership, counselor assignment,
  publication state and auditability.

### WS-ISO-01 — caller binding: "ISO: B with a test-only key"
- **Mechanism:** a signed, short-lived identity assertion, verified at the trusted database command boundary,
  with a strictly test-only key for synthetic tests.
- **Constraints:**
  1. The test key is never usable in production and is not a production secret or key-management decision.
  2. Production verification stays fail-closed until PS-1..PS-4 receive explicit Platform Security approval.
  3. The signature and all relevant claims are verified at the command boundary. A caller-supplied `verified=true`
     or an opaque receipt reference is insufficient.
  4. Negative tests are required for: forged or tampered claims, expiry, replay, cross-tenant and cross-actor use,
     stale identity and assignment, concurrency and idempotency.
  5. No production runtime writes, no new runtime privileges, no production key, no real student data.
  6. The F-05 restrictions and all WS-ISO-01 tenant-isolation requirements are preserved.

**Status note:**
- Both are implemented in draft SQL with synthetic tests in the commit following `926c061`.
- Both remain BLOCKING until independent review.
- **Still OPEN:** PS-1..PS-4 (production verification); what a student principal may read; background-job
  identity; the manager permission vocabulary; and the transitions A2/D1 do not name.


## 2026-11-22 — Product Owner approval: WS-PLAN-01 exact PlanItem transition graph

**Authority:** Explicit Product Owner approval of Option A on 2026-11-22. The proposed graph is approved
exactly as listed in `docs/phase2/WS_PLAN_01_TRANSITION_GRAPH_PROPOSAL.md`; the separate decision record is
`docs/phase2/PO_DECISION_WS_PLAN_01_TRANSITIONS_2026-11-22.md`.

- Exactly the 21 actor/from/to tuples in the approved matrix are allowed; every unlisted tuple remains denied.
- Existing A2/B1/C1/D1/E1 constraints remain in force: student/responsible-counselor actor limits, no status
  transitions on draft/unpublished PlanVersions, terminal `completed`/`skipped`/`cancelled`, legacy JSON
  read-only, and mandatory deferral reason.
- No production transition-write path is approved by this decision. Implementation, catalog immutability,
  exhaustive positive/negative tests, race/replay/rollback tests, exact-commit CI and independent review remain
  blocking.
- This is not Phase 2 gate approval and does not authorize Phase 3 or real student data. D-014 remains
  synthetic-only.


---

## 2026-12-03 — Product Owner decisions: G-15 Review Series

The explicit G-15 Product Owner decisions confirmed in prior project conversations are recorded in
`docs/phase2/PO_DECISION_G15_REVIEW_SERIES_2026-12-03.md`.

- Multiple explicitly started Review Series per original Activity (Option B); each has a distinct identity and independent cadence.
- Cadence anchor is the explicit Review Series start (Option B).
- Offsets are calendar days from the Workspace-local start date (Option A); timezone changes do not rewrite prior history.
- Execution status and learning result are separate (Option B).
- Result vocabulary: `mastered`, `needs_review`, `not_mastered`; missing is distinct from `not_mastered`.
- Store `mastery_before` and `mastery_after` separately; each may be null if not assessed; no inference between them.

The Review Series/Review data model and duplicate-generation invariant are Phase 2 requirements. The Review Engine is not authorized by this decision. Execution-status vocabulary/authority, offset configuration, midnight/DST semantics, corrections/history and mastery scale remain open. No formulas are approved. D-014 synthetic-only remains in force.


---

## 2026-12-03 — Product Owner decision: G-17 Progress/Risk phase boundary

The Product Owner's explicit approval of Option A on 2026-11-22 is recorded in
`docs/phase2/PO_DECISION_G17_PROGRESS_RISK_BOUNDARY_2026-12-03.md`.

- Phase 2 stores structured, validatable, reportable and auditable Progress base facts.
- Phase 16 owns composite indicators, analysis formulas, weighting, thresholds and the Risk Engine.
- Raw facts and computed results remain distinct.
- No formula, weighting, educational scale or threshold is finalized by this decision.
- Mastery scale/range/versioning remain open.
- Whether manual counselor Risk Assessments may be stored before Phase 16 remains open; risk writes stay fail-closed until decided.

This is a phase-boundary decision only. It does not authorize risk writes, Phase 3, production deployment or real student data. D-014 synthetic-only remains in force.


---

## 2026-12-10 — Product Owner decision: G-17 immutable Assignment/Activity event history

**Authority:** Explicit Product Owner confirmation in the 2026-12-10 conversation. This records the decision only; it is not implementation or Phase 2 gate approval. No D-number is allocated.

- Every Assignment and Activity state change must be represented by an independent, permanent, append-only event.
- Corrections and reversals are represented by new events.
- Existing events must never be updated, deleted, or overwritten.

**Implementation constraints:** event immutability must be enforced at the database boundary, not only by application convention. The source's current-state projection and its corresponding event must be committed atomically. Historical actor/time/state/reason data must not be rewritten during correction.

**Explicitly not decided:** Assignment and Activity transition matrices; actor permissions per transition; trusted authenticated-member command execution; worker/system identity and authority; reason-code vocabulary and requirements; whether overdue is a stored transition or derived state; and automatic-overdue effective-time semantics.

**Gate:** G-17 Assignment/Activity event implementation remains BLOCKED until those remaining policy and Platform Security/Operations inputs are approved. This decision does not authorize SQL/runtime implementation, production writes, real student data, Phase 3, or Phase 2 acceptance. D-014 synthetic-only remains in force.


---

## 2026-12-10 — Product Owner decision: G-17 overdue is derived, not an event

**Authority:** Explicit Product Owner confirmation in the 2026-12-10 conversation. This resolves whether the passage of a due time creates an Assignment/Activity state-transition event. It is not implementation or Phase 2 gate approval. No D-number is allocated.

- `overdue` is a derived status, not an independently persisted state-transition event.
- Merely passing the due time must not insert an Assignment or Activity event.
- A real state change remains an explicit append-only event under the previously approved immutable-history rule. Corrections and reversals append new events; prior events are never updated or deleted.
- The overdue result may be computed for a read/report projection from the due-time data and an explicitly supplied/evaluated reference time. It must not be written back as a synthetic transition event.

**Still open:** exact due-time comparison boundary; timezone and daylight-saving interpretation; which source states are eligible to display as overdue; treatment of missing/changed due dates, pauses, deferrals and cancellations; the authoritative reference-time source for reports; and reconciliation of the existing schema's `overdue` state enumeration with this derived-only decision. These details must not be invented by implementation.

**Gate:** G-17 event implementation remains BLOCKED pending the remaining transition graph, actor authority, trusted member/worker identity and time semantics. This decision does not authorize SQL/runtime writes, production data, Phase 3 or Phase 2 acceptance. D-014 synthetic-only remains in force.


---

## 2026-12-11 — Product Owner decision: G-17 Assignment/Activity transition and actor matrix (Option A)

**Authority:** Explicit Product Owner approval in the 2026-12-11 conversation of §§2–4 of docs/phase2/G17_PRODUCT_OWNER_TRANSITION_MATRIX_DECISION_2026-12-11.md. This is a policy decision only, not implementation approval or Phase 2 gate approval.

- The exact MVP Assignment and Activity transition edges and per-edge actor permissions in the approved brief are accepted. Unlisted transitions remain denied.
- Assigned students may perform only the student transitions listed in the matrix; the responsible counselor may perform only the counselor transitions listed there.
- Parent/guardian has no state-changing authority in MVP.
- Worker/system has no lifecycle state-changing authority in MVP; overdue remains read-only derived data.
- Actor identity must be derived from the verified authenticated principal, never from caller-supplied actor UUIDs.
- Counselor responsibility and student self-scope must be checked at command time.
- The technical execution identity is not a business actor and must not impersonate a student or counselor.

**Still unresolved and fail-closed:** correction/reversal authority and event kinds; detailed review outcome vocabulary; reschedule/defer/carry-forward/pause semantics; overdue boundary, timezone/DST, eligible states, due-date edits, missing due dates and authoritative report as_of; trusted principal/command broker/Worker identity, signing, keys and production grants; historical event backfill and unknown actor/time treatment.

**Implementation boundary:** This approval does not authorize event SQL/schema changes, API write paths, Worker writes, runtime grants, production trust keys, migrations, deployment, or real student data. Platform Security must separately approve the trusted command boundary before any Assignment/Activity command implementation. After that, independent design review, executable PostgreSQL 16 acceptance tests, exact-head CI and independent Supervisor review remain mandatory.

**Gate:** G-17 remains OPEN/BLOCKING. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.


---

## PO-RF-01-2026-12-11 — Authoritative online ownership check for post-cutover reads

**Decision owner:** Product Owner  
**Decision:** **Option A selected** — every protected student-data read must use an online authoritative Control Plane ownership check.  
**Status:** Product direction selected; Platform Security protocol approval, implementation and acceptance evidence remain outstanding.  
**Record:** `docs/phase2/PO_DECISION_RF01_AUTHORITATIVE_ONLINE_READ_FENCE_2026-12-11.md`.

The authoritative check must establish current owner and generation at read authorization time. Workspace-local projections, delayed inbox state, caller-supplied generations, unsigned receipts, stale replicas, TTL caches and cached success are not sufficient. The design must bind the ownership decision to the protected read to prevent TOCTOU races and must deny reads when the authority is unavailable or proof is ambiguous. All direct and indirect read surfaces must be mediated.

This decision does not choose protocol/wire format, signatures, key lifecycle, mTLS, verifier topology, grants, production keys or deployment. Platform Security owns the concrete trust and consistency design. RF-01 remains CRITICAL/OPEN/BLOCKING until executable delayed-inbox, cutover-race, outage, stale-proof and full-read-surface tests pass and independent review accepts them. X-07 is unaffected. D-014 synthetic-only; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED.


## Product Owner decision — 2026-12-11 (X-07 G-16 history transfer between counselors)

The Product Owner selected the policy direction to transfer the student's complete G-16 historical record when the student moves from Counselor A's Workspace to Counselor B's Workspace, while concealing Counselor A's identity from Counselor B.

Student ownership transfer and historical-data transfer are separate. After the authoritative ownership switch, the former counselor must lose protected read access regardless of the history-transfer disposition. The destination counselor may see a neutral historical actor label (for example, "previous/responsible counselor") but must not see the former counselor's name, account, contact details, membership ID, Workspace identity or other identifying attributes. Historical actions must never be relabeled as actions performed by the destination counselor.

Original source attribution may be retained only in a separately protected and audited Platform-level provenance record for integrity, dispute handling and security investigation; it is not exposed to ordinary destination Workspace principals. This decision is limited to G-16 and does not authorize transfer of other educational history.

This is policy approval only. Platform Security co-approval remains required for redaction/pseudonymization, restricted provenance access and retention, Q-020 handling, idempotency/replay, staging/import trust, manifest allowlist and identity-leakage tests. No transfer importer, runtime write path, production grant/key, migration, deployment or real data is authorized.

Reference: docs/phase2/G16_TRANSFER_DATA_PRODUCT_OWNER_DECISION_2026-12-11.md. X-07 technical/security acceptance remains OPEN; OWN-24 blocked; X-06/RF-01 CRITICAL/BLOCKING; G-16 OPEN/BLOCKING; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.


---

## 2026-12-15 — Product Owner decision: select Alembic for G-26

**Decision:** Alembic is approved as the project's database migration framework for the PostgreSQL/SQLAlchemy stack. This resolves the framework-selection question only; it is not evidence that migrations have been implemented or accepted.

**Scope boundary:** The existing WS-MIG-01 classification remains in force: migration implementation is a mandatory Phase 3 entry gate and the first Phase 3 task, not a Phase 2 exit deliverable. The Product Owner's approval of Alembic does not move that work into Phase 2, authorize a schema migration now, approve deployment, or permit real student/customer data. D-014 remains synthetic-only.

**Required G-26 acceptance evidence before any Phase 3 runtime schema change or deployment:**
1. Pin and document the Alembic and SQLAlchemy versions compatible with the project's supported Python/PostgreSQL versions.
2. Establish an immutable, ordered revision chain with unique revision IDs and explicit parent revisions; the chain must build an empty database without hidden manual SQL.
3. Demonstrate a data-preserving upgrade from the explicitly supported existing schema baseline, not only a fresh install.
4. Serialize migration execution across concurrent runners (including a database-level lock or equivalently strong single-runner guarantee); prove duplicate/concurrent invocation cannot apply a revision twice or leave a partial state.
5. Test interruption, transactional and non-transactional DDL failure, restart/resume, and recovery/forward-fix behavior.
6. Verify post-migration catalog equivalence for constraints, indexes, triggers, RLS, grants, role membership, SECURITY DEFINER ownership/search_path and tenant boundaries.
7. Measure representative lock duration, table rewrite, index-build and WAL impact; require an expand/backfill/validate/switch/contract plan for incompatible or data-bearing changes.
8. Define downgrade policy per revision. Never claim rollback where data loss or irreversible effects make it unsafe; use a documented forward-fix path where required.
9. Keep migration identity separate from Runtime/Worker/Exporter and other application identities; application roles must have no schema DDL or migration execution authority.
10. Require exact-head PostgreSQL CI evidence and independent Supervisor review. Production rollout additionally requires separate Operations and Platform Security approvals.

**Not approved:** production migration execution, deployment, destructive downgrade, credentials/secrets, real data, or any production role/grant change. This decision does not close WS-MIG-01; it records the selected tool and preserves its hard Phase 3 gate.

---

## 2026-12-17 — Product Owner decisions supplement: G17-H04 Assignment/Activity lifecycle

**Authority:** The Product Owner's explicit final confirmation (Option A) of four decisions gathered sequentially on 2026-12-17. Full record: `docs/phase2/G17_H04_PRODUCT_OWNER_DECISIONS_SUPPLEMENT_2026-12-17.md`.

1. **Reason representation:** mandatory controlled reason code; optional explanatory text.
2. **Permitted actor classes:** student and currently responsible counselor, constrained by the already-approved exact per-transition actor matrix. This does not grant blanket transition authority.
3. **Correction mechanism:** append a new corrective event; never edit, delete or overwrite the original event. Correction authority remains separately unresolved.
4. **Completion acknowledgement:** the student's completion report is effective without prior counselor approval; the responsible counselor may review it later.

**Scope and constraints:** Policy decisions only. They do not authorize schema/SQL, API/runtime lifecycle writes, grants, Platform Security production trust, migrations, deployment or real student/customer data. The original G17-H04 brief's separate questions remain open, including correction authority, Assignment `reviewed` semantics and due-date edit authority/history; detailed reason-code vocabulary also requires specification. The approved transition matrix remains authoritative. RF-01 and LIFECYCLE-ACTOR-01 remain blocking; G17-H04 remains HIGH/OPEN. Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.


---

## 2026-12-17 — Product Owner final decisions: G17-H04 correction, review, due-date and reason-code policy

**Authority:** Explicit Product Owner approval of the consolidated decision set on 2026-12-17. This entry supplements the earlier four-item G17-H04 decision record above.

- **Correction authority — Option B:** the original event author or the currently responsible counselor may issue a corrective event. The correction must reference the original event and include a mandatory controlled reason code. Current verified identity, student/Workspace scope and authority must be checked at command time. The original event is never edited, deleted or overwritten.
- **Assignment `reviewed` semantics — Option B:** the currently responsible counselor has reviewed and confirmed that the reported activity was actually performed. It is not a quality, correctness, mastery or learning-outcome certification.
- **Due-date change — Option B:** a student may request a due-date change, but the request does not alter the official due date. Only the currently responsible counselor may approve and change it. Requests, rejection/approval decisions and approved changes must be retained in auditable history, including prior/new date, requester, decision-maker, timestamps and reason.
- **Reason-code governance — Option A:** official reason codes are defined and managed only by Platform; Workspaces and counselors cannot add or modify them. Applicable code is mandatory; explanatory text is optional.

**Scope:** This resolves the remaining Product Owner policy questions in the original G17-H04 brief. It does not approve a concrete reason-code catalogue, SQL/schema, API/runtime commands, grants, production trust keys, migration, deployment or real-data use. The trusted verified-principal command boundary, append-only event ledger, atomic state projection, due-date request/history implementation, executable acceptance tests and independent review remain mandatory. RF-01 and LIFECYCLE-ACTOR-01 remain blocking; G17-H04 remains HIGH/OPEN; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.


---

## 2026-12-17 — Product Owner final decisions: G17-M01 five-family provenance

**Authority:** Explicit Product Owner approval of the consolidated nine-decision set (Option A) on 2026-12-17. Full record: `docs/phase2/G17_M01_PRODUCT_OWNER_DECISIONS_SUPPLEMENT_2026-12-17.md`.

- StudySession — A3: student is performer; authenticated entrant is separately recorded as recorder.
- TestAttempt — B1: only the authenticated student may originate their own attempt; counselor may view/analyze but cannot submit on their behalf.
- ExamResult — C4: no MVP actor attribution or application write path.
- Review — D3: student completion acknowledgement and counselor review are separate typed actions/events.
- ClassSessionAttendance — E2: student self-check-in is a claim; separately authorized counselor/instructor verification is required. Self-check-in alone is not verified attendance.
- Correction — A: no correction path in MVP for these five families.
- Historical actor visibility — A: retain attribution in a separately protected/audited view; hide former counselor identity from destination counselor.
- Historical backfill — A: never infer/backfill; unknown historical actor remains NULL.
- External/automated sources — prohibited in MVP. Later versions may consider integrations only through separately approved authenticated APIs with distinct integration principals, narrow tenant/student/object scope, source/evidence attribution, audit and replay protections. No direct DB writes.

**Scope boundary:** Policy selection only. No schema/API/runtime DML, grants, production trust keys, migration, deployment, integration enablement or real-data use is authorized. Each future integration requires its own Product Owner and Platform Security approval. E2 requires an explicitly authorized verifier role and self-check-in abuse controls before implementation. RF-01 and LIFECYCLE-ACTOR-01 remain CRITICAL/OPEN/BLOCKING; G17-M01 implementation/evidence remains OPEN; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED; D-014 synthetic-only.


## G15 — Notification Outbox and delivery privacy policy (2026-12-27)

**Status: ACCEPTED — Product Owner policy decisions. Implementation/security verification OPEN.**

The Product Owner approved the complete policy package recorded in `docs/phase2/G15_NOTIFICATION_OUTBOX_DELIVERY_DECISIONS_2026-12-27.md`: atomic Series+Outbox commit; Platform-owned tenant-scoped Outbox; DB/Worker tenant enforcement; delivery-time recipient/responsibility/preference revalidation and serialization with transfer; minimal fresh content; terminal suppression and restricted audit; bounded configurable retries/DLQ; delivery idempotency and provider reconciliation; versioned provider binding; Secret Manager-only credentials and fail-closed recovery.

This decision record does not close RF-01 or authorize Production delivery, migrations, production credentials, Runtime/Worker grants, or real student data. Exact serialization with Control Plane transfer remains subject to Platform Security approval.

### G15 — Physical Outbox topology clarification (2026-12-27)

**Product Owner decision: Option A.** The Outbox is logically shared and Platform-governed, while its transactional table is physically located in each Workspace database. Series state change and Outbox insert commit atomically in that same local transaction. A centrally operated, least-privilege Relay/Worker asynchronously forwards events for central delivery processing with tenant/database binding, idempotency and delivery-time authorization revalidation. No cross-database distributed transaction is required for the Series commit. This clarifies “Platform-owned/shared” and supersedes any interpretation that requires a single physical central Outbox table. Relay design, isolation, acknowledgement/replay, implementation and Platform Security approval remain OPEN. No production access, migration, deployment or real-data use is authorized. Full record: docs/phase2/G15_NOTIFICATION_OUTBOX_DELIVERY_DECISIONS_2026-12-27.md §11.

## G15 — Review Template time-of-day source (2026-12-28)

**Status: ACCEPTED — Product Owner decision; implementation and verification OPEN.**

The Product Owner selected Option A: each Published Review Template Version stores its own required local time-of-day. Every Review generated from a Series uses the time belonging to the exact selected Published Version. A later Template Version may change the time only for future Series; existing Series and occurrences remain immutable.

The Series captures the currently authorized Workspace IANA timezone at creation. Thus the Template Version supplies the local clock time, while the Workspace supplies the timezone context. Each occurrence must preserve local date/time, IANA timezone, resolved UTC instant, offset and any explicit DST-fold disambiguation evidence. Nonexistent local times are rejected; ambiguous local times require explicit intended offset/instant for the affected date. All scheduling fields participate in canonical idempotency. Existing UTC instants are never recalculated after timezone database changes.

Full design and implementation reconciliation: docs/phase2/G15_VERSIONED_REVIEW_TEMPLATE_DESIGN_2026-12-23.md §§13–14.

This is policy approval only. It does not authorize migrations, production writes, Runtime/Worker grants, deployment, merge or real data. D-014 synthetic-only; G15 implementation/acceptance OPEN; Phase 2 NOT READY; Phase 3 NOT AUTHORIZED.


## D-0XX — G15 Review occurrence local-time source (2026-12-28)

**Status: ACCEPTED — explicit Product Owner choice, Option A.**

1. The exact Published Review Template Version supplies the local time-of-day for every Review occurrence in a Series.
2. The selected Template Version's local time-of-day is immutable after Publish. A later Template Version may use another time but never changes existing Series or occurrences.
3. The validated Workspace IANA timezone is captured separately at Series creation and is immutable for that Series; timezone is not Template-Version content.
4. Each occurrence preserves original local date/time, IANA timezone, concrete UTC offset and resolved UTC instant, plus explicit DST-fold disambiguation evidence where needed.
5. Reject nonexistent DST local times. Reject ambiguous local times unless explicit disambiguation identifies the intended concrete offset/instant.
6. Later Workspace timezone changes or timezone-database updates never rewrite existing occurrence UTC instants or snapshots. New Series use the then-current validated Workspace timezone and rules.
7. Manual Review time edits remain prohibited in MVP; rescheduling requires the approved cancel-and-replacement workflow.

**Implementation/security boundary:** This is a Product Owner policy decision, not proof of implementation or approval of Runtime/Worker authority. The initial structural Template/Version schema draft is fail-closed with FORCE RLS, no policies and no application grants. Series linkage, normalized occurrences, DST resolution, full-intent idempotency, commands and acceptance tests remain open. D-014 synthetic-only, Phase 2 NOT READY, Phase 3 NOT AUTHORIZED.

Canonical record: `docs/phase2/G15_TIME_OF_DAY_SOURCE_DECISION_2026-12-28.md`.
