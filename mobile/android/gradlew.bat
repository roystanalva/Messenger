@rem Gradle wrapper startup script for Windows
@if "%DEBUG%"=="" @echo off
setlocal enabledelayedexpansion

set DIRNAME=%~dp0
set APP_BASE_NAME=%~n0
set DEFAULT_JVM_OPTS=-Xmx64m -Xms64m

set JARFILE=%DIRNAME%gradle\wrapper\gradle-wrapper.jar

if exist "%JAVA_HOME%" (
    set JAVA_EXE=%JAVA_HOME%\bin\java.exe
) else (
    set JAVA_EXE=java.exe
)

"%JAVA_EXE%" %DEFAULT_JVM_OPTS% -jar "%JARFILE%" %*
if %ERRORLEVEL% NEQ 0 exit /b %ERRORLEVEL%

endlocal
