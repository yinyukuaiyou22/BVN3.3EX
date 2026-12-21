@echo off
chcp 65001 >nul
:: 2026-11-18: chcp must be the very first thing in this file.
:: This file is UTF-8; Chinese text placed BEFORE chcp 65001 is parsed as GBK
:: and its tail bytes get executed as commands ("'...' is not recognized").

::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
::
:: Copyright (C) 2021-2026, 5DPLAY Game Studio
:: All rights reserved.
::
:: This program is free software: you can redistribute it and/or modify
:: it under the terms of the GNU General Public License as published by
:: the Free Software Foundation, either version 3 of the License, or
:: (at your option) any later version.
::
:: This program is distributed in the hope that it will be useful,
:: but WITHOUT ANY WARRANTY; without even the implied warranty of
:: MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
:: GNU General Public License for more details.
::
:: You should have received a copy of the GNU General Public License
:: along with this program.  If not, see <http://www.gnu.org/licenses/>.
::
::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
::
:: debug_mob.bat [min|full|restore] [pack|device-id]
:: No target: choose an online device interactively. "pack" skips ADB.
setlocal DisableDelayedExpansion
set "BAT_HOME=%~dp0"
for %%I in ("%~dp0..\..") do set "PROJ=%%~fI"
set "TEST_DIR=%PROJ%\tools\Test"
set "TARGET=%~2"
set "RESULT=1"

:: ---- Mode ----
set "MODE=%~1"
if "%MODE%"=="" set "MODE=min"
if /i "%MODE%"=="min"     goto MODE_OK
if /i "%MODE%"=="full"    goto MODE_OK
if /i "%MODE%"=="restore" goto DEPLOY
echo [ERROR] unknown mode: %MODE%
echo   usage: debug_mob.bat [min ^| full ^| restore]
goto END
:MODE_OK

call :ECHO_LANG :TITLE ""

:: ---- Auto-detect or verify FLEX_HOME ----
:: Always prefer local SDK over environment variable
set "SDK_HOME=%PROJ%\flex4.16.1-air51.0.1.1"
set "FALLBACK=%PROJ%\AIRSDK_51.1.2"

if exist "%SDK_HOME%\bin\adt.bat" (
    set "FLEX_HOME=%SDK_HOME%"
    echo [AUTO] FLEX_HOME detected: %SDK_HOME%
    goto FLEX_OK
)
if exist "%FALLBACK%\bin\adt.bat" (
    set "FLEX_HOME=%FALLBACK%"
    echo [AUTO] FLEX_HOME fallback: %FALLBACK%
    goto FLEX_OK
)
call :ECHO_LANG :UNDEFINE "FLEX_HOME"
goto END
:FLEX_OK
call :EXIST "%FLEX_HOME%" || goto END
echo FLEX_HOME: %FLEX_HOME%

set FLEX_BIN=%FLEX_HOME%\bin
call :EXIST "%FLEX_BIN%" || goto END

set "ADT=%FLEX_BIN%\adt.bat"
set "CERT=%FLEX_BIN%\mycert.p12"

:: ---- Signing password: optional, defaults to the bundled one for one-click packaging ----
:: BVN_KEYSTORE_PASS (when set) always wins; otherwise fall back to the default below,
:: restoring the pre-refactor one-click behavior (password was historically hardcoded here).
if not defined BVN_KEYSTORE_PASS set "BVN_KEYSTORE_PASS=yinyu7798"

:: ---- Auto-detect Android SDK ----
set "ANDROID_SDK="
for %%d in ("%ANDROID_HOME%" "%ANDROID_SDK_ROOT%" "D:\Android\SDK" "C:\Android\SDK" "E:\Android\SDK") do (
    if not "%%~d"=="" if exist "%%~d\platforms" (
        if not defined ANDROID_SDK set "ANDROID_SDK=%%~d"
    )
)
if not defined ANDROID_SDK (
    echo [ERROR] Android SDK not found! Set ANDROID_HOME or place SDK at D:\Android\SDK
    goto END
)
echo [AUTO] ANDROID_SDK: %ANDROID_SDK%

