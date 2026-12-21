@echo off
setlocal
cd /d "%~dp0"
if not defined FLEX_HOME set "FLEX_HOME=%CD%\flex4.16.1-air51.0.1.1"
if not exist "%FLEX_HOME%\lib\mxmlc.jar" (
  echo Set FLEX_HOME to the Flex SDK with AIR support.
  exit /b 1
)
if not exist tools\Test mkdir tools\Test
java -jar "%FLEX_HOME%\lib\mxmlc.jar" "+flexlib=%FLEX_HOME%\frameworks" -debug=false -swf-version=37 -strict=false -source-path+=BVNscripts\scripts "-library-path+=%FLEX_HOME%\frameworks\libs\core.swc" "-external-library-path+=%FLEX_HOME%\frameworks\libs\air\airglobal.swc" -output=tools\Test\launch.swf -- BVNscripts\scripts\launch.as
exit /b %ERRORLEVEL%
