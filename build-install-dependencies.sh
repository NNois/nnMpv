#!/bin/bash
# Install all MSYS2 dependencies for mpv build
# Run this in MSYS2 MINGW64 terminal

set -e

echo "=========================================="
echo "mpv - Build Dependencies Installer"
echo "=========================================="
echo ""

# Check if we're in MSYS2
if ! command -v pacman &> /dev/null; then
    echo "? ERROR: pacman not found!"
    echo ""
    echo "You must run this script in MSYS2 MINGW64 terminal."
    echo "Please open MSYS2 MINGW64 and try again."
    exit 1
fi

echo "V Running in MSYS2 environment"
echo ""

# Update package database
echo "Step 1: Updating MSYS2 (restart and rerun after a core update)..."
pacman -Syu --noconfirm

echo ""
echo "Step 2: Installing build tools..."
pacman -S --needed --noconfirm \
    mingw-w64-x86_64-gcc \
    mingw-w64-x86_64-yasm \
    mingw-w64-x86_64-nasm \
    mingw-w64-x86_64-cmake \
    mingw-w64-x86_64-pkgconf \
    mingw-w64-x86_64-meson \
    mingw-w64-x86_64-ninja \
    mingw-w64-x86_64-python \
    make \
    diffutils

echo ""
echo "Step 3: Installing mpv libraries..."
pacman -S --needed --noconfirm \
    mingw-w64-x86_64-libass \
    mingw-w64-x86_64-libplacebo \
    mingw-w64-x86_64-luajit \
    mingw-w64-x86_64-uchardet \
    mingw-w64-x86_64-libjpeg-turbo \
    mingw-w64-x86_64-libpng \
    mingw-w64-x86_64-SDL2

echo ""
echo "=========================================="
echo "V All mpv Dependencies Installed!"
echo "=========================================="
echo ""
echo "Installed packages:"
echo "  Build Tools:"
echo "    - GCC compiler"
echo "    - YASM & NASM assemblers"
echo "    - CMake & pkgconf"
echo "    - Meson & Ninja"
echo "    - Python"
echo ""
echo "  mpv Libraries:"
echo "    - libass (subtitles)"
echo "    - libplacebo (video renderer)"
echo "    - luajit (scripts/OSC)"
echo "    - uchardet (subtitle charset)"
echo "    - libjpeg-turbo, libpng (screenshots)"
echo "    - SDL2 (video output)"
echo ""
echo "You can now build mpv with:"
echo "  ./build-mpv.sh"
echo ""
echo "Run it now? (Y/n)"
read -r RUN_BUILD
if [ -z "$RUN_BUILD" ] || [ "$RUN_BUILD" = "y" ] || [ "$RUN_BUILD" = "Y" ]; then
    ./build-mpv.sh
fi
echo ""
