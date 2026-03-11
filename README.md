I bought a [retro gaming handheld](https://lomiyoo.com/products/miyoo-mini-flip). It runs `arm-linux-gnueabihf`, or "Linux on a 32-bit ARM CPU with hard-float (HF) hardware acceleration". Last year, I had fun [porting `htop` to my iPod touch 4](https://github.com/htop-dev/htop/pull/1828), so I entertained the idea of doing it for this little device, too.

<img width="1220" height="797" alt="image" src="https://github.com/user-attachments/assets/1124079b-1b61-4b27-b50e-4e3a22063e6e" />

The handheld comes with a minimal Linux system. It already includes the good-ol' `top` program. The major challenge I see is to compile `ncurses` for it. Since there are two pieces in the puzzle, I'll first describe the generic mechanism I cross-compile them with, and then go into the details.

# Toolchain

I compile from a M-chip MacBook. For cross-compilation toolchains, I tried these sources:
* [Arm GNU Toolchain](https://developer.arm.com/downloads/-/arm-gnu-toolchain-downloads) is a community supported pre-built GNU compiler toolchain for Arm based CPUs.
* [Bootlin](https://toolchains.bootlin.com/) provides ready-to-use cross-compilation toolchains.

Neither provides `arm-linux-gnueabihf` toolchains for macOS hosts - only bare-metal targets (`arm-none-eabi`) are available. Nevertheless, if you build from other kinds of host machines, try these resources first.

I also tried composing my own toolchain. On Homebrew, I found `arm-linux-gnueabihf-binutils`, but the only available ARM GCC is for bare-metal (`arm-none-eabi`), not specifically for Linux:

```sh
$ brew install arm-linux-gnueabihf-binutils
$ brew search gcc | grep -i arm
arm-none-eabi-gcc
gcc-arm-embedded
```

Therefore, I chose to use Docker with Ubuntu, which provides the full `gcc-arm-linux-gnueabihf` toolchain. The basic structure looks like this:

```dockerfile
FROM ubuntu:22.04
# Install cross-compilation tools and dependencies
RUN apt-get update && \
  DEBIAN_FRONTEND=noninteractive apt-get install -y \
  gcc-arm-linux-gnueabihf \
  g++-arm-linux-gnueabihf \
  binutils-arm-linux-gnueabihf \
  build-essential \
  ...
  && rm -rf /var/lib/apt/lists/*
WORKDIR /build
COPY foo-1.2.3 /build/foo-1.2.3
COPY build-foo.sh /build/build.sh
RUN chmod +x /build/build.sh
CMD ["/build/build.sh"]
```

where `foo-1.2.3` is a folder containing the source code. When building from a container, it's a good practice to copy the source code folder into the image, rather than attaching it as a volume. This makes sure we start every build with a clean directory structure.

I struggled for a while picking a version of Ubuntu. On one hand, the device only has Glibc +<=2.28, which was causing a [[202603101733 Glibc Version Mismatch|Glibc Version Mismatch]] problem, so Gemini had suggested using `ubuntu:18.04`. But that prevented `docker build` from executing `apt-get update`, so I decided to statically link all the libraries instead, which allowed me to roll back (forward?) to `ubuntu:22.04`. If someone succeeds in upgrading the `glibc` library in Miyoo Mini Flip, let me know.

Speaking of AI suggestions, Claude had suggested to use [OrbStack](https://orbstack.dev/) instead of Docker. It's supposed to be a lighter & faster alternative. I tried it. Build succeeded. But I can’t run all my tests with it, because OrbStack doesn’t support emulating other architectures. Thus, I decided to stick with Docker, whose "BuildKit" feature (`docker buildx`) gives me emulation. Remind me to give it another chance when OrbStack adds emulation support.

# ncurses

**Where to find my files**. I downloaded & unzipped an arbitrary version of `ncurses`. (Find the version I currently use in the recipe `download-ncurses` in `justfile`.) Then I created `Dockerfile.ncurses` and `build-ncurses.sh`.

There are several things in the build script that worth mentioning:

By default, `ncurses` will build an external database (`terminfo`) that describes how to draw on all terminals in existence. We don't need that many on our simple handheld. Let's compile `ncurses` to have a fallback `terminfo` built directly into the library:
- `--with-fallbacks="…"`: This is the magic. It compiles the data for these terminals into `libncursesw.a`.
- `--disable-db-install`: Since we are baking them in, we can tell `ncurses` not to even try building the external database (which avoids the `tic` error we saw earlier).

Likewise, we don't actually need to run all `make` steps to satisfy `htop`. `htop` only needs the libraries (`.so` or `.a`) and the headers (`.h`). Therefore, instead of running `make install`, I just run `make install.includes` and `make install.libs` individually.

Skipping these things means we avoid errors like this while compiling `ncurses`:

```
"terminfo.tmp", line 4408, terminal 'mintty': error writing /build/ncurses-arm-install/share/terminfo/m/mintty
? tic could not build /build/ncurses-arm-install/share/terminfo
Makefile:109: recipe for target 'install.data' failed
```

I don't want to bore you with `docker` commands; you can find the recipe `compile-ncurses`  in `justfile`. One trick I learned that worths mentioning is how to check the architecture of a compiled binary:
```shell
$ file output-ncurses/lib/libncursesw.so.6.4
output-ncurses/lib/libncursesw.so.6.4: ELF 32-bit LSB shared object, ARM, EABI5 version 1 (SYSV), dynamically linked, BuildID[sha1]=..., not stripped
```

Look for "ARM, EABI5". That's my sanity check for whether the compilation was really crossing to the intended platform.

Of course, we can also **verify by compiling a program** that imports `ncurses`. This is what I was referring to by "I needed emulation, so OrbStack won't cut it". Similarly, find the recipe `test-ncurses` in `justfile`. Again, this is just a sanity check; the `test-ncurses.c` is in no way as fancy as [the official examples](https://invisible-island.net/ncurses/ncurses-examples.html).

# htop

Now let's compile `htop` for the same architecture with the `ncurses` library we've just compiled. Again, find `download-htop`, `compile-htop`, and `test-htop` in `justfile`.

This time, other than `Dockerfile.htop` and `build-htop.sh` as you'd expect, a `pkg-config` file is also created: `ncursesw.pc`. The `.pc` file is a metadata file for [`pkg-config`](https://www.freedesktop.org/wiki/Software/pkg-config/), a tool that `htop` (and most modern Linux software) uses to find libraries without you having to manually type out long paths for every header and library file. We need to provide this ourselves because -- to avoid the `tic` error above -- we skipped `make`'s `install.data` phase, which is often when the `.pc` files are generated or moved into place.

Particularly, in `build-htop.sh`, you'll find instructions for the linker to link some libraries statically:
```sh
LDFLAGS="-L${NCURSES_DIR}/lib -static" \
CPPFLAGS="-I${NCURSES_DIR}/include -I${NCURSES_DIR}/include/ncursesw" \
LIBS="-lncursesw -lpthread -lm" \
```

This makes the compiled `htop` binary portable and avoids having to copy over `ncurses` files to the device. It also helps to avoid the `glibc` version mismatch problem.

Also notice these configurations:
- **Library Naming:** `htop` looks for `libncurses` but wide-char version is `libncursesw` - solved with symlinks: `libncurses.so` → `libncursesw.so`
- **Cache variable override** for `configure`: `ac_cv_lib_ncurses_doupdate=yes`

# Deployment

Since the filesystem on my handheld -- `FAT32` -- doesn't support symlinks, the most robust approach is to stop using them entirely and tell `rsync` to "flatten" them into real files. This means we will use the `-L` (copy links as files) flag:

```bash
rsync -avzL --ignore-times output-htop/ onion@192.168.1.123:/mnt/SDCARD/.tmp_update/
```

Now you can see colorful system metrics by running `htop`!
