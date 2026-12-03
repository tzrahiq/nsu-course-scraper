@echo off
setlocal
title NSU RDS Extension - 1-Click Updater

echo =======================================================
echo       NSU Course Extension - Fetching Updates
echo =======================================================
echo.

set "DESKTOP_DIR=%USERPROFILE%\Desktop"
for /f "usebackq delims=" %%D in (`powershell -NoProfile -Command "[Environment]::GetFolderPath('Desktop')"`) do (
    if not "%%D"=="" set "DESKTOP_DIR=%%D"
)

:: Detect installation target directory
if exist "%~dp0extension\manifest.json" (
    set "TARGET_DIR=%~dp0extension"
    echo [INFO] Detected project workspace extension folder.
) else if exist "%~dp0manifest.json" (
    set "TARGET_DIR=%~dp0"
    echo [INFO] Detected current extension folder.
) else if exist "%DESKTOP_DIR%\NSU_Course_Extension\manifest.json" (
    set "TARGET_DIR=%DESKTOP_DIR%\NSU_Course_Extension"
    echo [INFO] Detected Desktop extension folder.
) else if exist "%USERPROFILE%\Desktop\NSU_Course_Extension\manifest.json" (
    set "TARGET_DIR=%USERPROFILE%\Desktop\NSU_Course_Extension"
    echo [INFO] Detected Desktop extension folder.
) else (
    set "TARGET_DIR=%DESKTOP_DIR%\NSU_Course_Extension"
    echo [INFO] Target folder not found. Installing directly to:
    echo        %DESKTOP_DIR%\NSU_Course_Extension
    if not exist "%TARGET_DIR%" mkdir "%TARGET_DIR%"
)

if "%TARGET_DIR:~-1%"=="\" set "TARGET_DIR=%TARGET_DIR:~0,-1%"
echo Target: "%TARGET_DIR%"
echo.

set "ZIP_PATH=%TEMP%\nsu_ext_update.zip"
set "EXTRACT_DIR=%TEMP%\nsu_ext_update_extract"

if exist "%ZIP_PATH%" del /F /Q "%ZIP_PATH%" >nul 2>nul
if exist "%EXTRACT_DIR%" rmdir /S /Q "%EXTRACT_DIR%" >nul 2>nul

set "NSU_ZIP=%ZIP_PATH%"
set "NSU_EXTRACT=%EXTRACT_DIR%"
set "NSU_TARGET=%TARGET_DIR%"

echo [1/3] Downloading latest code from GitHub...
powershell -NoProfile -ExecutionPolicy Bypass -Command "try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12; $ProgressPreference = 'SilentlyContinue'; Invoke-WebRequest -Uri 'https://github.com/tzrahiq/nsu-course-scraper/archive/refs/heads/main.zip' -OutFile $env:NSU_ZIP -UseBasicParsing } catch { Write-Host ('[ERROR] ' + $_.Exception.Message) -ForegroundColor Red; exit 1 }"
if %ERRORLEVEL% neq 0 (
    echo.
    echo [ERROR] Download failed from GitHub.
    echo [HINT] Check your internet connection and verify the GitHub repo is Public.
    pause
    exit /b 1
)
if not exist "%ZIP_PATH%" (
    echo.
    echo [ERROR] Download file was not created. Please check your internet connection.
    pause
    exit /b 1
)

echo [2/3] Updating extension files...
powershell -NoProfile -ExecutionPolicy Bypass -Command "Expand-Archive -LiteralPath $env:NSU_ZIP -DestinationPath $env:NSU_EXTRACT -Force"
if %ERRORLEVEL% neq 0 (
    echo.
    echo [ERROR] Failed to unpack archive.
    pause
    exit /b 1
)

if exist "%EXTRACT_DIR%\nsu-course-scraper-main\extension\manifest.json" (
    powershell -NoProfile -ExecutionPolicy Bypass -Command "Copy-Item -Path (Join-Path $env:NSU_EXTRACT 'nsu-course-scraper-main\extension\*') -Destination $env:NSU_TARGET -Recurse -Force"
    if %ERRORLEVEL% neq 0 (
        echo [ERROR] Failed to copy extension files to "%TARGET_DIR%".
        pause
        exit /b 1
    )
    echo [INFO] Successfully copied all extension files.
) else (
    echo [ERROR] Could not locate extension files in archive.
    pause
    exit /b 1
)

:: Save latest commit SHA so AutoSync stays aligned
powershell -NoProfile -ExecutionPolicy Bypass -Command "try { $r = Invoke-RestMethod -Uri 'https://api.github.com/repos/tzrahiq/nsu-course-scraper/commits/main' -Headers @{'User-Agent'='NSUUpdater'} -TimeoutSec 10; Set-Content -LiteralPath (Join-Path $env:NSU_TARGET '.last_commit') -Value $r.sha -Force } catch {}"

echo [3/3] Cleaning up temporary files...
del /F /Q "%ZIP_PATH%" >nul 2>nul
rmdir /S /Q "%EXTRACT_DIR%" >nul 2>nul

echo.
echo =======================================================
echo   SUCCESS! Extension files updated to latest version!
echo =======================================================
echo.
echo To apply updates in Google Chrome:
echo   - If you are on NSU RDS, click "Reload Extension"
echo     on the blue page banner, OR press Refresh (F5).
echo   - Or go to chrome://extensions and click the reload icon
echo     on "NSU Course Scraper ^& Filter".
echo =======================================================
echo.
pause