:: AIR 51's legacy main-dex list is rejected by Build Tools 36.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%BAT_HOME%debug-sdk.ps1"
if errorlevel 1 goto END
set "ANDROID_SDK=%LOCALAPPDATA%\BVN\air-sdk33"

:: ---- Paths ----
set "SWF_FILE=%TEST_DIR%\launch.swf"
set "APP_XML=%TEST_DIR%\application.xml"
set "MIN_DIR=%TEST_DIR%\min_assets"

echo =============================================
echo   MODE: %MODE%
echo =============================================

:: ---- APK target name (full keeps the release artifact name) ----
set "APK_FILE=%TEST_DIR%\bvn_min.apk"
if /i "%MODE%"=="full" set "APK_FILE=%TEST_DIR%\bvn.apk"
echo [MODE] output: %APK_FILE%

:: ---- Build SWF ----
call :ECHO_LANG :BUILD_MSG ""
call "%PROJ%\build.bat"
if %errorlevel% neq 0 (
    call :ECHO_LANG :BUILD_FAIL ""
    goto END
)
call :EXIST "%SWF_FILE%" || goto END
call :EXIST "%APP_XML%" || goto END

:: ---- Package APK ----
call :ECHO_LANG :PACKAGE_MSG ""
call :EXIST "%ADT%" || goto END
cd /d "%TEST_DIR%"

if /i "%MODE%"=="min" goto PACK_MIN

:: ================= full package =================
:: ---- Pre-check: every packaged path must exist, otherwise ADT prints usage and exits 2 ----
:: Historical failures this guard catches early:
::   1. ExternalSample.swf/.png were moved out of assets/ to tools\Test\external-sample\;
::      stale -C entries made ADT fail with "no such file" + usage dump -> exit 2.
::   2. assets\config\ packed as a whole directory hits backup\trash_unused\*.png
::      (1388 files, 540 with CJK names) -> ADT exit 12.
::      Only the 7 runtime-consumed XMLs are packed instead. (backup/ is user data - not deleted.)
set PACK_MISSING=0
for %%f in (
    "assets\effect.swf"
    "assets\movelist.jpg"
    "assets\sounds"
    "assets\font"
    "assets\config\preload.xml"
    "assets\config\fighter.xml"
    "assets\config\assist.xml"
    "assets\config\select.xml"
    "assets\config\salect.xml"
    "assets\config\map.xml"
    "assets\config\mission.xml"
) do (
    if not exist "%%~f" (
        echo [ERROR] Packaged path missing: %%~f
        set PACK_MISSING=1
    )
)
if %PACK_MISSING%==1 (
    echo [ERROR] One or more packaged paths are missing. Fix the whitelist above.
    call :ECHO_LANG :PACKAGE_FAIL ""
    goto END
)

:: ---- Whitelist: effect.swf + movelist.jpg + sounds/ + font/ + 7 runtime config XMLs ----
:: NOTE: a single -C . precedes ALL file args. Multiple -C flags each reset the base dir,
::       so "-C . a\b.xml -C . b.xml" resolves the second against "." and fails "no such file".
call "%ADT%" -package -target apk-captive-runtime -arch armv8 -storetype pkcs12 -keystore "%CERT%" -storepass "%BVN_KEYSTORE_PASS%" "bvn.apk" "application.xml" -platformsdk "%ANDROID_SDK%" -extdir "%TEST_DIR%" "launch.swf" -C . icons assets\effect.swf assets\movelist.jpg assets\sounds assets\font assets\config\preload.xml assets\config\fighter.xml assets\config\assist.xml assets\config\select.xml assets\config\salect.xml assets\config\map.xml assets\config\mission.xml
set ADT_RESULT=%errorlevel%
goto PACK_DONE

