@echo off
chcp 65001 >nul
set "GODOT=%USERPROFILE%\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" (
  echo 고도 프로그램을 찾지 못했어요: %GODOT%
  pause
  exit /b 1
)
start "" "%GODOT%" --path "%USERPROFILE%\guild_mobile" --position 1936,48
