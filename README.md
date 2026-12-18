![Lidline · Close the lid. Keep the job running.](Docs/lidline.png)

# Lidline

**Created by Joe Martin** · Apple silicon MacBooks · macOS 13 or later

Keep a local model, build or render running when you close your MacBook on charger power. Unplug it and Lidline restores normal sleep. You can run it with just the charger, without a dummy HDMI plug or external display.

> [!WARNING]
> **0.1.0 Preview 1 is not Apple-notarized.** The app has an ad hoc signature only. macOS may block a downloaded copy. If that happens, [build from source](#build-from-source) or wait for a notarized release.

**[Download the Mac DMG](https://github.com/jthmz/Lidline/releases/download/v0.1.0-preview.1/Lidline-0.1.0-preview.1-macOS-arm64.dmg)** · [Release notes and checksums](https://github.com/jthmz/Lidline/releases/tag/v0.1.0-preview.1) · [Wiki](https://github.com/jthmz/Lidline/wiki) · [Windows companion](https://github.com/jthmz/Lidline/wiki/Windows-companion)

![Lidline showing Awake on power with simulated charger, battery and lid readings](Docs/panel.png)

## Your first minute

1. Open the DMG, drag **Lidline** to **Applications**, then launch it from Applications.
2. Connect power and charge to at least 15%. Open **Setup**, review **Closed-lid mode** and approve installation in the macOS administrator prompt.
3. Wait for **Awake on power**. Lock with **Control–Command–Q**, then close the lid. After one minute, check that your job is still progressing from a second device.
4. Before travelling, switch the mode **off** and approve removal. Deleting the app alone leaves the helper running.

Keep the Mac on a hard, ventilated surface. **Never pack it away with the override active.** Lidline uses power behavior outside [Apple’s documented external-display setup](https://support.apple.com/en-us/102501). Repeat the [lid test](https://github.com/jthmz/Lidline/wiki/First-run) after macOS updates.

<details>
<summary>See the guided setup and try the controls without installing anything</summary>

![Lidline setup with example readings](Docs/guide.png)

Open a local copy of [App/panel.html](App/panel.html) in a browser. Try unplugging, low charge and lid changes. This simulation cannot change system settings.

</details>

## When does the Mac sleep?

| While the helper is installed | What happens |
| --- | --- |
| Plugged in at 15% or above | Prevents system sleep for every user, even with the lid open |
| Lid closes during active mode | Requests display sleep once, which may affect external monitors |
| Unplugged, below 15% or power reading unavailable | Restores normal sleep policy on the next check |
| You quit the app | The helper continues checking every three seconds |

Normal sleep policy lets macOS decide when to sleep. Other utilities, crashes and power changes can delay sleep. Keep screen locking enabled. [Power and privacy](https://github.com/jthmz/Lidline/wiki/Power-and-privacy) · [Troubleshooting and removal](https://github.com/jthmz/Lidline/wiki/Recovery)

## Optional Windows dashboard

Check up to two Macs running Ollama over existing SSH tunnels. The companion shows model availability and walks you through creating a connection. It cannot read the physical lid or change Mac power settings. [Set up the Windows companion](https://github.com/jthmz/Lidline/wiki/Windows-companion).

## Build from source

On an Apple silicon Mac with Xcode Command Line Tools and Python 3, build the same preview locally.

```sh
git clone --branch v0.1.0-preview.1 --depth 1 https://github.com/jthmz/Lidline.git
cd Lidline
python3 Tests/check.py
bash build.sh
open build/Lidline.app
```

Run `bash Packaging/dmg.sh` to create and verify a local disk image. For a code walkthrough, see [Build and verification](https://github.com/jthmz/Lidline/wiki/Build-and-verification).

[![Build Lidline](https://github.com/jthmz/Lidline/actions/workflows/build.yml/badge.svg)](https://github.com/jthmz/Lidline/actions/workflows/build.yml) · [Report a problem](https://github.com/jthmz/Lidline/issues)
