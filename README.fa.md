<div style="direction:rtl;">

# QuietPatch (آپدیت‌کننده بی‌صدا و خودکار سیستم)

[English](README.md) | **فارسی**

![Version](https://img.shields.io/badge/version-1.0.0-blue)
![Platform](https://img.shields.io/badge/platform-Windows%2010%2F11%20%7C%20macOS%20%26%20Linux%20(Soon)-0078D6?logo=windows&logoColor=white)
![PowerShell](https://img.shields.io/badge/PowerShell-5.1%2B-5391FE?logo=powershell&logoColor=white)
![License](https://img.shields.io/badge/license-MIT-green)
![Dependencies](https://img.shields.io/badge/dependencies-none-brightgreen)
![Audit](https://img.shields.io/badge/source-100%25%20Plain--Text%20Scripts-10B981)

> **QuietPatch** یک ابزار متن‌باز و تک‌دستوری است که سیستم‌عامل، آنتی‌ویروس و تمام برنامه‌های نصب‌شده را **فقط از منابع رسمی و استاندارد** به‌روز نگه می‌دارد — بی‌صدا، ایمن و بدون نیاز به نصب هیچ برنامه اضافه‌ای.

---

## 📑 فهرست مطالب

- [QuietPatch چیست؟ (معرفی تصویری)](#overview)
- [دانلود (مالتی‌پلتفرم)](#download)
- [شروع سریع](#quick-start)
- [جزئیات فنی و معماری](#technical-details)
- [امنیت و نحوه راستی‌آزمایی](#security)
- [حذف، نسخه‌بندی و مجوز](#uninstall)

---

<a id="overview"></a>
## 🛡️ QuietPatch چیست؟

بیشتر حملات هکری، باج‌افزارها و بدافزارها از نسخه‌های قدیمی ویندوز و برنامه‌های روزمره (مثل مرورگرها، PDFخوان‌ها و پلیرها) سوءاستفاده می‌کنند. به‌روز نگه داشتن سیستم، ساده‌ترین و مطمئن‌ترین راه برای در امان ماندن است.

مشکل اینجاست که آپدیت‌ها در جاهای مختلف پخش شده‌اند — تنظیمات ویندوز، Defender، مایکروسافت استور و ده‌ها برنامه جداگانه — و پیگیری دستی آن‌ها وقت‌گیر است و خیلی وقت‌ها فراموش می‌شود.

**QuietPatch** همه این‌ها را زیر **یک دستور ساده** (یا اجرای خودکار شبانه) جمع می‌کند و همه آپدیت‌ها را مستقیماً از مسیرهای رسمی می‌گیرد.

<table>
  <tr>
    <td width="50%" align="center">
      <img src="assets/feature-one-command.svg" alt="همه آپدیت‌ها با یک دستور" width="100%">
      <br>
      <strong>همه آپدیت‌ها با یک دستور</strong>
      <br>
      <sub>ویندوز، Defender، برنامه‌های استور و نرم‌افزارهای دسکتاپ را یکجا به‌روز می‌کند.</sub>
    </td>
    <td width="50%" align="center">
      <img src="assets/feature-official-sources.svg" alt="فقط منابع رسمی و استاندارد" width="100%">
      <br>
      <strong>فقط از منابع رسمی</strong>
      <br>
      <sub>مستقیماً از Microsoft Update، Defender، Store، WinGet و پکیج‌منیجرهای رسمی — بدون سایت‌های متفرقه.</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="assets/feature-quiet-auto.svg" alt="بی‌صدا و بدون مزاحمت" width="100%">
      <br>
      <strong>بی‌صدا و بدون مزاحمت</strong>
      <br>
      <sub>خودکار (یا هر شب ساعت ۳ صبح) اجرا می‌شود، ری‌استارت ناگهانی ندارد و برنامه‌های بسته‌شده را دوباره باز می‌کند.</sub>
    </td>
    <td width="50%" align="center">
      <img src="assets/feature-transparent-report.svg" alt="گزارش شفاف و بدون برنامه اضافه" width="100%">
      <br>
      <strong>گزارش شفاف، بدون برنامه اضافه</strong>
      <br>
      <sub>تغییرات نسخه (<code>قدیمی -&gt; جدید</code>) را دقیق ثبت می‌کند و فقط از ابزارهای داخلی سیستم استفاده می‌کند.</sub>
    </td>
  </tr>
</table>

---

<a id="download"></a>
## ⬇️ دانلود

پروژه QuietPatch با هدف تبدیل‌شدن به یک ابزار مالتی‌پلتفرم توسعه داده می‌شود؛ نسخه ویندوز همین حالا آماده است و نسخه‌های macOS و Linux در برنامه توسعه قرار دارند.

| سیستم‌عامل | وضعیت | منابع آپدیت | لینک دانلود |
| :--- | :---: | :--- | :--- |
| **Windows (10 / 11)** | ✅ آماده (`v1.0.0`) | Windows Update، Defender، WinGet، MS Store، Chocolatey، Scoop، WSL2، ابزارهای توسعه | [دانلود ZIP](https://github.com/farshad-sadri/QuietPatch/archive/refs/heads/main.zip) · [انتشارها (Releases)](https://github.com/farshad-sadri/QuietPatch/releases) |
| **macOS (Apple Silicon & Intel)** | 🚧 به‌زودی | `softwareupdate`، Homebrew، Mac App Store (`mas`)، ابزارهای توسعه | *در دست برنامه‌ریزی* |
| **Linux (Ubuntu / Debian / Fedora / Arch)** | 🚧 به‌زودی | `apt` / `dnf` / `pacman`، Flatpak، Snap، `fwupd`، ابزارهای توسعه | *در دست برنامه‌ریزی* |

---

<a id="quick-start"></a>
## 🚀 شروع سریع (ویندوز)

۱. فایل **ZIP** را دانلود و در هر پوشه‌ای (مثلاً `Downloads`) از حالت فشرده خارج (**Extract**) کنید.
۲. روی فایل **`install.cmd`** دابل‌کلیک کنید:
   - فایل‌ها را در `%LOCALAPPDATA%\QuietPatch` کپی می‌کند.
   - فایل‌های کپی‌شده را Unblock می‌کند تا ویندوز به دلیل دانلود از اینترنت بلاکشان نکند.
   - دستور `patch-all` را به `PATH` کاربر اضافه می‌کند تا از هر جایی اجرا شود.
   - در صورت تمایل یک تسک خودکار **Zero-UAC** به نام `QuietPatch` می‌سازد (اجرای روزانه ساعت ۳ صبح + امکان اجرای دستی بدون پنجره Administrator).
۳. از داخل PowerShell، Command Prompt یا **`Win + R`** این دستور را بزنید:

```powershell
patch-all
```

اگر در مرحله نصب برای تسک Zero-UAC گزینه **`Y`** را زده‌اید، برای اینکه حتی همان تایید اول را هم نبینید این دستور را اجرا کنید:

```powershell
schtasks /run /tn "QuietPatch"
```

### جلوگیری از آپدیت برنامه‌های خاص

برای اینکه نسخه قدیمی یک برنامه دست‌نخورده بماند، نام یا شناسه آن را (هرکدام در یک خط؛ خطوط شروع‌شده با `#` نادیده گرفته می‌شوند) به `%LOCALAPPDATA%\QuietPatch\exclusions.txt` اضافه کنید:

```text
# مثال:
ACDSee
Adobe
```

---

<a id="technical-details"></a>
## 🔧 جزئیات فنی و معماری

### جریان اجرا (پشت صحنه)

۱. **بازخوانی `PATH` و آپدیت ابزارهای کاربری پیش از Elevation:** متغیر `PATH` از هر دو بخش `Machine` و `User` رجیستری بازخوانی می‌شود. در اجرای غیرادمین (بدون `-NoElevate`)، ابزارهای فضای کاربر (`Scoop` و افزونه‌های `VS Code`) *قبل از* درخواست دسترسی Administrator آپدیت می‌شوند و نتیجه افزونه‌های VS Code در `%LOCALAPPDATA%\QuietPatch\logs\user-tools-pending.txt` ذخیره شده تا در گزارش نهایی ادغام شود.
۲. **مدل دسترسی (یک‌بار Elevation یا Zero-UAC):** فقط **یک بار** با `Start-Process -Verb RunAs` (`-ElevatedChild -SkipUserTools`) ارتقا می‌یابد تا پیام‌های UAC پشت سر هم ظاهر نشوند. با فعال‌سازی تسک زمان‌بندی‌شده اختیاری `QuietPatch` (`LogonType Interactive`، `RunLevel Highest`، روزانه ساعت ۳ صبح)، اجرا کاملاً بدون پنجره UAC انجام می‌شود.
۳. **ثبت لیست برنامه‌های باز گرافیکی:** تابع `Get-RunningGuiApps` پیش از شروع آپدیت‌ها، پردازش‌های دارای پنجره فعال (`MainWindowHandle != 0`) را به‌جز پردازش‌های سیستمی، ترمینال‌ها و آپدیترها (`explorer`، `powershell`، `pwsh`، `cmd`، `conhost`، `WindowsTerminal`، `UniGetUI`، `winget`، `choco`، `msiexec`) ذخیره می‌کند.
۴. **خط لوله ۸ مرحله‌ای آپدیت:**

| مرحله | بخش | API / دستور داخلی | رفتار کلیدی |
| :---: | :--- | :--- | :--- |
| **۱** | **Microsoft Defender** | `Update-MpSignature`، `Get-MpComputerStatus` | مقایسه نسخه امضاهای ضدویروس قبل و بعد از به‌روزرسانی |
| **۲** | **WinGet و MS Store** | `winget source update`، `winget upgrade`، `winget pin add --blocking` | اجرای منبع پیش‌فرض و `msstore` با پراگرس‌بار زنده، پین کردن موارد مستثنی و حالت fallback تک‌به‌تک (`--log`) در صورت خطای پین |
| **۳** | **اسکن پس‌زمینه استور** | CIM `MDM_EnterpriseModernAppManagement_AppManagement01.UpdateScanMethod` | فعال‌سازی آپدیتر بومی و ناهمگام Microsoft Store برای برنامه‌های پیش‌فرض |
| **۴** | **Chocolatey** | `choco outdated -r`، `choco pin add`، `choco upgrade all -y` | شناسایی خودکار از `PATH`، مسیر `UniGetUI` یا `C:\ProgramData\chocolatey\bin\`؛ اعمال پین و `--except=` |
| **۵** | **کرنل WSL2** | `wsl --status`، `wsl --version`، `wsl --update` | در صورت نصب‌نبودن یا غیرفعال‌بودن WSL بدون خطا رد می‌شود |
| **۶** | **ابزارهای برنامه‌نویسی** | `python -m pip`، `npm outdated/update -g`، `dotnet tool update --all --global`، `code --update-extensions` | به‌علاوه `scoop update` / `scoop update *` پیش از Elevation |
| **۷** | **آپدیت‌های امنیتی ویندوز** | WUA COM API بومی (`Microsoft.Update.Session`) | جستجو با فیلتر `IsInstalled=0 and Type='Software' and IsHidden=0`، دانلود و نصب تک‌به‌تک با `Write-Progress`، ثبت `RebootRequired` و **بدون ری‌استارت اجباری** |
| **۸** | **باز کردن مجدد برنامه‌ها** | `Get-StartApps`، `Get-AppxPackage`، `explorer.exe` | بازگشایی برنامه‌های دسکتاپ و استور (`shell:AppsFolder\<AppID>`) در سطح کاربر عادی (غیرادمین) |

### مرجع کامل سوئیچ‌های خط فرمان (CLI)

| اسکریپت / دستور | سوئیچ | توضیح |
| :--- | :--- | :--- |
| `patch-all` | `-SkipWindowsUpdate` | رد کردن مرحله ۷ (اسکن و نصب Windows Update) برای آپدیت سریع برنامه‌ها |
| `patch-all` | `-IncludeUnknown` | ارسال `--include-unknown` به `winget upgrade` (با حفظ کامل `exclusions.txt`) |
| `patch-all` | `-NoPause` *(نام مستعار: `-AutoClose`)* | خروج فوری در پایان بدون منتظر ماندن برای Enter |
| `patch-all` | `-NoElevate` | اجرا بدون درخواست دسترسی Administrator (مرحله Windows Update رد می‌شود) |
| `patch-all` | `-Version` | نمایش نسخه نصب‌شده (`QuietPatch v1.0.0`) و خروج |
| `install.ps1` | `-SkipTask` | نصب فایل‌ها و تنظیم `PATH` بدون پرسیدن درباره ساخت تسک زمان‌بندی‌شده |
| `install.ps1` | `-NoPause` | بسته‌شدن خودکار پنجره بعد از اتمام نصب |
| `uninstall.ps1` | `-NoPause` | بسته‌شدن خودکار پنجره بعد از اتمام حذف |

### موتور استثناها (`exclusions.txt`)

- خطوط غیرخالی و غیرتوضیح (`#`) از فایل `exclusions.txt` کنار `patch-all.ps1` خوانده و به‌صورت regex بدون حساسیت به حروف بزرگ/کوچک روی **نام (`Name`)** و **شناسه (`Id`)** پکیج‌ها بررسی می‌شوند.
- موارد منطبق به‌صورت خودکار در WinGet (`winget pin add --id <id> --blocking`) و Chocolatey (`choco pin add -n="<id>"` به‌همراه `--except=...`) پین می‌شوند.
- اگر پین کردن در WinGet با خطا مواجه شود، اسکریپت به‌طور خودکار فقط پکیج‌های مجاز را تک‌به‌تک آپدیت می‌کند تا برنامه مستثنی دست‌نخورده بماند.
- `install.ps1` هنگام نصب مجدد یا ارتقا، فایل `%LOCALAPPDATA%\QuietPatch\exclusions.txt` موجود را حفظ می‌کند.

### لاگ‌گیری و نگهداری فایل‌ها

- لاگ‌ها در `%LOCALAPPDATA%\QuietPatch\logs\quietpatch-YYYYMMDD-HHMMSS.log` ذخیره می‌شوند (و در حالت fallback تک‌به‌تک WinGet، فایل `winget-YYYYMMDD-HHMMSS.log` نیز ساخته می‌شود).
- برای نمایش صحیح پراگرس‌بارهای بومی WinGet و Chocolatey، عمداً از `Start-Transcript` استفاده نشده است.
- وضعیت‌ها با برچسب‌های ساختاریافته `[PENDING]`، `[UPDATED]`، `[NOT UPDATED]`، `[EXCLUDED]`، `[PINNED]` و `[FAILED]` ثبت می‌شوند و در پایان جدول خلاصه و هشدار نیاز به ری‌استارت نمایش داده می‌شود.
- به‌صورت خودکار **۴۰ فایل لاگ آخر** نگه داشته و فایل‌های قدیمی‌تر پاک می‌شوند.

### ساختار فایل‌ها و پیش‌نیازها

| فایل | کاربرد |
| :--- | :--- |
| `install.cmd` / `install.ps1` | نصب‌کننده سطح کاربر، `Unblock-File`، ثبت در `PATH` و ساخت اختیاری تسک `QuietPatch` |
| `patch-all.cmd` / `patch-all.ps1` | موتور اصلی ۸ مرحله‌ای، نوار پیشرفت، استثناها، لاگ تفاضلی و بازگشایی برنامه‌ها |
| `uninstall.cmd` / `uninstall.ps1` | حذف تسک زمان‌بندی‌شده، پاک‌سازی `PATH` و حذف `%LOCALAPPDATA%\QuietPatch` |
| `exclusions.txt` | لیست استثناهای قابل‌ویرایش توسط کاربر |
| `VERSION` / `CHANGELOG.md` | شماره نسخه فعلی (`1.0.0`) و تاریخچه تغییرات |

- **سیستم‌عامل:** ویندوز ۱۰ یا ۱۱
- **محیط اجرا:** Windows PowerShell 5.1 یا بالاتر (به‌صورت پیش‌فرض روی ویندوز)
- **وابستگی:** ندارد — ابزارهای اختیاری نصب‌نشده (`choco`، `wsl`، `scoop`، `python`، `npm`، `dotnet`، `code`) بدون خطا رد می‌شوند.

---

<a id="security"></a>
## 🔒 امنیت و نحوه راستی‌آزمایی

### چرا QuietPatch از پایه ایمن است؟

- **۱۰۰٪ اسکریپت متنی ساده (Plain-Text):** هیچ فایل باینری `.exe` یا `.dll` داخل پروژه نیست؛ هر خطی که اجرا می‌شود پیش از نصب قابل‌خواندن است.
- **بدون آدرس اینترنتی ثابت و بدون تله‌متری:** QuietPatch به هیچ سرور اختصاصی وصل نمی‌شود و هیچ داده‌ای جمع‌آوری نمی‌کند؛ فقط APIها و پکیج‌منیجرهای رسمی سیستم شما را صدا می‌زند.
- **بدون مبهم‌سازی یا اجرای کد از راه دور:** هیچ کد Base64، دستور `Invoke-Expression` یا دانلود با `Invoke-WebRequest` وجود ندارد.
- **اصل کمترین دسترسی:** ابزارهای فضای کاربر (`Scoop` و افزونه‌های `VS Code`) پیش از ارتقای دسترسی اجرا می‌شوند و برنامه‌های گرافیکی بسته‌شده با `explorer.exe` در سطح کاربر عادی (غیرادمین) باز می‌شوند.
- **شفاف و کاملاً برگشت‌پذیر:** تمام جزئیات در لاگ محلی ثبت می‌شود و با `uninstall.cmd` همه چیز به‌طور کامل پاک می‌شود.

### چطور پیش از نصب خودتان چک کنید؟

۱. **بررسی مستقیم کدها:** فایل‌های `install.ps1` (حدود ۱۰۴ خط)، `uninstall.ps1` (حدود ۵۵ خط) و `patch-all.ps1` را در Notepad یا VS Code باز کنید. تمام کدها خوانا و شفاف هستند.
۲. **اجرای یک دستور بررسی خودکار در PowerShell:** این دستور را داخل پوشه استخراج‌شده اجرا کنید تا تمام فایل‌های `.ps1` و `.cmd` را از نظر وجود لینک، دانلود از وب یا کد مبهم‌شده بررسی کند — **خروجی باید کاملاً خالی باشد**:

```powershell
Select-String -Path *.ps1,*.cmd -Pattern 'http://|https://|Invoke-WebRequest|Invoke-RestMethod|Invoke-Expression|\biex\b|\birm\b|EncodedCommand|FromBase64String|DownloadString|DownloadFile'
```

۳. **اسکن و بررسی هش فایل‌ها:** پوشه را با **Microsoft Defender** اسکن کنید، در صورت تمایل فایل‌های `.ps1`/`.cmd` را در [VirusTotal](https://www.virustotal.com/) بررسی کنید و هش SHA-256 آن‌ها را ببینید:

```powershell
Get-FileHash *.ps1,*.cmd -Algorithm SHA256
```

۴. **شروع محتاطانه:** هنگام نصب می‌توانید برای تسک زمان‌بندی‌شده گزینه **`N`** را بزنید، یا ابتدا بدون دسترسی Administrator و بدون آپدیت ویندوز تست کنید:

```powershell
.\patch-all.ps1 -NoElevate -SkipWindowsUpdate
```

> **توضیح درباره هشدار SmartScreen یا فایل دانلودشده در ویندوز:** چون QuietPatch یک اسکریپت متن‌باز رایگان است و گواهی تجاری EV Code Signing ندارد، ویندوز ممکن است فایل‌های دانلودشده `.ps1`/`.cmd` را علامت‌گذاری کند. اسکریپت `install.ps1` دستور `Unblock-File` را **فقط** روی فایل‌های کپی‌شده خودش داخل `%LOCALAPPDATA%\QuietPatch` اجرا می‌کند و هیچ تنظیم سیستمی را تغییر نمی‌دهد.

---

<a id="uninstall"></a>
## 🗑️ حذف کامل

روی فایل **`uninstall.cmd`** (داخل پوشه استخراج‌شده یا `%LOCALAPPDATA%\QuietPatch`) دابل‌کلیک کنید تا تسک زمان‌بندی‌شده `QuietPatch`، مسیر `PATH` کاربر و پوشه `%LOCALAPPDATA%\QuietPatch` به‌طور کامل پاک شوند.

---

## 🔖 نسخه‌بندی و تاریخچه تغییرات

پروژه QuietPatch از استاندارد [Semantic Versioning](https://semver.org/) (`MAJOR.MINOR.PATCH`) پیروی می‌کند. برای مشاهده تاریخچه کامل تغییرات به [CHANGELOG.md](CHANGELOG.md) مراجعه کنید.

---

## 📄 مجوز (License)

منتشرشده تحت مجوز [MIT License](LICENSE).
</div>
