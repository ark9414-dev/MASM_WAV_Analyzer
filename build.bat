@echo off
setlocal

echo ============================================
echo Building MASM WAV Audio Analyzer (Win32)
echo ============================================

where ml.exe >nul 2>nul
if errorlevel 1 (
    echo.
    echo ERROR: ml.exe was not found.
    echo Open "x86 Native Tools Command Prompt for VS 2022"
    echo and run this build.bat file again.
    exit /b 1
)

where link.exe >nul 2>nul
if errorlevel 1 (
    echo.
    echo ERROR: link.exe was not found.
    echo Open "x86 Native Tools Command Prompt for VS 2022"
    echo and run this build.bat file again.
    exit /b 1
)

ml /nologo /c /coff /Zi WAVAnalyzer.asm
if errorlevel 1 exit /b 1

link /nologo /subsystem:console /entry:start /debug /safeseh:no ^
     WAVAnalyzer.obj kernel32.lib
if errorlevel 1 exit /b 1

echo.
echo Build succeeded: WAVAnalyzer.exe
echo Run it and enter: test.wav
exit /b 0
