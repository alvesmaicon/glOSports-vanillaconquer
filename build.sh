#!/usr/bin/env bash
# Red Alert for goodluckOS, without the game: Vanilla Conquer's vanillara and OpenAL Soft, for armhf.
#   ./build.sh               the game, out/redalert (vanillara, lib/libopenal.so.1, isoextract)
#   ./build.sh app           the App Installer's zip, out/RedAlert-<version>.zip (APP_VERSION, or git's)
#   ./build.sh data          the game's files from game/ into out/data: EA's freeware CD (RedAlert1_*Disc.rar,
#                            or its .iso) or the demo (ra95demo.zip)
#   ./build.sh shot [secs]   the game under qemu-arm on Xvfb with out/data, a screenshot every 10 s into
#                            out/shots. SHOT_STEPS: xdotool commands split by |, one after each shot
# Runs in the glosports-vanillaconquer image (Dockerfile); sources and build trees stay in the vanillaconquer-work
# volume.
set -euo pipefail

HERE=$(cd "$(dirname "$0")" && pwd)
IMAGE=glosports-vanillaconquer

if [ ! -f /.dockerenv ]; then
    docker image inspect $IMAGE >/dev/null 2>&1 || docker build -t $IMAGE "$HERE"
    # the image has no git
    export APP_VERSION=${APP_VERSION:-$(git -C "$HERE" describe --tags --always --dirty)}
    exec docker run --rm -i -v "$HERE:/repo" -v vanillaconquer-work:/work -e APP_VERSION -e SHOT_STEPS $IMAGE \
        /repo/build.sh "$@"
fi

W=/work
SRC=$W/src
BLD=$W/build
OUT=/repo/out
P=$OUT/redalert
ARMFLAGS="-O2 -march=armv7-a -mtune=cortex-a7 -mfpu=neon-vfpv4 -mfloat-abi=hard"
VC=9103a8e5aa9189ac222b74b5e439d0ae2c4fc39a
OPENAL=1.25.2
OPENAL_SHA=fb27e5839aa11f0e5b9d33756965291fad5d6909ab928ea1f796f4a1a6877894

# A source tarball with a pinned hash, unpacked once into $SRC/<name>
tarball() {
    local t=$SRC/$1.tar.gz
    if ! echo "$3  $t" | sha256sum -c --quiet >/dev/null 2>&1; then
        curl -fsSL -o "$t" "$2"
        echo "$3  $t" | sha256sum -c --quiet
    fi
    [ -d "$SRC/$1" ] || { mkdir "$SRC/$1"; tar -xzf "$t" -C "$SRC/$1" --strip-components=1; }
}

toolchain() {
    cat > "$BLD/armhf.cmake" <<'EOF'
set(CMAKE_SYSTEM_NAME Linux)
set(CMAKE_SYSTEM_PROCESSOR arm)
set(CMAKE_C_COMPILER arm-linux-gnueabihf-gcc)
set(CMAKE_CXX_COMPILER arm-linux-gnueabihf-g++)
set(CMAKE_LIBRARY_ARCHITECTURE arm-linux-gnueabihf)
set(CMAKE_FIND_ROOT_PATH /usr/arm-linux-gnueabihf)
set(ENV{PKG_CONFIG_LIBDIR} /usr/lib/arm-linux-gnueabihf/pkgconfig:/usr/share/pkgconfig)
EOF
}

# goodluckOS has no OpenAL: OpenAL Soft with ALSA only, in the app's lib/
build_openal() {
    tarball openal-soft https://github.com/kcat/openal-soft/archive/refs/tags/$OPENAL.tar.gz $OPENAL_SHA
    cmake -S "$SRC/openal-soft" -B "$BLD/openal" -G Ninja -DCMAKE_TOOLCHAIN_FILE="$BLD/armhf.cmake" \
        -DCMAKE_BUILD_TYPE=Release -DCMAKE_C_FLAGS="$ARMFLAGS" -DCMAKE_CXX_FLAGS="$ARMFLAGS" \
        -DCMAKE_SHARED_LINKER_FLAGS="-static-libstdc++ -static-libgcc" \
        -DALSOFT_UTILS=OFF -DALSOFT_EXAMPLES=OFF -DALSOFT_TESTS=OFF -DALSOFT_REQUIRE_ALSA=ON \
        -DALSOFT_BACKEND_PIPEWIRE=OFF -DALSOFT_BACKEND_PULSEAUDIO=OFF -DALSOFT_BACKEND_JACK=OFF \
        -DALSOFT_BACKEND_OSS=OFF -DALSOFT_BACKEND_SNDIO=OFF -DALSOFT_BACKEND_PORTAUDIO=OFF \
        -DALSOFT_BACKEND_SDL2=OFF -DALSOFT_BACKEND_SDL3=OFF > "$BLD/openal.cmake.log"
    ninja -C "$BLD/openal" > "$BLD/openal.log"
    cp -L "$BLD/openal/libopenal.so.1" "$P/lib/"
}

