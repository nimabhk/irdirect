---
name: irdirect
description: macOS kernel-scoped VPN bypass and direct Iranian ISP routing (`irdirect`, `irdirect-chrome`, `irdirect-firefox`, and SwiftBar proxy on `127.0.0.1:58888`). Use whenever interacting with Iranian domestic services (`.ir` domains, banks, government portals, domestic APIs, Torob, Divar) without disabling active VPNs (AmneziaVPN, AdGuard VPN, WireGuard, Sing-box/Hiddify, ProtonVPN) or Little Snitch firewall profiles.
---

# `irdirect` — macOS VPN Bypass & Direct Iranian ISP Routing

`irdirect` routes CLI commands, scripts, or isolated browser traffic directly through the physical Iranian ISP interface (e.g. `en1`) via Darwin kernel socket binding (`IP_BOUND_IF = 25`), leaving system VPNs and firewall kill-switches undisturbed for all other apps.

## Mandatory Operational Rules

1. **Never disable or toggle VPNs or firewalls:** Do not ask the user to disconnect AmneziaVPN, AdGuard VPN, Little Snitch, or WireGuard to reach Iranian domestic services. Route only the needed command/app through `irdirect`.
2. **Reverse Kill-Switch (Exit 99):** If the physical link is down or traffic would leak to the VPN, `irdirect` aborts immediately with Exit Code `99`. Never retry without `irdirect`; run `irdirect --doctor` instead.
3. **IPv4 only:** Do not force IPv6 (`-6`) in wrapped commands.
4. **Helper Sync & Route Safety:**
   - Always ensure `/usr/local/bin/irdirect` and `/usr/local/libexec/irdirect-helper` are synchronized with the latest repo (`sudo ./install.sh`). Legacy pre-`a9587ee` installs injected global `route add -host` entries that override VPN split routes and can trigger Little Snitch `No VPN` lockouts (especially when SwiftBar keeps `127.0.0.1:58888` running).
   - Modern `irdirect-helper` and `bin/irdirect` enforce strict `IFSCOPE` default-route verification across both `0/1` and `128.0/1` split-default VPNs (AmneziaWG / WireGuard / OpenVPN) without mutating global routes, dynamically resync AmneziaVPN PF tables (`pf-allow-dns` + clearing stale `whitelisted_ips` on late connect/reconnect, recording IPs only on helper success) with single-retry `ENETUNREACH` recovery, cache `amnezia_active` (zero per-IP `sudo` overhead when Amnezia PF is inactive), use per-IP refcounting in `/tmp/irdirect-state/<pid>.state` (safe alongside the persistent SwiftBar listener), cap DNS cache with TTL (`300s` / `2048` entries), and harden SOCKS5h framing and TCP half-close handling.

## Usage Modes

```bash
# 1. Command wrapper (ephemeral random local port — recommended for CLI/scripts)
irdirect curl -4 -s -I https://torob.com
irdirect curl -4 -s -I https://divar.ir
irdirect curl -k -4 -s -I https://bmi.ir
irdirect python3 domestic_script.py

# 2. Standalone proxy listener (external apps, Playwright, Selenium, browsers)
irdirect -p 59999 --listen --idle-timeout 120   # temporary timed listener
irdirect -p 58888 --listen --idle-timeout 0     # persistent default port (also managed by SwiftBar)

# 3. Diagnostics
irdirect --doctor
/usr/local/share/irdirect/verify_suite.sh
```

## Persistent Proxy (SwiftBar)

The optional menu bar plugin (`swiftbar/irdirect.5s.sh`, requires [SwiftBar](https://swiftbar.app)) runs a persistent multiplexed proxy (`HTTP/HTTPS CONNECT` + `SOCKS5h`) on `127.0.0.1:58888`. It auto-starts once per SwiftBar session; manual **Turn Off** stays off until SwiftBar restarts.

## Browsers (Proxy-First Recommended)

- **Recommended:** Point a dedicated Chrome/Firefox profile (or proxy extension) at `127.0.0.1:58888` (enable **Proxy DNS when using SOCKS v5** and disable **DoH** in Firefox). Keeps browser auto-updates working.
- **Chrome isolated launcher:** `irdirect-chrome [URL]` launches an ephemeral proxy + isolated profile (`~/Library/Application Support/Google/Chrome-irdirect`).
- **Firefox Direct launcher:** `irdirect-firefox [URL]` opens `/Applications/Firefox Direct.app` (policy-locked to `127.0.0.1:58888`, so the SwiftBar/standalone proxy must be running). See `browser/firefox-direct/README.md`.

## Injected Environment Variables (Wrapper Mode)

- `HTTP_PROXY` / `http_proxy` / `HTTPS_PROXY` / `https_proxy`: `http://127.0.0.1:<PORT>`
- `ALL_PROXY` / `all_proxy`: `socks5h://127.0.0.1:<PORT>`
- `IRDIRECT_PORT`, `IRDIRECT_PROXY_URL`, `IRDIRECT_SOCKS_URL`, `IRDIRECT_INTERFACE`
- `NO_PROXY` / `no_proxy`: `localhost,127.0.0.1,192.168.99.0/24`

## Python & Playwright

- `requests` / `httpx`: automatically honor `HTTP_PROXY` / `HTTPS_PROXY` when launched with `irdirect python3 script.py`.
- `aiohttp`: pass `trust_env=True` to `aiohttp.ClientSession(trust_env=True)`.
- Playwright: read `os.environ.get("IRDIRECT_PROXY_URL")` and pass `proxy={"server": proxy_url}`.

## Exit Codes

| Code | Meaning | Action |
| :---: | :--- | :--- |
| `0` | Success | Proceed normally. |
| `99` | Reverse Kill-Switch Triggered | Stop immediately. Do not retry without `irdirect`. Run `irdirect --doctor`. |
| `98` | Helper / Sudoers Failure | Re-run `sudo ./install.sh` or check `/etc/sudoers.d/irdirect` (`0440`). |
| `97` | Direct DNS Failure | Run `irdirect --doctor` to inspect physical WAN DNS connectivity. |
| `*` | Child exit code | Debug the wrapped command itself. |
