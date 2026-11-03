@echo off
chcp 65001 >nul
setlocal
rem Echoes of Continuance - vertical slice playtest launcher.
rem Usage: double-click, or run "启动试玩.cmd r3" to start in room r3 (r1-r8, skips the intro).
cd /d "%~dp0"

set "GODOT_EXE="
if defined GODOT if exist "%GODOT%" set "GODOT_EXE=%GODOT%"
if not defined GODOT_EXE if exist "output\tools\godot-4.7.2\Godot_v4.7.2-stable_win64.exe" set "GODOT_EXE=output\tools\godot-4.7.2\Godot_v4.7.2-stable_win64.exe"
if not defined GODOT_EXE for /f "delims=" %%G in ('where godot 2^>nul') do if not defined GODOT_EXE set "GODOT_EXE=%%G"
if not defined GODOT_EXE goto :no_godot

if not exist "game\.godot\imported" (
    echo 第一次运行：正在导入素材，大约需要一两分钟……
    "%GODOT_EXE%" --headless --path game --import
)

set "ARGS="
if not "%~1"=="" set "ARGS=-- --start=%~1 --skip-intro"
echo 正在启动试玩（Esc 暂停，F9 切换像素显示模式）……
start "" "%GODOT_EXE%" --path game %ARGS%
exit /b 0

:no_godot
echo 没有找到 Godot 4.7.2。
echo 请从 https://github.com/godotengine/godot/releases/tag/4.7.2-stable 下载
echo Godot_v4.7.2-stable_win64.exe.zip，解压到 output\tools\godot-4.7.2\ ，
echo 或者设置环境变量 GODOT 指向 Godot 4.7.2 的 exe，然后重新运行本文件。
pause
exit /b 1
