# The build image: Debian with the armhf cross compiler and the libraries Vanilla Conquer and OpenAL Soft link
# (armhf); qemu-arm and Xvfb run the game here for screenshots, bsdtar reads the game's CDs.
FROM debian:trixie

RUN dpkg --add-architecture armhf && apt-get update && apt-get install -y --no-install-recommends \
    crossbuild-essential-armhf pkg-config git ca-certificates curl file zip unzip cmake ninja-build \
    libarchive-tools qemu-user xvfb imagemagick xdotool \
    libsdl2-dev:armhf libasound2-dev:armhf \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /repo
