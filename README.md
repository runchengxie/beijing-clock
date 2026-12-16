# Beijing Clock

[简体中文](README.zh-CN.md)

Keep Beijing time and the date visible on Windows while the taskbar follows your system time zone. This small, always-on-top WPF window reads UTC and converts it to Beijing time locally. It makes no network requests.

## Install

Use Windows with PowerShell 7.2 or later (`pwsh`). Download the [source ZIP](https://github.com/runchengxie/beijing-clock/archive/refs/heads/main.zip), extract it, review the scripts and run this command from the extracted folder.

```powershell
pwsh -NoProfile -File .\install.ps1
```

The installer starts the clock, adds **Beijing Clock 北京时间** to Start and creates a sign-in shortcut for your account. Run the installer again to update. Windows may block downloaded scripts. If you trust the files after review, use **Properties → Unblock** on the ZIP before extracting it.

## Use

- Drag the clock to move it. Right-click to lock or reset its position, switch between English and Chinese, hide it or exit.
- To restore a hidden clock, double-click its notification area icon or open it from Start. Reopening a visible clock keeps a single instance.
- The clock saves its position, language and lock setting in `%LOCALAPPDATA%\Programs\BeijingClock\position.json`. If a display is disconnected, launch the shortcut again to bring the clock back on screen.

## Remove

Run `pwsh -NoProfile -File .\install.ps1 -Uninstall` from the extracted folder. This closes the clock and removes its scripts and shortcuts. Delete the remaining position file to forget your preferences.

## Test

Run `pwsh -NoProfile -File .\test.ps1` in an interactive Windows session. Temporary test windows check the menu, tray, second launch and saved settings independently of the installed clock.
