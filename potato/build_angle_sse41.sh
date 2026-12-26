#!/usr/bin/env bash
# Build ANGLE (Direct3D backend for Godot's Compatibility renderer) from source for
# Intel Core 2 Duo E8500: SSE4.1 maximum, NO SSE4.2, NO POPCNT, NO AVX.
#
# Why we compile ANGLE ourselves instead of downloading Godot's prebuilt ANGLE zip:
# the official godot-angle-static x86_64-gcc binaries are compiled with `-msse4.2` and
# contain unconditional POPCNT and PCMPGTQ (SSE4.2) instructions that would crash an
# E8500 CPU. This script overrides the flags to Core 2 (SSE4.1 only) and audits the
# resulting archives to prove zero forbidden instructions exist.
#
# Usage (from the potato-engine repo root on Linux with mingw-w64 + scons installed):
#   ./potato/build_angle_sse41.sh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="${ANGLE_WORK_DIR:-/tmp/potato-angle-src}"
ANGLE_TAG="chromium/8118.1"  # Matches misc/scripts/install_angle.py for this engine version

if [ ! -d "$WORK/SConstruct" ]; then
    # The gles1_conform submodule is on Google's private chrome-internal server; we clone
    # recursively and tolerate only that test-only submodule failing.
    git clone --depth 1 --branch "$ANGLE_TAG" --recurse-submodules --shallow-submodules \
        https://github.com/godotengine/godot-angle-static.git "$WORK" || true
fi

cd "$WORK"
git submodule status angle third_party/astc-encoder third_party/zlib | grep -q "^-" && {
    echo "Required ANGLE submodules missing" >&2; exit 1;
}

# Generated headers normally produced by update_angle.sh.
mkdir -p godot-angle
(cd angle && python3 src/commit_id.py gen "$WORK/godot-angle/angle_commit.h")
(cd angle && python3 src/program_serialize_data_version.py "$WORK/godot-angle/ANGLEShaderProgramVersion.h" ../file_list)
find ./godot-patches -name '*.diff' -exec git apply --check {} \; 2>/dev/null && \
    find ./godot-patches -name '*.diff' -exec git apply {} \; || true

# Replace -msse4.2 with Core 2 SSE4.1-only flags in SConstruct.
python3 - <<'PY'
p = "SConstruct"
s = open(p).read()
s = s.replace('env.Append(CCFLAGS=["/d2archSSE42"])',
              'env.Append(CCFLAGS=["-march=core2", "-msse4.1", "-mno-sse4.2", "-mno-popcnt", "-mno-avx"])')
s = s.replace('env.Append(CCFLAGS=["-msse4.2"])',
              'env.Append(CCFLAGS=["-march=core2", "-msse4.1", "-mno-sse4.2", "-mno-popcnt", "-mno-avx"])')
open(p, "w").write(s)
PY

scons platform=windows arch=x86_64 -j"${JOBS:-4}"

# Install into the path expected by platform/windows/detect.py for MinGW cross builds.
DEST="$ROOT/bin/angle_libs-x86_64-gcc"
mkdir -p "$DEST"
cp bin/libEGL.windows.x86_64.a bin/libGLES.windows.x86_64.a bin/libANGLE.windows.x86_64.a "$DEST/"

# Verify zero forbidden instructions.
for lib in "$DEST"/*.a; do
    BAD=$(x86_64-w64-mingw32-objdump -d -M intel --no-show-raw-insn "$lib" | \
        awk '/^[[:space:]]*[0-9a-f]+:/ { m=$3; if (m ~ /^v/ && m != "verr" && m != "verw") print m; if (m ~ /^(popcnt|crc32|pcmpestrm|pcmpestri|pcmpistrm|pcmpistri|pcmpgtq)$/) print m }' | head -5)
    if [ -n "$BAD" ]; then
        echo "FORBIDDEN INSTRUCTIONS FOUND IN $lib:" >&2; echo "$BAD" >&2; exit 1
    fi
done
echo "Custom SSE4.1-only ANGLE libraries built and audited OK in $DEST"
