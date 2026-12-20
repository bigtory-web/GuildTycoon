@echo off
rem the trial folder of the day; its own save goes on
cd /d "%USERPROFILE%\guild_trade"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\trial.ps1" -Keep
