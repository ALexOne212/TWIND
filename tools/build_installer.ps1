# Builds the Windows installer for TWIND.
#
#   powershell -ExecutionPolicy Bypass -File tools\build_installer.ps1
#
# Requirements (development machine only):
#   * .NET Framework 4.x C# compiler (csc.exe, ships with Windows)
#   * Inno Setup 6 (ISCC.exe) — https://jrsoftware.org/isdl.php
#   * Android SDK Platform-Tools (adb.exe + AdbWinApi.dll + AdbWinUsbApi.dll)
#
# Output: releases\TWIND-Setup-0.1.0+10.exe (+ .sha256)

param(
    [string]$Iscc = "C:\dev\tools\innosetup\ISCC.exe",
    [string]$AdbDir = ""
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

if (-not $AdbDir) {
    if ($env:ANDROID_HOME) { $AdbDir = Join-Path $env:ANDROID_HOME "platform-tools" }
    elseif ($env:ANDROID_SDK_ROOT) { $AdbDir = Join-Path $env:ANDROID_SDK_ROOT "platform-tools" }
    else { $AdbDir = "C:\dev\sdk\android\platform-tools" }
}

$cscCandidates = @(
    "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe",
    "$env:WINDIR\Microsoft.NET\Framework\v4.0.30319\csc.exe"
)
$csc = $cscCandidates | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $csc) { throw "csc.exe (.NET Framework 4.x) не найден." }
if (-not (Test-Path $Iscc)) { throw "ISCC.exe не найден: $Iscc" }
foreach ($n in @("adb.exe", "AdbWinApi.dll", "AdbWinUsbApi.dll")) {
    if (-not (Test-Path (Join-Path $AdbDir $n))) { throw "Не найден $n в $AdbDir" }
}

$apk = Join-Path $root "releases\twind-v0.1.0+10-release.apk"
$ico = Join-Path $root "assets\branding\app_icon.ico"
foreach ($f in @($apk, $ico, (Join-Path $root "installer\RideOnPhoneInstall.cs"), (Join-Path $root "installer\rideon.iss"))) {
    if (-not (Test-Path $f)) { throw "Не найден обязательный файл: $f" }
}

$payload = Join-Path $root "installer\build\payload"
if (Test-Path (Join-Path $root "installer\build")) {
    Remove-Item (Join-Path $root "installer\build") -Recurse -Force
}
New-Item -ItemType Directory -Path $payload -Force | Out-Null

Write-Host "==> Компиляция TwindPhoneInstall.exe"
& $csc /nologo /target:winexe /optimize+ /codepage:65001 `
    "/win32icon:$ico" `
    "/out:$payload\TwindPhoneInstall.exe" `
    /r:System.dll /r:System.Drawing.dll /r:System.Windows.Forms.dll `
    (Join-Path $root "installer\RideOnPhoneInstall.cs")
if ($LASTEXITCODE -ne 0) { throw "csc завершился с кодом $LASTEXITCODE" }

Write-Host "==> Подготовка payload (adb)"
Copy-Item (Join-Path $AdbDir "adb.exe") $payload -Force
Copy-Item (Join-Path $AdbDir "AdbWinApi.dll") $payload -Force
Copy-Item (Join-Path $AdbDir "AdbWinUsbApi.dll") $payload -Force

Write-Host "==> Сборка установщика Inno Setup"
$outDir = Join-Path $root "installer\build\out"
New-Item -ItemType Directory -Path $outDir -Force | Out-Null
& $Iscc (Join-Path $root "installer\rideon.iss")
if ($LASTEXITCODE -ne 0) { throw "ISCC завершился с кодом $LASTEXITCODE" }

$builtSetup = Join-Path $root "installer\build\out\TWIND-Setup-0.1.0+10.exe"
$setup = Join-Path $root "releases\TWIND-Setup-0.1.0+10.exe"
if (-not (Test-Path $builtSetup)) { throw "Установщик не создан: $builtSetup" }
Copy-Item -LiteralPath $builtSetup -Destination $setup -Force
$item = Get-Item $setup
$hash = (Get-FileHash $setup -Algorithm SHA256).Hash.ToLower()
"$hash  $($item.Name)" | Out-File -FilePath "$setup.sha256" -Encoding ascii

Write-Host ""
Write-Host ("Готово: {0}" -f $item.FullName)
Write-Host ("Размер: {0} байт ({1:N1} МБ)" -f $item.Length, ($item.Length / 1MB))
Write-Host ("SHA-256: {0}" -f $hash)
