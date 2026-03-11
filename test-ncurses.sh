#!/bin/bash
set -e
echo "=== ARM Linux Test Environment ==="
uname -a
echo ""
apt-get update -qq && apt-get install -y -qq gcc file > /dev/null 2>&1
echo "=== Library Architecture ==="
file /ncurses/lib/libncursesw.so.6.4
echo ""
echo "=== Compiling Test Program ==="
cd /test
gcc -o test test.c \
    -I/ncurses/include \
    -I/ncurses/include/ncursesw \
    -L/ncurses/lib \
    -lncursesw \
    -Wl,-rpath,/ncurses/lib
echo "✓ Compilation successful"
echo ""
echo "=== Binary Architecture ==="
file test
echo ""
echo "=== Library Dependencies ==="
ldd test
echo ""
echo "=== Running Test Program ==="
./test