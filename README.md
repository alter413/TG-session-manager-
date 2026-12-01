[Русский](README.ru.md)

# Telegram SessionManager

SessionManager monitors sign-ins to your Telegram account on Windows 10 and 11 x64. If a new session fails the allowlist check, it asks Telegram to end that session. You can receive alerts through your own Telegram bot. It runs without admin rights or a separate Python installation.

## Install

- [SessionManager.bat](https://raw.githubusercontent.com/alter413/TG-session-manager-/main/SessionManager.bat) is the installer. Save it and double-click it. It downloads the project ZIP from GitHub, checks its SHA-256, extracts it, and opens setup. The console shows transfer speed, a graph, and completed steps. The globe marks your approximate public IP location using [IPWho.is](https://ipwhois.io/). To skip that lookup, run `set SM_NO_GEO=1` in Command Prompt before starting the BAT.
- [SessionManager.zip](https://raw.githubusercontent.com/alter413/TG-session-manager-/release/SessionManager.zip) contains the app, Python, and dependencies. For manual installation, extract it and start `Run.bat`. If you have the matching BAT and ZIP, put them in the same folder and run `SessionManager.bat local`.

When updating, replace the old BAT with the new one. On its first run, the new installer stops the previous background monitor. If you extract the ZIP manually, run `Run.bat stop` from the new folder before running `Run.bat start` from that folder. The first run with settings from the previous version automatically saves all current sessions.

## Setup

1. Get your **API ID** and **API hash** under **API development tools** at [my.telegram.org](https://my.telegram.org/).
2. Press Enter to sign in by QR. In Telegram on your phone, open **Settings → Devices → Link Desktop Device** and scan the code in the browser. Enter your two-step verification password in the console if prompted. The browser will tell you when you can close the tab. To sign in by phone, choose `p`. Enter the number with its country code, followed by the login code Telegram sends and your 2FA password if enabled. A leading plus and spaces are optional.
3. Enter allowed IPv4 or IPv6 addresses separated by spaces or commas. Enter device numbers from the list or exact device models. Use semicolons between devices.
4. At **Require an allowed IP even for a known device?**, press Enter to require both an allowed IP and an allowed device model. Enter `n` to check only the model.
5. At **Keep sessions that are already active? [Y/n]**, press Enter or type `y` to keep the sessions open when you confirm setup. Those sessions stay protected across restarts. Enter `n` to apply the allowlist to sessions that are already open as well. Signing in again on the same device creates a new session that goes through the allowlist check.
6. To get alerts, create a bot with [@BotFather](https://t.me/BotFather), enter its token, and send the bot `/start` from the account you are monitoring. Press Enter to skip alerts.
7. Type `y` to save. You can close the console when it says monitoring has started.

## A note on the allowlist

**Avoid adding IP addresses from shared VPNs, proxies, or networks you don't control.** Someone using the same VPN exit may get the same public IP and pass the IP check. They still have to authenticate with Telegram. Strict mode also checks the device model. If your phone gets a new IP after switching from Wi-Fi to mobile data, a new session on that IP may be ended.

SessionManager reacts to Telegram's new authorization event and checks active sessions roughly every five seconds. Telegram blocks newly signed-in clients from ending other sessions for the first 24 hours. The program reports the restriction and retries. To end a suspicious session during that time, open **Settings → Devices** on a device you signed in to earlier. [Telegram API documentation](https://core.telegram.org/method/account.resetAuthorization)

Alerts include the result, time, IP, device, app or browser, platform, and region when Telegram supplies them. The log is at `%LOCALAPPDATA%\SessionManager\manager.log`. Windows DPAPI encrypts the saved session key, API hash, and bot token for the current Windows user. The login code and 2FA password are used for sign-in and are never saved.

## Commands

| Command | Action |
| --- | --- |
| `SessionManager.bat start` | Start monitoring in the background |
| `SessionManager.bat stop` | Stop monitoring |
| `SessionManager.bat setup` | Change settings after stopping the monitor |

Use the same commands with `Run.bat` if you extracted the archive manually. Start monitoring again after rebooting Windows.
