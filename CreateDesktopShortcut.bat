@echo off
setlocal
cd /d "%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -STA -File "%~dp0CreateDesktopShortcut.ps1"
if errorlevel 1 (
  echo.
  echo Shortcut creation failed. You can still open index.html from this folder.
  pause
  exit /b 1
)
echo.
echo Shortcut created on your Desktop.
pause
