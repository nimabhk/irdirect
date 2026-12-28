# Browser Routing Guide: Firefox Direct & Chrome

> **Recommended Approach:** Use the persistent `irdirect` proxy (`127.0.0.1:58888`, managed via [SwiftBar](../../swiftbar/README.md) or `irdirect -p 58888 --listen --idle-timeout 0`) inside a dedicated browser profile or a proxy-switcher extension (e.g., FoxyProxy / ZeroOmega). This is simpler, keeps your browser auto-updating cleanly, and avoids duplicating full `.app` bundles.

---

## Option 1 (Recommended): Proxy-Only Setup in Firefox

1. Start the local `irdirect` proxy on `127.0.0.1:58888`:
   - via the SwiftBar menu bar plugin (`swiftbar/irdirect.5s.sh`), **or**
   - via terminal:
     ```bash
     irdirect -p 58888 --listen --idle-timeout 0
     ```
2. Open `about:profiles` in Firefox and create a dedicated profile (e.g. `IR-Direct`), or install a proxy-switcher extension such as FoxyProxy / ZeroOmega.
3. Configure manual proxy settings in that profile:
   - **HTTP Proxy:** `127.0.0.1` · Port: `58888`
   - **HTTPS Proxy:** `127.0.0.1` · Port: `58888`
   - **SOCKS Host:** `127.0.0.1` · Port: `58888` (**SOCKS v5**)
   - Check **Proxy DNS when using SOCKS v5**
   - **No proxy for:** `localhost, 127.0.0.1, 192.168.99.0/24`
4. Disable **DNS over HTTPS (DoH)** under **Settings → Privacy & Security → DNS over HTTPS → Off** so DNS resolves through the proxy rather than bypassing it.

---

## Option 2 (Advanced): Custom `Firefox Direct.app` Bundle

If you want a completely separate macOS Dock app icon whose proxy is policy-locked to `127.0.0.1:58888`, you can build a custom `Firefox Direct.app` bundle.

**Trade-offs:**
- Disables Firefox automatic updates (`DisableAppUpdate: true`) so `policies.json` and `Info.plist` are not overwritten.
- Uses extra disk space (~1 GB for a duplicated app bundle) and may require ad-hoc re-signing after macOS/Firefox edits.
- Requires the `127.0.0.1:58888` proxy (SwiftBar or standalone listener) to be running before browsing.

### Little Snitch Firewall Note

Because `Firefox Direct.app` is policy-locked to `127.0.0.1:58888`, it requires the local `irdirect` proxy to stay running. Little Snitch attributes proxied outbound traffic to `SwiftBar via Python` (when hosted by SwiftBar) and/or `firefox-bin`. To avoid per-site popups while preserving strict kill-switch protection against accessing sanctioned/AI services over an Iranian IP:

