#!/bin/bash
# Copy mpv executable with required DLLs (portable bundle)
# Without argument, each KNOWN destination (AD tools, AdFlocon libs) is
# offered with a y/N prompt; an explicit $1 copies there directly.

set -e

DEST_DIR="${1:-}"
MPV_BUILD_DIR="${2:-/c/ff/mpv/build}"
FFMPEG_PREFIX="${FFMPEG_PREFIX:-/c/ff/ff/build}"
NNTOOLS_DIR="${NNTOOLS_DIR:-/c/AD/nnTools/tools/ffmpeg}"
FLOCON_LIBS="${FLOCON_LIBS:-/c/AD/AdFlocon/libs/ffmpeg}"

MPV_EXE="$MPV_BUILD_DIR/mpv.exe"
MPV_COM="$MPV_BUILD_DIR/mpv.com"

if [ ! -f "$MPV_EXE" ]; then
    echo "Error: mpv.exe not found at $MPV_EXE"
    exit 1
fi

if [ -n "$DEST_DIR" ] && [ ! -d "$DEST_DIR" ]; then
    echo "Error: Destination directory does not exist: $DEST_DIR"
    exit 1
fi

echo "=========================================="
echo "mpv - Copying with DLLs"
echo "=========================================="
echo "Source: $MPV_BUILD_DIR"
echo ""

copy_mpv_bundle() {
    local dest="$1"

    echo "Copying executables to $dest..."
    cp -v "$MPV_EXE" "$dest/"
    if [ -f "$MPV_COM" ]; then
        cp -v "$MPV_COM" "$dest/"
    fi

    echo ""
    echo "Copying required DLLs (excluding FFmpeg DLLs)..."
    echo "Note: Only DLLs that mpv.exe actually depends on will be copied (via ldd)"
    echo ""

    local required_dlls copied=0 skipped=0 dll dll_name
    required_dlls=$(ldd "$MPV_EXE" 2>/dev/null | awk '$3 ~ /^\// {print $3}' | sort -u)

    for dll in $required_dlls; do
        dll_name=$(basename "$dll")

        # Skip FFmpeg DLLs (managed by the FFmpeg copy script)
        case "$dll_name" in
            avcodec-*.dll|avdevice-*.dll|avfilter-*.dll|avformat-*.dll|avutil-*.dll|swscale-*.dll|swresample-*.dll)
                echo "  Skipping: $dll_name (FFmpeg - managed separately)"
                skipped=$((skipped + 1))
                continue
                ;;
        esac

        # Copy only mingw64 system DLLs (libraries from MSYS2 that mpv needs)
        case "$dll" in
            /mingw64/*)
                if [ -f "$dll" ]; then
                    cp -v "$dll" "$dest/"
                    copied=$((copied + 1))
                fi
                ;;
        esac
    done

    echo ""
    echo "Summary: Copied $copied DLLs, skipped $skipped FFmpeg DLLs"
}

report_dest() {
    local dest="$1"
    echo ""
    echo "V Copied to: $dest"
    ls -lh "$dest"/{mpv.exe,mpv.com} 2>/dev/null | awk '{print "  " $9 " (" $5 ")"}'
    echo ""
}

# Prompted copy towards one known destination (skipped if absent/declined).
offer_copy() {
    local dest="$1"
    local label="$2"
    if [ ! -d "$dest" ]; then
        echo "($label absent — ignoré : $dest)"
        return
    fi
    echo "=========================================="
    echo "$label : $dest"
    echo "=========================================="
    read -p "Copy mpv into $label? (y/N): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        copy_mpv_bundle "$dest"
        report_dest "$dest"
    else
        echo "Skipping $label (later: $0 \"$dest\")."
        echo ""
    fi
}

if [ -n "$DEST_DIR" ]; then
    # Explicit destination: direct copy, no questions asked.
    copy_mpv_bundle "$DEST_DIR"
    report_dest "$DEST_DIR"
else
    # AD tools (shared CLI toolbox) then AdFlocon libs/ (the runtime the app
    # and its NSIS installer embed).
    offer_copy "$NNTOOLS_DIR" "AD tools (nnTools)"
    offer_copy "$FLOCON_LIBS" "AdFlocon libs"
fi
