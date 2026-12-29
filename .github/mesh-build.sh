#!/usr/bin/env bash
# Builds Piper's program for one platform into libpiper/install, Piper's code unchanged.
# usage: bash .github/mesh-build.sh <platform, as linux-x64>, from the top of the branch. MESH_BUILD_JOBS, where it is
# set, is how many files are compiled at once.
#
# Linux is built inside an Ubuntu 22.04 container, as a program needs the glibc of the system it was built on or a later
# one. mesh-build.yml starts the container and .github/mesh-glibc.py checks what came of it.
set -euo pipefail
name="$1"
top="$PWD"

# Windows x64, Windows x86 and 32-bit Arm can be built on another processor. The Windows on Arm build runs a program it
# has just made, so it needs a Windows on Arm computer. Any other name has to be this computer's own.
case "$name:$(uname -sm)" in
  windows-x64:*_NT* | windows-x86:*_NT* | windows-arm64:*_NT*) ;;
  macos-arm64:"Darwin arm64" | macos-x64:"Darwin x86_64") ;;
  linux-x64:"Linux x86_64" | linux-arm64:"Linux aarch64" | linux-arm:"Linux x86_64") ;;
  *) echo "This computer, $(uname -sm), can't build a platform named $name." >&2; exit 1 ;;
esac

case "$name" in linux-*)
  # The container starts bare and builds as root, so its files are given back to the runner's user however it ends.
  if [ -n "${MESH_OWNER:-}" ]; then trap 'chown -R "$MESH_OWNER" "$top/libpiper"' EXIT; fi
  compiler=(g++)
  if [ "$name" = linux-arm ]; then compiler+=(g++-arm-linux-gnueabihf patch); fi
  export DEBIAN_FRONTEND=noninteractive
  apt-get update -q
  apt-get install -q -y --no-install-recommends ca-certificates curl git make python3 python3-pip "${compiler[@]}"
  # Ubuntu 22.04's own CMake is older than Piper's build takes.
  python3 -m pip install -q cmake==3.31.6 ;;
esac

# On Linux and macOS the installed program finds its libraries in the lib folder beside its own.
options=()
case "$name" in
  linux-*) options+=('-DCMAKE_INSTALL_RPATH=$ORIGIN/../lib;$ORIGIN') ;;
  macos-*) options+=('-DCMAKE_INSTALL_RPATH=@loader_path/../lib;@loader_path') ;;
esac

# Piper's build gives every Windows the x64 ONNX Runtime and finds none for 32-bit Arm, so these are given their own.
# Visual Studio takes the processor to build for as -A.
ort=""
case "$name" in
  windows-x64) options+=(-A x64) ;;
  windows-x86) ort="$(bash .github/mesh-onnxruntime.sh win-x86)"; options+=(-A Win32) ;;
  windows-arm64) ort="$(bash .github/mesh-onnxruntime.sh win-arm64)"; options+=(-A ARM64) ;;
  linux-arm)
    ort="$(bash .github/mesh-onnxruntime.sh linux-arm)"
    # The compiler alone is named, as espeak-ng leaves its data out of a build CMake knows is for another system. It
    # makes that data with the program just built, which QEMU runs with the libraries in this folder.
    export CC=arm-linux-gnueabihf-gcc CXX=arm-linux-gnueabihf-g++ QEMU_LD_PREFIX=/usr/arm-linux-gnueabihf ;;
esac
# CMake takes folders in full, with a drive letter and forward slashes on Windows, as pwd -W gives them there.
full="$(pwd -W 2> /dev/null || pwd)"
if [ -n "$ort" ]; then options+=("-DONNXRUNTIME_DIR=$full/$ort"); fi

cd libpiper
# CMake keeps the platform a folder was first set up for, so each build starts afresh.
rm -rf build install
cmake -B build -DCMAKE_BUILD_TYPE=Release "-DCMAKE_INSTALL_PREFIX=$full/libpiper/install" ${options[@]+"${options[@]}"}
cmake --build build --config Release --parallel ${MESH_BUILD_JOBS:-}
cmake --install build --config Release
