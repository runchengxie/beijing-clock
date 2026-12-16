# 北京时间小钟

[English](README.md)

在 Windows 桌面上置顶显示北京时间和日期，任务栏继续显示系统时区。小钟用 WPF 绘制窗口，在本机把 UTC 换算为北京时间，无需联网。

## 安装

需要 Windows 和 PowerShell 7.2 或更高版本（`pwsh`）。下载[源码压缩包](https://github.com/runchengxie/beijing-clock/archive/refs/heads/main.zip)，解压并检查脚本，然后在解压目录运行以下命令。

```powershell
pwsh -NoProfile -File .\install.ps1
```

安装后小钟会立即启动。开始菜单中会出现 **Beijing Clock 北京时间**，以后登录当前账户时也会自动启动。再次运行安装脚本即可更新。如果 Windows 阻止运行下载的脚本，检查文件并确认可信后，可在压缩包的属性中选择解除锁定，再重新解压。

## 使用

- 按住鼠标左键拖动小钟。右键菜单可以锁定位置、恢复默认位置、切换中英文、隐藏或退出。首次安装默认显示英文，右键选择简体中文即可切换。
- 隐藏后，双击通知区图标或从开始菜单再次打开即可恢复。重复打开只保留一个小钟。
- 位置、语言和锁定状态保存在 `%LOCALAPPDATA%\Programs\BeijingClock\position.json`。拔掉外接显示器后，如果找不到小钟，再点一次快捷方式即可让它回到屏幕内。

## 卸载

在解压目录运行 `pwsh -NoProfile -File .\install.ps1 -Uninstall`。脚本会关闭小钟，移除程序脚本和快捷方式。要清除个人偏好，可再删除保留的位置文件。

## 测试

登录 Windows 桌面后运行 `pwsh -NoProfile -File .\test.ps1`。测试通过独立的临时窗口检查菜单、通知区、重复启动和设置恢复，不影响已安装的小钟。
