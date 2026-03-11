#!/bin/bash
set -e
HTOP_DIR="/build/htop-3.3.0"
NCURSES_DIR="/build/ncurses-arm"
INSTALL_DIR="/build/htop-arm-install"
# Set up pkg-config for our ncurses
mkdir -p "${NCURSES_DIR}/lib/pkgconfig"
export PKG_CONFIG_PATH="${NCURSES_DIR}/lib/pkgconfig:$PKG_CONFIG_PATH"
export PKG_CONFIG_LIBDIR="${NCURSES_DIR}/lib/pkgconfig"
# Create symlinks so htop can find libncurses (it's looking for both ncurses and ncursesw)
cd "${NCURSES_DIR}/lib"
ln -sf libncursesw.so libncurses.so
ln -sf libncursesw.so.6 libncurses.so.6
ln -sf libncursesw.so.6.4 libncurses.so.6.4
ln -sf libncursesw.a libncurses.a
cd /build
echo "=== Building htop for ARM ==="
echo "htop source: $HTOP_DIR"
echo "ncurses location: $NCURSES_DIR"
echo "Install location: $INSTALL_DIR"
echo ""
mkdir -p "$INSTALL_DIR"
cd "$HTOP_DIR"
# Generate configure script
echo "=== Running autogen.sh ==="
./autogen.sh
# Configure htop for ARM with our ncurses
echo ""
echo "=== Configuring htop for ARM ==="
# Tell configure where to find ncurses
export CPPFLAGS="-I${NCURSES_DIR}/include -I${NCURSES_DIR}/include/ncursesw"
export LDFLAGS="-L${NCURSES_DIR}/lib"
# Show pkg-config detects our ncurses
echo "Testing pkg-config for ncursesw:"
pkg-config --modversion ncursesw || echo "  pkg-config check failed, will use manual flags"
echo ""
./configure \
   --host=arm-linux-gnueabihf \
   --prefix="$INSTALL_DIR" \
   --disable-unicode \
   HTOP_NCURSESW_CONFIG_SCRIPT=no \
   HTOP_NCURSES_CONFIG_SCRIPT=no \
   ac_cv_lib_ncurses_doupdate=yes \
   ac_cv_search_doupdate="-lncursesw" \
    LDFLAGS="-L${NCURSES_DIR}/lib -static" \
    CPPFLAGS="-I${NCURSES_DIR}/include -I${NCURSES_DIR}/include/ncursesw" \
    LIBS="-lncursesw -lpthread -lm" \
   CC=arm-linux-gnueabihf-gcc \
   CXX=arm-linux-gnueabihf-g++ \
   AR=arm-linux-gnueabihf-ar \
   RANLIB=arm-linux-gnueabihf-ranlib
echo ""
echo "=== Building htop ==="
make -j$(nproc)
echo ""
echo "=== Installing htop ==="
make install
echo ""
echo "=== Build Complete ==="
echo "Installation directory: $INSTALL_DIR"
ls -lh "$INSTALL_DIR/bin/"
# Verify the binary is ARM
echo ""
echo "=== Verifying ARM binary ==="
file "$INSTALL_DIR/bin/htop"
# Check dependencies
echo ""
echo "=== Checking dependencies ==="
arm-linux-gnueabihf-readelf -d "$INSTALL_DIR/bin/htop" | grep NEEDED || true
echo ""
echo "✅ htop successfully compiled for ARM!"
