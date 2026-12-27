@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0release.ps1"
set result=%errorlevel%
if not defined CI pause
exit /b %result%
