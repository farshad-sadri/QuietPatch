<div style="direction:rtl;">

<div align="center">
  <img src="assets/cover-light.svg" alt="QuietPatch — آپدیت‌کننده بی‌صدا و خودکار سیستم" width="100%">
  <h1>QuietPatch (آپدیت‌کننده بی‌صدا و خودکار سیستم)</h1>
  <p><a href="README.md">English</a> | <strong>فارسی</strong></p>
</div>

![Version](https://img.shields.io/badge/version-1.2.0-131e29)
[![Website](https://img.shields.io/badge/website-farshad--sadri.github.io-1d9e49)](https://farshad-sadri.github.io/QuietPatch/)
[![Security CI](https://github.com/farshad-sadri/QuietPatch/actions/workflows/security-ci.yml/badge.svg)](https://github.com/farshad-sadri/QuietPatch/actions/workflows/security-ci.yml)
[![OpenSSF Scorecard](https://api.scorecard.dev/projects/github.com/farshad-sadri/QuietPatch/badge)](https://scorecard.dev/viewer/?uri=github.com/farshad-sadri/QuietPatch)
![Platform](https://img.shields.io/badge/platform-Windows%2010%2F11%20%7C%20macOS%20%26%20Linux%20(Soon)-131e29?logo=windows&logoColor=8ce831)
![PowerShell](https://img.shields.io/badge/PowerShell-5.1%2B-1d9e49?logo=powershell&logoColor=white)
![License](https://img.shields.io/badge/license-MIT-green)
![Dependencies](https://img.shields.io/badge/dependencies-none-22c55e)
![Audit](https://img.shields.io/badge/source-100%25%20Plain--Text%20Scripts-1d9e49)

> **QuietPatch** یک ابزار تک‌دستوری، رایگان و متن‌باز است که سیستم‌عامل، آنتی‌ویروس و تمام برنامه‌های نصب‌شده را **فقط از منابع رسمی و استاندارد** به‌روز نگه می‌دارد — بی‌صدا، ایمن، مقاوم در برابر دستکاری و بدون نیاز به نصب هیچ برنامه اضافه‌ای. صفحه رسمی پروژه: **[farshad-sadri.github.io/QuietPatch](https://farshad-sadri.github.io/QuietPatch/)**.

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
| **Windows (10 / 11)** | ✅ آماده (`v1.2.0`) | Windows Update، Defender، WinGet، MS Store، Chocolatey، Scoop، WSL2، ابزارهای توسعه | [انتشارها (Releases)](https://github.com/farshad-sadri/QuietPatch/releases) · [وب‌سایت رسمی](https://farshad-sadri.github.io/QuietPatch/) |
| **macOS (Apple Silicon & Intel)** | 🚧 به‌زودی | `softwareupdate`، Homebrew، Mac App Store (`mas`)، ابزارهای توسعه | *در دست برنامه‌ریزی* |
| **Linux (Ubuntu / Debian / Fedora / Arch)** | 🚧 به‌زودی | `apt` / `dnf` / `pacman`، Flatpak، Snap، `fwupd`، ابزارهای توسعه | *در دست برنامه‌ریزی* |

---

<a id="quick-start"></a>
## 🚀 شروع سریع (ویندوز)

### روش ۱: نصب تک‌خطی مستقیم از ترمینال (پیشنهادی)

این دستورها **فقط** آخرین نسخه رسمی `QuietPatch-Windows-Universal-*.zip` را از GitHub Releases دانلود می‌کنند، هش **SHA-256** آن را با `SHA256SUMS.txt` راستی‌آزمایی می‌کنند، در یک پوشه موقت استخراج کرده و `install.ps1` را اجرا می‌کنند (بدون `iex` یا اجرای مستقیم از برنچ raw).

**PowerShell:**

```powershell
[Net.ServicePointManager]::SecurityProtocol=3072; $r=Invoke-RestMethod 'https://api.github.com/repos/farshad-sadri/QuietPatch/releases/latest'; $a=$r.assets|Where-Object{$_.name -like 'QuietPatch-Windows-Universal-*.zip'}|Select-Object -First 1; $s=$r.assets|Where-Object{$_.name -eq 'SHA256SUMS.txt'}|Select-Object -First 1; $d=Join-Path $env:TEMP 'QuietPatch-Install'; Remove-Item $d -Recurse -Force -EA 0; New-Item $d -ItemType Directory -Force|Out-Null; $z=Join-Path $d $a.name; Invoke-WebRequest $a.browser_download_url -OutFile $z; if($s){$sf=Join-Path $d 'SHA256SUMS.txt'; Invoke-WebRequest $s.browser_download_url -OutFile $sf; $h=(Get-FileHash $z -Algorithm SHA256).Hash.ToLower(); if(-not ((Get-Content $sf) -match "^$h\s+")){throw 'SHA-256 mismatch!'}}; Expand-Archive $z $d -Force; & (Join-Path $d 'install.ps1')
```

**Command Prompt (`cmd`):**

```cmd
powershell -NoProfile -ExecutionPolicy Bypass -Command "[Net.ServicePointManager]::SecurityProtocol=3072; $r=Invoke-RestMethod 'https://api.github.com/repos/farshad-sadri/QuietPatch/releases/latest'; $a=$r.assets|Where-Object{$_.name -like 'QuietPatch-Windows-Universal-*.zip'}|Select-Object -First 1; $s=$r.assets|Where-Object{$_.name -eq 'SHA256SUMS.txt'}|Select-Object -First 1; $d=Join-Path $env:TEMP 'QuietPatch-Install'; Remove-Item $d -Recurse -Force -EA 0; New-Item $d -ItemType Directory -Force|Out-Null; $z=Join-Path $d $a.name; Invoke-WebRequest $a.browser_download_url -OutFile $z; if($s){$sf=Join-Path $d 'SHA256SUMS.txt'; Invoke-WebRequest $s.browser_download_url -OutFile $sf; $h=(Get-FileHash $z -Algorithm SHA256).Hash.ToLower(); if(-not ((Get-Content $sf) -match ('^'+$h+'\s+'))){throw 'SHA-256 mismatch!'}}; Expand-Archive $z $d -Force; & (Join-Path $d 'install.ps1')"
```

### روش ۲: دانلود دستی ZIP

۱. آخرین نسخه `QuietPatch-Windows-Universal-*.zip` را از صفحه [Releases](https://github.com/farshad-sadri/QuietPatch/releases) دانلود و در هر پوشه‌ای (مثلاً `Downloads`) از حالت فشرده خارج (**Extract**) کنید.
۲. روی فایل **`install.cmd`** دابل‌کلیک کنید:
   - فقط **یک بار** دسترسی Administrator می‌گیرد تا فایل‌های اجرایی را در پوشه محافظت‌شده **`C:\Program Files\QuietPatch`** نصب کند (غیرقابل ویرایش برای برنامه‌های عادی/غیرادمین).
   - فقط فایل‌های کپی‌شده خودش را `Unblock-File` می‌کند تا ویندوز به دلیل دانلود از اینترنت بلاکشان نکند.
   - مسیر `C:\Program Files\QuietPatch` را به **Machine `PATH`** اضافه می‌کند تا امکان `PATH Hijacking` وجود نداشته باشد و اسکریپت‌های قدیمی نسخه `v1.0.0` را از `%LOCALAPPDATA%\QuietPatch` پاک‌سازی می‌کند.
   - تنظیمات کاربر (`exclusions.txt`) و لاگ‌ها را به‌صورت جداگانه در `%LOCALAPPDATA%\QuietPatch` نگه می‌دارد.
   - در صورت تمایل یک تسک خودکار **Zero-UAC** به نام `QuietPatch` می‌سازد (اجرای روزانه ساعت ۳ صبح + امکان اجرای دستی بدون پنجره Administrator).
۳. از داخل PowerShell، Command Prompt یا **`Win + R`** این دستور را بزنید:

```powershell
qpatch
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

۱. **بازخوانی `PATH` و آپدیت ابزارهای کاربری پیش از Elevation:** متغیر `PATH` از هر دو بخش `Machine` و `User` رجیستری بازخوانی می‌شود. در اجرای غیرادمین (بدون `-NoElevate`)، ابزارهای فضای کاربر (`Scoop`، افزونه‌های `VS Code` و نسخه‌های کاربری `python`/`npm`) *قبل از* درخواست دسترسی Administrator آپدیت می‌شوند و نتیجه آن‌ها در `%LOCALAPPDATA%\QuietPatch\logs\user-tools-pending.txt` ذخیره شده تا در گزارش نهایی ادغام شود.
۲. **مدل دسترسی امن (یک‌بار Elevation یا Zero-UAC):** اسکریپت‌ها از پوشه محافظت‌شده `C:\Program Files\QuietPatch` و با فراخوانی صریح `%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe` اجرا می‌شوند. فقط **یک بار** با `Start-Process -Verb RunAs` (`-ElevatedChild -SkipUserTools`) ارتقا می‌یابد و در حالت ادمین اجازه اجرای ابزارهای داخل پوشه‌های قابل‌ویرایش کاربر را نمی‌دهد.
۳. **ثبت لیست برنامه‌های باز گرافیکی:** تابع `Get-RunningGuiApp` پیش از شروع آپدیت‌ها، پردازش‌های دارای پنجره فعال (`MainWindowHandle != 0`) را به‌جز پردازش‌های سیستمی، ترمینال‌ها و آپدیترها (`explorer`، `powershell`، `pwsh`، `cmd`، `conhost`، `WindowsTerminal`، `UniGetUI`، `winget`، `choco`، `msiexec`) ذخیره می‌کند.
۴. **خط لوله ۸ مرحله‌ای آپدیت:**

| مرحله | بخش | API / دستور داخلی | رفتار کلیدی |
| :---: | :--- | :--- | :--- |
| **۱** | **Microsoft Defender** | `Update-MpSignature`، `Get-MpComputerStatus` | مقایسه نسخه امضاهای ضدویروس قبل و بعد از به‌روزرسانی |
| **۲** | **WinGet و MS Store** | مسیر تأییدشده `winget.exe` (`App Execution Alias`) | اجرای منبع پیش‌فرض و `msstore` با پراگرس‌بار زنده، اعتبارسنجی شناسه، پین کردن موارد مستثنی و حالت fallback تک‌به‌تک |
| **۳** | **اسکن پس‌زمینه استور** | CIM `MDM_EnterpriseModernAppManagement_AppManagement01.UpdateScanMethod` | فعال‌سازی آپدیتر بومی و ناهمگام Microsoft Store برای برنامه‌های پیش‌فرض |
| **۴** | **Chocolatey** | `choco outdated -r`، `choco pin add`، `choco upgrade all -y` | در حالت ادمین فقط اگر مسیر `C:\ProgramData\chocolatey` دارای ACL محافظت‌شده (فقط ادمین) باشد اجرا می‌شود |
| **۵** | **کرنل WSL2** | `%SystemRoot%\System32\wsl.exe` (یا `%ProgramFiles%\WSL\wsl.exe`) | فراخوانی از مسیر صریح سیستمی؛ در صورت نصب‌نبودن یا غیرفعال‌بودن WSL بدون خطا رد می‌شود |
| **۶** | **ابزارهای برنامه‌نویسی** | `python -m pip`، `npm outdated/update -g`، `dotnet tool update --all --global`، `code --update-extensions` | ابزارهای کاربری پیش از Elevation اجرا می‌شوند؛ در حالت ادمین فقط مسیرهای محافظت‌شده اجرا می‌شوند |
| **۷** | **آپدیت‌های امنیتی ویندوز** | WUA COM API بومی (`Microsoft.Update.Session`) | جستجو با فیلتر `IsInstalled=0 and Type='Software' and IsHidden=0`، دانلود و نصب تک‌به‌تک با `Write-Progress`، ثبت `RebootRequired` و **بدون ری‌استارت اجباری** |
| **۸** | **باز کردن مجدد برنامه‌ها** | `Get-StartApps`، `Get-AppxPackage`، `%SystemRoot%\explorer.exe` | بازگشایی برنامه‌های دسکتاپ و استور (`shell:AppsFolder\<AppID>`) در سطح کاربر عادی (غیرادمین) |

### مرجع کامل سوئیچ‌های خط فرمان (CLI)

| اسکریپت / دستور | سوئیچ | توضیح |
| :--- | :--- | :--- |
| `qpatch` | `-SkipWindowsUpdate` | رد کردن مرحله ۷ (اسکن و نصب Windows Update) برای آپدیت سریع برنامه‌ها |
| `qpatch` | `-IncludeUnknown` | ارسال `--include-unknown` به `winget upgrade` (با حفظ کامل `exclusions.txt`) |
| `qpatch` | `-NoPause` *(نام مستعار: `-AutoClose`)* | خروج فوری در پایان بدون منتظر ماندن برای Enter |
| `qpatch` | `-NoElevate` | اجرا بدون درخواست دسترسی Administrator (مرحله Windows Update رد می‌شود) |
| `qpatch` | `-Version` | نمایش نسخه نصب‌شده (`QuietPatch v1.2.0`) و خروج |
| `install.ps1` | `-SkipTask` | نصب فایل‌ها و تنظیم `PATH` بدون پرسیدن درباره ساخت تسک زمان‌بندی‌شده |
| `install.ps1` | `-NoPause` | بسته‌شدن خودکار پنجره بعد از اتمام نصب |
| `uninstall.ps1` | `-NoPause` | بسته‌شدن خودکار پنجره بعد از اتمام حذف |

### موتور استثناها (`exclusions.txt`)

- ابتدا `%LOCALAPPDATA%\QuietPatch\exclusions.txt` و در صورت نبودن، فایل `exclusions.txt` کنار `qpatch.ps1` بررسی می‌شود.
- خطوط غیرخالی و غیرتوضیح (`#`) به‌صورت regex بدون حساسیت به حروف بزرگ/کوچک روی **نام (`Name`)** و **شناسه (`Id`)** پکیج‌ها بررسی می‌شوند.
- موارد منطبق به‌صورت خودکار در WinGet (`winget pin add --id <id> --blocking`) و Chocolatey (`choco pin add -n="<id>"` به‌همراه `--except=...`) پین می‌شوند.
- `install.ps1` هنگام نصب مجدد یا ارتقا از نسخه قبلی، فایل `%LOCALAPPDATA%\QuietPatch\exclusions.txt` موجود را حفظ می‌کند.

### لاگ‌گیری و نگهداری فایل‌ها

- لاگ‌ها در `%LOCALAPPDATA%\QuietPatch\logs\quietpatch-YYYYMMDD-HHMMSS.log` ذخیره می‌شوند (و در حالت fallback تک‌به‌تک WinGet، فایل `winget-YYYYMMDD-HHMMSS.log` نیز ساخته می‌شود).
- وضعیت‌ها با برچسب‌های ساختاریافته `[PENDING]`، `[UPDATED]`، `[NOT UPDATED]`، `[EXCLUDED]`، `[PINNED]`، `[SKIPPED - Security]` و `[FAILED]` ثبت می‌شوند.
- به‌صورت خودکار **۴۰ فایل لاگ آخر** نگه داشته و فایل‌های قدیمی‌تر پاک می‌شوند.

### ساختار فایل‌ها و پیش‌نیازها

| فایل / مسیر | کاربرد |
| :--- | :--- |
| `install.cmd` / `install.ps1` | نصب‌کننده محافظت‌شده در `C:\Program Files\QuietPatch`، ثبت Machine `PATH`، مهاجرت از `v1.0.0` و ساخت اختیاری تسک `QuietPatch` |
| `qpatch.cmd` / `qpatch.ps1` | موتور اصلی ۸ مرحله‌ای با تفکیک دسترسی، اعتبارسنجی مسیر ابزارها، استثناها و لاگ تفاضلی |
| `uninstall.cmd` / `uninstall.ps1` | حذف تسک زمان‌بندی‌شده، پاک‌سازی Machine/User `PATH` و حذف پوشه‌های نصب و داده کاربر |
| `exclusions.txt` | لیست استثناهای قابل‌ویرایش در `%LOCALAPPDATA%\QuietPatch\exclusions.txt` |
| `SECURITY.md` | سند کامل سیاست امنیتی، مدل تهدید، نحوه راستی‌آزمایی و گزارش آسیب‌پذیری |
| `CODE_SIGNING_POLICY.md` | سیاست امضای دیجیتال رایگان SignPath.io / SignPath Foundation، نقش‌های تیم و نحوه بررسی امضا |
| `PSScriptAnalyzerSettings.psd1` | تنظیمات تحلیل ایستای خودکار مایکروسافت (PSScriptAnalyzer) |
| `.github/workflows/` | پایپ‌لاین‌های `security-ci.yml`، `scorecard.yml` و `release.yml` (با پین کردن commit SHA) |
| `VERSION` / `CHANGELOG.md` | شماره نسخه فعلی (`1.2.0`) و تاریخچه تغییرات |

- **سیستم‌عامل:** ویندوز ۱۰ یا ۱۱
- **محیط اجرا:** Windows PowerShell 5.1 یا بالاتر (به‌صورت پیش‌فرض روی ویندوز)
- **وابستگی:** ندارد — ابزارهای اختیاری نصب‌نشده (`choco`، `wsl`، `scoop`، `python`، `npm`، `dotnet`، `code`) بدون خطا رد می‌شوند.

---

<a id="security"></a>
## 🔒 امنیت و نحوه راستی‌آزمایی

مستندات کامل امنیتی و مدل تهدید پروژه در فایل **[SECURITY.md](SECURITY.md)** قرار دارد.

### چرا QuietPatch از پایه ایمن است؟

- **نصب در مسیر محافظت‌شده (`C:\Program Files\QuietPatch`):** اسکریپت‌هایی که با دسترسی Administrator یا تسک شبانه اجرا می‌شوند فقط توسط ادمین قابل نوشتن هستند و داخل **Machine `PATH`** ثبت می‌شوند تا هیچ برنامه عادی نتواند آن‌ها را دستکاری یا جایگزین کند.
- **مسیر صریح ابزارهای سیستمی و ضد `PATH Hijacking`:** همه فایل‌های `.cmd` و `.ps1` ابزارهای `powershell.exe`، `explorer.exe` و `wsl.exe` را مستقیماً از پوشه‌های سیستمی ویندوز اجرا می‌کنند.
- **اعتبارسنجی `winget.exe` و کنترل ACL برای Chocolatey:** `winget.exe` فقط پس از بررسی `App Execution Alias` واقعی (فایل ۰ بایتی با ویژگی `ReparsePoint`) اجرا می‌شود و `choco.exe` در حالت ادمین فقط اگر ACL پوشه‌اش منحصراً به SIDهای معتبر سیستمی/ادمین (`SYSTEM`، `Administrators`، `TrustedInstaller`) اجازه نوشتن بدهد اجرا خواهد شد.
- **تفکیک دسترسی (Least Privilege):** ابزارهای کاربری (`Scoop`، `VS Code`، `python`/`npm` کاربری) پیش از Elevation اجرا می‌شوند و در حالت ادمین هیچ باینری قابل‌ویرایش توسط کاربر اجرا نمی‌شود.
- **۱۰۰٪ اسکریپت متنی ساده، صفر باینری، صفر لینک:** هیچ `.exe`/`.dll`، هیچ آدرس اینترنتی ثابت، هیچ کد Base64 و هیچ `Invoke-Expression` در اسکریپت‌ها وجود ندارد.

### بررسی خودکار روی GitHub (Badgeهای زنده)

- **Security CI (`.github/workflows/security-ci.yml`):** روی هر کامیت و PR ابزار رسمی **PSScriptAnalyzer**، چک صفر باینری، اسکن الگوهای خطرناک، بررسی نحوی AST و هم‌خوانی شماره نسخه را اجرا می‌کند.
- **OpenSSF Scorecard (`.github/workflows/scorecard.yml`):** هر هفته و پس از هر push روی `main` وضعیت امنیتی ریپازیتوری را امتیازدهی و در GitHub Code Scanning منتشر می‌کند.
- **انتشار تأییدشده (`.github/workflows/release.yml`):** فایل ZIP نسخه‌های رسمی فقط توسط GitHub Actions ساخته شده، با `SHA256SUMS.txt` و **GitHub Artifact Attestation (SLSA Provenance)** همراه می‌شود و در صورت تنظیم کلید `VT_API_KEY`، لینک گزارش **VirusTotal** را نیز در توضیحات Release قرار می‌دهد.

### چطور پیش از نصب خودتان چک کنید؟

۱. **تأیید اصالت ساخت (SLSA Provenance با GitHub CLI):**

```powershell
gh attestation verify QuietPatch-Windows-Universal-v1.2.0.zip --repo farshad-sadri/QuietPatch
```

۲. **مقایسه هش SHA-256 با فایل `SHA256SUMS.txt`:**

```powershell
Get-FileHash .\QuietPatch-Windows-Universal-v1.2.0.zip -Algorithm SHA256
Get-FileHash .\*.ps1, .\*.cmd -Algorithm SHA256
Get-Content .\SHA256SUMS.txt
```

۳. **اجرای دستور بررسی خودکار داخل پوشه استخراج‌شده (خروجی باید کاملاً خالی باشد):**

```powershell
Select-String -Path *.ps1,*.cmd -Pattern 'http://|https://|Invoke-WebRequest|Invoke-RestMethod|Invoke-Expression|\biex\b|\birm\b|EncodedCommand|FromBase64String|DownloadString|DownloadFile|Net\.WebClient|Start-BitsTransfer'
```

۴. **شروع محتاطانه:** هنگام نصب می‌توانید برای تسک زمان‌بندی‌شده گزینه **`N`** را بزنید، یا ابتدا بدون دسترسی Administrator و بدون آپدیت ویندوز تست کنید:

```powershell
.\qpatch.ps1 -NoElevate -SkipWindowsUpdate
```

> **توضیح درباره گواهی امضای دیجیتال (Authenticode):** پروژه QuietPatch تحت مجوز رسمی **MIT** منتشر می‌شود و [سیاست امضای دیجیتال](CODE_SIGNING_POLICY.md) و پایپ‌لاین امضای خودکار **SignPath.io** آن به‌طور کامل آماده شده است. صدور گواهی رایگان **SignPath Foundation** به رسیدن پروژه به سطح بالاتری از استقبال عمومی و شناخته‌شدگی در کامیونیتی (ستاره گیت‌هاب، بحث‌های عمومی و استفاده مستمر) وابسته است — بنابراین اگر QuietPatch برایتان مفید است، ستاره دادن و معرفی آن مستقیماً به دریافت گواهی امضای رایگان در درخواست بعدی کمک می‌کند. تا آن زمان، سورس کاملاً خوانا، CI خودکار، OpenSSF Scorecard، فایل `SHA256SUMS.txt` و `SLSA Attestation` امکان راستی‌آزمایی تک‌تک بایت‌ها را فراهم می‌کنند.

---

<a id="uninstall"></a>
## 🗑️ حذف کامل

روی فایل **`uninstall.cmd`** (داخل پوشه استخراج‌شده یا `C:\Program Files\QuietPatch`) دابل‌کلیک کنید. با یک بار تایید Administrator، تسک زمان‌بندی‌شده `QuietPatch`، مسیر Machine `PATH` (و مسیر قدیمی User `PATH`) و پوشه‌های `C:\Program Files\QuietPatch` و `%LOCALAPPDATA%\QuietPatch` به‌طور کامل پاک می‌شوند.

---

## 🔖 نسخه‌بندی و تاریخچه تغییرات

پروژه QuietPatch از استاندارد [Semantic Versioning](https://semver.org/) (`MAJOR.MINOR.PATCH`) پیروی می‌کند. برای مشاهده تاریخچه کامل تغییرات به [CHANGELOG.md](CHANGELOG.md) مراجعه کنید.

---

## 📄 مجوز (License)

منتشرشده تحت مجوز **[MIT](LICENSE)** — آزاد و رایگان برای استفاده، ویرایش و انتشار.
</div>
