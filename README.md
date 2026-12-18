# Lidline

**Keep an Apple silicon MacBook awake on its charger, even with the lid closed.** Unplug it and normal sleep returns. The display can still go dark.

[![Build Lidline](https://github.com/jthmz/Lidline/actions/workflows/build.yml/badge.svg)](https://github.com/jthmz/Lidline/actions/workflows/build.yml)

![Lidline interface with simulated readings for a plugged-in MacBook at 86% charge](Docs/panel.png)

## Try the interface

Open [App/panel.html](App/panel.html) locally in a browser. Use the controls to simulate unplugging, low battery and lid movement. The browser preview never changes power settings.

## First launch

The setup guide checks charger status and battery level, asks before installing anything, and walks through a lid test. Use **Setup** any time to replay it. The browser preview has the same guide with simulated data.

![Lidline setup guide using example readings](Docs/guide.png)

## Optional Windows companion

For Macs running Ollama, use Python 3.10 or later on Windows and run this from the checkout.

```powershell
python Windows/companion.py
```

The companion opens a local dashboard, checks loopback ports 11435 and 11436, and lists the first available model on each. If you need a link, choose **Setup** and follow the SSH instructions. Use the Remote Login address from the Mac. Verify the fingerprint on that Mac before trusting the connection. Run each command in its own terminal. The companion never runs the generated commands or stores passwords. Keep the terminal windows open.

A successful check confirms that the local endpoint lists a model. The Windows companion cannot verify a physical lid position, authenticate the remote computer on your behalf or install the Mac helper. Its **Try Mac interface** controls are simulated.

## Build and run on your Mac

This is an early developer build for Apple silicon running macOS 13 or later. Use Xcode Command Line Tools and Python 3. The app uses AppKit, WebKit and built-in macOS power tools.

```sh
git clone https://github.com/jthmz/Lidline.git
cd Lidline
python3 Tests/check.py
bash build.sh
open build/Lidline.app
```

The build creates an ad hoc signed app and `build/Lidline-arm64.zip`. It has no Developer ID signature or Apple notarization. macOS may block a downloaded copy. Building locally is recommended.

1. Connect your charger and check that the battery is at least 15%.
2. Open Lidline and turn on **Closed-lid mode**. Review the confirmation and approve the macOS administrator prompt.
3. Wait for **Awake on power**. Lock your screen and close the lid. Check your remote session from another device before relying on it.
4. To uninstall, turn off **Closed-lid mode** and approve removal. Then delete the app.

## Power policy

| Condition | Behavior |
| --- | --- |
| AC power, battery at 15% or higher | Prevent system sleep, including while the lid is open |
| On battery, below 15%, or unreadable power source | Restore normal system sleep |
| Lid closes during active mode | Ask macOS to sleep the displays once |
| App quits | The helper keeps checking power |
| Mode switched off | Remove the helper and clear its override |

The helper checks power every three seconds and reconciles the system setting periodically. It uses a **system-wide** override affecting every user. It can interfere with manual sleep and other sleep utilities. Display sleep can affect an external monitor too. Keep screen locking enabled and use a ventilated surface. **Disable the helper before carrying a closed Mac in a bag.** A crash, power transition or forced shutdown can delay restoration. A sleeping Mac may require opening the lid to wake.

## Recovery

If the UI is unavailable, open the lid and run the included removal script from the checkout.

```sh
sudo /bin/sh Power/remove.sh
pmset -g
```

If the helper is already gone and its sleep override remains, inspect other power utilities first. To clear the system-wide override manually, run `sudo pmset -a disablesleep 0`.

## Under the hood

- [Power/monitor.sh](Power/monitor.sh) runs inside a root-owned launchd property list at `/Library/LaunchDaemons/app.lidline.power.plist`. It needs no network connections or input simulation.
- [Power/install.in](Power/install.in) checks for an existing override, installs the helper and checks activation. It rolls back if verification fails.
- [App/main.swift](App/main.swift) reads local power and lid information. Only the embedded installation and removal scripts can request administrator authorization, after a native confirmation. The app receives no password.
- [Tests/check.py](Tests/check.py) substitutes simulated readings for the power tools. CI checks transitions, builds the app and verifies its ad hoc signature. The tests cannot certify lid behavior on every Mac or macOS update.

The closed-lid approach relies on macOS behavior outside Apple's [documented external-display setup](https://support.apple.com/en-us/102501). Read [Apple’s ventilation guidance](https://support.apple.com/en-us/102336) before using a closed laptop for sustained work.
