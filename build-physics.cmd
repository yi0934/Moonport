@echo off
setlocal
cd /d "%~dp0"
set "compiler=zig"
if not "%~1"=="" set "compiler=%~1"
"%compiler%" version
if errorlevel 1 (
  echo Install Zig 0.13.0 or pass the path to zig.exe as the first argument.
  exit /b 1
)
"%compiler%" cc -x c++ -std=c++17 -fno-exceptions -fno-rtti -O3 -s -shared soft\rope.cpp -o wok3d\rope.dll
if errorlevel 1 (
  echo Could not build the extension. Close Godot and verify the Zig version.
  exit /b 1
)
copy /Y soft\rope.gdextension wok3d\rope.gdextension >nul
if errorlevel 1 exit /b 1
echo Built the native simulation. Open wok3d\project.godot to play.
