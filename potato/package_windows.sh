#!/usr/bin/env bash
# Package a self-contained (portable) Potato Engine folder and ZIP for Windows x64.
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
rm -rf "$DIST"
mkdir -p "$DIST/editor_data/export_templates/${VERSION_FULL_CONFIG}"

cp bin/godot.windows.editor.x86_64.exe "$DIST/PotatoEngine.exe"
if [ -f bin/godot.windows.editor.x86_64.console.exe ]; then
    cp bin/godot.windows.editor.x86_64.console.exe "$DIST/PotatoEngine.Console.exe"
fi
# Strip symbol table to reduce HDD footprint (keeps exports/imports intact).
x86_64-w64-mingw32-strip --strip-unneeded "$DIST/PotatoEngine.exe" || true

cp bin/godot.windows.template_release.x86_64.exe "$DIST/editor_data/export_templates/${VERSION_FULL_CONFIG}/windows_release_x86_64.exe"
cp bin/godot.windows.template_debug.x86_64.exe "$DIST/editor_data/export_templates/${VERSION_FULL_CONFIG}/windows_debug_x86_64.exe"
x86_64-w64-mingw32-strip --strip-unneeded "$DIST/editor_data/export_templates/${VERSION_FULL_CONFIG}/windows_release_x86_64.exe" || true
x86_64-w64-mingw32-strip --strip-unneeded "$DIST/editor_data/export_templates/${VERSION_FULL_CONFIG}/windows_debug_x86_64.exe" || true
cp thirdparty/icu4c/icudt_godot.dat "$DIST/editor_data/export_templates/${VERSION_FULL_CONFIG}/" || true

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

cat > "$DIST/Start_Potato_Engine.bat" <<'BAT'
@echo off
rem Potato Engine by vamjoke - safe launcher for GeForce 9400 GT (DirectX 10) + Core 2 Duo E8500
cd /d "%~dp0"
start "Potato Engine" "%~dp0PotatoEngine.exe" --rendering-method gl_compatibility --rendering-driver opengl3
BAT

cat > "$DIST/Start_Potato_Engine_SafeGL.bat" <<'BAT'
@echo off
rem Forces OpenGL 3.3 Compatibility renderer and disables NVIDIA threaded driver optimization.
cd /d "%~dp0"
set __GL_THREADED_OPTIMIZATIONS=0
start "Potato Engine (Safe GL)" "%~dp0PotatoEngine.exe" --rendering-method gl_compatibility --rendering-driver opengl3
BAT

cat > "$DIST/Start_Potato_Engine_DirectX.bat" <<'BAT'
@echo off
rem Potato Engine by vamjoke - DirectX-backed rendering via ANGLE (GLES 3.0 -> Direct3D 11 at Feature Level 10_0).
rem Fallback if the native OpenGL 3.3 driver is missing or misbehaving on your GeForce 9400 GT.
cd /d "%~dp0"
start "Potato Engine (DirectX / ANGLE)" "%~dp0PotatoEngine.exe" --rendering-method gl_compatibility --rendering-driver opengl3_angle
BAT

cd dist
rm -f PotatoEngine-Windows-x86_64.zip
zip -qr PotatoEngine-Windows-x86_64.zip PotatoEngine-Windows-x86_64
ls -lh PotatoEngine-Windows-x86_64.zip
