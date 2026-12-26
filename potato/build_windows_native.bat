@echo off
rem Build Potato Engine natively on Windows x64 using MinGW-w64 + SCons.
rem MinGW + GCC is recommended for strict Core 2 Duo E8500 (SSE4.1-only, no POPCNT)
rem compatibility: GCC's __builtin_popcount uses SWAR when -mpopcnt is disabled,
rem whereas MSVC's __popcnt intrinsic can emit the POPCNT instruction.
rem Run from a shell where mingw64\bin, python, and scons are on PATH.
setlocal
cd /d "%~dp0\.."
set BUILD_NAME=vamjoke

set COMMON=platform=windows arch=x86_64 use_mingw=yes lto=none debug_symbols=no tests=no scu_build=yes scu_limit=6 d3d12=no angle=no accesskit=no

python -m SCons %COMMON% target=editor -j4 %*
if errorlevel 1 exit /b 1
python -m SCons %COMMON% target=template_release -j4 %*
if errorlevel 1 exit /b 1
python -m SCons %COMMON% target=template_debug -j4 %*
if errorlevel 1 exit /b 1

echo Build complete. Run potato\package_windows.sh (via Git Bash / MSYS) to package the portable bundle.
