# glOSports-vanillaconquer

Command & Conquer: Red Alert on goodluckOS handhelds (GA36-MB, Allwinner A33), through [Vanilla Conquer](https://github.com/TheAssemblyArmada/Vanilla-Conquer), the portable build of the game's engine from the source code EA released under the GPL in 2020. Nothing of the game is in this repository: it plays the freeware CDs EA gave away in 2008, or the official demo.

**Status: work in progress.** The game plays well on a GA36-MB with goodluckOS 0.1.0 (Mesa's lima) and on an R36H (RK3326), with sound and the gamepad. The frame rate hasn't been measured. The app can also download EA's CDs by itself, once the player takes EA's licence: tried on an R36H over the USB network, with the two RARs served by a computer (the console's HTTPS to the Internet Archive was checked apart).

## Getting the game

In 2008, for the series' anniversary, EA gave Command & Conquer: Red Alert away as freeware: two CDs, Allied and Soviet, about 500 MB each, as RAR files. EA's server is long gone, but the Internet Archive kept them, and [EA's announcement](https://web.archive.org/web/20080901183216/http://www.ea.com/redalert/news-detail.jsp?id=62) too:

- [RedAlert1_AlliedDisc.rar](https://web.archive.org/web/20100130215623id_/http://na.llnet.cnc3tv.ea.com/u/f/eagames/cnc3/cnc3tv/RedAlert/RedAlert1_AlliedDisc.rar), the Allied campaign
- [RedAlert1_SovietDisc.rar](https://web.archive.org/web/20100130220258id_/http://na.llnet.cnc3tv.ea.com/u/f/eagames/cnc3/cnc3tv/RedAlert/RedAlert1_SovietDisc.rar), the Soviet campaign

Copy them to the console's HOME as they are, no need to unpack them (the ISO images inside, `CD1_ALLIED_DISC.ISO` and `CD2_SOVIET_DISC.ISO`, work too). One CD is enough to play: each holds its side's campaign, and the other side's simply doesn't start. EA's licence for this release, which comes in the RARs and in the app (`app/EA-EULA.txt`), lets you install and play your own copy, but not share it: that is why nothing of the game comes with the app.

Westwood's demo, `ra95demo.zip` (a few missions), works as well, in place of the CDs.

Or the app downloads them itself, when the console is on the internet: see below.

## Installing

1. **The app.** Download `RedAlert-*.zip` from [Releases](https://github.com/alvesmaicon/glOSports-vanillaconquer/releases), copy it to the `apps` folder of the console's HOME and install it with the App Installer. Without the App Installer, see below.
2. **The game.** Copy the RARs (or the ISOs, or the demo's zip) to HOME, anywhere but the `apps` folder: over USB, where the console shows up as a drive, or with the card in a card reader.
3. **Open Command & Conquer: Red Alert** in the launcher, among the games. The first time, a screen shows it copying the game's files into `HOME/.config/vanilla-conquer/vanillara` (a minute or two from an ISO, a few minutes from a RAR), then the game starts. A CD copied to HOME later is added at the next start. When it finds no game, the screen says what to copy, or offers the download.

The first start needs about 500 MB free in HOME for each CD. Afterwards the RARs or ISOs can be deleted.

**The download.** With no game in HOME, the first start offers to download EA's two CDs, about 1 GB, from the Internet Archive: *Read the licence* shows EA's licence, and *Download* means you take it. The console needs the internet over its USB cable, in network mode, with a phone or a computer sharing its connection (goodluckOS 0.1.0 has no network mode: copy the CDs there). The screen shows each CD's download, its check and its copy; the copy takes about a minute per CD, and the download as long as the Internet Archive takes to send 500 MB. Each RAR is deleted once copied, so it needs about 1.1 GB free in HOME while it works, and 1 GB afterwards. When the download stops (no internet, the Archive busy), the next start offers to finish it, and it goes on from where it stopped.

**Without the App Installer** (goodluckOS 0.1.0 has none): unzip `RedAlert-*.zip` into the `apps` folder of HOME, so that there is `HOME/apps/RedAlert/redalert.sh` (some unzip tools add a folder named after the zip in between: move `RedAlert` up if so). Then open `HOME/apps.puppy` in a plain text editor (Notepad on Windows; TextEdit on a Mac, after Format > Make Plain Text), add these lines at the end and save it:

```ini
[ENTRY]
CATEGORY=Games
NAME=Command & Conquer: Red Alert
COMMAND=cd /home/player/apps/RedAlert && exec sh redalert.sh
ICON=/home/player/apps/RedAlert/icon.png
```

Restart the console, since the launcher reads that file when it starts: Red Alert shows up among the games. Steps 2 and 3 are the same.

The game's files, its settings (`REDALERT.INI`) and the saves stay in `HOME/.config/vanilla-conquer/vanillara`, apart from the app: a newer zip updates the app the same way, and uninstalling it keeps them. The log of the last start is `HOME/logs/redalert.log`.

## Controls

The game is played with the mouse, so the pad drives the cursor, as Vanilla Conquer's gamepad support has it:

| Pad | In the game |
|---|---|
| Left stick | moves the cursor; R2 makes it faster |
| Right stick | scrolls the map |
| A | left click: selects, and gives an order where the cursor is (move, attack); held, draws a box around units |
| B | right click: deselects |
| Start | Enter |
| Select | Esc: the game's menu, with saving and loading |
| D-pad | keys 1 to 4: selects that team |
| L1 | Ctrl: with the D-pad, makes the selected units that team; with A, attacks the spot (force fire) |
| R1 | Alt: with A, moves onto the spot even over your own units |
| X | G: guard |
| Y | F: formation |

The controls are the original game's: A on a unit selects it, A on the ground with your units selected moves them there. In the Allied campaign your side is light blue (Greece), the Soviets red. A follows the console's confirm button.

## Build

```
./build.sh               # vanillara, OpenAL Soft, cdextract and curl for armhf, in out/redalert
./build.sh app           # the App Installer's zip, out/RedAlert-<version>.zip
./build.sh data          # the game's files from game/ into out/home (EA's RedAlert1_*Disc.rar, a CD's .iso, or ra95demo.zip)
./build.sh shot [secs]   # the game under qemu-arm on Xvfb, screenshots in out/shots
SHOT_STEPS="key Return|key Return" ./build.sh shot 60   # an xdotool step after each shot
```

It runs in Docker (Debian trixie with the armhf cross compiler), with the sources and build trees in the `vanillaconquer-work` volume. Vanilla Conquer is built at a pinned commit, OpenAL Soft, libarchive and curl from pinned release tarballs. GitHub Actions (`.github/workflows/app.yml`) builds the app's zip on every push to `main`; a tag like `v0.1.0` publishes it as that release, with `RELEASE.md` as its notes.

| File | |
|---|---|
| `app/redalert.sh` | the app: finds the CDs or the demo in HOME and copies the game's files the first time, writes the engine's settings (640x480, the gamepad on), then starts the game; or downloads EA's CDs first, when the player takes EA's licence |
| `app/app.puppy`, `app/icon.png` | the launcher's entry and the icon (`tools/icon.sh`) |
| `app/EA-EULA.txt` | EA's licence for the freeware release, shown before the download |
| `native/cdextract.c` | takes files out of a CD's ISO image, as it is or inside EA's RAR (libarchive), reading it only forward |
| `native/setup.c` | the first start's screen (SDL2 and Pixelify Sans, from glOSports-gdash): steps, progress, questions and the licence |

goodluckOS has no OpenAL and no HTTPS client, so the app carries OpenAL Soft (ALSA only) in `lib/`, and curl with mbedTLS and Mozilla's CA list for the download.

## Credits and licences

Vanilla Conquer is GPL-3.0 with EA's additional terms (TheAssemblyArmada and contributors, from Electronic Arts' source release). OpenAL Soft is LGPL-2.1. libarchive (in cdextract) is BSD-2-Clause, curl is under the curl licence, mbedTLS is Apache-2.0 and Mozilla's CA list (cacert.pem) MPL-2.0. Pixelify Sans is OFL-1.1. Their licences and sources are in `licenses/` and in the app's zip. This repository's own code is GPL-3.0 as well (`LICENSE`). Command & Conquer: Red Alert is Electronic Arts'; the app carries EA's licence for the freeware release only to show it before the download.