1. Add **`Priority: High` | `Deny` | `All Profiles`** rules for your sanctioned/AI domains on both `SwiftBar via Python` and `/Applications/Firefox Direct.app/Contents/MacOS/firefox-bin` (otherwise `VPN Connected` `Any Process` allow rules would let those domains exit via `irdirect`'s Iranian IP while the VPN is on).
2. Add **`Priority: Regular` | `Allow` | `All Profiles` | `Any connection`** on both processes (and `pingsender` in `All Profiles`).

### Build Steps

1. **Duplicate Firefox:**
   ```bash
   cp -R "/Applications/Firefox.app" "/Applications/Firefox Direct.app"
   ```
2. **Change bundle identity in `Info.plist`** (so it runs independently alongside your regular Firefox with its own Dock icon and preferences):
   Edit `/Applications/Firefox Direct.app/Contents/Info.plist`:
   - `CFBundleIdentifier` → `org.mozilla.firefox.irdirect`
   - `CFBundleName` → `Firefox Direct`
   - `CFBundleDisplayName` → `Firefox Direct`
   - `CFBundleIconFile` → `AppIcon` and `CFBundleIconName` → `AppIcon` (if you replace `Contents/Resources/AppIcon.icns` with a custom icon so it is visually distinct from regular Firefox).
3. **Install enterprise proxy policy:**
   ```bash
   mkdir -p "/Applications/Firefox Direct.app/Contents/Resources/distribution"
   cp browser/firefox-direct/policies.json "/Applications/Firefox Direct.app/Contents/Resources/distribution/policies.json"
   ```
   The included [`policies.json`](policies.json) locks:
   - Manual `HTTP`, `SSL`, and `SOCKS5` proxy to `127.0.0.1:58888`
   - `UseProxyForDNS: true`
   - `Passthrough: "localhost, 127.0.0.1, 192.168.99.0/24"`
   - `DNSOverHTTPS.Enabled: false` (locked)
   - `DisableAppUpdate: true`
4. **Re-sign (optional, if macOS Gatekeeper flags modified bundle resources):**
   ```bash
   codesign --force --deep --sign - "/Applications/Firefox Direct.app"
   ```
5. **Launch via `irdirect-firefox`:**
   After installing with `sudo ./install.sh` (which installs `bin/irdirect-firefox` to `/usr/local/bin/irdirect-firefox`):
   ```bash
   irdirect-firefox
   irdirect-firefox https://divar.ir
   ```
   Ensure the `127.0.0.1:58888` proxy is active before opening sites.

---

## Google Chrome Comparison

- **Recommended (Proxy-Only):** Run Chrome with a dedicated profile or proxy extension (e.g. ZeroOmega / SwitchyOmega) pointing to `127.0.0.1:58888` (provided by SwiftBar or `irdirect --listen -p 58888 --idle-timeout 0`), or launch it directly with:
  ```bash
  "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" \
    --proxy-server="http://127.0.0.1:58888" \
    --user-data-dir="$HOME/Library/Application Support/Google/Chrome-irdirect" \
    --no-first-run "https://torob.com"
  ```
- **On-Demand Isolated Launcher (`irdirect-chrome`):** Launches an ephemeral `irdirect` proxy on a random local port and opens a dedicated Chrome profile (`~/Library/Application Support/Google/Chrome-irdirect`) without affecting your normal Chrome windows:
  ```bash
  irdirect-chrome https://torob.com
  ```

---

## فارسی (Persian)

**روش پیشنهادی (استفاده ساده از پراکسی):** به‌جای ساخت یک پکیج اپلیکیشن جداگانه و پیچیده، توصیه می‌شود پراکسی ثابت `127.0.0.1:58888` (از طریق پلاگین SwiftBar یا دستور `irdirect -p 58888 --listen --idle-timeout 0`) را در یک پروفایل مستقل فایرفاکس (`about:profiles`) یا کروم — یا از طریق افزونه‌های مدیریت پراکسی مثل FoxyProxy / ZeroOmega — تنظیم کنید. در فایرفاکس حتماً گزینه **Proxy DNS when using SOCKS v5** را فعال و **DNS over HTTPS** را خاموش کنید.

**روش پیشرفته (`Firefox Direct.app`):** در صورت نیاز به یک اپلیکیشن کاملاً مستقل با آیکون مجزا در Dock، می‌توانید `/Applications/Firefox.app` را به `/Applications/Firefox Direct.app` کپی کنید، مقدار `CFBundleIdentifier` را به `org.mozilla.firefox.irdirect` و نام نمایشی را به `Firefox Direct` تغییر دهید، فایل [`policies.json`](policies.json) را در مسیر `Contents/Resources/distribution/policies.json` قرار دهید، و سپس با `irdirect-firefox [URL]` اجرا کنید (با این محدودیت که آپدیت خودکار فایرفاکس غیرفعال می‌شود و پراکسی `127.0.0.1:58888` باید هم‌زمان روشن باشد).

**نکته فایروال (Little Snitch):** از آن‌جا که `Firefox Direct.app` به صورت قفل‌شده از `127.0.0.1:58888` استفاده می‌کند، پروکسی `irdirect` (مثلاً در SwiftBar) باید همیشه روشن باشد. Little Snitch اتصالات خروجی را با نام `SwiftBar via Python` و/یا `firefox-bin` ثبت می‌کند. برای حذف پاپ‌آپ‌های تکراری و هم‌زمان حفظ اولویت بالای مسدودسازی سرویس‌های تحریمی/AI با آی‌پی ایران:
1. ابتدا روی هر دو پروسه (`SwiftBar via Python` و `firefox-bin`) قوانین **`Priority: High` | `Deny` | `All Profiles`** را برای دامنه‌های تحریمی/AI اعمال کنید (تا هنگام روشن بودن VPN از مسیر آی‌پی ایران عبور نکنند).
2. سپس روی هر دو پروسه مجوز **`Priority: Regular` | `Allow` | `All Profiles` | `Any connection`** بگذارید.

برای **گوگل کروم** نیز علاوه بر حالت پیشنهادی پراکسی، اسکریپت `irdirect-chrome [URL]` یک پنجره کاملاً ایزوله با پروفایل جداگانه (`~/Library/Application Support/Google/Chrome-irdirect`) و پراکسی گذرا باز می‌کند.