build_vanillara() {
    [ -d "$SRC/vanilla-conquer" ] || git clone -q https://github.com/TheAssemblyArmada/Vanilla-Conquer "$SRC/vanilla-conquer"
    git -C "$SRC/vanilla-conquer" cat-file -e $VC 2>/dev/null || git -C "$SRC/vanilla-conquer" fetch -q origin
    git -C "$SRC/vanilla-conquer" checkout -q $VC
    cmake -S "$SRC/vanilla-conquer" -B "$BLD/vc" -G Ninja -DCMAKE_TOOLCHAIN_FILE="$BLD/armhf.cmake" \
        -DCMAKE_BUILD_TYPE=Release -DCMAKE_C_FLAGS="$ARMFLAGS" -DCMAKE_CXX_FLAGS="$ARMFLAGS" \
        -DBUILD_VANILLATD=OFF -DBUILD_VANILLARA=ON -DNETWORKING=OFF \
        -DOPENAL_INCLUDE_DIR="$SRC/openal-soft/include/AL" -DOPENAL_LIBRARY="$P/lib/libopenal.so.1" \
        -DCMAKE_EXE_LINKER_FLAGS="-static-libstdc++ -static-libgcc" -DCMAKE_BUILD_WITH_INSTALL_RPATH=ON \
        -DCMAKE_INSTALL_RPATH='$ORIGIN/lib' > "$BLD/vc.cmake.log"
    ninja -C "$BLD/vc" vanillara > "$BLD/vc.log"
    arm-linux-gnueabihf-strip -o "$P/vanillara" "$BLD/vc/vanillara"
}

game() {
    mkdir -p "$SRC" "$BLD" "$P/lib"
    toolchain
    build_openal
    build_vanillara
    arm-linux-gnueabihf-gcc $ARMFLAGS -Wall -s /repo/native/isoextract.c -o "$P/isoextract"
    file "$P/vanillara"
    arm-linux-gnueabihf-readelf -d "$P/vanillara" | grep -E 'NEEDED|RUNPATH'
}

# The App Installer's zip: the game, the first start's screen and app/, with the licenses of what it carries
app() {
    local a=$OUT/app/RedAlert v=$APP_VERSION zip
    game
    rm -rf "$a"
    mkdir -p "$a/lib" "$a/licenses"
    cp -r /repo/app/. "$a/"
    cp "$P/vanillara" "$P/isoextract" "$a/"
    cp "$P/lib/libopenal.so.1" "$a/lib/"
    arm-linux-gnueabihf-gcc $ARMFLAGS -Wall -D_REENTRANT $(arm-linux-gnueabihf-pkg-config --cflags sdl2) \
        /repo/native/setup.c -o "$a/setup" -lSDL2 -lSDL2_ttf -s
    cp "$SRC/vanilla-conquer/License.txt" "$a/licenses/VanillaConquer.License.txt"
    cp "$SRC/openal-soft/COPYING" "$a/licenses/OpenALSoft.COPYING.txt"
    printf 'lib/libopenal.so.1 is OpenAL Soft %s, unmodified; its source:\nhttps://github.com/kcat/openal-soft/archive/refs/tags/%s.tar.gz\nvanillara is Vanilla Conquer %s, unmodified; its source:\nhttps://github.com/TheAssemblyArmada/Vanilla-Conquer/tree/%s\n' \
        $OPENAL $OPENAL $VC $VC > "$a/licenses/SOURCES.txt"
    cp /repo/LICENSE "$a/licenses/LICENSE.txt"
    cp /repo/licenses/* "$a/licenses/"
    sed -i "s/@VERSION@/$v/" "$a/app.puppy"
    zip=$OUT/RedAlert-$v.zip
    rm -f "$zip"
    (cd "$OUT/app" && zip -q -r -9 "$zip" RedAlert)
    echo "== out/${zip##*/}: $(find "$a" -type f | wc -l) files, $(du -sk "$a" | cut -f1) KB unpacked, $(($(stat -c %s "$zip") / 1024)) KB zipped"
}

