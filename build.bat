@echo off
setlocal
cd /d "%~dp0"

rem Path to Godot 4.7.2 (override with GODOT env var if needed)
if "%GODOT%"=="" set "GODOT=E:\Program\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"

if not exist "%GODOT%" (
  echo [ERROR] Godot not found: %GODOT%
  echo Set the GODOT environment variable to your Godot console exe path.
  pause
  exit /b 1
)

set "PRESET=Windows Desktop"
set "OUT=build\windows\END CHAT.exe"
set "MODE=--export-release"

if /i "%~1"=="debug" (
  set "MODE=--export-debug"
  echo Building DEBUG version...
) else (
  echo Building RELEASE version...
)

if not exist "build\windows" mkdir "build\windows"

echo Exporting "%PRESET%" to "%OUT%" ...
"%GODOT%" --headless --path "%~dp0." %MODE% "%PRESET%" "%OUT%"
if errorlevel 1 (
  echo.
  echo [ERROR] Build failed. See messages above.
  pause
  exit /b 1
)

echo.
echo [OK] Build finished:
dir /b "build\windows\END CHAT.exe" "build\windows\END CHAT.pck"
echo.
pause
endlocal
