@echo off
REM Suppresses all output because the main script runs this with `start /b`,
REM which shares the main console. Any unredirected text would garble the menu.
adb shell input keyevent KEYCODE_WAKEUP >nul 2>&1
adb shell input keyevent KEYCODE_UNKNOWN >nul 2>&1
adb shell input keyevent 82 >nul 2>&1
adb shell input swipe 600 600 0 0 >nul 2>&1
:LOOP
TIMEOUT /T 10 >nul
for /F "tokens=2 skip=1" %%D in ('adb devices 2^>nul') do set "G=%%D"
adb shell input keyevent KEYCODE_UNKNOWN >nul 2>&1
if "%G%"=="device" goto :LOOP