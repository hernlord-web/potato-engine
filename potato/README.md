# Potato Engine — by vamjoke

Repository: https://github.com/hernlord-web/potato-engine (compiled binaries are attached to the GitHub **Releases** page).

**Current version: 1.2.0** — *DirectX 10 by default, every export template bundled offline.*

Potato Engine is a **full source-level fork/clone of Godot Engine** (upstream commit `1d0a6fe`) adapted and pre-built for very old Windows hardware — specifically an **Intel Core 2 Duo E8500**, **6 GB RAM**, and **NVIDIA GeForce 9400 GT (DirectX 10)** on Windows 11 x64.

All upstream engine modules and APIs remain enabled and implemented (GDScript, Jolt Physics, GodotPhysics 2D/3D, Compatibility renderer, CSG, 3D navigation, animation, audio, networking, TextServerAdvanced/ICU, GDExtension, and the full editor). Nothing was replaced with a stub or mock API.

---

## What is new in 1.2.0

| Change | Detail |
|---|---|
| **DirectX 10 is the default renderer path** | The Windows default GL Compatibility driver is now **`opengl3_angle`**. ANGLE translates OpenGL ES 3.0 to HLSL and runs it on **Direct3D 11 at Feature Level 10_0** — exactly what a GeForce 9400 GT provides. No NVIDIA OpenGL driver is required. |
| **No driver install needed** | With the Microsoft Basic Display Adapter (no NVIDIA driver) the engine still renders: it uses Windows' built-in Direct3D 11 runtime through ANGLE. `fallback_to_angle` / `fallback_to_native` keep a two-way safety net. |
| **Exported games are DirectX 10 compatible out of the box** | ANGLE (Direct3D) is **statically linked** into every Windows export template, so an exported `.exe` contains its own renderer and needs **no DLLs**. The export plugin always ships the Compatibility runtime for `gl_compatibility` projects. |
| **Every export template is pre-built and bundled offline** | `editor_data/export_templates/1.2.stable/` contains **x86_64, x86_32 and arm64** templates — release + debug + console wrappers (8 `.exe` files). The Export Template Manager never needs to download anything. |
| **Offline template lookup hardened** | `find_export_template()` also searches `./export_templates/`, `editor_data/export_templates/` and `../export_templates/` next to the executable, and prints a clear message if the folder was moved. |
| **Low-spec preset expanded** | `PotatoProfile.apply_low_spec_preset()` now also selects the DirectX driver, disables MSAA, lowers shadow atlas/soft-shadow quality, sets 30 physics ticks, disables threaded physics and limits anisotropic filtering. |
| **New verification scripts** | `potato/verify_runtime.gd` (full API/subsystem suite) and `potato/verify_directx.gd` (DirectX-10 defaults + offline-template presence). |

---

## 1. Target hardware and what was changed

| Component | Target | Potato Engine configuration |
|---|---|---|
| OS | Windows 11 Enterprise 64-bit | Native PE32+ x86_64 Windows build, statically linked C++ runtime (`libstdc++`, `libgcc`) so no MinGW DLLs are required. |
| CPU | Core 2 Duo E8500 @ 3.16 GHz (2 cores, Wolfdale/Penryn) | Compiled with `-march=core2 -mtune=core2 -msse4.1 -mno-sse4.2 -mno-popcnt -mno-avx -mno-avx2 -mno-fma -mno-bmi -mno-bmi2 -mno-lzcnt -mno-f16c`. |
| SSE4.2 startup gate | Removed | Upstream `ShimMainCRTStartup` demanded SSE4.2. Potato Engine checks **SSE4.1** (ECX bit 19) instead. |
| GPU | GeForce 9400 GT, DirectX 10 | Default renderer **`gl_compatibility`**, driver **`opengl3_angle`** (ANGLE → Direct3D 11 at Feature Level 10_0). Project Manager and the New Project dialog also default to Compatibility. |
| RAM | 6 GB | Default MSAA 3D/2D off, shadow atlas size lowered from 4096 → 1024, hard/fast shadow filter defaults, anisotropic filtering default 2×. All adjustable in Project Settings. |
| Storage | HDD, 20–30 GB free | **Self-contained portable folder** (`_sc_` marker): editor settings, cache, and export templates stay inside the folder. All export templates are preinstalled — no multi-GB template download. |
| Crash resilience | “Make sure it doesn't crash” | Non-reentrant Windows crash handler writes a UTF-8 crash report to **`%TEMP%\PotatoEngine_crash.log`** and terminates cleanly instead of hanging in Windows Error Reporting. Recursive crashes exit immediately. NVIDIA threaded driver optimization is disabled by default in Compatibility mode. |

