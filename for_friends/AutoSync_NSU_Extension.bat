@echo off
setlocal
title NSU RDS Extension - Real-Time AutoSync Daemon

echo =======================================================
echo    NSU Extension AutoSync - Real-Time Sync Daemon
echo =======================================================
echo.

set "DESKTOP_DIR=%USERPROFILE%\Desktop"
for /f "usebackq delims=" %%D in (`powershell -NoProfile -Command "[Environment]::GetFolderPath('Desktop')"`) do (
    if not "%%D"=="" set "DESKTOP_DIR=%%D"
)

:: Detect installation target directory
if exist "%~dp0extension\manifest.json" (
    set "TARGET_DIR=%~dp0extension"
    echo [INFO] Syncing project workspace extension folder.
) else if exist "%~dp0manifest.json" (
    set "TARGET_DIR=%~dp0"
    echo [INFO] Syncing current extension folder.
) else if exist "%DESKTOP_DIR%\NSU_Course_Extension\manifest.json" (
    set "TARGET_DIR=%DESKTOP_DIR%\NSU_Course_Extension"
    echo [INFO] Syncing Desktop extension folder.
) else if exist "%USERPROFILE%\Desktop\NSU_Course_Extension\manifest.json" (
    set "TARGET_DIR=%USERPROFILE%\Desktop\NSU_Course_Extension"
    echo [INFO] Syncing Desktop extension folder.
) else (
    set "TARGET_DIR=%DESKTOP_DIR%\NSU_Course_Extension"
    echo [INFO] Target folder not found. Initializing:
    echo        %DESKTOP_DIR%\NSU_Course_Extension
    if not exist "%TARGET_DIR%" mkdir "%TARGET_DIR%"
)

if "%TARGET_DIR:~-1%"=="\" set "TARGET_DIR=%TARGET_DIR:~0,-1%"
echo Target: "%TARGET_DIR%"
echo Watching for updates from GitHub (tzrahiq/nsu-course-scraper)...
echo Keep this window open or minimized while using the extension.
echo Press Ctrl+C at any time to stop.
echo.

set "NSU_SELF=%~f0"
set "NSU_TARGET=%TARGET_DIR%"

powershell -NoProfile -ExecutionPolicy Bypass -Command "& ([scriptblock]::Create(((Get-Content -Raw -LiteralPath $env:NSU_SELF) -split ('::' + '___PS_START___'), 2)[1]))"
if %ERRORLEVEL% neq 0 (
    echo.
    echo [ERROR] AutoSync exited unexpectedly with code %ERRORLEVEL%.
    pause
)
exit /b %ERRORLEVEL%

::___PS_START___
$ErrorActionPreference = 'Stop'
$targetDir = $env:NSU_TARGET
if (-not (Test-Path -LiteralPath $targetDir)) {
    New-Item -ItemType Directory -Path $targetDir -Force | Out-Null
}
$commitFile = Join-Path $targetDir '.last_commit'
$apiUrl = 'https://api.github.com/repos/tzrahiq/nsu-course-scraper/commits/main'
$zipUrl = 'https://github.com/tzrahiq/nsu-course-scraper/archive/refs/heads/main.zip'
$tempRoot = [System.IO.Path]::GetTempPath()
$tempZip = Join-Path $tempRoot 'nsu_autosync.zip'
$tempExtract = Join-Path $tempRoot 'nsu_autosync_ext'

[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
Write-Host '[INFO] AutoSync daemon running. Polling GitHub every 30 seconds...' -ForegroundColor Cyan

$firstCheck = $true
while ($true) {
    $time = (Get-Date).ToString('HH:mm:ss')
    try {
        $res = Invoke-RestMethod -Uri $apiUrl -Headers @{'User-Agent'='NSUAutoSync'; 'Cache-Control'='no-cache'} -TimeoutSec 15
        $latestSha = ($res.sha).Trim()
        $lastSha = if (Test-Path -LiteralPath $commitFile) { (Get-Content -LiteralPath $commitFile -Raw).Trim() } else { '' }

        if ($latestSha -and ($latestSha -ne $lastSha)) {
            $shortSha = $latestSha.Substring(0, [Math]::Min(7, $latestSha.Length))
            Write-Host "[$time] [UPDATE] New update detected ($shortSha) - Downloading..." -ForegroundColor Yellow
            $ProgressPreference = 'SilentlyContinue'
            if (Test-Path -LiteralPath $tempZip) { Remove-Item -LiteralPath $tempZip -Force }
            Invoke-WebRequest -Uri $zipUrl -OutFile $tempZip -UseBasicParsing -TimeoutSec 30
            if (Test-Path -LiteralPath $tempExtract) { Remove-Item -LiteralPath $tempExtract -Recurse -Force }
            Expand-Archive -LiteralPath $tempZip -DestinationPath $tempExtract -Force
            $srcDir = Join-Path $tempExtract 'nsu-course-scraper-main\extension'
            if (Test-Path -LiteralPath $srcDir) {
                Copy-Item -Path (Join-Path $srcDir '*') -Destination $targetDir -Recurse -Force
                Set-Content -LiteralPath $commitFile -Value $latestSha -Force
                Write-Host "[$time] [OK] Extension updated successfully ($shortSha)! Click 'Reload Extension' on RDS or in chrome://extensions." -ForegroundColor Green
            } else {
                Write-Host "[$time] [WARN] Could not locate extension folder in downloaded archive." -ForegroundColor Red
            }
            if (Test-Path -LiteralPath $tempZip) { Remove-Item -LiteralPath $tempZip -Force }
            if (Test-Path -LiteralPath $tempExtract) { Remove-Item -LiteralPath $tempExtract -Recurse -Force }
        } elseif ($firstCheck -and $latestSha) {
            $shortSha = $latestSha.Substring(0, [Math]::Min(7, $latestSha.Length))
            Write-Host "[$time] [OK] Already up to date ($shortSha). Watching for new commits..." -ForegroundColor Green
        }
        $firstCheck = $false
    } catch {
        Write-Host "[$time] [WARN] GitHub check failed: $($_.Exception.Message) - Retrying in 30s..." -ForegroundColor DarkYellow
    }
    Start-Sleep -Seconds 30
}
