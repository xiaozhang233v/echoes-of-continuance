@echo off
chcp 65001 >nul
setlocal
rem Echoes of Continuance - vertical slice playtest launcher.
rem Usage: double-click, or run "play-demo.cmd r3" to start in room r3 (r1-r8, skips the intro).
cd /d "%~dp0"

set "GODOT_EXE="
if defined GODOT if exist "%GODOT%" set "GODOT_EXE=%GODOT%"
if not defined GODOT_EXE if exist "output\tools\godot-4.7.2\Godot_v4.7.2-stable_win64.exe" set "GODOT_EXE=output\tools\godot-4.7.2\Godot_v4.7.2-stable_win64.exe"
if not defined GODOT_EXE for /f "delims=" %%G in ('where godot 2^>nul') do if not defined GODOT_EXE set "GODOT_EXE=%%G"
if not defined GODOT_EXE goto :no_godot

if not exist "game\.godot\imported" (
    echo First run: importing assets. This may take a minute or two...
    "%GODOT_EXE%" --headless --path game --import
)

set "ARGS="
if not "%~1"=="" set "ARGS=res://slice/vertical_slice.tscn -- --start=%~1 --skip-intro"
echo Starting the demo. Press Esc to pause or F9 to toggle pixel display mode...
start "" "%GODOT_EXE%" --path game %ARGS%
exit /b 0

:no_godot
echo Godot 4.7.2 could not be found.
echo Download Godot_v4.7.2-stable_win64.exe.zip from
echo https://github.com/godotengine/godot/releases/tag/4.7.2-stable and extract it to output\tools\godot-4.7.2\
echo or set the GODOT environment variable to your Godot 4.7.2 executable and run this file again.
pause
exit /b 1
