#requires -Version 7.2
param([switch]$AutoStart, [switch]$Quit)
$ErrorActionPreference = 'Stop'
$key = 'Local\BeijingDesktopClockV1'
$showEvent = [Threading.EventWaitHandle]::new($false, 'AutoReset', "$key.Show")
$quitEvent = [Threading.EventWaitHandle]::new($false, 'AutoReset', "$key.Quit")
$owner = $false
$mutex = [Threading.Mutex]::new($true, $key, [ref]$owner)
if (!$owner) {
    if ($Quit) {
        [void]$quitEvent.Set()
        if (!$mutex.WaitOne(5000)) { throw 'Clock did not exit' }
        $mutex.ReleaseMutex()
    } elseif (!$AutoStart) { [void]$showEvent.Set() }
    return
}
if ($Quit) { $mutex.ReleaseMutex(); return }

Add-Type -AssemblyName PresentationFramework, System.Windows.Forms
Add-Type @'
using System;
using System.Runtime.InteropServices;
public static class BeijingPosition {
    [StructLayout(LayoutKind.Sequential)]
    public struct Rect { public int X, Y, Right, Bottom; }
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out Rect rect);
    [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int cx, int cy, int flags);
}
'@
$stateFile = Join-Path $PSScriptRoot 'position.json'
$zone = [TimeZoneInfo]::FindSystemTimeZoneById('China Standard Time')
$zh = [cultureinfo]'zh-CN'
$cn = $false
$w = [Windows.Window]::new()
$w.WindowStyle = 'None'
$w.ResizeMode = 'NoResize'
$w.ShowInTaskbar = $false
$w.ShowActivated = $false
$w.Topmost = $true
$w.AllowsTransparency = $true
$w.Background = 'Transparent'
$w.Width = 132
$w.Height = 46
$b = [Windows.Controls.Border]::new()
$b.Background = '#F01A2533'
$b.BorderBrush = '#886B8099'
$b.BorderThickness = '1'
$b.CornerRadius = '9'
$t = [Windows.Controls.TextBlock]::new()
$t.FontFamily = 'Microsoft YaHei UI'
$t.FontSize = 14
$t.Foreground = '#F3F7FF'
$t.TextAlignment = 'Center'
$t.VerticalAlignment = 'Center'
$b.Child = $t
$w.Content = $b

