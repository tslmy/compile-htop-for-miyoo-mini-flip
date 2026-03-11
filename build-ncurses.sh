#!/bin/bash
# ncurses ARM cross-compilation build script
# This script runs inside the Docker container
set -e
BUILD_DIR="/build/ncurses-6.4"
INSTALL_DIR="/build/ncurses-arm-install"
mkdir -p "$INSTALL_DIR"
cd "$BUILD_DIR"
./configure \
   --host=arm-linux-gnueabihf \
   --prefix="$INSTALL_DIR" \
   --with-fallbacks="xterm,xterm-256color,vt100,linux" \
   --disable-db-install \
   --enable-widec \
   --with-shared \
   --without-debug \
   --without-ada \
   --without-tests \
   CC=arm-linux-gnueabihf-gcc \
   CXX=arm-linux-gnueabihf-g++ \
   AR=arm-linux-gnueabihf-ar \
   AS=arm-linux-gnueabihf-as \
   LD=arm-linux-gnueabihf-ld \
   RANLIB=arm-linux-gnueabihf-ranlib
make -j$(nproc)
make install.includes
make install.libs
