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
echo "Note: Only DLLs that mpv.exe actually depends on will be copied (via ldd)"
echo ""

REQUIRED_DLLS=$(ldd "$MPV_EXE" 2>/dev/null | awk '$3 ~ /^\// {print $3}' | sort -u)
COPIED_COUNT=0
SKIPPED_COUNT=0

for dll in $REQUIRED_DLLS; do
    # Get just the filename for filtering
    dll_name=$(basename "$dll")

    # Skip FFmpeg DLLs (managed by FFmpeg build script)
    case "$dll_name" in
        avcodec-*.dll|avdevice-*.dll|avfilter-*.dll|avformat-*.dll|avutil-*.dll|swscale-*.dll|swresample-*.dll)
            echo "  Skipping: $dll_name (FFmpeg - managed separately)"
            SKIPPED_COUNT=$((SKIPPED_COUNT + 1))
            continue
            ;;
    esac

    # Copy only mingw64 system DLLs (libraries from MSYS2 that mpv needs)
    case "$dll" in
        /mingw64/*)
            if [ -f "$dll" ]; then
                cp -v "$dll" "$DEST_DIR/"
                COPIED_COUNT=$((COPIED_COUNT + 1))
            fi
            ;;
    esac
done

echo ""
echo "Summary: Copied $COPIED_COUNT DLLs, skipped $SKIPPED_COUNT FFmpeg DLLs"

echo ""
echo "=========================================="
echo "V Copy Complete!"
echo "=========================================="
echo ""
echo "Files copied:"
ls -lh "$DEST_DIR"/{mpv.exe,mpv.com,*.dll} 2>/dev/null | awk '{print "  " $9 " (" $5 ")"}'
echo ""
