# `irdirect` — Operational Manual & AI Agent Integration Guide

## Overview
`irdirect` (repository folder: `irdirect-novpn-proxy`) is a surgical macOS network bypass tool installed at `/usr/local/bin/irdirect`. It allows any command, script, cronjob, or browser automation tool to connect directly to the Internet using the host's native Iranian ISP IP address (e.g., Hamrah-e Aval / Nokia Modem on physical interface `en1`), completely bypassing active VPN tunnels (`AmneziaVPN`, `AdGuard VPN`, `ProtonVPN`, `WireGuard`, `Hiddify`) and their firewall Kill Switches without disconnecting or disturbing the VPN for the rest of the operating system.

---

## Core Operational Rules (For Humans & AI Agents)

1. **Zero VPN Disruption:** NEVER disconnect or toggle AmneziaVPN, AdGuard VPN, Little Snitch, or WireGuard to access Iranian domestic websites (`.ir`, government portals, banks, domestic APIs). Always route only the target command/app through `irdirect`.
2. **Ephemeral by Default (Optional Persistent Proxy):** By default `irdirect` starts an in-memory proxy bound to the physical interface (`IP_BOUND_IF`) only for the duration of the command and cleans up on exit. For persistent desktop/browser use, an optional SwiftBar plugin runs a long-lived listener on `127.0.0.1:58888`.
3. **Concurrency Safe:** Each wrapper invocation allocates an independent ephemeral local port (`127.0.0.1:<random_port>`). Multiple cronjobs and agents can invoke `irdirect` simultaneously without port collisions.
4. **Hard Reverse Kill-Switch:** If the physical internet link (`en1`) is disconnected or fails verification, `irdirect` immediately aborts with **Exit Code `99`**. It will NEVER leak traffic over the foreign VPN IP.
5. **Helper Sync & Post-Incident Safety:** Always re-run `sudo ./install.sh` after updating the repository so `/usr/local/bin/irdirect` and `/usr/local/libexec/irdirect-helper` stay in sync and free of legacy pre-`a9587ee` global `route add -host` mutations. Current `irdirect-helper` and `bin/irdirect` verify strict `IFSCOPE` default routing across both `0/1` and `128.0/1` split-default halves (AmneziaWG / WireGuard / OpenVPN) without touching global routes, dynamically resync AmneziaVPN PF state (`pf-allow-dns`, clear stale `whitelisted_ips` on connect/reconnect, record IPs only after `pf-allow-ips` succeeds) and retry once on `ENETUNREACH`, cache `amnezia_active`, track PF-whitelisted IPs per PID (so exiting short-lived runs revoke unshared IPs even while SwiftBar runs), bound the DNS cache (`300s` / `2048` entries), and harden SOCKS5h framing (`readexactly`) and graceful TCP half-close (`write_eof`).

---

## Command-Line Syntax & Flags

```bash
# Mode 1: Command Wrapper (Recommended for scripts, curl, git, python, node, cronjobs)
irdirect [OPTIONS] -- <COMMAND> [ARGS...]
irdirect <COMMAND> [ARGS...]

# Mode 2: Standalone Listener (For external apps, browsers, or multi-step workflows)
irdirect -p <PORT> --listen --idle-timeout <SECONDS>
```

### Supported CLI Flags
| Flag | Description | Default |
| :--- | :--- | :--- |
| `-p`, `--port <PORT>` | Bind the local proxy to a specific port instead of a random free port. | `0` (Auto-select) |
| `--interface <IF>` | Force a specific physical BSD interface (e.g., `en1`). | Auto-detected WAN |
| `--no-check` | Skip the pre-flight check for ultra-fast (<30ms) startup. | `false` |
| `--listen` | Run proxy in standalone foreground mode without a child command. | Disabled |
| `--idle-timeout <SEC>` | Automatically shut down `--listen` mode after `<SEC>` seconds of inactivity (`0` = never). | `60` |
| `--verbose` / `-v` | Log DNS resolutions, `IP_BOUND_IF` bindings, and PF table updates to `stderr`. | Quiet |
| `--doctor` | Run full self-diagnostic (DHCP check, `IFSCOPE` route, PF tables, DNS, IP comparison). | - |

---

## Persistent Menu Bar Proxy (SwiftBar)

