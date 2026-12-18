#!/bin/bash
# Build mpv linked against the local FFmpeg build (HAP fork).
# Run from MSYS2 MINGW64.

set -euo pipefail

MPV_SRC="${1:-/c/ff/mpv}"
FFMPEG_SRC="${FFMPEG_SRC:-/c/ff/ff}"
FFMPEG_PREFIX="${FFMPEG_PREFIX:-$FFMPEG_SRC/build}"
BUILD_DIR="${MPV_BUILD_DIR:-$MPV_SRC/build}"
INSTALL_DIR="${MPV_INSTALL_DIR:-$BUILD_DIR/install}"

echo "=========================================="
echo "mpv - Custom FFmpeg Build"
echo "=========================================="
echo "MPV_SRC:        $MPV_SRC"
echo "FFMPEG_SRC:     $FFMPEG_SRC"
echo "FFMPEG_PREFIX:  $FFMPEG_PREFIX"
echo "BUILD_DIR:      $BUILD_DIR"
echo ""

if [ ! -d "$MPV_SRC" ] || [ ! -f "$MPV_SRC/meson.build" ]; then
    echo "Error: mpv source not found at $MPV_SRC"
    exit 1
fi

if [ ! -d "$FFMPEG_SRC" ] || [ ! -f "$FFMPEG_SRC/configure" ]; then
    echo "Error: FFmpeg source not found at $FFMPEG_SRC"
    exit 1
fi

if [ ! -f "$FFMPEG_PREFIX/include/libavcodec/avcodec.h" ]; then
    echo "FFmpeg headers not installed in $FFMPEG_PREFIX"
    echo "Running: make install (FFmpeg)"
    (cd "$FFMPEG_SRC" && make install)
fi

MSYS_PKGCONFIG_DIRS="/mingw64/lib/pkgconfig:/mingw64/share/pkgconfig"
export PKG_CONFIG_PATH="$FFMPEG_PREFIX/lib/pkgconfig:$FFMPEG_PREFIX/lib64/pkgconfig:${PKG_CONFIG_PATH:-}:$MSYS_PKGCONFIG_DIRS"

PKG_CONFIG_BIN="${PKG_CONFIG:-}"
if [ -z "$PKG_CONFIG_BIN" ]; then
    if command -v pkg-config >/dev/null 2>&1; then
        PKG_CONFIG_BIN="pkg-config"
    elif [ -x /mingw64/bin/pkg-config ]; then
        PKG_CONFIG_BIN="/mingw64/bin/pkg-config"
    elif [ -x /c/msys64/mingw64/bin/pkg-config ]; then
        PKG_CONFIG_BIN="/c/msys64/mingw64/bin/pkg-config"
    else
        echo "Error: pkg-config not found."
        echo "Run this script from MSYS2 MINGW64 and install mingw-w64-x86_64-pkgconf."
        exit 1
    fi
fi
export PKG_CONFIG="$PKG_CONFIG_BIN"

if ! "$PKG_CONFIG_BIN" --atleast-version=7.387.0 libplacebo; then
    echo "mpv 0.42 needs libplacebo >= 7.387.0. Update MSYS2 with pacman -Syu."
    exit 1
fi

# Both MSYS2 and the fork ship avcodec-63.dll. Check the actual SDK path.
FFMPEG_LIBDIR="$("$PKG_CONFIG_BIN" --variable=libdir libavcodec)"
if [ ! "$FFMPEG_LIBDIR" -ef "$FFMPEG_PREFIX/lib" ] &&
   [ ! "$FFMPEG_LIBDIR" -ef "$FFMPEG_PREFIX/lib64" ]; then
    echo "Error: pkg-config points at $FFMPEG_LIBDIR instead of $FFMPEG_PREFIX"
    exit 1
fi
avcodec_version="$("$PKG_CONFIG_BIN" --modversion libavcodec)"
avcodec_dll="avcodec-${avcodec_version%%.*}.dll"
if [ ! -f "$FFMPEG_LIBDIR/libavcodec.dll.a" ] || [ ! -f "$FFMPEG_PREFIX/bin/$avcodec_dll" ]; then
    echo "Missing shared FFmpeg SDK ($avcodec_dll). Run ./build-msys-shared.sh in $FFMPEG_SRC."
    exit 1
fi
echo "FFmpeg: $FFMPEG_LIBDIR ($avcodec_version)"
export PATH="$FFMPEG_PREFIX/bin:$PATH"

echo "Step 1: Configuring mpv..."
setup_args=()
if [ -f "$BUILD_DIR/meson-private/coredata.dat" ]; then
    setup_args+=(--wipe)
fi
meson setup "${setup_args[@]}" "$BUILD_DIR" "$MPV_SRC" \
    --buildtype=release \
    --prefix="$INSTALL_DIR" \
    -Dlibavdevice=enabled

echo ""
echo "Step 2: Building mpv..."
meson compile -C "$BUILD_DIR"

echo ""
echo "Step 3: Installing mpv (local prefix)..."
meson install -C "$BUILD_DIR"

echo ""
echo "=========================================="
echo "V mpv build complete"
echo "=========================================="
echo ""
echo "Built binary:"
ls -lh "$BUILD_DIR"/mpv.exe 2>/dev/null | awk '{print "  " $9 " (" $5 ")"}'
echo ""

# Inspect the actual imports, independent of which DLLs are already on PATH.
imports=$(objdump -p "$BUILD_DIR/mpv.exe" | awk '/DLL Name: avcodec-[0-9]+[.]dll/ { print $3 }')
if [ "$imports" != "$avcodec_dll" ]; then
    echo "Error: mpv imports ${imports:-no shared avcodec}, expected $avcodec_dll."
    exit 1
fi
echo "Verified mpv import: $avcodec_dll"
echo ""
echo "To deploy, use the FFmpeg copy script — it bundles mpv together with"
echo "FFmpeg and its DLLs in a single pass:"
echo "  cd $FFMPEG_SRC && ./build-msys-copy-with-dlls-shared.sh"
echo ""
echo "mpv must be copied alongside the FFmpeg DLLs it links against, so its"
echo "dependencies are resolved from the destination directory. Copying it on"
echo "its own resolves them against the MSYS2 FFmpeg instead, which pulls in"
echo "the wrong codec libraries and misses this build's own."
echo ""
