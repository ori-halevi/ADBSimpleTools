@echo off
adb shell input keyevent KEYCODE_WAKEUP
adb shell input keyevent KEYCODE_UNKNOWN
adb shell input keyevent 82 | adb shell input swipe 600 600 0 0
:12
TIMEOUT /T 26
for /F "tokens=2 skip=1" %%D in ('adb devices') do (set G=%%D)
adb shell input keyevent KEYCODE_UNKNOWN
if %G%==device (goto :12)