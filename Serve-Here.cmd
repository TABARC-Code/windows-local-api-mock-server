@echo off
setlocal

REM TABARC-Code
REM Double-click convenience: serve the current directory as a mock.
REM If it fails, you probably double-clicked it in the wrong folder. Congrats.

powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Serve-Here.ps1" -AutoPort -OpenBrowser
