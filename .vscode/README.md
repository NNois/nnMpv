# VSCode Configuration for mpv Build

This directory contains VSCode workspace configuration for building mpv with custom FFmpeg.

## Terminal Setup

The integrated terminal is configured to automatically use **MSYS2 MINGW64** bash instead of PowerShell/CMD.

- **Default terminal**: MSYS2 MINGW64 (bash)
- **Location**: `C:\tools\msys64\usr\bin\bash.exe`
- **Environment**: `MINGW64` (for native Windows builds)

When you open a new terminal in VSCode (`Ctrl+` `` ` ``), it will automatically start in MSYS2 MINGW64 mode.

## Build Tasks

Press `Ctrl+Shift+B` to access build tasks, or use `Terminal > Run Task...`:

| Task | Description | Shortcut |
|------|-------------|----------|
| **Build mpv** | Builds mpv with custom FFmpeg | `Ctrl+Shift+B` (default) |
| Build FFmpeg | Rebuilds FFmpeg shared libraries | - |
| Copy mpv with DLLs | Deploys mpv to tools folder | - |
| **Full Build** | FFmpeg → mpv → Deploy (sequential) | - |
| Install mpv Dependencies | Installs MSYS2 packages | - |
| Test mpv with HAP | Verifies HAP codec support | - |

## Directory Structure

```
.vscode/
├── settings.json      # Terminal and editor settings
├── tasks.json         # Build task definitions
├── extensions.json    # Recommended VSCode extensions
└── README.md          # This file
```

## Recommended Extensions

VSCode will prompt you to install recommended extensions when you open this workspace:

- **C/C++ Tools** - Code navigation and IntelliSense
- **ShellCheck** - Bash script linting
- **Shell Format** - Auto-format shell scripts
- **Meson Build** - Syntax highlighting for meson.build
- **GitLens** - Enhanced Git integration

## Customization

### Change MSYS2 Installation Path

If your MSYS2 is installed elsewhere, edit [settings.json](settings.json):

```json
{
    "terminal.integrated.profiles.windows": {
        "MSYS2 MINGW64": {
            "path": "C:\\your\\path\\to\\msys64\\usr\\bin\\bash.exe",
            ...
        }
    }
}
```

### Add More Build Tasks

Edit [tasks.json](tasks.json) to add custom build tasks.

## Troubleshooting

**Terminal doesn't start in MSYS2:**
1. Reload VSCode (`Ctrl+Shift+P` → "Reload Window")
2. Verify MSYS2 path in `settings.json`
3. Check that `C:\tools\msys64\usr\bin\bash.exe` exists

**Build tasks don't work:**
1. Ensure scripts are executable: `chmod +x *.sh`
2. Make sure you're in the workspace directory
3. Check that MSYS2 packages are installed

**Pkg-config errors:**
- Run the "Install mpv Dependencies" task first
- Or manually: `pacman -S mingw-w64-x86_64-pkgconf`
