#!/usr/bin/env python3
"""
Checks that 64-bit native libraries (.so) inside an APK or AAB are
16 KB page-size compatible (ELF LOAD segment alignment >= 0x4000).
Google Play requires this for apps targeting recent Android versions.

    python3 tool/check_16kb.py path/to/app.apk [--strict]

Prints a list of libraries that are NOT aligned. With --strict the exit
code is 1 if any are found. (32-bit armeabi-v7a libraries are not covered
by the 16 KB rule and are skipped.)
"""
import struct
import sys
import zipfile

ALIGN_REQUIRED = 0x4000


def load_alignments(data):
    if data[:4] != b"\x7fELF" or data[4] != 2:       # only 64-bit ELF
        return None
    e_phoff = struct.unpack_from("<Q", data, 0x20)[0]
    e_phentsize, e_phnum = struct.unpack_from("<HH", data, 0x36)
    result = []
    for i in range(e_phnum):
        off = e_phoff + i * e_phentsize
        p_type = struct.unpack_from("<I", data, off)[0]
        if p_type == 1:                               # PT_LOAD
            result.append(struct.unpack_from("<Q", data, off + 0x30)[0])
    return result


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    strict = "--strict" in sys.argv
    if not args:
        print(__doc__)
        sys.exit(2)
    bad, ok = [], 0
    with zipfile.ZipFile(args[0]) as z:
        for name in z.namelist():
            if not name.endswith(".so"):
                continue
            if "arm64-v8a" not in name and "x86_64" not in name:
                continue
            aligns = load_alignments(z.read(name))
            if aligns is None:
                continue
            if aligns and min(aligns) < ALIGN_REQUIRED:
                bad.append((name, min(aligns)))
            else:
                ok += 1
    print(f"16 KB check: {ok} native libraries OK, {len(bad)} not aligned.")
    for name, a in bad:
        print(f"  NOT ALIGNED ({a // 1024} KB): {name}")
    if bad:
        print("\nThese libraries must be updated before Google Play will accept the app.\n"
              "Tell the developer (Claude) the list above - do not remove any player engine.")
    sys.exit(1 if (bad and strict) else 0)


if __name__ == "__main__":
    main()
