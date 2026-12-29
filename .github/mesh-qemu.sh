#!/usr/bin/env bash
# Sets a GitHub runner up to run 32-bit Arm programs on x64 as if they were its own, as GitHub has no runner for them.
# QEMU runs them, in a container too, as a Cortex-A8 would, the oldest ARMv7 processor with NEON.
# usage: bash .github/mesh-qemu.sh, in a workflow step before the ones that run an Arm program
set -euo pipefail
sudo apt-get update -q
sudo apt-get install -q -y libc6-armhf-cross libstdc++6-armhf-cross qemu-user-static
# The F flag is what lets a container use it. Without it a build fails only after ONNX Runtime's long build.
if ! grep -q '^flags:.*F' /proc/sys/fs/binfmt_misc/qemu-arm; then
  echo "QEMU is not set up to run 32-bit Arm programs in a container." >&2
  exit 1
fi
# Outside a workflow there are no later steps to tell.
echo "QEMU_LD_PREFIX=/usr/arm-linux-gnueabihf" >> "${GITHUB_ENV:-/dev/null}"
echo "QEMU_CPU=cortex-a8" >> "${GITHUB_ENV:-/dev/null}"
