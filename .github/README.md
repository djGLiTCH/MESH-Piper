# MESHpiper

Builds of [Piper](https://github.com/OHF-Voice/piper1-gpl), the local text-to-speech program from the Open Home
Foundation, for Windows, macOS and Linux. [MESH](https://github.com/djGLiTCH/MESH) reads your arcade panel's control
labels aloud with Piper's voices, and it downloads one of these builds only when you press its Download button.

This repository is a fork of Piper. Its `mesh` branch is Piper's code, unchanged, with this folder's files added:
this page, `THIRD-PARTY.md`, `PIPER_COMMIT`, the workflow that makes the builds (`workflows/mesh-build.yml`) and the
one that follows Piper's releases (`workflows/mesh-update.yml`), with `mesh-next.sh`, which finds the releases not
built yet, and `mesh-version.sh`, which gives a release's version. `mesh-build.sh` builds one platform.
`mesh-onnxruntime.sh` fetches ONNX Runtime and `mesh-onnxruntime-arm.sh` builds it, for the platforms Piper's own build
has none for. `mesh-glibc.py` checks which Linux systems a build runs on, and `mesh-qemu.sh` lets GitHub's computers run
the 32-bit Arm one. Piper's own README is `README.md` at the top of the branch.

These are builds of Piper's own command-line program, `piper_exe` from Piper's `libpiper`. Piper itself publishes no
builds of that program, only its Python package.

MESH does not contain Piper, and Piper does not contain MESH. MESH starts this program as a separate program and
hands it text on its input, and the program writes sound files.

## What each build holds

Each release has one archive for each of these platforms, and goes out only when every one of them is built and passes
its checks. MESH asks for a build by its name here, so the names never change.

| Archive | Runs on |
|---|---|
| `MESH-Piper-windows-x64.zip` | 64-bit Windows |
| `MESH-Piper-windows-x86.zip` | 32-bit Windows |
| `MESH-Piper-windows-arm64.zip` | Windows on Arm |
| `MESH-Piper-macos-arm64.tar.gz` | macOS on Apple silicon |
| `MESH-Piper-macos-x64.tar.gz` | macOS on Intel |
| `MESH-Piper-linux-x64.tar.gz` | 64-bit Linux |
| `MESH-Piper-linux-arm64.tar.gz` | 64-bit Linux on Arm |
| `MESH-Piper-linux-arm.tar.gz` | 32-bit Linux on Arm |

The Linux builds need glibc 2.35 or later, and a libstdc++ with GLIBCXX 3.4.30 or later. Ubuntu has both from 22.04 on,
and Debian from 12 on. The one for 32-bit Arm also needs an ARMv7 processor with NEON, or a later one. A Raspberry Pi 2
or later has it, and a Raspberry Pi 1, Zero or Zero W does not.

Releases before v1.9.3 have no build for 32-bit Windows, Windows on Arm or 32-bit Linux on Arm, and their Linux builds
need a newer glibc.

Each archive holds:

- `piper_exe` (`piper_exe.exe` on Windows), Piper's command-line program
- the libraries it runs with: Piper's `libpiper`, espeak-ng, and ONNX Runtime
- on Windows, the Microsoft Visual C++ runtime's files, so nothing else needs installing
- `espeak-ng-data`, the data espeak-ng reads words with
- `COPYING` (GPL-3.0), `THIRD-PARTY.md` with every part's licence, and `SOURCE.md` naming the exact source of the
  build

Each release also has `SHA256SUMS.txt`, the SHA-256 sum of each archive and of `mesh-contract.txt`, which holds the
contract number below.

## MESH's check

`mesh-check.py` runs a build the way MESH runs Piper, and every build runs it, as does "Check a release with MESH"
on a published release. Its `CONTRACT` numbers that way of running Piper, and MESH carries the same number. When MESH
changes what it needs of the program, the number goes up in both.

MESH carries one release's archives by size and SHA-256. A newer release reaches MESH without a new MESH only through
a record the MESH developer signs, naming the release, its contract number and each archive's size and SHA-256. MESH
uses that release only where the record checks against the developer's keys, the release is newer than the one it
carries and the contract number is its own, and it checks each download against the record.

## macOS

The macOS builds are not signed. MESH clears the quarantine macOS puts on a download when it fetches Piper itself.
Where macOS still stops `piper_exe` on its first run, open System Settings > Privacy & Security and choose Open
Anyway beside its name.

## Source

The `mesh` branch at a release's tag is the complete source of that release's builds. The workflow also fetches
espeak-ng, ONNX Runtime and Open JTalk as Piper's own build does, at the versions Piper's build names. For 32-bit
Windows and Windows on Arm it takes ONNX Runtime from the same Microsoft package. Microsoft publishes none for 32-bit
Linux on Arm, so the workflow builds it from Microsoft's source with `mesh-onnxruntime-arm.sh`, at the version and commit
that script names.

Release v1.8.1-rc1 builds Piper at commit `46c3c71`, on Piper's main branch after its 1.8.0 release, which reads
the voices retrained since October 2026.

## Versions

A release takes the version of the Piper it builds. Where that Piper is a release of Piper's own, the tag is its
version. Where it is newer, as Piper's main often is, the tag is one patch step past Piper's last version with `-rc`
and a number, as `v1.8.1-rc1` follows 1.8.0, until Piper's own next release gives the version. A release candidate
is published as a pre-release. The program itself gives Piper's own version when asked.

## Moving to a newer Piper

Each Monday the workflow `workflows/mesh-update.yml` looks at Piper's releases and takes the oldest one not built yet.
It merges that release into the branch `piper-update`, moves `PIPER_COMMIT` on, builds and tests every platform there,
and opens a pull request into `mesh`. The pull request tells the repository's owner which release it will make. Merging
it with a merge commit builds every platform again and publishes the release, with its version as above. The workflow
then looks for the next release, so each of Piper's releases from v1.9.0 on has a build here. A fix to an older Piper
than the one built is left out.

You can also start it by hand from the Actions tab, and pick `main` there to build a fix that Piper hasn't released yet.

`PIPER_COMMIT` names the Piper commit the branch builds, and each archive's `SOURCE.md` names it too.

Piper's own workflows are switched off in this fork. Syncing this fork's `main` runs nothing and leaves `mesh` as
it is.

## Licence

Piper is licensed under the GNU General Public License, version 3 (GPL-3.0), and so are these builds. See `COPYING`.
Every other part keeps its own licence, listed in `THIRD-PARTY.md`.

Piper's voices are not in these builds. Each voice carries its own licence, given in its MODEL_CARD on
[Piper's voices page](https://huggingface.co/rhasspy/piper-voices), and some voices are for non-commercial use only.

## Releasing

A push to `mesh` builds and tests every platform. A tag starting with `v`, pushed once that build is green, publishes
the archives and their sums as that tag's release.

## Building it yourself

`bash .github/mesh-build.sh windows-x64`, run at the top of the branch, builds that platform into `libpiper/install`.

- On Windows, run it in Git Bash. It needs CMake and Visual Studio's C++ tools, and `windows-arm64` needs a Windows on
  Arm computer.
- On macOS, it needs CMake and a C++ compiler.
- For Linux, run it as root in an Ubuntu 22.04 container, where it installs what it needs. `linux-arm64` needs a 64-bit
  Arm computer, and the other two need a 64-bit PC. `linux-arm` also needs QEMU set up on the PC, as `mesh-qemu.sh`
  does it.

With CMake run by hand on Windows, clang-cl (from LLVM) builds Piper too, once two clang errors in espeak-ng's own
command-line tool, which Piper does not use, are made warnings.
