# Broadcast Edition on Windows

Use the single `nnBroadcastEdition` branch in `C:/ff/mpv` with either
FFmpeg branch. mpv 0.42.0 requires libplacebo 7.387.0 or later.
Select the FFmpeg branch in `C:/ff/ff` and rebuild its shared libraries
before rebuilding the player. In MSYS2 MINGW64, use
`./build-msys-copy-with-dlls-shared.sh` from the FFmpeg repository
and accept the mpv rebuild. The caller passes the matching build directory.

FFmpeg 8 uses `avcodec-62.dll`. FFmpeg 9 uses `avcodec-63.dll`.
Both the MSYS2 package and the fork can have the same major version, so
`build-mpv.sh` checks the SDK path as well as the executable's imports.
Keep all the runtime DLLs next to the executable.

## Historical build notes

# Build Script Improvements

## Problem
Your mpv build was linking against **old static FFmpeg libraries** (`.a` files from November) instead of your **new custom FFmpeg DLLs** (from December). This meant:
- mpv had old FFmpeg code compiled into it
- Your custom HAP codec support was not being used
- ffplay worked with HAP files, but mpv did not

## Root Cause
When FFmpeg builds shared libraries (`--enable-shared`), it creates:
- `libavcodec-62.dll` - The actual shared library
- `libavcodec.dll.a` - Import library for linking

But if old static libraries (`libavcodec.a`) exist from a previous build, the linker prefers them over the import libraries, causing static linking instead of dynamic linking.

## Solutions Implemented

### 1. Enhanced `build-ffmpeg.sh`

Added automatic cleanup after FFmpeg build:

```bash
# Step 6: Cleaning up old static libraries
# Removes: libavcodec.a, libavdevice.a, libavfilter.a, etc.
# This prevents linkers from preferring static over shared libraries

# Step 7: Fixing pkg-config files
# Converts relative paths to absolute paths
# Before: prefix=./build
# After:  prefix=/c/ff/ff/build
```

**Benefits:**
- Automatically removes conflicting static libraries
- Fixes pkg-config paths for proper library detection
- Ensures mpv will always link against the DLLs

### 2. Enhanced `build-mpv.sh`

Added smart build detection and auto-cleanup:

```bash
# Checking for FFmpeg library type
- Detects if both static and shared libraries exist (warns user)
- Identifies whether using shared (DLLs) or static libraries

# Auto-clean build directory if switching between static and shared FFmpeg
- Checks how mpv was previously linked
- If FFmpeg type changed, automatically cleans build directory
- Prevents linking mismatches

# FFmpeg linkage verification
- After build, verifies if mpv is using DLLs or static linking
- Shows which FFmpeg DLL path is being used
```

**Benefits:**
- Warns if there's a static/shared library conflict
- Automatically rebuilds mpv when FFmpeg changes from static to shared
- Verifies the final mpv.exe is correctly linked to your custom FFmpeg

## How to Use

### Clean Build (Recommended)
```bash
# 1. Build FFmpeg with automatic cleanup
cd /c/ff/ff
./build-ffmpeg.sh

# 2. Build mpv with automatic detection
cd /c/ff/Ad-Mpv-Work
./build-mpv.sh

# 3. Deploy to your tools folder
# (script will prompt automatically)
```

### What You'll See

**FFmpeg Build:**
```
Step 6: Cleaning up old static libraries...
✓ Removed old static libraries

Step 7: Fixing pkg-config files...
✓ Fixed pkg-config paths to use: /c/ff/ff/build
```

**mpv Build:**
```
Checking for FFmpeg library type...
✓ Using shared FFmpeg libraries (DLLs)

FFmpeg linkage verification:
✓ mpv is dynamically linked to FFmpeg DLLs
Location: /c/ff/ff/build/bin/avcodec-62.dll
```

## Verification

After building, you can verify your mpv is using the custom FFmpeg:

```bash
# Check mpv's FFmpeg dependencies
ldd /c/AD/nnTools/tools/ffmpeg/mpv.exe | grep avcodec

# Should show:
# (nothing) - if statically linked (OLD - BAD)
# /c/AD/nnTools/tools/ffmpeg/avcodec-62.dll - dynamically linked (NEW - GOOD)

# Test HAP codec support
cd /c/AD/nnTools/tools/ffmpeg
./mpv.exe --vd=help | grep hap
```

## Troubleshooting

### Warning: Found both static and shared libraries
If you see this warning, run the FFmpeg build script again:
```bash
cd /c/ff/ff
./build-ffmpeg.sh
```

### mpv still statically linked after rebuild
1. Remove the mpv build directory manually:
```bash
rm -rf /c/ff/Ad-Mpv-Work/build
```

2. Rebuild mpv:
```bash
cd /c/ff/Ad-Mpv-Work
./build-mpv.sh
```

## Technical Details

The scripts now handle these scenarios automatically:
1. **Stale static libraries** - Removed after each FFmpeg build
2. **Relative pkg-config paths** - Converted to absolute paths
3. **Build type changes** - mpv rebuild triggered when switching static↔shared
4. **Link verification** - Confirms dynamic linking after build
