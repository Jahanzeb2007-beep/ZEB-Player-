#!/usr/bin/env python3
"""Writes lib/features/owner_info/owner_gate_data.dart for the Owner Info password.

Run it on YOUR computer (the password is typed hidden and is never written anywhere):

    python3 tool/make_owner_gate.py

The generated Dart file holds only a salted PBKDF2-SHA256 hash of the password, scrambled and
checksummed. The password itself is not in the code, so nobody can read it from the source or
the APK. Anybody can still try to GUESS a weak password, so use a long one (12+ characters,
a few unrelated words is best). Run it again any time to change the password.
"""
import base64, getpass, hashlib, os, random, sys

A, B, C = "zeb.g1:Kp3", "-wnx/e7Q", "#t9bR5"
ITERATIONS = 150000
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "lib", "features", "owner_info", "owner_gate_data.dart")


def build(password, iterations=ITERATIONS, salt=None):
    salt = salt if salt is not None else os.urandom(16)
    h = hashlib.pbkdf2_hmac("sha256", password.encode("utf-8"), salt, iterations, 32)
    body = iterations.to_bytes(4, "big") + salt + h
    raw = body + hashlib.sha256(body).digest()[:8]
    key = hashlib.sha256((A + B + C).encode()).digest()
    enc = bytes(b ^ key[i % 32] ^ ((i * 31 + 7) & 0xFF) for i, b in enumerate(raw))
    b64 = base64.b64encode(enc).decode()
    chunks = [b64[i:i + 16] for i in range(0, len(b64), 16)]
    order = list(range(len(chunks)))
    random.Random(len(b64) + 1).shuffle(order)
    stored = [None] * len(chunks)
    for pos, idx in enumerate(order):
        stored[pos] = chunks[idx]
    inv = [0] * len(order)
    for pos, idx in enumerate(order):
        inv[idx] = pos
    return stored, inv


def decode(stored, inv):
    """Mirror of OwnerGateData.decode in Dart (used for the self-check and the Dart test)."""
    b64 = "".join(stored[i] for i in inv)
    data = base64.b64decode(b64)
    key = hashlib.sha256((A + B + C).encode()).digest()
    out = bytes(b ^ key[i % 32] ^ ((i * 31 + 7) & 0xFF) for i, b in enumerate(data))
    body, check = out[:52], out[52:]
    assert hashlib.sha256(body).digest()[:8] == check, "checksum"
    return int.from_bytes(body[:4], "big"), body[4:20], body[20:52]


def dart_list(items, quote):
    return "<%s>[\n%s  ]" % ("String" if quote else "int", "".join("    %s,\n" % (("'%s'" % x) if quote else x) for x in items))


def main():
    pw = getpass.getpass("Owner Info password (hidden): ")
    if getpass.getpass("Again: ") != pw:
        sys.exit("The two passwords are different. Nothing written.")
    if len(pw) < 10:
        sys.exit("Too short. Use at least 10 characters (12+ is better). Nothing written.")
    stored, inv = build(pw)
    it, salt, h = decode(stored, inv)
    assert it == ITERATIONS and hashlib.pbkdf2_hmac("sha256", pw.encode(), salt, it, 32) == h
    src = open(OUT, encoding="utf-8").read()
    start = src.index("  static const List<String> _p")
    end = src.index("  /// The stored check")
    new = "  static const List<String> _p = %s;\n  static const List<int> _o = %s;\n\n" % (dart_list(stored, True), dart_list(inv, False))
    src = src[:start] + new + src[end:]
    src = src.replace("// NOT CONFIGURED YET: until the script is run, the Owner Info door stays shut for everybody.\n", "")
    open(OUT, "w", encoding="utf-8").write(src)
    print("Done. Written:", os.path.normpath(OUT))


if __name__ == "__main__":
    main()
