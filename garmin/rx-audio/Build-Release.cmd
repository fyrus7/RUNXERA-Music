@echo off
setlocal EnableExtensions DisableDelayedExpansion
pushd "%~dp0" || exit /b 1
set "JDK="
if defined JAVA_HOME if exist "%JAVA_HOME%\bin\javac.exe" set "JDK=%JAVA_HOME%\bin\java.exe"
for %%D in ("%ProgramFiles%\Microsoft" "%ProgramFiles%\Java" "%ProgramFiles%\Eclipse Adoptium" "%LOCALAPPDATA%\Programs\Microsoft") do (
    for /d %%J in ("%%~D\jdk-21*") do if exist "%%~fJ\bin\javac.exe" set "JDK=%%~fJ\bin\java.exe"
)
if not defined JDK for /f "delims=" %%J in ('where javac.exe 2^>nul') do if not defined JDK set "JDK=%%~dpJjava.exe"
if not defined JDK set "JDK=java.exe"
echo Using %JDK%
"%JDK%" -version
"%JDK%" "RxBuild.java" "%~1" "%~2"
set "RESULT=%ERRORLEVEL%"
if not "%RESULT%"=="0" echo Build failed. Please keep the error above.
popd
pause
exit /b %RESULT%
