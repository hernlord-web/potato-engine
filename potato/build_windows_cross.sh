#!/usr/bin/env bash
# Cross-compile Potato Engine by vamjoke for Windows 11 x64 (Core 2 Duo E8500, SSE4.1 max, no AVX).
# Usage: ./potato/build_windows_cross.sh [-j4]
set -euo pipefail
cd "$(dirname "$0")/.."
export BUILD_NAME="${BUILD_NAME:-vamjoke}"
JOBS="${JOBS:-4}"

# Install prerequisites on Ubuntu/Debian:
#   sudo apt-get install scons mingw-w64 python3-zstandard
#   sudo update-alternatives --set x86_64-w64-mingw32-g++ /usr/bin/x86_64-w64-mingw32-g++-posix
#   sudo update-alternatives --set x86_64-w64-mingw32-gcc /usr/bin/x86_64-w64-mingw32-gcc-posix

COMMON=(
    platform=windows arch=x86_64 use_mingw=yes lto=none debug_symbols=no tests=no
    scu_build=yes scu_limit=6 d3d12=no angle=yes accesskit=no
)

echo ">>> [1/3] Building Potato Engine editor for Windows x86_64..."
scons "${COMMON[@]}" target=editor "-j${JOBS}" "$@"

echo ">>> [2/3] Building template_release..."
scons "${COMMON[@]}" target=template_release "-j${JOBS}" "$@"

echo ">>> [3/3] Building template_debug..."
scons "${COMMON[@]}" target=template_debug "-j${JOBS}" "$@"

echo ">>> Auditing machine instructions (must be zero AVX/SSE4.2/POPCNT in non-dispatched code)..."
python3 potato/audit_instructions.py bin/godot.windows.editor.x86_64.exe --objdump x86_64-w64-mingw32-objdump

./potato/package_windows.sh
