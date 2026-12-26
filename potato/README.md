# Potato Engine — by vamjoke

Repository: https://github.com/hernlord-web/potato-engine (compiled binaries are attached to the GitHub **Releases** page).

Potato Engine is a **full source-level fork/clone of Godot Engine** (upstream commit `1d0a6fe`, version `4.9.dev`) adapted and pre-built for very old Windows hardware — specifically an **Intel Core 2 Duo E8500**, **6 GB RAM**, and **NVIDIA GeForce 9400 GT (DirectX 10)** on Windows 11 x64.

All upstream engine modules and APIs remain enabled and implemented (GDScript, Jolt Physics, GodotPhysics 2D/3D, OpenGL Compatibility renderer, Forward+/Mobile renderer sources compiled with runtime-loaded Vulkan, CSG, 3D navigation, animation, audio, networking, TextServerAdvanced/ICU, GDExtension, and the full editor). Nothing was replaced with a stub or mock API.

---

## 1. Target hardware and what was changed

| Component | Target | Potato Engine configuration |
|---|---|---|
| OS | Windows 11 Enterprise 64-bit | Native PE32+ x86_64 Windows build, statically linked C++ runtime (`libstdc++`, `libgcc`) so no MinGW DLLs are required. |
| CPU | Core 2 Duo E8500 @ 3.16 GHz (2 cores, Wolfdale/Penryn) | Compiled with `-march=core2 -mtune=core2 -msse4.1 -mno-sse4.2 -mno-popcnt -mno-avx -mno-avx2 -mno-fma -mno-bmi -mno-bmi2 -mno-lzcnt -mno-f16c`. |
| SSE4.2 startup gate | Removed | Upstream `ShimMainCRTStartup` demanded SSE4.2. Potato Engine checks **SSE4.1** (ECX bit 19) instead. |
| GPU | GeForce 9400 GT, DirectX 10 | Default renderer is **`gl_compatibility`**, driver **`opengl3`** (OpenGL 3.3). Project Manager and the New Project dialog also default to Compatibility. |
| RAM | 6 GB | Default MSAA 3D/2D off, shadow atlas size lowered from 4096 → 1024, hard/fast shadow filter defaults, anisotropic filtering default 2×. All adjustable in Project Settings. |
| Storage | HDD, 20–30 GB free | **Self-contained portable folder** (`_sc_` marker): editor settings, cache, and export templates stay inside the folder. Export templates are preinstalled — no multi-GB template download. |
| Crash resilience | “Make sure it doesn't crash” | Non-reentrant Windows crash handler writes a UTF-8 crash report to **`%TEMP%\PotatoEngine_crash.log`** and terminates cleanly instead of hanging in Windows Error Reporting. Recursive crashes exit immediately. NVIDIA threaded driver optimization is disabled by default in Compatibility mode. |

### Why OpenGL 3.3 and not DirectX 10 or DirectX 12?
- GeForce 9400 GT supports Direct3D 10 feature level, **not Direct3D 12** (Godot 4's D3D12 backend requires D3D12 support) and **not Vulkan**.
- DirectX 10 itself does not provide Godot's Compatibility renderer path — Godot 4's Compatibility backend uses **OpenGL 3.3 Core Profile** (or OpenGL ES 3.0 on ANGLE/mobile).
- GeForce 8/9 GPUs support **OpenGL 3.3** through NVIDIA's legacy driver branch. You must install the NVIDIA legacy driver (e.g. **GeForce 342.01** or **341.95**), not rely on Microsoft's “Basic Display Adapter” (which only exposes OpenGL 1.1).

### Important Windows 11 note on E8500
Windows 11 **24H2 and later** require **POPCNT / SSE4.2** instructions in the OS kernel itself. The Core 2 Duo E8500 has SSE4.1 but **no POPCNT or SSE4.2**, so 24H2+ only boots with third-party bypasses/modified kernel files. Windows 11 21H2–23H2 can run on E8500 with standard TPM/CPU check bypasses. **Potato Engine itself only requires SSE4.1** and runs without AVX, SSE4.2, or POPCNT.

---

## 2. Running on the target PC

1. Extract `PotatoEngine-Windows-x86_64.zip` to an HDD folder with enough space (e.g. `D:\PotatoEngine\`).
2. Install NVIDIA legacy graphics driver (342.01 or 341.95), then reboot.
3. Run `Start_Potato_Engine.bat` (or `PotatoEngine.exe` directly). Both launchers force `--rendering-method gl_compatibility --rendering-driver opengl3`.
   - If you see driver hangs or flickering, use `Start_Potato_Engine_SafeGL.bat` (also sets `__GL_THREADED_OPTIMIZATIONS=0`).
4. Export templates for `windows_release_x86_64.exe` and `windows_debug_x86_64.exe` are already placed under:
   `editor_data/export_templates/<version>/` inside the self-contained folder.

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
| `PotatoProfile.get_recommended_driver()` | `"opengl3"` |
| `PotatoProfile.get_hardware_report()` | Dictionary with CPU name/count, memory info, active renderer/method, version |
| `PotatoProfile.apply_low_spec_preset()` | Applies low-spec rendering defaults in memory without overwriting `project.godot` |

Set `potato/low_spec/apply_defaults` to `false` in Project Settings to opt out of automatic low-spec quality application.

---

## 4. Rebuilding from source

Full source lives in this repository (`potato-engine/`).

### Cross-compile from Linux (recommended — what produced the release binaries)
```bash
sudo apt-get install scons mingw-w64 python3-zstandard
sudo update-alternatives --set x86_64-w64-mingw32-g++ /usr/bin/x86_64-w64-mingw32-g++-posix
sudo update-alternatives --set x86_64-w64-mingw32-gcc /usr/bin/x86_64-w64-mingw32-gcc-posix
./potato/build_windows_cross.sh
```
The script builds editor + release/debug templates, audits the binary disassembly for AVX/VEX and SSE4.2/POPCNT instructions (`potato/audit_instructions.py`), and packages `dist/PotatoEngine-Windows-x86_64.zip`.

### Build natively on Windows
Use **MinGW-w64 (GCC POSIX threads)** + SCons and run `potato/build_windows_native.bat`. MinGW is preferred over MSVC on E8500 because GCC's `__builtin_popcount` compiles to software bit-counting with `-mpopcnt` disabled, whereas some MSVC `__popcnt` intrinsic call sites (e.g. Basis Universal) can emit `popcnt` unconditionally.

### License
Potato Engine modifications are released under the same MIT license as Godot Engine. Original copyright notices for Juan Linietsky, Ariel Manzur, Godot Engine contributors, and third-party libraries are preserved in `LICENSE.txt` and `COPYRIGHT.txt`.

---

## 5. Verification performed
- Disassembly audit (`potato/audit_instructions.py`) across all compiled objects and linked EXEs for AVX/VEX, SSE4.2, POPCNT, BMI1/BMI2 instructions.
- Runtime execution on a QEMU x86_64 CPU model (`Penryn-v1`, Intel Core 2 Penryn family with SSE4.1 and **no** SSE4.2/POPCNT/AVX) running engine unit tests (`--test`) and the bundled demo project headless.
- Windows PE binary smoke tests under Wine x86_64.
