@echo off
chcp 437 > nul
color 0F

REM ============================================================================
REM   Force a fixed 105 x 42 window. Different Windows console hosts respect
REM   different APIs, so we try all three:
REM     1. PowerShell $Host.UI.RawUI  - works on legacy conhost.exe
REM     2. ANSI escape \e[8;rows;cols;t - works on Windows Terminal (WT)
REM     3. mode con cols=N lines=N    - last-resort fallback
REM ============================================================================
for /F "delims=" %%a in ('powershell -nop -c "$h=$Host.UI.RawUI; try { $h.WindowSize=New-Object Management.Automation.Host.Size(40,10) } catch {}; try { $h.BufferSize=New-Object Management.Automation.Host.Size(105,1000) } catch {}; try { $h.WindowSize=New-Object Management.Automation.Host.Size(105,42) } catch {}; [char]27"') do set "ESC=%%a"
set "C_RESET=%ESC%[0m"
set "C_CYAN=%ESC%[96m"
set "C_RED=%ESC%[91m"
set "C_GREEN=%ESC%[92m"
set "C_YEL=%ESC%[93m"
set "C_DIM=%ESC%[90m"

REM ANSI resize for Windows Terminal
<nul set /p "=%ESC%[8;42;105t"
REM mode con as the last-resort fallback
mode con: cols=105 lines=42 >nul 2>&1
cls

REM --- Background screen-keep-alive. Using /b (not /min) attaches it to this
REM     console so it dies automatically when the main window is closed. ---
start "" /b cmd /c "KeepScreenOn.bat >nul 2>&1"

:ADB_INSTALLATION
if exist "C:\adb\adb.exe" goto :CHECK_PATH
if exist "%~dp0adb.exe" (
	echo.
	echo  %C_CYAN%--------------------------------------------------------------------------------%C_RESET%
	echo   First-time setup: copying Android Platform Tools to C:\adb
	echo  %C_CYAN%--------------------------------------------------------------------------------%C_RESET%
	echo.
	if not exist "C:\adb" mkdir "C:\adb"
	xcopy /E /I /Y /Q "%~dp0*" "C:\adb\" >nul
	copy /Y "%~f0" "C:\adb\" >nul
	if exist "C:\adb\adb.exe" goto :CHECK_PATH
	echo   %C_RED%ERROR:%C_RESET% Failed to copy files to C:\adb.
	echo   Please copy this folder to C:\adb manually, then run the script from there.
	echo.
	pause
	exit /b 1
)
echo.
echo  %C_RED%--------------------------------------------------------------------------------%C_RESET%
echo   %C_RED%ERROR:%C_RESET% Android Platform Tools were not found
echo  %C_RED%--------------------------------------------------------------------------------%C_RESET%
echo.
echo    This tool needs the official Android Platform Tools (adb.exe and friends)
echo    to work, but they were not detected.
echo.
echo   %C_CYAN%HOW TO FIX:%C_RESET%
echo      1. Download Android Platform Tools from:
echo           %C_YEL%https://developer.android.com/tools/releases/platform-tools%C_RESET%
echo      2. Extract the ZIP you downloaded.
echo      3. Place this script (ADBSimpleToolsByORI .bat) and KeepScreenOn.bat
echo         into the extracted "platform-tools" folder, next to adb.exe.
echo      4. Run this script again from there. It will copy everything to
echo         C:\adb automatically and add it to your user PATH.
echo.
echo  %C_RED%--------------------------------------------------------------------------------%C_RESET%
echo.
pause
exit /b 1

:CHECK_PATH
set "USER_PATH="
for /f "tokens=2*" %%A in ('reg query "HKCU\Environment" /v Path 2^>nul') do set "USER_PATH=%%B"
echo ;%USER_PATH%; | findstr /I /C:";C:\adb;" >nul
if errorlevel 1 (
	if defined USER_PATH (
		setx PATH "%USER_PATH%;C:\adb" >nul
	) else (
		setx PATH "C:\adb" >nul
	)
	echo.
	echo   %C_GREEN%C:\adb%C_RESET% has been added to your user PATH.
	echo   Open a new terminal window for the change to take effect.
	echo.
)
setlocal EnableDelayedExpansion
set CONNECTED= 0
set PP==PP
set AA==AA
set PackageName=
:MAIN_MENU
call :GET_DEVICE_INFO
cls
mode con: cols=105
set "CHOOSE=_"
echo.
echo  %C_CYAN%================================================================================%C_RESET%
echo                           ADB Simple Tools  -  by ORI
echo  %C_CYAN%================================================================================%C_RESET%
echo.
if "!DEV_STATE!"=="connected"    echo   Device:  %C_GREEN%!DEV_MODEL!%C_RESET%  -  Android !DEV_VER!  -  !DEV_BATTERY!%%  -  !DEV_TRANSPORT!
if "!DEV_STATE!"=="unauthorized" echo   Device:  %C_YEL%!DEV_SERIAL!%C_RESET%  %C_DIM%[unauthorized - check the device screen]%C_RESET%
if "!DEV_STATE!"=="offline"      echo   Device:  %C_YEL%!DEV_SERIAL!%C_RESET%  %C_DIM%[offline]%C_RESET%
if "!DEV_STATE!"=="none"         echo   Device:  %C_DIM%no device connected%C_RESET%
echo.
echo   %C_CYAN%WI-FI%C_RESET%
echo     00    Connect to a device over Wi-Fi
echo.
echo   %C_CYAN%INSTALL%C_RESET%
echo      1    Install an app
echo      2    Install several times in a row
echo      3    Install a list of APKs from a folder
echo.
echo   %C_CYAN%UNINSTALL%C_RESET%
echo      4    Uninstall an app
echo      5    Uninstall multiple apps using a list
echo      6    Uninstall the running app                                  %C_RED%(danger)%C_RESET%
echo.
echo   %C_CYAN%DEVICE%C_RESET%
echo      7    List installed apps  (with search)
echo      8    Pull a file or app
echo      9    Push a file to the device
echo     10    Show which app is on screen
echo     11    Monkey-test an app  (log errors)
echo     12    Take a screenshot
echo     13    Record the screen
echo     14    Pull the stock ROM                                         %C_RED%(large)%C_RESET%
echo.
echo   %C_CYAN%REBOOT%C_RESET%        R Recovery    L Bootloader    F Fastboot    D Download    B Reboot
echo   %C_CYAN%SHELL%C_RESET%         S Adb shell   ADB Open cmd in C:\adb
if %CONNECTED% == 1 echo   %C_CYAN%WI-FI%C_RESET%         DC Disconnect Wi-Fi
echo.
echo   %C_DIM%Type 0 at any prompt to return to this menu.%C_RESET%
echo  %C_CYAN%================================================================================%C_RESET%
echo.
set /p "CHOOSE=  Your choice: "

	if %CHOOSE% == 00 	(
		goto :WI-FI_CONNECTION
						)
						
	if %CHOOSE% == 1 	(
		goto :START_INSTALL 
						)

	if %CHOOSE% == 2 	(
		goto :START_INSTALL 
						)
	if %CHOOSE% == 3 	(
		goto :PATH_INSTALLATION
						)
	if %CHOOSE% == 4 	( 
		goto :START_UNINSTALL 
						)
	if %CHOOSE% == 5 	(
		goto :GROUP_UNINSTALL 
						)
	if %CHOOSE% == 6 	(
		goto :UNINSTALL_THE_RUNNING_APP
						)
	if %CHOOSE% == 7 	(
		goto :LIST_PACKAGES
						)
	if %CHOOSE% == 8 	(
		goto :PULL
						)
	if %CHOOSE% == 9 	(
		goto :PUSH
						)
	if %CHOOSE% == 10 	(
		goto :FRAPP
						)
	if %CHOOSE% == 11 	(
		goto :MONKEY_TESTING_FOR_ERRORS
						)
	if %CHOOSE% == 12 	(
		goto :TAKE_A_PICTURE
						)
	if %CHOOSE% == 13 	(
		goto :SCREEN_FILMING
						)
	if %CHOOSE% == 14 	(
		goto :pull_ROM_from_phone
						)



	if %CHOOSE% == R	(
		goto :RECOVERY
						)
	if %CHOOSE% == L 	(
		goto :BOOTLOADER
						)						
	if %CHOOSE% == F 	(
		goto :FASTBOOT
						)
	if %CHOOSE% == D 	(
		goto :REBOOTDOWNLOAD
						)					
	if %CHOOSE% == B 	(
		goto :REBOOT
						)
	if %CHOOSE% == S	(
		goto :ADBSHELL
						)
	If %CHOOSE% == ADB 	(
		goto :CMD_ADB
						)						
	if %CHOOSE% == 0 	(
		cls 
		mode con: cols=105
		goto :MAIN_MENU 
						)
	if %CHOOSE% == DC 	(
		adb disconnect
		set CONNECTED= 0
		cls
		goto :MAIN_MENU
						)

								
echo.
echo   %C_RED%Invalid choice.%C_RESET% Returning to the menu...
TIMEOUT /T 2 >nul
goto :MAIN_MENU

:WI-FI_CONNECTION
cls
echo.
echo  %C_CYAN%--------------------------------------------------------------------------------%C_RESET%
echo   CONNECT OVER WI-FI
echo  %C_CYAN%--------------------------------------------------------------------------------%C_RESET%
echo.

adb shell dumpsys wifi | findstr "Wi-Fi is">Wi-Fiis.txt
find /c "Wi-Fi is enabled" Wi-Fiis.txt>nul
if not errorlevel 1 echo   Wi-Fi is on.
if errorlevel 1 goto :NO_WIFI
del Wi-Fiis.txt

adb disconnect
for /f "tokens=9 delims= " %%b in ('adb shell ip route') do (
	echo.
	echo   Device IP address:  %C_YEL%%%b%C_RESET%
	echo.
	adb tcpip 5555
	adb connect %%b:5555
	set CONNECTED=1
	)
if !CONNECTED! == 1 (
					CLS
					echo.
					echo  %C_CYAN%--------------------------------------------------------------------------------%C_RESET%
					echo   CONNECTED OVER WI-FI
					echo  %C_CYAN%--------------------------------------------------------------------------------%C_RESET%
					echo.
					echo   %C_YEL%You may now disconnect the USB cable from the device.%C_RESET%
					echo   To disable the Wi-Fi connection later, type DC in the main menu.
					echo.
					echo   %C_GREEN%--- DONE ---%C_RESET%
					echo.
					)
:NO_WIFI
del Wi-Fiis.txt
if not !CONNECTED! == 1	(
					cls
					echo.
					echo  %C_CYAN%--------------------------------------------------------------------------------%C_RESET%
					echo   WI-FI CONNECTION FAILED
					echo  %C_CYAN%--------------------------------------------------------------------------------%C_RESET%
					echo.
					echo   %C_RED%Your device is not reachable over Wi-Fi.%C_RESET%
					echo   Make sure the device is on the same network as this computer.
					echo.
					echo   %C_DIM%Trying to enable Wi-Fi on the device... check it and try again.%C_RESET%
					echo.
					adb shell dumpsys wifi | findstr "Wi-Fi is">Wi-Fiis.txt
					find /c "Wi-Fi is enabled" Wi-Fiis.txt>nul
					if not errorlevel 1 adb shell input keyevent KEYCODE_WAKEUP && adb shell input touchscreen swipe 100 100 100 1000 && adb shell input touchscreen swipe 10000 10000 10000 10000 && adb shell input keyevent 82 && adb shell am start -n com.android.settings/com.android.settings.wifi.WifiSettings && del Wi-Fiis.txt && goto :MAIN_MENU>nul
					if errorlevel 1 ( 
					adb shell input keyevent KEYCODE_WAKEUP
					adb shell input keyevent 82
					adb shell input touchscreen swipe 100 100 100 1000
					adb shell input touchscreen swipe 10000 10000 10000 10000
					adb shell am start -n com.android.settings/com.android.settings.wifi.WifiSettings >nul
					adb shell input keyevent 61 >nul
					adb shell input keyevent 61 >nul
					adb shell input keyevent 66 >nul
					)
					del Wi-Fiis.txt
					TIMEOUT /T 5
					adb shell dumpsys wifi | findstr "Wi-Fi is">Wi-Fiis.txt
					find /c "Wi-Fi is enabled" Wi-Fiis.txt>nul
					if not errorlevel 1 adb shell input keyevent KEYCODE_WAKEUP && adb shell input touchscreen swipe 100 100 100 1000 && adb shell input touchscreen swipe 10000 10000 10000 10000 && adb shell input keyevent 82 && adb shell am start -n com.android.settings/com.android.settings.wifi.WifiSettings && del Wi-Fiis.txt && goto :MAIN_MENU>nul
					if errorlevel 1 adb shell am start -n com.android.settings/com.android.settings.wifi.WifiSettings >nul && for /f  "skip=1 tokens=1" %%c in ( 'adb devices' ) do (
					adb -s %%c shell "svc wifi enable" >nul
					)
					del Wi-Fiis.txt
					TIMEOUT /T 5
					adb shell dumpsys wifi | findstr "Wi-Fi is">Wi-Fiis.txt
					find /c "Wi-Fi is enabled" Wi-Fiis.txt>nul
					if not errorlevel 1 adb shell input keyevent KEYCODE_WAKEUP && adb shell input touchscreen swipe 100 100 100 1000 && adb shell input touchscreen swipe 10000 10000 10000 10000 && adb shell input keyevent 82 && adb shell am start -n com.android.settings/com.android.settings.wifi.WifiSettings && del Wi-Fiis.txt && goto :MAIN_MENU>nul
					if errorlevel 1 (
					adb shell input keyevent KEYCODE_WAKEUP
					adb shell input keyevent 82
					adb shell input touchscreen swipe 100 100 100 1000
					adb shell input touchscreen swipe 10000 10000 10000 10000
					adb shell am start -n com.android.settings/com.android.settings.wifi.WifiSettings >nul
					adb shell input keyevent 61 >nul
					adb shell input keyevent 61 >nul
					adb shell input keyevent 61 >nul
					adb shell input keyevent 66 >nul
					)
					del Wi-Fiis.txt
					)
					
					
					
					
					
goto :MAIN_MENU


:START_INSTALL
cls
:START_INSTALL_NOCLS
echo.
echo  %C_CYAN%--------------------------------------------------------------------------------%C_RESET%
echo   INSTALL AN APP
echo  %C_CYAN%--------------------------------------------------------------------------------%C_RESET%
echo.
echo   Drag the APK onto this window, or paste its path, then press Enter.
echo   %C_DIM%Type 0 to return to the main menu.%C_RESET%
echo.
set /p "MyAP=  APK path: "
	if %MyAP% == 0 	(
		cls
		goto :MAIN_MENU
				)
echo.
for /F "tokens=4 skip=2" %%D in ('adb install -r -t -d --user 0 %MyAP%') do ( set PP==%%D  )
if %PP%== --user adb install -r -t -d %MyAP%
echo.
echo   %C_GREEN%--- DONE ---%C_RESET%
echo.
if %CHOOSE% == 1 		(
	TIMEOUT /T 3
	goto :MAIN_MENU
						)
if %CHOOSE% == 3 		(
	goto :START_INSTALL_NOCLS
						)

						

:PATH_INSTALLATION
cls
echo.
echo  %C_CYAN%--------------------------------------------------------------------------------%C_RESET%
echo   INSTALL APPS FROM A FOLDER
echo  %C_CYAN%--------------------------------------------------------------------------------%C_RESET%
echo.
echo   Enter the folder path containing the APK files.
echo   %C_YEL%The path must NOT contain quotes ( " ).%C_RESET%
echo   %C_DIM%Type 0 to return to the main menu.%C_RESET%
echo.
set /p "MyAPS=  Folder: "
	if %MyAPS% == 0 	(
		cls
		goto :MAIN_MENU
				)
cd /D "%MyAPS%"
set FolderFull=0
for /f "delims=" %%a in ('dir /b *.apk') do (
	set /a cc+=1
    set apk!cc!=%%a
	echo.
	echo  %C_CYAN%--- %%a ---%C_RESET%
	adb install -r -t -d -g --user 0 "%%a"
	set FolderFull=1
	echo.
    )
if %FolderFull% == 0 	(
						cls
						echo.
						echo   %C_RED%No APK files found in that folder.%C_RESET%
						echo   Make sure the path contains .apk files and has no quotes around it.
						echo.
						TIMEOUT /T 3 >nul
						goto :PATH_INSTALLATION
						)
echo.
echo   Applications detected in your folder (some may have failed or been already installed):
echo.
set apk

cd C:\adb
echo.
echo   %C_GREEN%--- DONE ---%C_RESET%
echo.
TIMEOUT /T 2 >nul
goto :MAIN_MENU

						
						
						
:START_UNINSTALL
cls
echo.
echo  %C_CYAN%--------------------------------------------------------------------------------%C_RESET%
echo   UNINSTALL AN APP
echo  %C_CYAN%--------------------------------------------------------------------------------%C_RESET%
echo.
echo   %C_DIM%Listing installed packages... (this can take a moment)%C_RESET%
echo.
for /F "tokens=2* delims=:" %%p in ('adb shell pm list packages -f') do (
for /F "tokens=1 delims==" %%D in ("%%p") do ( echo   path:    %%D )
for /F "tokens=2 delims==" %%D in ("%%p") do ( echo   package: %%D )
echo.
)
echo.
echo  %C_CYAN%--------------------------------------------------------------------------------%C_RESET%
echo   Enter the package name to uninstall.
echo   %C_DIM%If you don't know it, use menu option 7 to search.%C_RESET%
echo   %C_DIM%Type 0 to return to the main menu.%C_RESET%
echo.
set /p "MyP=  Package name: "
if %MyP% ==  0 	(
		cls
		goto :MAIN_MENU
				)
echo.
for /F "tokens=4" %%D in ('adb uninstall --user 0 %MyP%') do ( echo %%D>>N.txt && set AA==%%D  )
if %AA%== --user adb uninstall %MyP%
echo.
echo   %C_GREEN%--- DONE ---%C_RESET%
echo.
TIMEOUT /T 3
goto :MAIN_MENU


:GROUP_UNINSTALL
cls
echo.
echo  %C_CYAN%--------------------------------------------------------------------------------%C_RESET%
echo   UNINSTALL MULTIPLE APPS
echo  %C_CYAN%--------------------------------------------------------------------------------%C_RESET%
echo.
echo   %C_DIM%Listing installed packages... (this can take a moment)%C_RESET%
echo.
for /F "tokens=2* delims=:" %%p in ('adb shell pm list packages -f') do (
for /F "tokens=1 delims==" %%D in ("%%p") do ( echo   path:    %%D )
for /F "tokens=2 delims==" %%D in ("%%p") do ( echo   package: %%D )
echo.
)
echo.
echo  %C_CYAN%--------------------------------------------------------------------------------%C_RESET%
echo   Enter one package name at a time and press Enter to uninstall it.
echo   %C_DIM%Type 0 to return to the main menu.%C_RESET%
echo.
:UNINSTALL_AGAIN
set /p "MyP=  Package name: "
if %MyP% ==  0 	(
		cls
		goto :MAIN_MENU
				)
echo.
adb uninstall --user 0 %MyP%
echo.
echo   %C_GREEN%Removed:%C_RESET% %MyP%
echo.
TIMEOUT /T 2 >nul
goto :UNINSTALL_AGAIN


:UNINSTALL_THE_RUNNING_APP
set sure_to_remove=PPPPP
set PackageName=
cls
echo.
echo  %C_CYAN%--------------------------------------------------------------------------------%C_RESET%
echo   UNINSTALL THE RUNNING APP                                          %C_RED%(danger)%C_RESET%
echo  %C_CYAN%--------------------------------------------------------------------------------%C_RESET%
echo.
for /f "skip=1 tokens=5" %%T in ( 'adb shell dumpsys window windows ^| findstr Focus' ) do (
	for /f "delims=/" %%R in ("%%T") do (
		set PackageName=%%R
		)
	)

if "%PackageName%"=="" (
	for /f "delims=/ tokens=1" %%T in ( 'adb shell dumpsys window windows ^| findstr imeLayeringTarget' ) do (
		for /f "tokens=7" %%R in ("%%T") do (
			set PackageName=%%R
			)
		)
	)

if "%PackageName%"=="" (
	echo.
	echo   %C_RED%Could not detect any app on the device screen.%C_RESET%
	echo.
	TIMEOUT /T 3 >nul
	goto :MAIN_MENU
	)

echo   Detected package:  %C_YEL%%PackageName%%C_RESET%
echo.
if "%PackageName%"=="com.google.android.packageinstaller" (
	goto sure_to_remove
	)
if "%PackageName%"=="com.miui.home" (
	goto sure_to_remove
	)
if "%PackageName%"=="com.google.android.gms" (
	goto sure_to_remove
	)
if "%PackageName%"=="com.android.settings" (
	goto sure_to_remove
	)
if "%PackageName%"=="com.miui.securitycenter" (
	goto sure_to_remove
	)
echo   Press Enter to uninstall %C_YEL%%PackageName%%C_RESET%, or type 0 to cancel.
echo.
set ARE_YOU_SURE= PPPPP
set /p "ARE_YOU_SURE=  Confirm: "
if %ARE_YOU_SURE% ==  0 (
		cls
		goto :MAIN_MENU
						) else (
						adb uninstall --user 0 %PackageName%
						)
set PackageName=
echo.
echo   %C_GREEN%--- DONE ---%C_RESET%
echo.
TIMEOUT /T 1 >nul
goto :MAIN_MENU


:sure_to_remove
echo   %C_RED%WARNING: this app is important to the system.%C_RESET%
echo   Type %C_YEL%YES%C_RESET% to confirm uninstall, anything else to cancel.
echo.
set /p "sure_to_remove=  Confirm: "
if "%sure_to_remove%"=="YES" (
	adb uninstall --user 0 %PackageName%
	set PackageName=
	echo.
	echo   %C_GREEN%--- DONE ---%C_RESET%
	echo.
	TIMEOUT /T 1 >nul
	goto :MAIN_MENU
	) else (
		set PackageName=
		goto :MAIN_MENU
		)


:LIST_PACKAGES
cls
echo.
echo  %C_CYAN%--------------------------------------------------------------------------------%C_RESET%
echo   INSTALLED PACKAGES
echo  %C_CYAN%--------------------------------------------------------------------------------%C_RESET%
echo.
echo   %C_DIM%Listing... (this can take a moment)%C_RESET%
echo.
for /F "tokens=2* delims=:" %%p in ('adb shell pm list packages -f') do (
for /F "tokens=1 delims==" %%D in ("%%p") do ( echo   path:    %%D )
for /F "tokens=2 delims==" %%D in ("%%p") do ( echo   package: %%D )
echo.
)

:SEARCH
echo.
echo  %C_CYAN%--------------------------------------------------------------------------------%C_RESET%
echo   Search by app name (or part of it).
echo   %C_DIM%Type 0 to return to the main menu.  Type P to re-print the full list.%C_RESET%
echo.
set /p "SEARCH=  Search: "
if %SEARCH% == 0 	(
		cls
		goto :MAIN_MENU
						)
if %SEARCH% == P 	(
		cls
		for /F %%p in ('adb shell pm list packages -f') do (
		for /F "tokens=1 delims==" %%D in ("%%p") do ( echo   path:    %%D )
		for /F "tokens=2 delims==" %%D in ("%%p") do ( echo   package: %%D )
		echo.
		)
		goto :SEARCH
					)

echo.
echo  %C_CYAN%--- SEARCH RESULTS ---%C_RESET%
FOR /F "tokens=2* delims=:" %%G IN ( ' adb shell pm list packages -f ^| find "%SEARCH%" ' ) DO (
echo.
for /F "tokens=1 delims==" %%D in ("%%G") do ( echo   path:    %%D )
for /F "tokens=2 delims==" %%D in ("%%G") do ( echo   package: %%D )
)
echo.
goto :SEARCH


:PULL
cls
echo.
echo  %C_CYAN%--------------------------------------------------------------------------------%C_RESET%
echo   PULL A FILE OR APP FROM THE DEVICE
echo  %C_CYAN%--------------------------------------------------------------------------------%C_RESET%
echo.
echo   Enter the path on the device to pull from.
echo   %C_DIM%Type 0 to return to the main menu.%C_RESET%
echo.
set /p "PullP=  Device path: "
if %PullP% == 0 	(
		cls
		goto :MAIN_MENU
						)
mode con: cols=110
echo.
echo   Where to save it on this PC?
echo   %C_DIM%Press Enter to save to C:\adb\PULLD_OUT, or paste a path (no spaces).%C_RESET%
echo.
set UserP=Nothing
set /p "UserP=  Destination: "
if %UserP% == 0 	(
		cls
		mode con: cols=105
		goto :MAIN_MENU
						)
if %UserP% == Nothing	(
					if not Exist "C:\adb\PULLD_OUT" ( mkdir C:\adb\PULLD_OUT )
					adb pull %PullP% C:\adb\PULLD_OUT
					start C:\adb\PULLD_OUT
					)
if not %UserP% == Nothing	(
					adb pull %PullP% "%UserP%"
					start %UserP% )
mode con: cols=105
echo.
echo   %C_GREEN%--- DONE ---%C_RESET%
echo.
goto :MAIN_MENU


:PUSH
cls
echo.
echo  %C_CYAN%--------------------------------------------------------------------------------%C_RESET%
echo   PUSH A FILE TO THE DEVICE
echo  %C_CYAN%--------------------------------------------------------------------------------%C_RESET%
echo.
echo   Enter the local file path to push.
echo   %C_DIM%Type 0 to return to the main menu.%C_RESET%
echo.
set /p "PushSP=  Source: "
if %PushSP% == 0 	(
		cls
		goto :MAIN_MENU
						)
:PUSH2
echo.
echo   Enter the destination path on the device.
echo   %C_DIM%Type 'ls' to list folders on the device.  Type 0 to return.%C_RESET%
echo.
echo   Examples:  storage/emulated/    sdcard/Download/    sdcard/DCIM/
echo.
set /p  "PushDP=  Destination: "
if %PushDP% == 0 	(
		cls
		goto :MAIN_MENU
						)
if %PushDP% == ls 	(
		echo.
		adb shell ls
		goto :PUSH2
						)
echo.
echo   %C_DIM%Pushing...%C_RESET%
adb push %PushSP% %PushDP%
echo.
echo   %C_GREEN%--- DONE ---%C_RESET%
echo.
goto :MAIN_MENU


:FRAPP
cls
mode con: cols=170
echo.
echo  %C_CYAN%--------------------------------------------------------------------------------%C_RESET%
echo   FOREGROUND APP ON THE DEVICE
echo  %C_CYAN%--------------------------------------------------------------------------------%C_RESET%
echo.
echo   Raw focus info:
adb shell dumpsys window windows | findstr Focus
echo.
for /f "skip=1 tokens=5" %%T in ( 'adb shell dumpsys window windows ^| findstr Focus' ) do (
for /f "delims=/" %%R in ("%%T") do (
echo   Package:  %C_YEL%%%R%C_RESET%
))
echo.
echo   %C_GREEN%--- DONE ---%C_RESET%
echo.
pause
cls
mode con: cols=105
goto :MAIN_MENU


:MONKEY_TESTING_FOR_ERRORS
cls
echo.
echo  %C_CYAN%--------------------------------------------------------------------------------%C_RESET%
echo   MONKEY-TEST AN APP
echo  %C_CYAN%--------------------------------------------------------------------------------%C_RESET%
echo.
echo   %C_DIM%Listing installed packages... (this can take a moment)%C_RESET%
echo.
for /F "tokens=2* delims=:" %%p in ('adb shell pm list packages -f') do (
for /F "tokens=2 delims==" %%D in ("%%p") do ( echo   package: %%D )
)
echo.
echo  %C_CYAN%--------------------------------------------------------------------------------%C_RESET%
echo   Enter the package name of the app to monkey-test.
echo   %C_DIM%Type 0 to return to the main menu.%C_RESET%
echo.
SET /P "MONKEY_TEST=  Package name: "
if %MONKEY_TEST% == 0 	(
		cls
		goto :MAIN_MENU
						)
if not exist "C:\adb\APP_LOGS" mkdir C:\adb\APP_LOGS
adb shell monkey --ignore-crashes -p %MONKEY_TEST% 1000 > C:\adb\APP_LOGS\test_logs.txt
start C:\adb\APP_LOGS
start C:\adb\APP_LOGS\test_logs.txt
echo.
echo   %C_GREEN%--- DONE ---%C_RESET%
echo.
goto :MAIN_MENU


:TAKE_A_PICTURE
cls
echo.
echo  %C_CYAN%--------------------------------------------------------------------------------%C_RESET%
echo   SCREENSHOT
echo  %C_CYAN%--------------------------------------------------------------------------------%C_RESET%
echo.
echo   %C_DIM%Capturing...%C_RESET%
adb shell screencap -p /sdcard/screen.png
if not Exist "C:\adb\PIC\" ( mkdir C:\adb\PIC\ )
adb pull /sdcard/screen.png C:\adb\PIC\
adb shell rm /sdcard/screen.png
for /f %%U in ( "%RANDOM%" ) do (
SET REND=%%U
)
echo.
echo   Saved to:  %C_YEL%C:\adb\PIC\screen(%REND%).png%C_RESET%
ren "C:\adb\PIC\screen.png" screen("%REND%").png
start C:\adb\PIC\screen(%REND%).png
echo.
echo   %C_GREEN%--- DONE ---%C_RESET%
echo.
goto :MAIN_MENU


:SCREEN_FILMING
cls
echo.
echo  %C_CYAN%--------------------------------------------------------------------------------%C_RESET%
echo   SCREEN RECORDING
echo  %C_CYAN%--------------------------------------------------------------------------------%C_RESET%
echo.
echo   %C_YEL%Press Ctrl+C and then N to stop the recording.%C_RESET%
echo.
adb shell screenrecord /sdcard/video.mp4
if not Exist "C:\adb\VIDEO\" ( mkdir C:\adb\VIDEO\ )
adb pull /sdcard/video.mp4 C:\adb\VIDEO\
adb shell rm /sdcard/video.mp4
for /f %%U in ( "%RANDOM%" ) do (
SET REND=%%U
)
echo.
echo   Saved to:  %C_YEL%C:\adb\VIDEO\video(%REND%).mp4%C_RESET%
ren "C:\adb\VIDEO\video.mp4" video(%REND%).mp4
"C:\adb\VIDEO\video(%REND%).mp4"
echo.
echo   %C_GREEN%--- DONE ---%C_RESET%
echo.
goto :MAIN_MENU


:RECOVERY
cls
echo.
echo   Rebooting into %C_YEL%recovery%C_RESET%...
adb reboot recovery
echo.
echo   %C_GREEN%--- DONE ---%C_RESET%
echo.
TIMEOUT /T 2 >nul
goto :MAIN_MENU

:BOOTLOADER
cls
echo.
echo   Rebooting into %C_YEL%bootloader%C_RESET%...
adb reboot bootloader
echo.
echo   %C_GREEN%--- DONE ---%C_RESET%
echo.
TIMEOUT /T 2 >nul
goto :MAIN_MENU

:FASTBOOT
cls
echo.
echo   Rebooting into %C_YEL%fastboot%C_RESET%...
adb reboot fastboot
echo.
echo   %C_GREEN%--- DONE ---%C_RESET%
echo.
TIMEOUT /T 2 >nul
goto :MAIN_MENU

:REBOOTDOWNLOAD
cls
echo.
echo   Rebooting into %C_YEL%download%C_RESET% mode...
adb reboot download
echo.
echo   %C_GREEN%--- DONE ---%C_RESET%
echo.
TIMEOUT /T 2 >nul
goto :MAIN_MENU

:REBOOT
cls
echo.
echo   Rebooting the device...
adb reboot
echo.
echo   %C_GREEN%--- DONE ---%C_RESET%
echo.
TIMEOUT /T 2 >nul
goto :MAIN_MENU


:ADBSHELL
cls
echo.
echo  %C_CYAN%--------------------------------------------------------------------------------%C_RESET%
echo   ADB SHELL
echo  %C_CYAN%--------------------------------------------------------------------------------%C_RESET%
echo.
echo   %C_DIM%Type EXIT to leave the shell and return to the menu.%C_RESET%
echo.
adb shell
echo.
goto :MAIN_MENU


:CMD_ADB
cls
echo.
echo  %C_CYAN%--------------------------------------------------------------------------------%C_RESET%
echo   CMD (manual adb)
echo  %C_CYAN%--------------------------------------------------------------------------------%C_RESET%
echo.
echo   %C_DIM%Type EXIT to return to ADBSimpleTools.%C_RESET%
echo.
cmd /K "cd C:\adb"
cls
mode con: cols=105
goto :MAIN_MENU


:pull_ROM_from_phone
cls
echo.
echo  %C_CYAN%--------------------------------------------------------------------------------%C_RESET%
echo   PULL STOCK ROM                                                     %C_RED%(large)%C_RESET%
echo  %C_CYAN%--------------------------------------------------------------------------------%C_RESET%
echo.
echo   This pulls everything from the device's /system partition into
echo   %C_YEL%C:\adb\SYSTEMDUMP%C_RESET%.  It can be several GB.
echo.
adb pull /system C:\adb\SYSTEMDUMP
echo.
echo   %C_GREEN%--- DONE ---%C_RESET%
echo.
goto :MAIN_MENU


REM ============================================================================
REM   :GET_DEVICE_INFO
REM   Populates DEV_STATE, DEV_MODEL, DEV_VER, DEV_BATTERY, DEV_TRANSPORT,
REM   DEV_SERIAL based on the currently attached device (if any).
REM   DEV_STATE values:  connected | unauthorized | offline | none
REM ============================================================================
:GET_DEVICE_INFO
set "DEV_STATE=none"
set "DEV_MODEL="
set "DEV_VER="
set "DEV_BATTERY=?"
set "DEV_TRANSPORT="
set "DEV_SERIAL="

for /f "skip=1 tokens=1,2" %%a in ('adb devices 2^>nul') do (
	if "%%b"=="device" (
		set "DEV_SERIAL=%%a"
		set "DEV_STATE=connected"
	)
	if "%%b"=="unauthorized" (
		set "DEV_SERIAL=%%a"
		set "DEV_STATE=unauthorized"
	)
	if "%%b"=="offline" (
		set "DEV_SERIAL=%%a"
		set "DEV_STATE=offline"
	)
)

if not "!DEV_STATE!"=="connected" exit /b

echo !DEV_SERIAL! | findstr /C:":" >nul
if not errorlevel 1 ( set "DEV_TRANSPORT=Wi-Fi" ) else ( set "DEV_TRANSPORT=USB" )

for /f "delims=" %%a in ('adb shell getprop ro.product.model 2^>nul') do set "DEV_MODEL=%%a"
for /f "delims=" %%a in ('adb shell getprop ro.build.version.release 2^>nul') do set "DEV_VER=%%a"

REM Battery: try sysfs first (clean integer), fall back to dumpsys with literal match
for /f "delims=" %%a in ('adb shell cat /sys/class/power_supply/battery/capacity 2^>nul') do set "DEV_BATTERY=%%a"
if "!DEV_BATTERY!"=="?" (
	for /f "tokens=2 delims=:" %%a in ('adb shell dumpsys battery 2^>nul ^| findstr /B /C:"  level: "') do (
		if "!DEV_BATTERY!"=="?" set "DEV_BATTERY=%%a"
	)
)
REM Strip leading whitespace and any decimal part (e.g. "100.000" -> "100", " 95" -> "95")
if defined DEV_BATTERY for /f "tokens=1 delims=." %%a in ("!DEV_BATTERY!") do set "DEV_BATTERY=%%a"
if defined DEV_BATTERY for /f "tokens=*" %%a in ("!DEV_BATTERY!") do set "DEV_BATTERY=%%a"

exit /b