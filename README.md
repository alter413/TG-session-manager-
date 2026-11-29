# TG Session Manager

SessionManager runs in the background on Windows 10 and 11 x64. It checks your Telegram account's active sessions against an allowlist and asks Telegram to end sessions that fail the check. You don't need to install Python separately.

## Download and run

Open the project's [GitHub Releases page](https://github.com/alter413/TG-session-manager-/releases) and look under **Assets**.

- **SessionManager.bat** is the installer. Download it and double-click it. It downloads the project ZIP from GitHub, checks its SHA-256, extracts it, and opens setup. The console shows the download speed and installation progress.
- **SessionManager.zip** contains the program, Python, dependencies, and source code. To install manually, download and extract the ZIP, then run `Run.bat`. If you have both files, you can also put them in the same folder and run `SessionManager.bat local` from Command Prompt.

Use the BAT and ZIP from the same release. GitHub also lists its own automatically generated source archives. The asset named `SessionManager.zip` is the Windows package.

## First-time setup

1. Get your **API ID** and **API hash** from **API development tools** at [my.telegram.org](https://my.telegram.org/).
2. Enter your phone number with its country code. Spaces and the leading plus sign are optional. Enter the login code Telegram sends and your two-step verification password if you have one.
3. Enter one or more allowed IPv4 or IPv6 addresses, separated by spaces or commas. For devices, use the numbers from the list or enter exact model names. Separate multiple devices with a semicolon.
4. Leave IP checking on to require both an allowed IP and an allowed device model. If you turn it off, matching the device model is enough to keep a session.
5. For notifications, create a bot using [@BotFather](https://t.me/BotFather), enter its token, and send `/start` to the bot from the account you're monitoring. Press Enter at the token prompt to skip notifications.
6. Review the allowlist and confirm. When the program says monitoring has started in the background, you can close the console.

## Be careful with the allowlist

**Avoid adding IPs from public VPNs, shared proxies, or networks you don't control.** Someone using the same VPN exit server may get the same public IP and pass the IP check. They still have to authenticate with Telegram, and with IP checking enabled, the session must also match an allowed device model.

The allowlist applies to existing sessions as well as new ones. If your phone switches from Wi-Fi to mobile data and gets a new IP, strict mode may end that session.

Telegram can block a newly signed-in client from ending other sessions for 24 hours. SessionManager logs the restriction and retries. You can end suspicious sessions yourself under **Settings → Devices** on an already signed-in device. In normal conditions SessionManager checks about every five seconds and when Telegram sends a new authorization event.

## Commands and logs

Run these commands from the folder containing the BAT.

| Command | What it does |
| --- | --- |
| `SessionManager.bat start` | Starts background monitoring. |
| `SessionManager.bat stop` | Stops background monitoring. |
| `SessionManager.bat setup` | Opens setup after monitoring has stopped. |

If you extracted the ZIP manually, use `Run.bat` with the same commands. Start the program again after signing out of Windows or rebooting.

The log is at `%LOCALAPPDATA%\SessionManager\manager.log`. Bot notifications include the outcome, time, IP, device, client or browser, and any region information Telegram supplies. The session key, API hash, and bot token are stored locally with Windows DPAPI encryption. The login code and two-step verification password are used during sign-in and are not stored.

## Source code and packaging

The Windows ZIP includes `manager.py` and `Run.bat` at its root. The editable PowerShell installer, BAT wrapper, and build script are in `source/`. Bundled runtimes, packages, and their licenses are in `runtime/` and `vendor/`.

From the extracted folder, run `runtime\python.exe source\build_release.py ..\SessionManager-release` to build a fresh matching BAT and ZIP. Upload both as assets on the same GitHub Release. The installer uses the latest published release, so make sure the release is published and marked as latest.
