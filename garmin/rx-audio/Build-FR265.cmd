@echo off
call "%~dp0Build-Release.cmd" "%~1" fr265
exit /b %errorlevel%
