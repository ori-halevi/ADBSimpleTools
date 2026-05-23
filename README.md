# ADBSimpleTools

A Windows batch front-end for the Android Debug Bridge (ADB). It wraps the
most common ADB / Fastboot operations behind a simple numbered menu so you
don't have to memorize commands.

Features include: install / uninstall apps (single or bulk), list packages,
pull / push files, take screenshots and screen recordings, monkey-test apps,
identify the foreground app, reboot the device into recovery / bootloader /
fastboot / download mode, connect over Wi-Fi, and pull the stock ROM.

## Requirements

- Windows
- The official Android Platform Tools (`adb.exe` and friends) from Google:
  https://developer.android.com/tools/releases/platform-tools
- A device with **USB debugging** enabled

## Installation

1. Download the Android Platform Tools ZIP from the link above.
2. Extract the ZIP. You will get a `platform-tools` folder containing
   `adb.exe`, `fastboot.exe`, several DLLs, and other files.
3. Place `ADBSimpleToolsByORI .bat` and `KeepScreenOn.bat` from this repo
   **inside that `platform-tools` folder**, next to `adb.exe`.
4. Double-click `ADBSimpleToolsByORI .bat`.

On first run the script will:

- Copy itself and the platform-tools files to `C:\adb`.
- Add `C:\adb` to your **user** PATH (no administrator rights required).

If `adb.exe` is missing when you run the script, you will see a clear error
message explaining what to download and where to put it.

> **Heads up:** the script will refuse to run if it cannot find `adb.exe`
> next to itself and `C:\adb\adb.exe` does not already exist.

## Usage

Run the bat file and pick an option from the menu. Most prompts let you type
`0` to go back to the main menu.

## Warnings

### App installation grants ALL permissions automatically

The bulk-install option (menu choice **3**, "Install a list of APKs from a
folder") runs:

```
adb install -r -t -d -g --user 0 <apk>
```

The flags mean:

- `-r` — reinstall, keeping existing data
- `-t` — allow test packages
- `-d` — allow **downgrade** (overrides the version-protection check)
- `-g` — **grant every runtime permission automatically**, with no prompts on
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
  That folder may contain vendor keys and other sensitive material — keep it
  off public file shares and out of git (it is already in `.gitignore`).
- Screenshots and screen recordings go to `C:\adb\PIC` and `C:\adb\VIDEO`.
  These can contain anything that was on your device's screen at the time
  (messages, passwords, banking apps). Those folders are also gitignored.

## License

Licensed under the Apache License, Version 2.0. See [LICENSE](LICENSE).
