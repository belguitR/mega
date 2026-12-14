@echo off
setlocal
set "GODOT=%LOCALAPPDATA%\Programs\Godot48\Godot_v4.8-stable_win64.exe"
if not exist "%GODOT%" set "GODOT=godot"
"%GODOT%" --headless --path "%~dp0game" --import
if errorlevel 1 exit /b 1
"%GODOT%" --path "%~dp0game"
