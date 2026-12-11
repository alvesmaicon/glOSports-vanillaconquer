# The build image: Debian with the armhf cross compiler and the libraries Vanilla Conquer and OpenAL Soft link
# (armhf), SDL2_ttf for the first start's screen; qemu-arm and Xvfb run the game here for screenshots, bsdtar reads
# the RAR EA's CDs come in, ImageMagick draws the icon.
FROM debian:trixie

RUN dpkg --add-architecture armhf && apt-get update && apt-get install -y --no-install-recommends \
    crossbuild-essential-armhf pkg-config git ca-certificates curl file zip unzip cmake ninja-build \
    libarchive-tools qemu-user xvfb imagemagick xdotool \
    libsdl2-dev:armhf libsdl2-ttf-dev:armhf libasound2-dev:armhf \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /repo
