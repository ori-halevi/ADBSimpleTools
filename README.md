# ADBSimpleTools

A Windows batch front-end for the Android Debug Bridge (ADB). It wraps the
most common ADB and Fastboot operations behind a clean numbered menu so you
don't have to memorize commands or paste long shell snippets.

```
 ================================================================================
                           ADB Simple Tools  -  by ORI
 ================================================================================

   Device:  Pixel 7  -  Android 14  -  95%  -  USB

   WI-FI
     00    Connect to a device over Wi-Fi

   INSTALL
      1    Install an app
      2    Install several times in a row
      3    Install a list of APKs from a folder
   ...
```

## A note about this project

I wrote ADBSimpleTools back in **2020** while I was experimenting with
custom Android ROMs. The workflow involved a lot of repetitive ADB calls -
flashing, installing batches of APKs, pulling files for inspection, taking
screenshots of intermediate states, monkey-testing apps that misbehaved on
modified system images. Typing those commands out by hand for the hundredth
time got old fast, so I built this menu on top of `adb.exe` and kept growing
it as new tasks came up.

It sat on my disk for a few years. Now, in the AI era, I finally took an
afternoon to polish it up - tidied the UI, fixed a handful of latent bugs,
hardened the setup flow, and finally pushed it to GitHub. **Better late
than never.**

## Features

- **Wi-Fi pairing**  - one-click `adb tcpip` + `connect` over the local network
- **Install / uninstall**  - single APK, bulk-install from a folder, single
  uninstall, list-driven bulk uninstall, or "uninstall whatever is on screen"
- **Browse & search**  - list every installed package with its APK path,
  filter by name
- **Pull / push**  - move files between PC and device by path
- **Foreground app detection**  - quick "what app is in front right now?"
- **Monkey testing**  - automated crash/error log capture for a target package
- **Capture**  - screenshots and screen recordings, saved locally with a
  unique filename
- **Reboot helpers**  - recovery, bootloader, fastboot, download mode, normal
- **Shell shortcuts**  - drop into `adb shell` or a `cmd` in `C:\adb` and
  return to the menu by typing `exit`
- **Stock ROM pull**  - dumps the device's `/system` partition

The main menu also shows a live status line for the currently connected
device (model, Android version, battery level, USB or Wi-Fi).

## Requirements

- Windows 10 or 11
- The official Android Platform Tools (`adb.exe` and friends) from Google:
  https://developer.android.com/tools/releases/platform-tools
- A device with **USB debugging** enabled in Developer Options

## Installation

1. Download the Android Platform Tools ZIP from the link above.
2. Extract the ZIP. You'll get a `platform-tools` folder containing
   `adb.exe`, `fastboot.exe`, several DLLs, and other files.
3. Place `ADBSimpleToolsByORI .bat` and `KeepScreenOn.bat` from this repo
   **inside that `platform-tools` folder**, next to `adb.exe`.
4. Double-click `ADBSimpleToolsByORI .bat`.

On first run the script will:

- Copy itself and the platform-tools files to `C:\adb`
- Add `C:\adb` to your **user** PATH (no administrator rights required)

If `adb.exe` is missing when you run the script, you'll see a clear error
message explaining what to download and where to put it.

> **Heads up:** the script will refuse to run if it cannot find `adb.exe`
> next to itself and `C:\adb\adb.exe` does not already exist.

## Usage

Run the bat file and pick an option from the menu. At almost every prompt
you can type `0` to abort and return to the main menu.

A background helper script (`KeepScreenOn.bat`) starts alongside the main
script. It periodically nudges the device so the screen doesn't sleep while
you're running long operations. It is attached to the main script's
console, so closing the main window kills it too - no orphaned processes.

## Warnings

### Bulk install grants ALL permissions automatically

The bulk-install option (menu choice **3**, "Install a list of APKs from a
folder") runs:

```
adb install -r -t -d -g --user 0 <apk>
```

The flags mean:

- `-r` - reinstall, keeping existing data
- `-t` - allow test packages
- `-d` - allow **downgrade** (overrides the version-protection check)
- `-g` - **grant every runtime permission automatically**, with no prompts on
  the device

Only use this option with APKs you trust. Malicious or unknown APKs installed
this way receive every permission they ask for (camera, microphone, contacts,
SMS, location, storage, etc.) without any confirmation. For unknown APKs, use
menu option **1** instead, which installs without `-g`.

### Other things worth knowing

- Option **6** ("Uninstall the running app") will uninstall whatever app is
  currently in the foreground on the device. There is a safety prompt for a
  short allow-list of important system apps, but anything else is removed
  immediately.
- Option **14** dumps the entire `/system` partition to `C:\adb\SYSTEMDUMP`.
  That folder may contain vendor keys and other sensitive material - keep it
  off public file shares and out of git (it's already in `.gitignore`).
- Screenshots and screen recordings go to `C:\adb\PIC` and `C:\adb\VIDEO`.
  These can contain anything that was on your device's screen at the time
  (messages, passwords, banking apps). Those folders are also gitignored.

## Troubleshooting

**The window opens too small.** The script tries three different APIs at
startup to force a 105 x 42 console (`Host.UI.RawUI` for legacy `conhost`,
ANSI `\e[8;rows;cols;t` for Windows Terminal, and `mode con` as a fallback).
If your terminal ignores all three, set the size manually: right-click the
shortcut → Properties → Layout → Window Size 105 x 42.

**The device shows as `unauthorized`.** Check the device screen and accept
the "Allow USB debugging?" prompt.

**Wi-Fi connect fails.** Make sure the phone and PC are on the same local
network. The script tries to nudge the Wi-Fi settings open on the device,
but some OEM skins prevent that programmatically.

---

## בעברית

הכלי הזה הוא תפריט פשוט מעל ADB, שכתבתי ב-**2020** כשעבדתי על קוסטומיזציה
של רומים לאנדרואיד. הייתי צריך לחזור שוב ושוב על אותן פעולות - להתקין חבילות
APK, למשוך קבצים, לעשות צילומי מסך של מצבים ביניים, להריץ Monkey על אפליקציות
שקרסו על מערכת מותאמת - והרגשתי שאני מבזבז זמן על הקלדת אותן פקודות. הסקריפט
נולד מתוך הצורך הזה.

הוא ישב אצלי בדיסק כמה שנים. בעידן ה-AI החלטתי **באיחור** לקחת אחר צהריים
ולנקות אותו - לסדר את ה-UI, לתקן באגים, להוסיף הגנות בהתקנה - ולהעלות סוף סוף
לגיטהאב.

**שימוש:** הפעל את `ADBSimpleToolsByORI .bat`, חבר מכשיר ב-USB עם debugging
מופעל, ובחר אופציה מהתפריט. בכל שלב אפשר להקליד `0` כדי לחזור לתפריט הראשי.

**אזהרה חשובה:** אופציה 3 (התקנה מתיקייה) מתקינה כל APK עם כל ההרשאות שהוא
מבקש, אוטומטית. אל תשתמש בה לאפליקציות שאתה לא סומך עליהן. לאפליקציות לא
מהימנות, השתמש באופציה 1 שלא מעניקה הרשאות אוטומטית.

---

## License

Licensed under the Apache License, Version 2.0. See [LICENSE](LICENSE).