function Get-ClockRect {
    $r = [BeijingPosition+Rect]::new()
    if (![BeijingPosition]::GetWindowRect($handle,[ref]$r)) { throw 'Window unavailable' }
    [Drawing.Rectangle]::FromLTRB($r.X,$r.Y,$r.Right,$r.Bottom)
}
function Save-Position {
    $r = Get-ClockRect
    try {
        @{x=$r.X; y=$r.Y; locked=$lockItem.IsChecked; chinese=$script:cn} |
            ConvertTo-Json | Set-Content -LiteralPath $stateFile
    } catch { Write-Warning $_ }
}
function Set-Position($state) {
    # Work in screen coordinates so monitors left of the primary can have negative X.
    $r = Get-ClockRect
    $area = [Windows.Forms.Screen]::PrimaryScreen.WorkingArea
    $x = $area.Right - $r.Width - 8
    $y = $area.Bottom - $r.Height - 6
    if ($null -ne $state.x -and $null -ne $state.y) {
        $r.X = [int]$state.x
        $r.Y = [int]$state.y
        $a = [Windows.Forms.Screen]::FromRectangle($r).WorkingArea
        if ($a.IntersectsWith($r)) {
            $x = [Math]::Clamp($r.X,$a.Left,($a.Right-$r.Width))
            $y = [Math]::Clamp($r.Y,$a.Top,($a.Bottom-$r.Height))
        }
    }
    [void][BeijingPosition]::SetWindowPos($handle,[IntPtr]::Zero,$x,$y,0,0,21)
}
function Update-BeijingDisplay {
    $now = [TimeZoneInfo]::ConvertTimeFromUtc([datetime]::UtcNow,$zone)
    $w.Title = 'Beijing '+$now.ToString('yyyy-MM-dd HH:mm',$zh)
    $t.Text = $labels.City+'  '+$now.ToString('HH:mm',$zh)+[Environment]::NewLine+
        $now.ToString($labels.Date,$(if ($script:cn) {$zh} else {[cultureinfo]'en-US'}))
}
function Show-Clock {
    $tray.Visible = $false
    $w.Show()
    Set-Position (Get-ClockRect)
    Update-BeijingDisplay
}
function Hide-Clock {
    Save-Position
    $tray.Visible = $true
    $w.Hide()
}
$menu = [Windows.Controls.ContextMenu]::new()
$w.ContextMenu = $menu
function Add-ClockItem([scriptblock]$action) {
    $item = [Windows.Controls.MenuItem]::new()
    $item.Add_Click($action)
    [void]$menu.Items.Add($item)
    return $item
}
$lockItem = Add-ClockItem { Save-Position }
$lockItem.IsCheckable = $true
$resetItem = Add-ClockItem { Set-Position $null; Save-Position }
$languageItem = Add-ClockItem { $script:cn = !$script:cn; Set-Language; Save-Position }
$hideItem = Add-ClockItem { Hide-Clock }
[void]$menu.Items.Add([Windows.Controls.Separator]::new())
$exitItem = Add-ClockItem { $w.Close() }
$tray = [Windows.Forms.NotifyIcon]::new()
$tray.Icon = [Drawing.SystemIcons]::Application
$tray.ContextMenuStrip = [Windows.Forms.ContextMenuStrip]::new()
$showItem = $tray.ContextMenuStrip.Items.Add(' ')
$showItem.Add_Click({ Show-Clock })
$trayExit = $tray.ContextMenuStrip.Items.Add(' ')
$trayExit.Add_Click({ $w.Close() })
$tray.Add_DoubleClick({ Show-Clock })
function Set-Language {
    $script:labels = Import-PowerShellDataFile (Join-Path $PSScriptRoot $(if ($script:cn) {'zh-CN.psd1'} else {'en.psd1'}))
    $lockItem.Header = $labels.Lock
    $resetItem.Header = $labels.Reset
    $languageItem.Header = $labels.Language
    $hideItem.Header = $labels.Hide
    $exitItem.Header = $trayExit.Text = $labels.Exit
    $showItem.Text = $labels.Show
    $tray.Text = $labels.Name
    $t.ToolTip = $labels.Tip
    Update-BeijingDisplay
}
$w.Add_MouseLeftButtonDown({
    if (!$lockItem.IsChecked) { $w.DragMove(); Save-Position }
})
$timer = [Windows.Threading.DispatcherTimer]::new()
$timer.Interval = [TimeSpan]::FromMilliseconds(500)
$timer.Add_Tick({
    if ($quitEvent.WaitOne(0)) { $w.Close(); return }
    if ($showEvent.WaitOne(0)) { Show-Clock }
    if ($w.IsVisible) { Update-BeijingDisplay }
})
$w.Add_Closed({
    $timer.Stop()
    $tray.Dispose()
    $w.Dispatcher.InvokeShutdown()
})
$state = $null
if (Test-Path -LiteralPath $stateFile) {
    try { $state = Get-Content -Raw -LiteralPath $stateFile | ConvertFrom-Json } catch { Write-Warning $_ }
}
if ($null -ne $state.chinese) { $cn = [bool]$state.chinese }
$lockItem.IsChecked = [bool]$state.locked
Set-Language
$handle = [Windows.Interop.WindowInteropHelper]::new($w).EnsureHandle()
$w.Show()
Set-Position $state
$timer.Start()
try { [Windows.Threading.Dispatcher]::Run() }
finally { $mutex.ReleaseMutex(); $mutex.Dispose() }
