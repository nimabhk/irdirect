# irdirect (`irdirect-novpn-proxy`) 🇮🇷⚡

> **macOS Kernel-Scoped VPN Bypass & Direct Iranian ISP Proxy**  
> *دور زدن هوشمند و بدون اختلال VPN در مک برای اتصال مستقیم به اینترنت ایران*

[![Platform](https://img.shields.io/badge/Platform-macOS%20(Apple%20Silicon%20%2F%20Intel)-black?logo=apple)](https://apple.com)
[![License: PolyForm Noncommercial 1.0.0 AND HL3 (mil, sv)](https://img.shields.io/badge/License-PolyForm%20NC%201.0.0%20%2B%20HL3%20(mil--sv)-blue.svg)](LICENSE)
[![Zero VPN Disruption](https://img.shields.io/badge/VPN-Zero%20Disruption-brightgreen)](#)

---

## English

### What is `irdirect`?
`irdirect` (local project folder: `irdirect-novpn-proxy`) is an ephemeral macOS network routing wrapper and in-memory multiplexed proxy (`HTTP/HTTPS CONNECT` + `SOCKS5h`). It allows specific CLI commands, scripts, cronjobs, and browser sessions to route directly through the physical ISP interface (e.g. `en1` — Nokia 4G/5G SIM Modem on Hamrah-e Aval / MCI) via Darwin kernel socket binding (`IP_BOUND_IF = 25`).

**Zero VPN Disruption:** System-wide VPN tunnels (AmneziaVPN, AdGuard VPN, WireGuard, Sing-box/Hiddify, ProtonVPN) and security extensions (Little Snitch, AdGuard) remain fully active and undisturbed for the rest of your operating system.

### Key Features
- **Hard Reverse Kill-Switch (Exit 99):** If the physical link is down or if traffic leaks toward the foreign VPN, `irdirect` immediately halts execution.
- **Multiplexed Ephemeral Proxy:** Allocates an independent random local port per invocation with automatic protocol detection (`HTTP CONNECT` & `SOCKS5h`). Concurrency-safe for parallel jobs.
- **SwiftBar Menu Bar Controller (`swiftbar/irdirect.5s.sh`):** Optional persistent listener on `127.0.0.1:58888` with Start/Stop/Restart, status readout, `--doctor`, clipboard copy, and logs.
- **Direct Browser Routing (Chrome & Firefox):** Proxy-first setup for any browser profile, plus optional isolated launchers (`irdirect-chrome` and `irdirect-firefox`).
- **Resilient DNS Engine:** Direct physical wire queries with automatic fallback to system resolver and PF table whitelisting (only when AmneziaVPN PF anchors are active).

### Quick Start & Installation

```bash
# Clone the repository into irdirect-novpn-proxy
git clone https://github.com/nimabhk/irdirect.git irdirect-novpn-proxy
cd irdirect-novpn-proxy

# Install system-wide:
sudo ./install.sh

# Run self-diagnostic:
irdirect --doctor

# Run verification suite:
/usr/local/share/irdirect/verify_suite.sh
```

### Usage Examples

```bash
# 1. Wrap standard CLI commands (curl, git, wget)
irdirect curl -4 -s -I https://torob.com
irdirect curl -4 -s -I https://divar.ir
irdirect curl -k -4 -s -I https://bmi.ir

# 2. Python scripts (requests, httpx, aiohttp with trust_env=True)
irdirect python3 scraper.py

# 3. Standalone proxy listener mode (for external tools / Playwright / browsers)
irdirect -p 59999 --listen --idle-timeout 120   # temporary timed listener
irdirect -p 58888 --listen --idle-timeout 0     # persistent default port (matches SwiftBar & Firefox Direct)
```

### Menu Bar Control via SwiftBar

This repository includes the menu bar plugin [`swiftbar/irdirect.5s.sh`](swiftbar/irdirect.5s.sh) to manage a persistent `irdirect` proxy on `127.0.0.1:58888`.

- **Requirement:** Install [**SwiftBar**](https://swiftbar.app) ([GitHub](https://github.com/swiftbar/SwiftBar)):
  ```bash
  brew install --cask swiftbar
  ```
- **Install Plugin:** Copy or symlink `swiftbar/irdirect.5s.sh` into your SwiftBar plugin directory (e.g., `~/Documents/SwiftbarPlugins/irdirect.5s.sh`) and run `chmod +x`.
- **Features:** Auto-start once per SwiftBar session, green/gray/warning indicator (`IR`), PID/RAM/Uptime/Interface readout, Start/Stop/Restart, `--doctor`, one-click copy (`127.0.0.1:58888`, `http://...`, `socks5h://...`), log viewer, and optional NeatDM shortcut.
- See [`swiftbar/README.md`](swiftbar/README.md) for full details.

### Direct Browser Routing (Chrome & Firefox)

> **Recommendation:** For daily browsing, **using the persistent local proxy (`127.0.0.1:58888`, e.g. via SwiftBar) inside a dedicated browser profile or proxy-switcher extension (FoxyProxy / ZeroOmega) is strongly recommended** over complex custom `.app` bundle packaging. It is simpler to maintain and keeps automatic browser updates working.

- **Google Chrome:**
  - *Recommended (Proxy-Only):* Point a dedicated Chrome profile or proxy extension at `127.0.0.1:58888`, or launch Chrome directly against the persistent proxy:
    ```bash
    "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" \
      --proxy-server="http://127.0.0.1:58888" \
      --user-data-dir="$HOME/Library/Application Support/Google/Chrome-irdirect" \
      --no-first-run "https://torob.com"
    ```
  - *Isolated Launcher (`irdirect-chrome`):* Starts an ephemeral proxy on a random port and opens an isolated profile (`~/Library/Application Support/Google/Chrome-irdirect`):
    ```bash
    irdirect-chrome https://torob.com
    irdirect-chrome https://divar.ir
    ```
- **Mozilla Firefox (`Firefox Direct`):**
  - *Recommended (Proxy-Only):* Create a separate profile via `about:profiles`, set manual HTTP/HTTPS/SOCKS5 proxy to `127.0.0.1:58888`, enable **Proxy DNS when using SOCKS v5**, bypass `localhost, 127.0.0.1, 192.168.99.0/24`, and turn off **DNS over HTTPS**.
  - *Advanced (Custom `Firefox Direct.app` Bundle):* Duplicate `/Applications/Firefox.app` to `/Applications/Firefox Direct.app`, update `CFBundleIdentifier` / display name in `Info.plist`, drop [`browser/firefox-direct/policies.json`](browser/firefox-direct/policies.json) into `Contents/Resources/distribution/policies.json` (locks proxy to `127.0.0.1:58888` and disables auto-update), then launch with:
    ```bash
    irdirect-firefox https://divar.ir
    ```
  - Full step-by-step guide: [`browser/firefox-direct/README.md`](browser/firefox-direct/README.md).

### Keeping Installed Files in Sync & Safety Notes

- **Always re-run `sudo ./install.sh` after pulling updates.** Older pre-`a9587ee` installs of `/usr/local/libexec/irdirect-helper` injected global `route add -host` entries instead of keeping routing strictly scoped (`-ifscope`). With active split-route VPNs and watchdogs like Little Snitch, global host routes can override `1.1.1.1`/`128.0.0.1` and lock the firewall profile to `No VPN` — especially when SwiftBar keeps `127.0.0.1:58888` alive.
- **High-concurrency & persistent-listener hardening:** `bin/irdirect` caches `amnezia_active` (eliminating per-IP `sudo` calls when Amnezia PF is inactive), uses strict `IFSCOPE` default-route verification covering both `0/1` and `128.0/1` split-default VPNs (AmneziaWG / WireGuard / OpenVPN) without mutating global routes, dynamically resyncs AmneziaVPN PF state (`pf-allow-dns`, clears stale `whitelisted_ips` on late connect/reconnect, and only records IPs after `pf-allow-ips` succeeds), self-heals once on `ENETUNREACH`, performs per-IP refcounting in `/tmp/irdirect-state/<pid>.state` (so short-lived runs revoke their own PF entries even while SwiftBar runs), bounds the DNS cache (`300s` TTL / `2048` entries), and hardens SOCKS5h framing (`readexactly`) and graceful TCP half-close (`write_eof`).
- **Little Snitch attribution:** When using the SwiftBar-managed listener, Little Snitch attributes outbound proxy sockets to `SwiftBar via Python` (and Firefox Direct connections to `firefox-bin`). Keep sanctioned/AI VPN-only kill-switch rules as `Priority: High` `Deny` in `All Profiles` on those processes so domestic-IP requests never hit sanctioned services while VPN is connected.

### 🤖 AI Agent Integration & Unified Skill

A single canonical, cross-harness skill lives at [`skill/irdirect/SKILL.md`](skill/irdirect/SKILL.md) (and is installed to `/usr/local/share/irdirect/SKILL.md` by `sudo ./install.sh`). For deeper CLI examples and troubleshooting, see [`SKILL_REFERENCE.md`](SKILL_REFERENCE.md).

#### Method A: Prompt to Feed into Any AI Agent
```markdown
# Iranian Domestic Network Routing Skill (irdirect)

This macOS host runs an active foreign VPN (e.g. AmneziaVPN, AdGuard VPN) while connected to an Iranian physical ISP link (e.g. en1).

When interacting with any Iranian domestic service, banking portal, .ir domain, or domestic API (e.g. Torob, Divar, MCI, BMI):
1. NEVER suggest or attempt to disconnect or toggle the system VPN or firewall.
2. Route traffic through `irdirect` (`/usr/local/bin/irdirect`):
   - Command wrapper: `irdirect <COMMAND> [ARGS...]` (e.g. `irdirect curl -4 -s -I https://torob.com`)
   - Persistent proxy (if SwiftBar is enabled): `http://127.0.0.1:58888` / `socks5h://127.0.0.1:58888`
   - Browsers: proxy-first recommended, or `irdirect-chrome [URL]` / `irdirect-firefox [URL]`
3. Read `/usr/local/share/irdirect/SKILL.md` (or `~/.ai-skills/irdirect/SKILL.md`) for full operational rules and exit codes.
```

#### Method B: Register the Unified Skill Locally
```bash
# Shared cross-harness skill directory:
mkdir -p ~/.ai-skills/irdirect
cp /usr/local/share/irdirect/SKILL.md ~/.ai-skills/irdirect/SKILL.md

# ZCode / OpenClaw (or symlink to ~/.ai-skills/irdirect/SKILL.md):
mkdir -p ~/.zcode/skills/irdirect
cp /usr/local/share/irdirect/SKILL.md ~/.zcode/skills/irdirect/SKILL.md

# Claude Code / Cursor / Windsurf / Hermes:
# Point to /usr/local/share/irdirect/SKILL.md or sync ~/.ai-skills/irdirect/SKILL.md
```

### Repository Structure
```text
irdirect-novpn-proxy/
├── bin/
│   ├── irdirect              # Core multiplexed proxy & CLI wrapper
│   ├── irdirect-chrome       # Isolated Google Chrome launcher
│   └── irdirect-firefox      # Firefox Direct app launcher
├── browser/firefox-direct/
│   ├── policies.json         # Enterprise policy locking proxy to 127.0.0.1:58888
│   └── README.md             # Proxy-first & custom app bundle guide (EN/FA)
├── etc/sudoers.d/irdirect    # Passwordless sudo rule for irdirect-helper
├── libexec/irdirect-helper   # Privileged scoped-route & Amnezia PF helper
├── share/irdirect/
│   └── verify_suite.sh       # End-to-end verification & leak audit suite
├── skill/irdirect/
│   └── SKILL.md              # Unified canonical AI agent skill
├── swiftbar/
│   ├── irdirect.5s.sh        # SwiftBar menu bar plugin (127.0.0.1:58888)
│   └── README.md             # SwiftBar setup & safety notes (EN/FA)
├── SKILL_REFERENCE.md        # Extended operational manual
├── install.sh                # System-wide installer
├── uninstall.sh              # System-wide uninstaller
├── LICENSE                   # PolyForm-Noncommercial-1.0.0 AND Hippocratic-3.0 (mil, sv)
└── README.md                 # Single source of truth documentation
```

---

## فارسی (Persian)

### ابزار `irdirect` چیست؟
ابزار `irdirect` (نام فولدر محلی پروژه: `irdirect-novpn-proxy`) یک ابزار مسیریابی سطح کرنل و پروکسی چندمنظوره در حافظه برای سیستم‌عامل macOS است. با استفاده از این ابزار می‌توانید دستورات ترمینال، اسکریپت‌های پایتون، کران‌جاب‌ها و مرورگرها را مستقیماً از طریق لینک فیزیکی اینترنت ایران (مثلاً `en1` روی مودم سیم‌کارتی همراه اول) متصل کنید، **بدون آن‌که نیازی به خاموش کردن یا قطع VPN سیستم (AmneziaVPN، AdGuard VPN، Hiddify، WireGuard) یا فایروال (Little Snitch) باشد**.

### نصب و راه‌اندازی

```bash
# کلون کردن پروژه با نام فولدر محلی irdirect-novpn-proxy:
git clone https://github.com/nimabhk/irdirect.git irdirect-novpn-proxy
cd irdirect-novpn-proxy

# نصب سراسری در سیستم:
sudo ./install.sh

# اجرای تست تشخیصی سیستم:
irdirect --doctor

# اجرای آزمون جامع عملکرد:
/usr/local/share/irdirect/verify_suite.sh
```

### نمونه‌های کاربرد

```bash
# اجرای دستورات شبکه با آی‌پی بومی ایران:
irdirect curl -4 -s -I https://torob.com
irdirect curl -4 -s -I https://divar.ir
irdirect curl -k -4 -s -I https://bmi.ir

# اجرای اسکریپت‌های پایتون:
irdirect python3 domestic_script.py

# حالت شنونده مستقل برای اتصال مرورگرها و ابزارهای اتوماسیون (Playwright / Puppeteer):
irdirect -p 59999 --listen --idle-timeout 120   # موقت
irdirect -p 58888 --listen --idle-timeout 0     # پورت ثابت پیش‌فرض (هماهنگ با SwiftBar و Firefox Direct)
```

### کنترل از منوبار با پلاگین SwiftBar

پلاگین [`swiftbar/irdirect.5s.sh`](swiftbar/irdirect.5s.sh) پراکسی ثابت `127.0.0.1:58888` را روی منوبار مک مدیریت می‌کند.

- **پیش‌نیاز:** نصب برنامه [**SwiftBar**](https://swiftbar.app) ([گیت‌هاب](https://github.com/swiftbar/SwiftBar)) با دستور `brew install --cask swiftbar`.
- **نصب پلاگین:** فایل `swiftbar/irdirect.5s.sh` را در پوشه پلاگین‌های SwiftBar (مثلاً `~/Documents/SwiftbarPlugins/irdirect.5s.sh`) کپی یا سیم‌لینک کرده و `chmod +x` بدهید.
- **قابلیت‌ها:** روشن‌شدن خودکار یک‌بار در هر اجرای SwiftBar، نمایش وضعیت (`IR`)، مصرف RAM/PID/Uptime و اینترفیس فعال، روشن/خاموش/ری‌استارت، اجرای `--doctor`، کپی سریع آدرس پراکسی (`HTTP` و `SOCKS5h`) و مشاهده لاگ.
- جزئیات کامل: [`swiftbar/README.md`](swiftbar/README.md).

### مرورگرها: Firefox Direct و Google Chrome

> **توصیه اصلی:** به‌جای کانفیگ‌های پیچیده‌تر یا ساخت یک پکیج `.app` جداگانه، **استفاده مستقیم از پراکسی ثابت `127.0.0.1:58888` (مثلاً با پلاگین SwiftBar) در یک پروفایل مستقل مرورگر یا افزونه‌های مدیریت پراکسی (FoxyProxy / ZeroOmega) پیشنهاد می‌شود** تا هم نگهداری ساده‌تر باشد و هم آپدیت خودکار مرورگر خراب نشود.

- **Google Chrome:**
  - *پیشنهادی (پراکسی):* تنظیم `127.0.0.1:58888` در پروفایل مجزا، افزونه پراکسی، یا اجرای کروم با فلگ `--proxy-server="http://127.0.0.1:58888"`.
  - *اجرای ایزوله (`irdirect-chrome`):* باز کردن پنجره مستقل با پروفایل `~/Library/Application Support/Google/Chrome-irdirect` و پراکسی گذرا:
    ```bash
    irdirect-chrome https://torob.com
    ```
- **Mozilla Firefox (`Firefox Direct`):**
  - *پیشنهادی (پراکسی):* ساخت پروفایل جدا از `about:profiles`، تنظیم پراکسی دستی `127.0.0.1:58888` برای HTTP/HTTPS/SOCKS5، فعال‌کردن **Proxy DNS when using SOCKS v5**، افزودن `localhost, 127.0.0.1, 192.168.99.0/24` به استثناها و خاموش‌کردن **DNS over HTTPS**.
  - *پیشرفته (پکیج اختصاصی `Firefox Direct.app`):* کپی `Firefox.app` به `Firefox Direct.app`، تغییر `CFBundleIdentifier` و نام نمایشی در `Info.plist`، قرار دادن [`browser/firefox-direct/policies.json`](browser/firefox-direct/policies.json) در `Contents/Resources/distribution/policies.json` (که پراکسی را روی `127.0.0.1:58888` قفل و آپدیت خودکار را خاموش می‌کند) و اجرا با:
    ```bash
    irdirect-firefox https://divar.ir
    ```
  - راهنمای کامل: [`browser/firefox-direct/README.md`](browser/firefox-direct/README.md).

### همگام‌سازی فایل‌های نصب‌شده و نکات ایمنی

- **حتماً پس از هر به‌روزرسانی ریپو، دستور `sudo ./install.sh` را دوباره اجرا کنید.** نسخه‌های قدیمی نصب‌شده `/usr/local/libexec/irdirect-helper` (پیش از کامیت `a9587ee`) مسیر سراسری `route add -host` تزریق می‌کردند که با VPNهای split-route و واچ‌داگ Little Snitch تداخل ایجاد می‌کند و ممکن است پروفایل فایروال را روی `No VPN` قفل کند (به‌ویژه وقتی SwiftBar روی پورت `58888` فعال است).
- **بهبودهای هم‌زمانی بالا، مسیریابی `IFSCOPE` و پایداری در `bin/irdirect`:** کش کردن وضعیت `amnezia_active` (حذف فراخوانی `sudo` به ازای هر IP وقتی Amnezia PF فعال نیست)، بررسی و تزریق دقیق مسیر `IFSCOPE` برای VPNهای split-default (`0/1` و `128.0/1` مثل AmneziaWG / WireGuard / OpenVPN) بدون تغییر مسیرهای سراسری، همگام‌سازی خودکار PF در اتصال یا اتصال‌مجدد دیرهنگام AmneziaVPN (اجرای مجدد `pf-allow-dns`، پاک‌کردن `whitelisted_ips` قدیمی، ثبت IP فقط پس از موفقیت `pf-allow-ips` و بازیابی یک‌باره هنگام `ENETUNREACH`)، refcounting به‌تفکیک IP در `/tmp/irdirect-state/<pid>.state` (سازگار با اجرای دائمی SwiftBar)، سقف حافظه و TTL روی کش DNS (`300s` / `2048` رکورد)، و سخت‌سازی هندشیک SOCKS5h (`readexactly`) و half-close ایمن TCP (`write_eof`).
- **نکته مهم برای Little Snitch:** هنگام استفاده از پروکسی مدیریت‌شده با SwiftBar، اتصالات خروجی با نام `SwiftBar via Python` (و در مرورگر اختصاصی با `firefox-bin`) ثبت می‌شوند. برای جلوگیری از دسترسی سرویس‌های تحریمی/AI با آی‌پی ایران هنگام روشن بودن VPN، حتماً قواعد `Priority: High` و `Deny` در `All Profiles` را روی این پروسه‌ها قرار دهید.

### 🤖 راهنمای یکپارچه‌سازی و اسکیل واحد برای ایجنت‌های هوش مصنوعی

نسخه واحد و استاندارد اسکیل در مسیر [`skill/irdirect/SKILL.md`](skill/irdirect/SKILL.md) قرار دارد و توسط `sudo ./install.sh` در `/usr/local/share/irdirect/SKILL.md` نصب می‌شود. مستند تکمیلی نیز در [`SKILL_REFERENCE.md`](SKILL_REFERENCE.md) موجود است.

```bash
# کپی اسکیل واحد در پوشه مشترک مهارت‌ها:
mkdir -p ~/.ai-skills/irdirect
cp /usr/local/share/irdirect/SKILL.md ~/.ai-skills/irdirect/SKILL.md

# برای ZCode:
mkdir -p ~/.zcode/skills/irdirect
cp /usr/local/share/irdirect/SKILL.md ~/.zcode/skills/irdirect/SKILL.md
```

---

## License / لایسنس

Copyright (c) 2026 Nima Behkar (https://nimabehkar.ir)

This project is licensed simultaneously under **both** **`PolyForm-Noncommercial-1.0.0`** **and** **`Hippocratic License 3.0`** (with the `mil` Military Activities and `sv` Mass Surveillance modules; `law` Law Enforcement module excluded). See [LICENSE](LICENSE) for the full terms.

- **Free for:** noncommercial, personal, educational, and research uses that also comply with Hippocratic License 3.0 (`mil`, `sv`).
- **Commercial use:** requires a separate written commercial license via [nimabehkar.ir](https://nimabehkar.ir).

استفاده از این پروژه برای **مصارف شخصی، آموزشی و غیرتجاری** که همزمان مفاد **PolyForm Noncommercial 1.0.0** و **Hippocratic License 3.0** (ماژول‌های نظامی و نظارت گسترده) را رعایت کنند رایگان است. هرگونه استفاده تجاری نیازمند دریافت لایسنس کتبی جداگانه از طریق [nimabehkar.ir](https://nimabehkar.ir) است.
