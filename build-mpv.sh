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

echo "FFmpeg pkg-config:"
"$PKG_CONFIG_BIN" --modversion libavcodec
"$PKG_CONFIG_BIN" --variable=prefix libavcodec
echo ""

echo "Checking for FFmpeg library type..."
FFMPEG_LIBDIR="$("$PKG_CONFIG_BIN" --variable=libdir libavcodec)"
if [ ! -f "$FFMPEG_LIBDIR/libavcodec.dll.a" ] && [ ! -f "$FFMPEG_LIBDIR/libavcodec.a" ]; then
    echo "Error: FFmpeg libraries not found in $FFMPEG_LIBDIR"
    exit 1
fi

# Check if FFmpeg has both static and shared libraries (conflict)
if [ -f "$FFMPEG_LIBDIR/libavcodec.a" ] && [ -f "$FFMPEG_LIBDIR/libavcodec.dll.a" ]; then
    echo "⚠ Warning: Found both static (.a) and shared (.dll.a) FFmpeg libraries!"
    echo "This will cause mpv to link statically instead of using your custom DLLs."
    echo ""
    echo "Recommendation: Run your FFmpeg build script again to clean old static libraries."
    echo "Or manually remove: $FFMPEG_LIBDIR/libav*.a and $FFMPEG_LIBDIR/libsw*.a"
    echo ""
    read -p "Continue anyway? (y/N) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        exit 1
    fi
elif [ -f "$FFMPEG_LIBDIR/libavcodec.dll.a" ]; then
    echo "✓ Using shared FFmpeg libraries (DLLs)"
elif [ -f "$FFMPEG_LIBDIR/libavcodec.a" ]; then
    echo "✓ Using static FFmpeg libraries"
fi
echo ""

echo "Cleaning previous build..."
if [ -d "$BUILD_DIR" ]; then
    rm -rf "$BUILD_DIR"
    echo "✓ Removed previous build directory"
fi
echo ""

echo "Step 1: Configuring mpv..."
meson setup "$BUILD_DIR" "$MPV_SRC" \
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

# Verify FFmpeg linkage
echo "FFmpeg linkage verification:"
if ldd "$BUILD_DIR/mpv.exe" 2>/dev/null | grep -q "avcodec.*\.dll"; then
    echo "  ✓ mpv is dynamically linked to FFmpeg DLLs"
    FFMPEG_DLL_PATH=$(ldd "$BUILD_DIR/mpv.exe" 2>/dev/null | grep "avcodec.*\.dll" | awk '{print $3}')
    if [ -n "$FFMPEG_DLL_PATH" ]; then
        echo "  Location: $FFMPEG_DLL_PATH"
    fi
else
    echo "  ⚠ mpv is statically linked to FFmpeg"
    echo "  This means your custom FFmpeg codecs are compiled into mpv.exe"
fi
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