The optional plugin [`swiftbar/irdirect.5s.sh`](swiftbar/irdirect.5s.sh) manages a persistent multiplexed proxy (`HTTP/HTTPS CONNECT` + `SOCKS5h`) on `127.0.0.1:58888`. It requires [SwiftBar](https://swiftbar.app) ([GitHub](https://github.com/swiftbar/SwiftBar)). See [`swiftbar/README.md`](swiftbar/README.md) for installation and behavior notes.

---

## Automatically Injected Environment Variables

When `irdirect <COMMAND>` executes a child process, it automatically injects the following environment variables into the child process scope:

| Variable | Format | Purpose |
| :--- | :--- | :--- |
| `HTTP_PROXY` / `http_proxy` | `http://127.0.0.1:<PORT>` | Standard HTTP proxy (`curl`, `requests`, `axios`, `wget`) |
| `HTTPS_PROXY` / `https_proxy` | `http://127.0.0.1:<PORT>` | Standard HTTPS `CONNECT` tunnel |
| `ALL_PROXY` / `all_proxy` | `socks5h://127.0.0.1:<PORT>` | SOCKS5 with remote DNS resolution |
| `IRDIRECT_PROXY_URL` | `http://127.0.0.1:<PORT>` | Explicit variable for Playwright / Puppeteer / Selenium configs |
| `IRDIRECT_SOCKS_URL` | `socks5h://127.0.0.1:<PORT>` | Explicit SOCKS5h URL |
| `IRDIRECT_PORT` | `<PORT>` | Numeric local port of the active ephemeral proxy |
| `IRDIRECT_INTERFACE` | `en1` | Active physical interface name used for socket binding |
| `NO_PROXY` / `no_proxy` | `localhost,127.0.0.1,192.168.99.0/24` | Ensures local loopback and offline NAS (`en0`) bypass the proxy |

---

## Integration Examples & Recipes

### 1. Standard CLI Commands (`curl`, `git`, `wget`)
```bash
# Fetch an Iranian banking or government endpoint directly
irdirect curl -4 -s https://my.gov.ir

# Check your current direct Iranian ISP IP vs VPN IP
curl -4 -s https://api.ipify.org          # Returns Foreign VPN IP
irdirect curl -4 -s https://api.ipify.org # Returns Iranian ISP IP
```

### 2. Python Scripts (`requests`, `httpx`, `aiohttp`)
Standard Python HTTP libraries automatically honor `HTTP_PROXY` and `HTTPS_PROXY`:
```bash
irdirect python3 /path/to/my_iranian_scraper.py
```
If using `aiohttp` (which requires `trust_env=True` to read environment proxies):
```python
import aiohttp
import asyncio

async def main():
    # Always pass trust_env=True when running inside irdirect
    async with aiohttp.ClientSession(trust_env=True) as session:
        async with session.get("https://bmi.ir") as resp:
            print(resp.status)

asyncio.run(main())
```

### 3. Headless Browser Automation (Playwright / Puppeteer / Selenium)
Headless browsers often ignore shell proxy variables unless explicitly passed in the launch configuration. Read `os.environ.get("IRDIRECT_PROXY_URL")` inside your script and run the script with `irdirect`:

```python
# script: gov_portal_automation.py
import os
from playwright.sync_api import sync_playwright

proxy_url = os.environ.get("IRDIRECT_PROXY_URL")
if not proxy_url:
    raise RuntimeError("This script must be executed via: irdirect python3 gov_portal_automation.py")

with sync_playwright() as p:
    browser = p.chromium.launch(
        headless=True,
        proxy={"server": proxy_url}
    )
    page = browser.new_page()
    page.goto("https://my.gov.ir", timeout=30000)
    print(page.title())
    browser.close()
```
Execute with:
```bash
irdirect python3 gov_portal_automation.py
```

### 4. Cronjobs (`crontab -e` or `launchd`)
Always use absolute paths in cronjobs:
```cron
# Run domestic financial sync every day at 08:30 AM Tehran time using Iranian IP
30 8 * * * /usr/local/bin/irdirect /opt/homebrew/bin/python3 /Users/nima/scripts/tsetmc_sync.py >> /tmp/tsetmc_cron.log 2>&1
```

### 5. Browsers (Proxy-First Recommended, `irdirect-chrome`, `irdirect-firefox`)
- **Recommended (Proxy-Only):** Configure a dedicated Chrome or Firefox profile (or proxy switcher extension) to use `127.0.0.1:58888` (provided by SwiftBar or `irdirect -p 58888 --listen --idle-timeout 0`). In Firefox, enable **Proxy DNS when using SOCKS v5** and disable **DNS over HTTPS**. This keeps automatic browser updates working.
- **Google Chrome (`irdirect-chrome`):** Launches an ephemeral proxy and a dedicated isolated profile (`~/Library/Application Support/Google/Chrome-irdirect`):
  ```bash
  irdirect-chrome
  irdirect-chrome https://divar.ir
  irdirect-chrome https://bmi.ir
  ```
- **Firefox Direct (`irdirect-firefox`):** Launches `/Applications/Firefox Direct.app`, whose [`browser/firefox-direct/policies.json`](browser/firefox-direct/policies.json) locks the proxy to `127.0.0.1:58888` (requires the persistent proxy to be running):
  ```bash
  irdirect-firefox
  irdirect-firefox https://divar.ir
  ```
  See [`browser/firefox-direct/README.md`](browser/firefox-direct/README.md) for full setup and custom `.app` packaging instructions.

---

## Exit Codes & Troubleshooting for AI Agents

| Exit Code | Meaning | Required Agent Action |
| :--- | :--- | :--- |
| `0` | Target command succeeded via Iranian IP. | Proceed normally. |
| `99` | **Reverse Kill-Switch Triggered:** Physical link down, `IFSCOPE` route failed, or egress leaked to VPN IP. | **STOP immediately.** Do NOT retry without `irdirect`. Run `irdirect --doctor` to inspect physical network status. |
| `98` | **Privilege / Helper Error:** `/usr/local/libexec/irdirect-helper` failed or `sudoers` misconfigured. | Re-run `sudo ./install.sh` and check `/etc/sudoers.d/irdirect` (`0440`, `root:wheel`). |
| `97` | **Direct DNS Resolution Failure:** Neither modem gateway nor MCI fallback DNS responded on `en1`. | Run `irdirect --doctor` to check `amn/310.blockDNS` `<dnsaddr>` table and modem connectivity. |
| `*` (Other) | Exact exit code returned by the wrapped `<COMMAND>`. | Debug the child application/script itself. |
