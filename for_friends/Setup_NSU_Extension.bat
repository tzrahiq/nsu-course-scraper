@echo off
setlocal
title NSU RDS Extension - Friend Auto-Installer

echo =======================================================
echo   NSU Course Scraper ^& Routine Builder - Quick Setup
echo =======================================================
echo.
echo Setting up the extension directly on your Desktop...
echo (No Git or Python required)
echo.

set "DESKTOP_DIR=%USERPROFILE%\Desktop"
for /f "usebackq delims=" %%D in (`powershell -NoProfile -Command "[Environment]::GetFolderPath('Desktop')"`) do (
    if not "%%D"=="" set "DESKTOP_DIR=%%D"
)

set "TARGET_DIR=%DESKTOP_DIR%\NSU_Course_Extension"
set "ZIP_PATH=%TEMP%\nsu_ext_repo.zip"
set "EXTRACT_DIR=%TEMP%\nsu_ext_extract"

if exist "%ZIP_PATH%" del /F /Q "%ZIP_PATH%" >nul 2>nul
if exist "%EXTRACT_DIR%" rmdir /S /Q "%EXTRACT_DIR%" >nul 2>nul

set "NSU_ZIP=%ZIP_PATH%"
set "NSU_EXTRACT=%EXTRACT_DIR%"
set "NSU_TARGET=%TARGET_DIR%"

echo [1/4] Downloading latest extension from GitHub...
powershell -NoProfile -ExecutionPolicy Bypass -Command "try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12; $ProgressPreference = 'SilentlyContinue'; Invoke-WebRequest -Uri 'https://github.com/tzrahiq/nsu-course-scraper/archive/refs/heads/main.zip' -OutFile $env:NSU_ZIP -UseBasicParsing } catch { Write-Host ('[ERROR] ' + $_.Exception.Message) -ForegroundColor Red; exit 1 }"
if %ERRORLEVEL% neq 0 (
    echo.
    echo [ERROR] Failed to download extension from GitHub.
    echo [HINT] Check your internet connection and verify the GitHub repo is Public.
    pause
    exit /b 1
)
if not exist "%ZIP_PATH%" (
    echo.
    echo [ERROR] Download file was not created. Please check your internet connection!
    pause
    exit /b 1
)

echo [2/4] Extracting extension files...
powershell -NoProfile -ExecutionPolicy Bypass -Command "Expand-Archive -LiteralPath $env:NSU_ZIP -DestinationPath $env:NSU_EXTRACT -Force"
if %ERRORLEVEL% neq 0 (
    echo.
    echo [ERROR] Failed to unpack archive!
    pause
    exit /b 1
)

if not exist "%EXTRACT_DIR%\nsu-course-scraper-main\extension\manifest.json" (
    echo.
    echo [ERROR] Could not locate extension directory inside archive!
    pause
    exit /b 1
)

if not exist "%TARGET_DIR%" mkdir "%TARGET_DIR%"
powershell -NoProfile -ExecutionPolicy Bypass -Command "Copy-Item -Path (Join-Path $env:NSU_EXTRACT 'nsu-course-scraper-main\extension\*') -Destination $env:NSU_TARGET -Recurse -Force"
if %ERRORLEVEL% neq 0 (
    echo.
    echo [ERROR] Failed to copy extension files to %TARGET_DIR%!
    pause
    exit /b 1
)

:: Also copy Update and AutoSync scripts directly to Desktop for quick access
if exist "%EXTRACT_DIR%\nsu-course-scraper-main\Update_NSU_Extension.bat" (
    copy /Y "%EXTRACT_DIR%\nsu-course-scraper-main\Update_NSU_Extension.bat" "%DESKTOP_DIR%\" >nul
)
if exist "%EXTRACT_DIR%\nsu-course-scraper-main\AutoSync_NSU_Extension.bat" (
    copy /Y "%EXTRACT_DIR%\nsu-course-scraper-main\AutoSync_NSU_Extension.bat" "%DESKTOP_DIR%\" >nul
)

:: Save initial commit SHA
powershell -NoProfile -ExecutionPolicy Bypass -Command "try { $r = Invoke-RestMethod -Uri 'https://api.github.com/repos/tzrahiq/nsu-course-scraper/commits/main' -Headers @{'User-Agent'='NSUSetup'} -TimeoutSec 10; Set-Content -LiteralPath (Join-Path $env:NSU_TARGET '.last_commit') -Value $r.sha -Force } catch {}"

echo [3/4] Cleaning up temporary files...
del /F /Q "%ZIP_PATH%" >nul 2>nul
rmdir /S /Q "%EXTRACT_DIR%" >nul 2>nul

echo [4/4] Launching Chrome Extensions page...
start "" chrome.exe "chrome://extensions" 2>nul

echo.
echo =======================================================
echo               INSTALLATION COMPLETE!
echo =======================================================
echo.
echo Extension folder created at:
echo   %TARGET_DIR%
echo.
echo Final 2 steps in Google Chrome:
echo   1. Turn ON "Developer mode" (toggle in top right corner).
echo   2. Click "Load unpacked" (top left button) and select:
echo      Desktop -^> NSU_Course_Extension
echo.
echo -------------------------------------------------------
echo REAL-TIME UPDATES FOR FRIENDS:
echo   - Run "AutoSync_NSU_Extension.bat" on your Desktop to
echo     auto-sync new features the moment they are pushed!
echo   - Or double-click "Update_NSU_Extension.bat" anytime.
echo =======================================================
echo.
pause