### How the DirectX 10 path works (and why not D3D12/Vulkan)
- A GeForce 9400 GT supports **Direct3D 10.0 (Shader Model 4.0)** — it does **not** support Direct3D 12 or Vulkan, so Godot 4's Forward+/Mobile (D3D12/Vulkan) renderers cannot run on it.
- Godot's **Compatibility** renderer is written for OpenGL 3.3 / OpenGL ES 3.0. On a 9400 GT **without** NVIDIA's legacy driver, Windows exposes only OpenGL 1.1 (Basic Display Adapter), which is far too old.
- **ANGLE** (Almost Native Graphics Layer Engine) bridges the gap: it takes the OpenGL ES 3.0 calls the Compatibility renderer makes and runs them through **Direct3D 11 at Feature Level 10_0** — which the 9400 GT fully supports. Potato Engine enables ANGLE's `allowES3OnFL100` override so ES 3.0 contexts work on FL10_0 hardware.
- Result: the editor and exported games run on the card's native **DirectX 10** capability, using only Windows' built-in Direct3D runtime — **no NVIDIA driver installation required**.

### Important Windows 11 note on E8500
Windows 11 **24H2 and later** require **POPCNT / SSE4.2** instructions in the OS kernel itself. The Core 2 Duo E8500 has SSE4.1 but **no POPCNT or SSE4.2**, so 24H2+ only boots with third-party bypasses/modified kernel files. Windows 11 21H2–23H2 can run on E8500 with standard TPM/CPU check bypasses. **Potato Engine itself only requires SSE4.1** and runs without AVX, SSE4.2, or POPCNT.

---

## 2. Running on the target PC

