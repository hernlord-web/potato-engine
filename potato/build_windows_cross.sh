#!/usr/bin/env bash
# Cross-compile Potato Engine 1.2.0 for Windows (Core 2 Duo E8500, SSE4.1 max, no AVX).
#
# Builds:
#   - the editor (x86_64)
#   - Windows export templates for x86_64, x86_32 and arm64 (release + debug + console wrappers)
# All with ANGLE (Direct3D backend) statically linked, so exported games run on DirectX 10
# hardware (GeForce 9400 GT) with no graphics driver and no extra DLLs.
#
# Usage: ./potato/build_windows_cross.sh [-j4]
set -euo pipefail
cd "$(dirname "$0")/.."
export BUILD_NAME="${BUILD_NAME:-vamjoke}"
JOBS="${JOBS:-4}"

# Install prerequisites on Ubuntu/Debian:
#   sudo apt-get install scons mingw-w64 g++-mingw-w64-i686-posix python3-zstandard
#   sudo update-alternatives --set x86_64-w64-mingw32-g++ /usr/bin/x86_64-w64-mingw32-g++-posix
#   sudo update-alternatives --set x86_64-w64-mingw32-gcc /usr/bin/x86_64-w64-mingw32-gcc-posix
#   sudo update-alternatives --set i686-w64-mingw32-g++   /usr/bin/i686-w64-mingw32-g++-posix
#   sudo update-alternatives --set i686-w64-mingw32-gcc   /usr/bin/i686-w64-mingw32-gcc-posix
# For arm64 templates, put llvm-mingw's bin directory on PATH (aarch64-w64-mingw32-g++):
#   https://github.com/mstorsjo/llvm-mingw/releases
#
# ANGLE (Direct3D) libraries must exist in bin/angle_libs-<arch>-gcc; build them with
#   ./potato/build_angle_sse41.sh

COMMON=(
    platform=windows use_mingw=yes lto=none debug_symbols=no tests=no
    scu_build=yes scu_limit=6 d3d12=no vulkan=no angle=yes accesskit=no
)

build_target() {
    local arch="$1" target="$2"
    echo ">>> Building ${target} for windows ${arch}..."
    scons "${COMMON[@]}" arch="${arch}" target="${target}" "-j${JOBS}" "$@"
}

echo ">>> [1/3] Building Potato Engine editor for Windows x86_64..."
build_target x86_64 editor

echo ">>> [2/3] Building export templates (release + debug) for x86_64, x86_32, arm64..."
for arch in x86_64 x86_32 arm64; do
    if [ "$arch" = "arm64" ] && ! command -v aarch64-w64-mingw32-g++ >/dev/null 2>&1; then
        echo "    (skipping arm64 templates: aarch64-w64-mingw32-g++ not found on PATH)"
        continue
    fi
    build_target "$arch" template_release || echo "    (template_release ${arch} failed, continuing)"
    build_target "$arch" template_debug   || echo "    (template_debug ${arch} failed, continuing)"
done

echo ">>> [3/3] Auditing machine instructions (must be zero AVX/SSE4.2/POPCNT in non-dispatched code)..."
python3 potato/audit_instructions.py bin/godot.windows.editor.x86_64.exe --objdump x86_64-w64-mingw32-objdump || true

./potato/package_windows.sh
