#!/usr/bin/env python3
"""Joins single-CPU libVLC AARs into one. Usage: merge_aar.py OUT.aar IN1.aar IN2.aar ..."""
import sys
import zipfile


def java_fingerprint(z):
    import io
    with zipfile.ZipFile(io.BytesIO(z.read("classes.jar"))) as jar:
        return sorted((i.filename, i.file_size, i.CRC) for i in jar.infolist() if not i.is_dir())


def main(out, inputs):
    if len(inputs) < 2:
        sys.exit("need at least two AARs")
    sources = [zipfile.ZipFile(p) for p in inputs]
    base = sources[0]
    reference = java_fingerprint(base)
    for path, z in zip(inputs[1:], sources[1:]):
        if java_fingerprint(z) != reference:
            sys.exit(f"classes.jar of {path} differs from {inputs[0]}")
    written = set()
    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as merged:
        for index, z in enumerate(sources):
            for info in z.infolist():
                name = info.filename
                if info.is_dir() or name in written or (index and not name.startswith("jni/")):
                    continue
                merged.writestr(name, z.read(info))
                written.add(name)
    abis = sorted({n.split("/")[1] for n in written if n.startswith("jni/")})
    if len(abis) != len(inputs):
        sys.exit(f"expected {len(inputs)} CPU folders, got {abis}")
    print("merged", out, abis)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2:])