1. Extract `PotatoEngine-Windows-x86_64.zip` to an HDD folder with enough space (e.g. `D:\PotatoEngine\`).
2. Run **`Start_Potato_Engine.bat`** (or `PotatoEngine.exe` directly). The default launcher forces:
   ```
   --rendering-method gl_compatibility --rendering-driver opengl3_angle
   ```
   which is the **DirectX 10** path. No NVIDIA driver is needed.
3. Other launchers in the folder:
   - `Start_Potato_Engine_DirectX.bat` — explicit DirectX/ANGLE launcher.
   - `Start_Potato_Engine_OpenGL.bat` — native OpenGL 3.3 (only if you installed NVIDIA's legacy driver 342.01+).
   - `Start_Potato_Engine_SafeGL.bat` — OpenGL 3.3 with `__GL_THREADED_OPTIMIZATIONS=0` (for driver hangs).
4. **Export templates are already installed** under
   `editor_data/export_templates/1.2.stable/` inside the self-contained folder:
   `windows_release_x86_64.exe`, `windows_debug_x86_64.exe`, the `_console.exe` wrappers,
   and the x86_32 / arm64 variants. Exporting a game needs **no internet connection**.

### Keeping the PC stable (6 GB RAM / 2 cores)
- Keep Windows page file enabled (recommended: 8–12 GB system-managed on a non-OS partition if possible).
- Close browsers/other heavy apps before opening the editor.
- Avoid opening very large 4K textures or huge scenes at once; the editor imports assets using worker threads on your 2 cores.
- If a project was previously configured for Forward+, switch **Project → Project Settings → Rendering → Renderer → Rendering Method** to `gl_compatibility` (Potato Engine also automatically falls back to OpenGL 3 when Vulkan/D3D12 initialization fails).

---

## 3. New scripting API: `PotatoProfile`

A native C++ module (`modules/potato_profile`) adds static methods to GDScript/C# (all existing classes/methods unchanged):

| Method | Returns |
|---|---|
| `PotatoProfile.get_brand()` | `"Potato Engine"` |
| `PotatoProfile.get_author()` | `"vamjoke"` |
| `PotatoProfile.get_upstream()` | Upstream Godot attribution string |
| `PotatoProfile.get_cpu_baseline()` | Human-readable Core 2 / SSE4.1 baseline description |
| `PotatoProfile.get_recommended_renderer()` | `"gl_compatibility"` |
| `PotatoProfile.get_recommended_driver()` | `"opengl3_angle"` (DirectX 10 path) |
| `PotatoProfile.get_hardware_report()` | Dictionary with CPU name/count, memory info, active renderer/method, version |
| `PotatoProfile.apply_low_spec_preset()` | Applies low-spec rendering defaults in memory without overwriting `project.godot` |

Set `potato/low_spec/apply_defaults` to `false` in Project Settings to opt out of automatic low-spec quality application.

---

## 4. Rebuilding from source

Full source lives in this repository.

### Cross-compile from Linux (recommended — what produced the release binaries)
```bash
sudo apt-get install scons mingw-w64 g++-mingw-w64-i686-posix python3-zstandard
sudo update-alternatives --set x86_64-w64-mingw32-g++ /usr/bin/x86_64-w64-mingw32-g++-posix
sudo update-alternatives --set x86_64-w64-mingw32-gcc /usr/bin/x86_64-w64-mingw32-gcc-posix
sudo update-alternatives --set i686-w64-mingw32-g++   /usr/bin/i686-w64-mingw32-g++-posix
sudo update-alternatives --set i686-w64-mingw32-gcc   /usr/bin/i686-w64-mingw32-gcc-posix

# Build the SSE4.1-only ANGLE (Direct3D) libraries once:
./potato/build_angle_sse41.sh

# (optional) for arm64 templates, put llvm-mingw's bin dir on PATH:
#   https://github.com/mstorsjo/llvm-mingw/releases

./potato/build_windows_cross.sh
```
The script builds the editor + x86_64/x86_32/arm64 export templates with ANGLE, audits the
binary disassembly for AVX/VEX and SSE4.2/POPCNT instructions (`potato/audit_instructions.py`),
and packages `dist/PotatoEngine-Windows-x86_64.zip` with every template inside.

### Build natively on Windows
Use **MinGW-w64 (GCC POSIX threads)** + SCons and run `potato/build_windows_native.bat`. MinGW is preferred over MSVC on E8500 because GCC's `__builtin_popcount` compiles to software bit-counting with `-mpopcnt` disabled, whereas some MSVC `__popcnt` intrinsic call sites (e.g. Basis Universal) can emit `popcnt` unconditionally.

### License
Potato Engine modifications are released under the same MIT license as Godot Engine. Original copyright notices for Juan Linietsky, Ariel Manzur, Godot Engine contributors, and third-party libraries are preserved in `LICENSE.txt` and `COPYRIGHT.txt`.

---

## 5. DirectX-backed rendering (ANGLE `opengl3_angle`)

Potato Engine includes **two** GPU backends inside `gl_compatibility`:

1. **`opengl3_angle` (default on Windows):** ANGLE on Direct3D — GLES 3.0 shaders are translated to HLSL and executed through **Direct3D 11 at Feature Level 10_0**, which is what a GeForce 9400 GT (DirectX 10) provides. Works with no NVIDIA driver.
2. **`opengl3` (fallback):** native OpenGL 3.3, talking directly to NVIDIA's driver (fastest when the legacy 342.01 driver is installed).

**Why ANGLE was compiled from source for Potato Engine:** Godot's official prebuilt ANGLE binaries are built with `-msse4.2` and contain unconditional `POPCNT` and `PCMPGTQ` (SSE4.2) instructions that crash a Core 2 Duo E8500. Potato Engine rebuilds ANGLE with `-march=core2 -msse4.1 -mno-sse4.2 -mno-popcnt` (`potato/build_angle_sse41.sh`) and verifies **zero** SSE4.2/POPCNT/AVX instructions in the resulting libraries.

### How to use DirectX/ANGLE mode
- **Editor / project run:** run `Start_Potato_Engine.bat` (default = DirectX), or pass:
  ```
  PotatoEngine.exe --rendering-method gl_compatibility --rendering-driver opengl3_angle
  ```
- **Project default:** Project Settings → Rendering → GL Compatibility → **Driver (Windows)** = `opengl3_angle` (or set `rendering/gl_compatibility/driver.windows="opengl3_angle"` in `project.godot`). Exported games use it too, since every export template includes ANGLE statically linked.

> **Hardware truth:** GeForce 9400 GT hardware is **Direct3D 10.0 (SM 4.0)** and OpenGL 3.3 maximum. It cannot run DirectX 11/12 or Vulkan. A native "Direct3D 10" backend does not exist in Godot 4; ANGLE's D3D backend is the supported way to use a Microsoft Direct3D API on this card.

---

## 6. Verification performed (all passed)

| Test | Method | Result |
|---|---|---|
| Static instruction audit | Disassembled all instructions of `PotatoEngine.exe` and the export templates via `potato/audit_instructions.py` | **0 AVX/VEX, 0 SSE4.2, 0 POPCNT, 0 CRC32**. Only CPUID-gated BMI2/LZCNT/TZCNT from zstd's `DYNAMIC_BMI2` `*_bmi2` functions, which are never called on E8500. |
| ANGLE library audit | `objdump` of `libEGL.a` / `libGLES.a` / `libANGLE.a` built by `build_angle_sse41.sh` | **0 AVX/VEX, 0 SSE4.2, 0 POPCNT, 0 CRC32**. |
| Runtime API & subsystem suite | `potato/verify_runtime.gd` headless on the Windows binary | **100% pass** (`POTATO_RUNTIME_VERIFY_OK`). |
| DirectX 10 + offline templates | `potato/verify_directx.gd` headless on the Windows binary | **100% pass** (`POTATO_DIRECTX_VERIFY_OK`): default driver is `opengl3_angle`, fallbacks enabled, all 8 Windows templates present offline. |
| Project export | Exported demo with `--export-release "Windows Desktop"` from the self-contained folder using preinstalled templates (no downloads) | Produced `PotatoDemo.exe` + `PotatoDemo.pck`; exported game ran and rendered (`POTATO_RENDER_VERIFY_OK`). |
| Core 2 Penryn CPU test (no SSE4.2/POPCNT/AVX) | Native test build run under QEMU `-cpu Penryn-v1` running Godot's `--test` suite | **1,460 / 1,460 test cases passed, 530,420 assertions, 0 failed**. |

### Download links (GitHub Release `potato-v1.2.0`)
- Full portable bundle (recommended): `https://github.com/hernlord-web/potato-engine/releases/download/potato-v1.2.0/PotatoEngine-Windows-x86_64.zip`
- Standalone editor EXE: `https://github.com/hernlord-web/potato-engine/releases/download/potato-v1.2.0/PotatoEngine.exe`