# the engine's own user folder holds the game's files, its settings and the saves
VCHOME=$OUT/home
VCDIR=$VCHOME/.config/vanilla-conquer/vanillara

# runs one of the console's tools here
arm() { QEMU_LD_PREFIX=/ qemu-arm "$@"; }

# REDALERT.MIX, and each CD's MAIN.MIX in allied/ or soviet/ (the volume label says which CD it is)
from_iso() {
    local label sub
    label=$(arm "$P/isoextract" "$1")
    case $label in CD1) sub=allied ;; CD2) sub=soviet ;; *) echo "$1: not a Red Alert CD ($label)" >&2; exit 1 ;; esac
    mkdir -p "$VCDIR/$sub"
    arm "$P/isoextract" "$1" INSTALL/REDALERT.MIX "$VCDIR/REDALERT.MIX" > /dev/null
    arm "$P/isoextract" "$1" MAIN.MIX "$VCDIR/$sub/MAIN.MIX" > /dev/null
}

data() {
    local g=/repo/game f found=
    rm -rf "$VCDIR"
    mkdir -p "$VCDIR"
    for f in "$g"/RedAlert1_*Disc.rar; do
        [ -f "$f" ] || continue
        bsdtar -xOf "$f" "$(bsdtar -tf "$f" | grep -i '\.iso$' | head -n 1)" > /tmp/cd.iso
        from_iso /tmp/cd.iso
        rm -f /tmp/cd.iso
        found=1
    done
    for f in "$g"/*.[iI][sS][oO]; do
        [ -f "$f" ] && { from_iso "$f"; found=1; }
    done
    if [ -z "$found" ] && [ -f "$g/ra95demo.zip" ]; then
        unzip -j -q "$g/ra95demo.zip" ra95demo/INSTALL/REDALERT.MIX ra95demo/INSTALL/MAIN.MIX -d "$VCDIR"
        found=1
    fi
    [ -n "$found" ] || { echo "no Red Alert in game/: RedAlert1_AlliedDisc.rar, a CD's .iso or ra95demo.zip" >&2; exit 1; }
    printf '[Paths]\nDataPath=%s\n\n[Video]\nWidth=640\nHeight=480\n' "/home/player/.config/vanilla-conquer/vanillara" \
        > "$VCDIR/REDALERT.INI"
    find "$VCDIR" -type f -exec ls -la {} \;
}

shot() {
    local secs=${1:-60} shots=$OUT/shots t xvfb game step=0 steps
    IFS='|' read -ra steps <<< "${SHOT_STEPS:-}"
    [ -f "$VCDIR/REDALERT.MIX" ] || data
    sed -i "s|^DataPath=.*|DataPath=$VCDIR|" "$VCDIR/REDALERT.INI"
    # xdotool's pointer reaches the game only without relative mouse mode
    grep -q '^RawInput' "$VCDIR/REDALERT.INI" || printf '\n[Mouse]\nRawInput=no\n' >> "$VCDIR/REDALERT.INI"
    rm -rf "$shots"
    mkdir -p "$shots"
    # OpenAL Soft's wave writer in place of ALSA: the sound lands in out/shots/audio.wav
    printf '[general]\ndrivers=wave\n[wave]\nfile=%s/audio.wav\n' "$shots" > "$VCHOME/.alsoftrc"
    Xvfb :9 -screen 0 640x480x24 -nolisten tcp &
    xvfb=$!
    sleep 1
    (cd "$P" && HOME=$VCHOME DISPLAY=:9 SDL_RENDER_DRIVER=software QEMU_LD_PREFIX=/ \
        exec qemu-arm ./vanillara > "$shots/game.log" 2>&1) &
    game=$!
    for ((t = 10; t <= secs; t += 10)); do
        sleep 10
        kill -0 $game 2>/dev/null || { echo "vanillara exited before ${t}s"; break; }
        DISPLAY=:9 import -window root "$shots/t$t.png"
        case ${steps[$step]:-} in
            "") ;;
            *) DISPLAY=:9 xdotool ${steps[$step]} ;;
        esac
        step=$((step + 1))
    done
    kill -9 $game 2>/dev/null || true
    kill $xvfb
    tail -n 30 "$shots/game.log"
    ls "$shots"
}

case "${1:-game}" in
    game) game ;;
    app) app ;;
    icon) sh /repo/tools/icon.sh ;;
    data) data ;;
    shot) shift; shot "$@" ;;
    *) sed -n '2,8p' "$0"; exit 1 ;;
esac
