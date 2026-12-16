#requires -Version 7.2
$ErrorActionPreference='Stop'
$dir=Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString())
[void](New-Item -ItemType Directory $dir)
try {
    Copy-Item "$PSScriptRoot\*.psd1" $dir
    $file=Join-Path $dir clock.ps1
    $src=(Get-Content "$PSScriptRoot\clock.ps1" -Raw).Replace('BeijingDesktopClockV1',(Split-Path $dir -Leaf))
    $probe=@'
function Press-Item($item) {
    $item.RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.MenuItem]::ClickEvent))
}
$timer.Add_Tick({
    try {
        if ($env:BEIJING_CLOCK_TEST -eq 'restore') {
            $r=Get-ClockRect
            if (!$lockItem.IsChecked -or !$cn -or $r.X -ne 100 -or $r.Y -ne 120) { throw "Restore failed $r" }
            Press-Item $resetItem
            Press-Item $exitItem
            return
        }
        if (!$script:waiting) {
            Press-Item $languageItem
            if ($hideItem.Header -ne '隐藏到通知区') { throw 'Language failed' }
            $lockItem.IsChecked=$true
            Set-Position @{x=100;y=120}
            Press-Item $hideItem
            if ($w.IsVisible -or !$tray.Visible) { throw 'Hide failed' }
            $showItem.PerformClick()
            if (!$w.IsVisible) { throw 'Tray failed' }
            Press-Item $hideItem
            $script:waiting=$true
            $p=Start-Process pwsh.exe -WindowStyle Hidden -ArgumentList ('-NoProfile -STA -File "'+$PSCommandPath+'"') -PassThru
            if (!$p.WaitForExit(5000) -or $p.ExitCode) { throw 'Second launch failed' }
        } else {
            if (!$w.IsVisible -or $tray.Visible) { throw 'Show failed' }
            Press-Item $exitItem
        }
    } catch {
        [Console]::Error.WriteLine($_.Exception.ToString())
        [Environment]::Exit(1)
    }
})
'@
    $src.Replace('$timer.Start()',($probe+[Environment]::NewLine+'$timer.Start()')) | Set-Content $file
    foreach ($step in 'hide','restore') {
        $env:BEIJING_CLOCK_TEST=$step
        $p=Start-Process pwsh.exe -WindowStyle Hidden -PassThru -ArgumentList ('-NoProfile -STA -File "'+$file+'"') -RedirectStandardError "$dir\error.txt"
        if (!$p.WaitForExit(15000)) { throw "Timeout in $dir" }
        if ($p.ExitCode -or (Get-Item "$dir\error.txt").Length) { throw (Get-Content "$dir\error.txt" -Raw) }
        Write-Host "$step passed"
    }
} finally {
    Remove-Item Env:BEIJING_CLOCK_TEST -ErrorAction SilentlyContinue
    foreach ($name in 'clock.ps1','position.json','en.psd1','zh-CN.psd1','error.txt') {
        $path=Join-Path $dir $name
        if (Test-Path -LiteralPath $path) { Remove-Item -LiteralPath $path }
    }
    [IO.Directory]::Delete($dir)
}
