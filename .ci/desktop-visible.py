#!/usr/bin/python3
"""Is the Zellige desktop on screen in this QEMU framebuffer dump?

    .ci/desktop-visible.py /tmp/probe.ppm   -> exit 0 if yes

The test looks for the one thing only the running desktop can put there: the
accent line under the top bar and the purple logo mark, in the first rows of
the screen. A boot menu, a login prompt and a kernel panic all fail it.

This exists because waiting for a line on the serial console depends on the
guest being able to write to the right tty; reading the pixels depends on
nothing inside the guest at all.
"""
import sys

ACCENT = (168, 85, 247)


def load_ppm(path):
    with open(path, "rb") as fh:
        data = fh.read()
    if not data.startswith(b"P6"):
        raise SystemExit("not a binary PPM")
    fields = []
    i = 2
    while len(fields) < 3:
        while i < len(data) and data[i:i + 1].isspace():
            i += 1
        if data[i:i + 1] == b"#":
            while i < len(data) and data[i:i + 1] != b"\n":
                i += 1
            continue
        start = i
        while i < len(data) and not data[i:i + 1].isspace():
            i += 1
        fields.append(int(data[start:i]))
    i += 1
    width, height, _maxval = fields
    return width, height, data[i:]


def close_to(px, target, tol=40):
    return all(abs(px[k] - target[k]) <= tol for k in range(3))


def main():
    path = sys.argv[1]
    width, height, pixels = load_ppm(path)
    if width <= 0 or height <= 0:
        return 1
    band = min(40, height)
    hits = 0
    for y in range(band):
        row = y * width * 3
        for x in range(width):
            off = row + x * 3
            if off + 2 >= len(pixels):
                break
            if close_to((pixels[off], pixels[off + 1], pixels[off + 2]), ACCENT):
                hits += 1
                if hits >= 60:
                    print("desktop visible: %d accent pixels in the top %d rows" % (hits, band))
                    return 0
    print("no desktop yet: %d accent pixels in the top %d rows" % (hits, band))
    return 1


if __name__ == "__main__":
    sys.exit(main())
