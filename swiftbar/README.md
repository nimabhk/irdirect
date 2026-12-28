# SwiftBar Plugin for `irdirect`

A macOS menu bar controller for running a persistent local `irdirect` multiplexed proxy (`HTTP/HTTPS CONNECT` + `SOCKS5h`) on `127.0.0.1:58888`.

## Requirement

Install **SwiftBar** for macOS before enabling this plugin:

- Website: https://swiftbar.app
- GitHub: https://github.com/swiftbar/SwiftBar
- Homebrew:
  ```bash
  brew install --cask swiftbar
  ```

## Installation

Copy (or symlink) `irdirect.5s.sh` into your SwiftBar plugin directory and ensure it is executable:

```bash
# Check your configured SwiftBar plugin directory:
defaults read com.ameba.SwiftBar PluginDirectory

# Copy plugin (example path):
cp swiftbar/irdirect.5s.sh ~/Documents/SwiftbarPlugins/irdirect.5s.sh
chmod +x ~/Documents/SwiftbarPlugins/irdirect.5s.sh
```

Or create a symlink so updates from the repository stay linked:

```bash
ln -sf "$(pwd)/swiftbar/irdirect.5s.sh" ~/Documents/SwiftbarPlugins/irdirect.5s.sh
```

## Features

- **Persistent Multiplexed Proxy (`127.0.0.1:58888`):** Serves both `HTTP/HTTPS CONNECT` and `SOCKS5h` on a single local port (`irdirect --listen -p 58888 --idle-timeout 0`).
- **Auto-Start Once per SwiftBar Session:** Automatically starts the listener when SwiftBar launches (`ensure_autostart`). If you manually select **Turn Off**, it stays off until SwiftBar restarts.
- **Menu Bar Status Indicator:**
  - Green filled circle (`IR`): proxy connected on `127.0.0.1:58888`
  - Gray hollow circle (`IR`): disconnected
  - Orange warning (`IR!`): port `58888` is occupied by a non-`irdirect` process
- **Controls & Diagnostics:**
  - Displays physical interface, RAM usage, PID, and uptime
  - **Turn On / Turn Off / Restart**
  - **Run Doctor (`--doctor`)** in Terminal
  - One-click clipboard copy for `127.0.0.1:58888`, `http://127.0.0.1:58888`, and `socks5h://127.0.0.1:58888`
  - **View Log** (`~/.cache/irdirect/irdirect.log`; previous non-empty log is rotated to `irdirect.log.prev` on restart)
  - Optional **Open NeatDM** shortcut (for NeatDownloadManager users)

## Important Safety & Firewall Notes

- **Install `SwiftBar.app` in `/Applications/`:** Avoid running SwiftBar from `~/Downloads` or macOS AppTranslocation paths so its bundle location stays stable.
- **Little Snitch rule attribution:** When SwiftBar runs the persistent proxy, Little Snitch attributes outbound connections to `SwiftBar via Python` (using the Python interpreter resolved by `/usr/local/bin/irdirect`). If you enforce VPN-only kill-switch rules for sanctioned/AI domains, add `Priority: High` `Deny` rules in `All Profiles` for those domains on `SwiftBar via Python` before granting `Allow` `Any connection` in `All Profiles`.

## Important Safety Prerequisite

Before running the persistent listener alongside active VPNs (such as AdGuard VPN or AmneziaVPN) and firewall watchdogs (such as Little Snitch), make sure `/usr/local/libexec/irdirect-helper` is synchronized with the latest repository version by running:

```bash
sudo ./install.sh
```

Older pre-`a9587ee` installs of `/usr/local/libexec/irdirect-helper` injected global `route add -host` entries instead of keeping routing strictly scoped (`-ifscope`). Because the persistent SwiftBar listener keeps an active `.state` file in `/tmp/irdirect-state/`, any legacy global host routes injected by short-lived `irdirect` runs would not be revoked until the SwiftBar listener exited or the system rebooted.

---

## فارسی (Persian)

برای استفاده از این پلاگین در منوبار مک، ابتدا برنامه **SwiftBar** را نصب کنید:

- وب‌سایت: https://swiftbar.app
- گیت‌هاب: https://github.com/swiftbar/SwiftBar
- نصب با Homebrew: `brew install --cask swiftbar`

سپس فایل `swiftbar/irdirect.5s.sh` را در پوشه پلاگین‌های SwiftBar (مثلاً `~/Documents/SwiftbarPlugins/irdirect.5s.sh`) کپی یا سیم‌لینک کرده و دسترسی اجرایی (`chmod +x`) بدهید. این پلاگین پراکسی ثابت `127.0.0.1:58888` (پشتیبانی هم‌زمان از `HTTP/HTTPS` و `SOCKS5h`) را مدیریت می‌کند و در هر اجرای SwiftBar یک‌بار به‌صورت خودکار آن را بالا می‌آورد.

**نکات تکمیلی:**
- پیش از راه‌اندازی مجدد، فایل لاگ قبلی در `~/.cache/irdirect/irdirect.log.prev` نگه داشته می‌شود تا خطای اجرای قبل از بین نرود.
- بهتر است برنامه `SwiftBar.app` را در `/Applications/` قرار دهید تا macOS آن را از مسیر موقت `AppTranslocation` اجرا نکند.
- در **Little Snitch**، ترافیک خروجی پروکسی اجراشده توسط SwiftBar با نام `SwiftBar via Python` ثبت می‌شود. اگر قوانین ممنوعیت دامنه‌های تحریمی/AI با آی‌پی ایران دارید، ابتدا روی این پروسه قوانین `Priority: High` و `Deny` در `All Profiles` را برای آن دامنه‌ها ثبت کنید و سپس مجوز عمومی `Allow` (`Any connection`) را در `All Profiles` بدهید.

**پیش‌نیاز ایمنی مهم:** پیش از استفاده دائمی هم‌زمان با VPN و Little Snitch، حتماً یک بار `sudo ./install.sh` را از آخرین نسخه همین ریپو اجرا کنید تا `/usr/local/libexec/irdirect-helper` فاقد تزریق مسیر سراسری (`route add -host`) باشد.
