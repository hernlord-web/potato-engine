#!/usr/bin/env bash
# Package a self-contained (portable) Potato Engine folder and ZIP for Windows.
#
# Potato Engine 1.2.0 bundles EVERY Windows export template it builds, so the Export Template
# Manager never has to download anything: exporting a game works fully offline.
#   - x86_64  (primary target: Core 2 Duo E8500 / GeForce 9400 GT)
#   - x86_32  (fallback for 32-bit Windows installs)
#   - arm64   (for ARM64 Windows devices, built with llvm-mingw)
# Each architecture ships a release template, a debug template and their console wrappers.
set -euo pipefail
cd "$(dirname "$0")/.."

# Compute GODOT_VERSION_FULL_CONFIG (GODOT_VERSION_NUMBER + "." + status + module_config).
VERSION_FULL_CONFIG=$(python3 - <<'PY'
import version
num = f"{version.major}.{version.minor}"
if version.patch:
    num += f".{version.patch}"
cfg = num + "." + version.status + version.module_config
print(cfg)
PY
)

DIST="dist/PotatoEngine-Windows-x86_64"
TPL="$DIST/editor_data/export_templates/${VERSION_FULL_CONFIG}"
rm -rf "$DIST"
mkdir -p "$TPL"

cp bin/godot.windows.editor.x86_64.exe "$DIST/PotatoEngine.exe"
if [ -f bin/godot.windows.editor.x86_64.console.exe ]; then
    cp bin/godot.windows.editor.x86_64.console.exe "$DIST/PotatoEngine.Console.exe"
fi
# Strip symbol table to reduce HDD footprint (keeps exports/imports intact).
x86_64-w64-mingw32-strip --strip-unneeded "$DIST/PotatoEngine.exe" || true

strip_for_arch() {
    local arch="$1" file="$2"
    case "$arch" in
        x86_64) x86_64-w64-mingw32-strip --strip-unneeded "$file" 2>/dev/null || true ;;
        x86_32) i686-w64-mingw32-strip --strip-unneeded "$file" 2>/dev/null || true ;;
        arm64)  aarch64-w64-mingw32-strip --strip-unneeded "$file" 2>/dev/null || true ;;
    esac
}

# --- Export templates: every architecture we built -------------------------------
install_template() {
    local arch="$1"
    local release="bin/godot.windows.template_release.${arch}.exe"
    local debug="bin/godot.windows.template_debug.${arch}.exe"
    local release_console="bin/godot.windows.template_release.${arch}.console.exe"
    local debug_console="bin/godot.windows.template_debug.${arch}.console.exe"

    if [ -f "$release" ]; then
        cp "$release" "$TPL/windows_release_${arch}.exe"
        echo "  + windows_release_${arch}.exe"
    else
        echo "  ! missing $release (skipping ${arch} release)"
    fi
    if [ -f "$debug" ]; then
        cp "$debug" "$TPL/windows_debug_${arch}.exe"
        echo "  + windows_debug_${arch}.exe"
    else
        echo "  ! missing $debug (skipping ${arch} debug)"
    fi
    # Console wrappers (used when "Export Console Wrapper" is enabled in the export preset).
    if [ -f "$release_console" ]; then
        cp "$release_console" "$TPL/windows_release_${arch}_console.exe"
        echo "  + windows_release_${arch}_console.exe"
    elif [ -f "$release" ]; then
        cp "$release" "$TPL/windows_release_${arch}_console.exe"
        echo "  ~ windows_release_${arch}_console.exe (copied from release template)"
    fi
    if [ -f "$debug_console" ]; then
        cp "$debug_console" "$TPL/windows_debug_${arch}_console.exe"
        echo "  + windows_debug_${arch}_console.exe"
    elif [ -f "$debug" ]; then
        cp "$debug" "$TPL/windows_debug_${arch}_console.exe"
        echo "  ~ windows_debug_${arch}_console.exe (copied from debug template)"
    fi

    # Strip each installed template to save HDD space (the user's drive has ~20-30 GB free).
    for f in "$TPL"/windows_*_${arch}*.exe; do
        [ -f "$f" ] && strip_for_arch "$arch" "$f" || true
    done
}

echo "Installing export templates into $TPL ..."
install_template x86_64
install_template x86_32
install_template arm64

