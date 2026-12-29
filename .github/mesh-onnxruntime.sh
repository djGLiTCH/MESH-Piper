#!/usr/bin/env bash
# Lays out ONNX Runtime for a platform that Piper's own build has none for, and prints its folder for the build's
# ONNXRUNTIME_DIR. Piper's libpiper/CMakeLists.txt gives every Windows the x64 library. Microsoft's package holds the
# others beside it, so this takes the package, version and SHA-256 that file names, and the platform asked for. The
# package has nothing for 32-bit Arm, which mesh-onnxruntime-arm.sh builds.
# usage: bash .github/mesh-onnxruntime.sh <win-x86, win-arm64 or linux-arm>, from the top of the branch
set -euo pipefail
rid="$1"
cmake=libpiper/CMakeLists.txt
version="$(sed -n 's/^ *set(ONNXRUNTIME_VERSION "\([0-9.]*\)").*/\1/p' "$cmake" | head -1)"
sha256="$(sed -n 's/^ *set(ONNXRUNTIME_SHA256 "\([0-9a-f]\{64\}\)").*/\1/p' "$cmake" | head -1)"
if [ -z "$version" ] || [ -z "$sha256" ]; then
  echo "$cmake names no ONNX Runtime version and SHA-256 this script can read" >&2
  exit 1
fi
if [ "$rid" = linux-arm ]; then exec bash .github/mesh-onnxruntime-arm.sh "$version"; fi
name="microsoft.ml.onnxruntime.$version.nupkg"
package="libpiper/download/$name"
mkdir -p libpiper/download
curl -sSfL --retry 5 --retry-all-errors -o "$package" \
  "https://api.nuget.org/v3-flatcontainer/microsoft.ml.onnxruntime/$version/$name"
echo "$sha256  $package" | sha256sum --check --quiet >&2

# The folder is laid out as Piper's build lays out its own, with include, lib and the two licence files.
out="libpiper/lib/onnxruntime-$rid-$version"
unpacked="libpiper/download/unpacked-$rid"
rm -rf "$out" "$unpacked"
mkdir -p "$unpacked" "$out"
(cd "$unpacked" && cmake -E tar xf "../$name")
cp -R "$unpacked/build/native/include" "$out/include"
cp -R "$unpacked/runtimes/$rid/native" "$out/lib"
cp "$unpacked/LICENSE" "$unpacked/ThirdPartyNotices.txt" "$out/"
rm -rf "$unpacked"
echo "$out"
