"""Checks that a Linux build runs on the oldest system this repository's page promises.

usage: python3 mesh-glibc.py <unpacked folder>

Each program and library names the versions of glibc and of libstdc++'s symbols it needs, and a system with older ones
refuses to start it. The page, README.md beside this script, gives the newest a build may need, so the check and the
page can't differ.
"""
import pathlib
import re
import sys

PAGE = pathlib.Path(__file__).with_name("README.md")
# What the page calls each one, and the name it has inside a program.
NEEDS = {"glibc": b"GLIBC", "GLIBCXX": b"GLIBCXX"}


def version(text):
    return tuple(int(part) for part in text.split("."))


def main():
    page, wrong, looked = PAGE.read_text(encoding="utf-8"), 0, 0
    promised = {}
    for name in NEEDS:
        found = re.findall(rf"{name} ([0-9]+(?:\.[0-9]+)+) or later", page)
        if len(set(found)) != 1:
            sys.exit(f"{PAGE.name} gives {len(set(found))} versions of {name}, where it should give one.")
        promised[name] = found[0]
    for path in sorted(pathlib.Path(sys.argv[1]).rglob("*")):
        if path.is_symlink() or not path.is_file():
            continue
        data = path.read_bytes()
        if data[:4] != b"\x7fELF":
            continue
        looked += 1
        for name, symbol in NEEDS.items():
            asked = [version(v.decode()) for v in re.findall(rb"\b" + symbol + rb"_([0-9]+(?:\.[0-9]+)+)", data)]
            if not asked:
                continue
            newest = max(asked)
            ok = newest <= version(promised[name])
            wrong += not ok
            print(f"{'ok   ' if ok else 'FAIL '} {path.name} needs {name} {'.'.join(map(str, newest))}, "
                  f"and the page gives {promised[name]}")
    if not looked:
        sys.exit(f"No Linux program was found in {sys.argv[1]}.")
    if wrong:
        sys.exit("This build needs a newer system than the page promises.")


if __name__ == "__main__":
    main()
