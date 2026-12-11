# glOSports-vanillaconquer

Command & Conquer: Red Alert on goodluckOS handhelds (GA36-MB, Allwinner A33), through [Vanilla Conquer](https://github.com/TheAssemblyArmada/Vanilla-Conquer), the portable build of the game's engine from the source code EA released under the GPL in 2020. Nothing of the game is in this repository: it plays the freeware CDs EA gave away in 2008, or the official demo.

**Status: work in progress.** The game runs under qemu-arm, from the menu to the first Allied mission; not tried on the console yet.

## Build

```
./build.sh               # vanillara, OpenAL Soft and isoextract for armhf, in out/redalert
./build.sh data          # the game's files from game/ into out/home (EA's RedAlert1_*Disc.rar, a CD's .iso, or ra95demo.zip)
./build.sh shot [secs]   # the game under qemu-arm on Xvfb, screenshots in out/shots
```

## Credits and licences

Vanilla Conquer is GPL-3.0 with EA's additional terms (TheAssemblyArmada and contributors, from Electronic Arts' source release). OpenAL Soft is LGPL-2.1. This repository's own code is GPL-3.0 as well. Command & Conquer: Red Alert is Electronic Arts'.
