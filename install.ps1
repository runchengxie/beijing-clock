#requires -Version 7.2
param(
    [string]$Directory = "$env:LOCALAPPDATA\Programs\BeijingClock",
    [switch]$Uninstall
)
$ErrorActionPreference = 'Stop'
$exe = Join-Path $PSHOME 'pwsh.exe'
$file = Join-Path $Directory 'clock.ps1'
$links = @(
    (Join-Path ([Environment]::GetFolderPath('Programs')) 'Beijing Clock 北京时间.lnk')
    (Join-Path ([Environment]::GetFolderPath('Startup')) 'Beijing Clock.lnk')
)
$shell = New-Object -ComObject WScript.Shell
$names = 'clock.ps1','en.psd1','zh-CN.psd1'
foreach ($link in $links) {
    if ((Test-Path -LiteralPath $link) -and !$shell.CreateShortcut($link).Arguments.Contains('"'+$file+'"')) {
        throw "Another shortcut exists at $link"
    }
}
$marker = Join-Path $Directory '.beijing-clock'
if (Test-Path -LiteralPath $marker) {
    & $exe -NoProfile -STA -File $file -Quit
    if ($LASTEXITCODE) { throw 'Could not stop clock' }
} elseif ($Uninstall) {
    throw "No installation in $Directory"
} else {
    foreach ($name in $names) {
        if (Test-Path -LiteralPath (Join-Path $Directory $name)) { throw "File already exists $name" }
    }
}
if ($Uninstall) {
    foreach ($path in ($links + @($marker) + @($names | ForEach-Object { Join-Path $Directory $_ }))) {
        if (Test-Path -LiteralPath $path) { Remove-Item -LiteralPath $path }
    }
    return
}
[void][IO.Directory]::CreateDirectory($Directory)
foreach ($name in $names) { Copy-Item -LiteralPath (Join-Path $PSScriptRoot $name) -Destination $Directory }
Set-Content -LiteralPath $marker -Value 'Beijing Clock'
$arguments = '-NoLogo -NoProfile -NonInteractive -STA -WindowStyle Hidden -File "'+$file+'"'
foreach ($link in $links) {
    $sc = $shell.CreateShortcut($link)
    $sc.TargetPath = $exe
    $sc.Arguments = $arguments
    if ($link -eq $links[1]) { $sc.Arguments += ' -AutoStart' }
    $sc.IconLocation = "$env:WINDIR\System32\timedate.cpl,0"
    $sc.WorkingDirectory = $Directory
    $sc.WindowStyle = 7
    $sc.Save()
}
Start-Process $exe -WindowStyle Hidden -ArgumentList $arguments