# ICU data is required by TextServerAdvanced at runtime for all architectures.
cp thirdparty/icu4c/icudt_godot.dat "$TPL/" || true

# Self-contained marker so all editor settings, caches, and templates stay in this folder.
touch "$DIST/_sc_"
cp platform/windows/potato.ico "$DIST/potato.ico"
cp platform/windows/potato_icon.png "$DIST/potato_icon.png"
cp LICENSE.txt COPYRIGHT.txt "$DIST/"
cp potato/README.md "$DIST/README.md"
cp potato/README_FA.md "$DIST/README_FA.md"
rm -rf "$DIST/demo_project"
mkdir -p "$DIST/demo_project"
cp potato/demo_project/project.godot potato/demo_project/main.tscn potato/demo_project/main.gd potato/demo_project/icon.svg potato/demo_project/export_presets.cfg "$DIST/demo_project/"

# --- Launchers ------------------------------------------------------------------
# Default: DirectX 10 via ANGLE (works on a GeForce 9400 GT with no NVIDIA driver installed).
cat > "$DIST/Start_Potato_Engine.bat" <<'BAT'
@echo off
rem Potato Engine by vamjoke - default launcher.
rem Runs the Compatibility renderer through ANGLE's Direct3D backend (Direct3D 11 API at
rem Direct3D Feature Level 10_0), so a GeForce 9400 GT (DirectX 10) works without needing
rem NVIDIA's legacy OpenGL 3.3 driver.
cd /d "%~dp0"
start "Potato Engine" "%~dp0PotatoEngine.exe" --rendering-method gl_compatibility --rendering-driver opengl3_angle
BAT

cat > "$DIST/Start_Potato_Engine_DirectX.bat" <<'BAT'
@echo off
rem Explicit DirectX 10 (ANGLE / Direct3D 11 at Feature Level 10_0) launcher.
cd /d "%~dp0"
start "Potato Engine (DirectX)" "%~dp0PotatoEngine.exe" --rendering-method gl_compatibility --rendering-driver opengl3_angle
BAT

cat > "$DIST/Start_Potato_Engine_OpenGL.bat" <<'BAT'
@echo off
rem Native OpenGL 3.3 launcher. Use this only if you installed NVIDIA's legacy driver (342.01+).
rem On a GeForce 9400 GT with no driver this will fall back to ANGLE automatically.
cd /d "%~dp0"
start "Potato Engine (OpenGL)" "%~dp0PotatoEngine.exe" --rendering-method gl_compatibility --rendering-driver opengl3
BAT

cat > "$DIST/Start_Potato_Engine_SafeGL.bat" <<'BAT'
@echo off
rem Forces OpenGL 3.3 and disables NVIDIA threaded driver optimization (for driver hangs).
cd /d "%~dp0"
set __GL_THREADED_OPTIMIZATIONS=0
start "Potato Engine (Safe GL)" "%~dp0PotatoEngine.exe" --rendering-method gl_compatibility --rendering-driver opengl3
BAT

cat > "$DIST/README_EXPORT_OFFLINE.txt" <<'TXT'
Potato Engine 1.2.0 - offline export templates
==============================================

The export templates are already installed inside:

    editor_data\export_templates\1.2.stable\

You do NOT need to download anything from the internet.

Templates included:
    windows_release_x86_64.exe / windows_debug_x86_64.exe   (64-bit Windows - use this)
    windows_release_x86_32.exe / windows_debug_x86_32.exe   (32-bit Windows)
    windows_release_arm64.exe  / windows_debug_arm64.exe    (Windows on ARM)
    ...plus the matching *_console.exe wrappers.

Every template has the ANGLE Direct3D backend statically linked in, so a game exported from
Potato Engine runs on DirectX 10 hardware (GeForce 9400 GT) with no extra DLLs and no
graphics driver installation.

If the Export Template Manager ever says "No export template found", check that the
`editor_data` folder is still next to PotatoEngine.exe (do not move the .exe out of the folder).
TXT

cd dist
rm -f PotatoEngine-Windows-x86_64.zip
zip -qr PotatoEngine-Windows-x86_64.zip PotatoEngine-Windows-x86_64
ls -lh PotatoEngine-Windows-x86_64.zip
echo "Templates packaged:"
ls -lh "$DIST/editor_data/export_templates/${VERSION_FULL_CONFIG}/" 2>/dev/null || true
