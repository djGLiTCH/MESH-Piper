#!/usr/bin/env bash
# Builds ONNX Runtime's library for 32-bit Arm Linux from Microsoft's own source, as Microsoft publishes none, and
# prints its folder for the build's ONNXRUNTIME_DIR. It is cross-compiled on x64 with Ubuntu's g++-arm-linux-gnueabihf
# package, in the container mesh-build.sh runs in.
# usage: bash .github/mesh-onnxruntime-arm.sh <the version Piper's build names>, from the top of the branch
set -euo pipefail
# The last fix release of the version Piper's build names. v1.22.0's own source no longer builds, as the address it
# fetches Eigen from now gives a file with another SHA-1, which v1.22.2 mends.
version=1.22.2
commit=5630b081cd25e4eccc7516a652ff956e51676794
if [ "${1%.*}" != "${version%.*}" ]; then
  echo "Piper's build names ONNX Runtime $1, and this script builds $version. Move this script on." >&2
  exit 1
fi
if ! grep -qF "v$version" .github/THIRD-PARTY.md; then
  echo "THIRD-PARTY.md does not name v$version, which this script builds." >&2
  exit 1
fi
# Without patch, ONNX Runtime's build leaves its own patches out and goes on.
if ! command -v patch > /dev/null; then echo "ONNX Runtime's build needs the program patch." >&2; exit 1; fi

top="$PWD"
work="$top/libpiper/download/onnxruntime-arm"
source="$work/source"
out="libpiper/lib/onnxruntime-linux-arm-$version"
rm -rf "$work" "$out"
mkdir -p "$source" "$out/include" "$out/lib"
git -C "$source" init -q
git -C "$source" fetch -q --depth 1 https://github.com/microsoft/onnxruntime.git "$commit"
git -C "$source" -c advice.detachedHead=false checkout -q FETCH_HEAD

# protoc runs while the library is built, so it is the x64 one the source names, checked by the sum beside it.
IFS=';' read -r _ url sha1 <<< "$(grep '^protoc_linux_x64;' "$source/cmake/deps.txt" | tr -d '\r')"
curl -sSfL --retry 5 --retry-all-errors -o "$work/protoc.zip" "$url"
echo "$sha1  $work/protoc.zip" | sha1sum --check --quiet >&2
mkdir "$work/protoc"
(cd "$work/protoc" && cmake -E tar xf ../protoc.zip)
chmod +x "$work/protoc/bin/protoc"

{
  cmake -S "$source/cmake" -B "$work/build" -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_SYSTEM_NAME=Linux -DCMAKE_SYSTEM_PROCESSOR=armv7l \
    -DCMAKE_C_COMPILER=arm-linux-gnueabihf-gcc -DCMAKE_CXX_COMPILER=arm-linux-gnueabihf-g++ -DCMAKE_CXX_FLAGS=-Wno-psabi \
    -DCMAKE_FIND_ROOT_PATH=/usr/arm-linux-gnueabihf -DCMAKE_FIND_ROOT_PATH_MODE_PROGRAM=NEVER \
    -DCMAKE_FIND_ROOT_PATH_MODE_LIBRARY=ONLY -DCMAKE_FIND_ROOT_PATH_MODE_INCLUDE=ONLY \
    -DONNX_CUSTOM_PROTOC_EXECUTABLE="$work/protoc/bin/protoc" -Donnxruntime_CROSS_COMPILING=ON \
    -Donnxruntime_BUILD_SHARED_LIB=ON -Donnxruntime_BUILD_UNIT_TESTS=OFF -DBUILD_TESTING=OFF -Donnxruntime_DEV_MODE=OFF
  cmake --build "$work/build" --parallel "${MESH_BUILD_JOBS:-$(nproc)}"
} >&2

cp -P "$work/build"/libonnxruntime.so* "$out/lib/"
arm-linux-gnueabihf-strip --strip-unneeded "$(readlink -f "$out/lib/libonnxruntime.so")"
cp "$source"/include/onnxruntime/core/session/onnxruntime_*.h "$out/include/"
cp "$source/LICENSE" "$source/ThirdPartyNotices.txt" "$out/"
rm -rf "$work"
echo "$out"
