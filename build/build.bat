@echo off
REM ============================================================================
REM SecureChat Build Script
REM Company: Klixa
REM Builds: Windows Server EXE, Android APK
REM ============================================================================
setlocal enabledelayedexpansion

echo.
echo === SecureChat Build Script ===
echo.

REM ---- Check prerequisites ----
where node >nul 2>nul
if %ERRORLEVEL% NEQ 0 (
    echo [ERROR] Node.js not found. Install from https://nodejs.org/
    exit /b 1
)

where java >nul 2>nul
if %ERRORLEVEL% NEQ 0 (
    echo [WARN] Java not found. APK build will be skipped.
    set BUILD_APK=0
) else (
    set BUILD_APK=1
)

REM ---- 1. Build Windows Server EXE ----
echo [1/3] Building Windows Server EXE...
cd /d "%~dp0..\backend"
if !ERRORLEVEL! NEQ 0 (
    echo [ERROR] Backend directory not found.
    exit /b 1
)

call npm install
if !ERRORLEVEL! NEQ 0 (
    echo [ERROR] npm install failed.
    exit /b 1
)

call npx pkg src/server.js --targets node18-win-x64 --output "..\build\SecureChat-Server.exe" --compress GZip
if !ERRORLEVEL! NEQ 0 (
    echo [ERROR] pkg build failed.
    exit /b 1
)
echo [OK] Server EXE built: ..\build\SecureChat-Server.exe

REM ---- 2. Build Android APK ----
echo [2/3] Building Android APK...
cd /d "%~dp0..\mobile\android"

if %BUILD_APK% EQU 1 (
    set ANDROID_HOME=%ANDROID_HOME%
    if "!ANDROID_HOME!"=="" (
        echo [WARN] ANDROID_HOME not set. Skipping APK build.
    ) else (
        call .\gradlew.bat assembleDebug --no-daemon
        if !ERRORLEVEL! NEQ 0 (
            echo [WARN] APK build failed. Check Gradle output above.
        ) else (
            echo [OK] APK built: app\build\outputs\apk\debug\
        )
    )
) else (
    echo [SKIP] Java not found. APK build skipped.
)

REM ---- 3. Verify builds ----
echo [3/3] Verifying builds...
cd /d "%~dp0.."
set EXE_FILE="build\SecureChat-Server.exe"
if exist %EXE_FILE% (
    for %%f in (%EXE_FILE%) do echo [OK] EXE: %%~ff (%%~zf bytes)
) else (
    echo [WARN] EXE not found.
)

echo.
echo === Build complete ===
pause
