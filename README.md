# glOSports-vanillaconquer

Command & Conquer: Red Alert on goodluckOS handhelds (GA36-MB, Allwinner A33), through [Vanilla Conquer](https://github.com/TheAssemblyArmada/Vanilla-Conquer), the portable build of the game's engine from the source code EA released under the GPL in 2020. Nothing of the game is in this repository: it plays the freeware CDs EA gave away in 2008, or the official demo.

**Status: work in progress.** The game plays on an R36H with sound and the gamepad; the GA36-MB's test is under way. On its first start the app takes EA's CDs from HOME (the RARs as EA gave them, or their ISO images) or, once the player takes EA's licence, downloads them from EA's 2008 release as the Internet Archive keeps it.

## Build

```
./build.sh               # vanillara, OpenAL Soft, cdextract and curl for armhf, in out/redalert
./build.sh data          # the game's files from game/ into out/home (EA's RedAlert1_*Disc.rar, a CD's .iso, or ra95demo.zip)
./build.sh shot [secs]   # the game under qemu-arm on Xvfb, screenshots in out/shots
```

## Credits and licences

Vanilla Conquer is GPL-3.0 with EA's additional terms (TheAssemblyArmada and contributors, from Electronic Arts' source release). OpenAL Soft is LGPL-2.1. libarchive (in cdextract) is BSD-2-Clause, curl is under the curl licence, mbedTLS is Apache-2.0 and Mozilla's CA list (cacert.pem) MPL-2.0. Pixelify Sans is OFL-1.1. This repository's own code is GPL-3.0 as well. Command & Conquer: Red Alert is Electronic Arts'; the app carries EA's licence for the freeware release (app/EA-EULA.txt) only to show it before the download.
