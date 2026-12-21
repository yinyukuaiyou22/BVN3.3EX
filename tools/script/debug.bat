@echo off
setlocal DisableDelayedExpansion
for %%I in ("%~dp0..\..") do set "PROJ=%%~fI"
set "ROOT=%PROJ%\tools\Test"
set "ADL=%FLEX_HOME%\bin\adl.exe"
for %%S in (AIRSDK_51.1.2 flex4.16.1-air51.0.1.1) do (
    if exist "%PROJ%\%%S\bin\adl.exe" set "ADL=%PROJ%\%%S\bin\adl.exe"
)
if not exist "%ADL%" (
    echo [ERROR] AIR adl.exe missing. Check FLEX_HOME.
    goto FAIL
)

call "%PROJ%\build.bat"
if errorlevel 1 goto FAIL

:: Optional custom SWF, relative to the project root.
if not "%~1"=="" (
    if /i not "%~f1"=="%ROOT%\launch.swf" copy /y "%~f1" "%ROOT%\launch.swf" >nul
    if errorlevel 1 goto FAIL
)
echo [RUN] BVN desktop
"%ADL%" -profile extendedDesktop "%~dp0debug-desktop.xml" "%ROOT%"
if errorlevel 1 goto FAIL
exit /b 0

:FAIL
echo [ERROR] BVN desktop launch failed.
pause
exit /b 1