:: ================= minimal package =================
:PACK_MIN
if not exist "%MIN_DIR%\assets\config\select.xml" (
    echo [MIN] min_assets not found - trying to generate it...
    pushd "%TEST_DIR%"
    :: 2026-11-18: 直接用 `python` 会命中坏掉的 venv shim（报 failed to locate pyvenv.cfg），
    :: 改用 Windows 启动器 py -3；机器上没有 py 时再退回 python。
    where py >nul 2>nul && (py -3 build_min_assets.py) || (python build_min_assets.py)
    popd
)
if not exist "%MIN_DIR%\assets\config\select.xml" (
    echo [ERROR] %MIN_DIR% is missing.
    echo         Generate it first:  cd tools\Test ^&^& python build_min_assets.py
    call :ECHO_LANG :PACKAGE_FAIL ""
    goto END
)

set PACK_MISSING=0
for %%f in (
    "min_assets\assets\effect.swf"
    "min_assets\assets\movelist.jpg"
    "min_assets\assets\sounds"
    "min_assets\assets\font"
    "min_assets\assets\config"
    "min_assets\assets\fighter"
    "min_assets\assets\face"
    "min_assets\assets\map"
    "min_assets\assets\bgm"
) do (
    if not exist "%%~f" (
        echo [ERROR] Packaged path missing: %%~f
        set PACK_MISSING=1
    )
)
if %PACK_MISSING%==1 (
    echo [ERROR] Minimal payload incomplete. Re-run: python tools\Test\build_min_assets.py
    call :ECHO_LANG :PACKAGE_FAIL ""
    goto END
)

:: Every directory below is already minimal inside min_assets, and every file name is
:: ASCII-only (ADT rejects non-ASCII asset names - measured exit 12).
call "%ADT%" -package -target apk-captive-runtime -arch armv8 -storetype pkcs12 -keystore "%CERT%" -storepass "%BVN_KEYSTORE_PASS%" "bvn_min.apk" "application.xml" -platformsdk "%ANDROID_SDK%" -extdir "%TEST_DIR%" "launch.swf" -C . icons -C min_assets assets\effect.swf assets\movelist.jpg assets\sounds assets\font assets\config assets\fighter assets\face assets\map assets\bgm
set ADT_RESULT=%errorlevel%

:PACK_DONE
if %ADT_RESULT% neq 0 (
    echo [ERROR] ADT packaging failed with code %ADT_RESULT%
    call :ECHO_LANG :PACKAGE_FAIL ""
    goto END
)
call :EXIST "%APK_FILE%" || goto END
for %%A in ("%APK_FILE%") do echo [OK] APK: %%~nxA  %%~zA bytes  %%~tA

set "RESULT=0"
if /i "%TARGET%"=="pack" goto END

:DEPLOY
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%BAT_HOME%deploy-debug.ps1" -Mode "%MODE%" -Target "%TARGET%"
set "RESULT=%errorlevel%"

:END
if /i not "%TARGET%"=="pack" pause
exit /b %RESULT%

:EXIST
:: NOTE: must `exit /b`, not `goto END`. Inside a called subroutine `goto END` only
:: prints the footer and hands control back to the caller, which then keeps running
:: with unset variables. Callers use `call :EXIST "x" || goto END`.
if not exist %1 (
    call :ECHO_LANG :NOT_EXIST %1
    exit /b 1
)
exit /b 0

:ECHO_LANG
for /f "tokens=2 delims=:" %%a in ('chcp') do (
    for /f "tokens=1" %%b in ("%%a") do set CURRENT_CODEPAGE=%%b
)

set SUPPORT_LANG=437 932 936 949
set IS_SUPPORT=0
for %%a in (%SUPPORT_LANG%) do (
    if "%%a"=="%CURRENT_CODEPAGE%" (
        set IS_SUPPORT=1
        goto LANG_CHK
    )
)
:LANG_CHK
if %IS_SUPPORT%==0 (
    set CURRENT_CODEPAGE=437
)

set LANG_BAT=%BAT_HOME%lang\%~n0\%CURRENT_CODEPAGE%.bat
if not exist "%LANG_BAT%" (
    echo ECHO_LANG [N/A]
    goto :EOF
)

call "%LANG_BAT%" %1 %2
goto :EOF
