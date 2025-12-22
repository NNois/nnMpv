#!/bin/bash
# Copy mpv executable with required DLLs (portable bundle)

set -e

DEST_DIR="${1:-/c/AD/nnTools/tools/ffmpeg}"
MPV_BUILD_DIR="${2:-/c/ff/Ad-Mpv-Work/build}"
FFMPEG_PREFIX="${FFMPEG_PREFIX:-/c/ff/ff/build}"

MPV_EXE="$MPV_BUILD_DIR/mpv.exe"
MPV_COM="$MPV_BUILD_DIR/mpv.com"

if [ ! -f "$MPV_EXE" ]; then
    echo "Error: mpv.exe not found at $MPV_EXE"
    exit 1
fi

if [ ! -d "$DEST_DIR" ]; then
    echo "Error: Destination directory does not exist: $DEST_DIR"
    exit 1
fi

echo "=========================================="
echo "mpv - Copying with DLLs"
echo "=========================================="
echo "Source: $MPV_BUILD_DIR"
echo "Dest:   $DEST_DIR"
echo ""

echo "Copying executables..."
cp -v "$MPV_EXE" "$DEST_DIR/"
if [ -f "$MPV_COM" ]; then
    cp -v "$MPV_COM" "$DEST_DIR/"
fi

echo ""
echo "Copying required DLLs (excluding FFmpeg DLLs)..."
REQUIRED_DLLS=$(ldd "$MPV_EXE" 2>/dev/null | awk '$3 ~ /^\// {print $3}' | sort -u)

for dll in $REQUIRED_DLLS; do
    # Get just the filename for filtering
    dll_name=$(basename "$dll")

    # Skip FFmpeg DLLs (managed by FFmpeg build script)
    case "$dll_name" in
        avcodec-*.dll|avdevice-*.dll|avfilter-*.dll|avformat-*.dll|avutil-*.dll|swscale-*.dll|swresample-*.dll)
            echo "  Skipping FFmpeg DLL: $dll_name (managed by FFmpeg build)"
            continue
            ;;
    esac

    # Copy only mingw64 DLLs (system libraries needed by mpv)
    case "$dll" in
        /mingw64/*)
            if [ -f "$dll" ]; then
                cp -v "$dll" "$DEST_DIR/"
            fi
            ;;
    esac
done

echo ""
echo "=========================================="
echo "V Copy Complete!"
echo "=========================================="
echo ""
echo "Files copied:"
ls -lh "$DEST_DIR"/{mpv.exe,mpv.com,*.dll} 2>/dev/null | awk '{print "  " $9 " (" $5 ")"}'
echo ""
