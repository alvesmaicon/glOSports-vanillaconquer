Command & Conquer: Red Alert for goodluckOS, as an app for its App Installer or to install by hand, on [Vanilla Conquer](https://github.com/TheAssemblyArmada/Vanilla-Conquer), the portable build of the engine from the source code EA released in 2020. The zip has nothing of the game in it: it plays the freeware CDs EA gave away in 2008, or Westwood's demo.

**New in 0.2.0: the app downloads the game itself.** With no game in HOME, the first start offers to download EA's two freeware CDs from the Internet Archive, once you read and take EA's licence, and installs them with no RAR or ISO left behind. The console needs the internet over its USB cable (network mode, with a phone or a computer sharing its connection), which goodluckOS 0.1.0 doesn't have: there, copy the CDs to HOME as before.

**You need** a goodluckOS console (tested on a GA36-MB with goodluckOS 0.1.0, and on an R36H) and the game's files.

### Getting the game

EA's two freeware CDs, as the Internet Archive kept them from EA's server, about 500 MB each:

- [RedAlert1_AlliedDisc.rar](https://web.archive.org/web/20100130215623id_/http://na.llnet.cnc3tv.ea.com/u/f/eagames/cnc3/cnc3tv/RedAlert/RedAlert1_AlliedDisc.rar), the Allied campaign
- [RedAlert1_SovietDisc.rar](https://web.archive.org/web/20100130220258id_/http://na.llnet.cnc3tv.ea.com/u/f/eagames/cnc3/cnc3tv/RedAlert/RedAlert1_SovietDisc.rar), the Soviet campaign

There is no need to unpack them: the app reads the RARs as they are (the ISO images inside work too). One CD is enough to play its side's campaign. EA's licence for this release lets you install and play your own copy, but not share it. Westwood's demo, `ra95demo.zip`, works as well.

### Installing

1. **The app.** Copy `RedAlert-*.zip` to the `apps` folder of the console's HOME (over USB, where the console shows up as a drive, or with the card in a card reader) and install it with the App Installer. Without the App Installer, see below.
2. **The game.** Copy the RARs (or the ISOs, or the demo's zip) to HOME, anywhere but the `apps` folder.
3. **Open Command & Conquer: Red Alert** in the launcher, among the games. The first time, a screen shows it copying the game's files into `HOME/.config/vanilla-conquer/vanillara` (a minute or two from an ISO, a few minutes from a RAR), then the game starts. It needs about 500 MB free in HOME for each CD; the RARs or ISOs can be deleted afterwards.

**Or the download**, in step 3 when HOME has no game: *Read the licence* shows EA's licence, *Download* takes it and fetches both CDs, about 1 GB. The copy takes about a minute per CD, the download as long as the Internet Archive takes; each RAR is deleted once copied, so it needs about 1.1 GB free while it works. A download that stops goes on from where it stopped at the next start.

**Without the App Installer** (goodluckOS 0.1.0 has none): unzip `RedAlert-*.zip` into the `apps` folder of HOME, so that there is `HOME/apps/RedAlert/redalert.sh` (some unzip tools add a folder named after the zip in between: move `RedAlert` up if so). Open `HOME/apps.puppy` in a plain text editor, add these lines at the end, save it and restart the console, since the launcher reads that file when it starts. Red Alert shows up among the games; steps 2 and 3 are the same.

```ini
[ENTRY]
CATEGORY=Games
NAME=Command & Conquer: Red Alert
COMMAND=cd /home/player/apps/RedAlert && exec sh redalert.sh
ICON=/home/player/apps/RedAlert/icon.png
```

### Playing

The pad drives the mouse cursor: the left stick moves it (faster with R2), the right stick scrolls the map, A is the left click and B the right one. As in the original game, A on a unit selects it and A on the ground moves your selected units there; held, A draws a box around units. Select opens the game's menu, with saving and loading; Start is Enter. The D-pad picks teams 1 to 4 (L1 + D-pad makes one), X is guard and Y formation. The game's files, settings and saves stay in `HOME/.config/vanilla-conquer/vanillara`: updates and uninstalls of the app keep them.

Tested: the download on an R36H over the USB network, with the two RARs served by a computer (about 3 minutes for both CDs that way), and both campaigns. Not done yet: the frame rate hasn't been measured.

How it works, how to build it, and the credits: [README](https://github.com/alvesmaicon/glOSports-vanillaconquer#readme).
