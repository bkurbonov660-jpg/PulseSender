#!/usr/bin/env python3
"""Generates classic minimalist Hisobly app icons (Android PNGs + Windows ICO) using pure Python."""
import math
import os
import struct
import sys
import zlib


def clamp(v: float, lo: float = 0.0, hi: float = 1.0) -> float:
    return lo if v < lo else (hi if v > hi else v)


def blend(dst, src, alpha):
    a = clamp(alpha)
    return (
        int(dst[0] * (1.0 - a) + src[0] * a),
        int(dst[1] * (1.0 - a) + src[1] * a),
        int(dst[2] * (1.0 - a) + src[2] * a),
    )


def sdf_round_rect(px, py, cx, cy, hw, hh, r):
    dx = abs(px - cx) - (hw - r)
    dy = abs(py - cy) - (hh - r)
    return math.hypot(max(dx, 0.0), max(dy, 0.0)) + min(max(dx, dy), 0.0) - r


def make_png_bytes(width, height, rows):
    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    raw = bytearray()
    for row in rows:
        raw.append(0)
        raw.extend(row)

    png = bytearray(b"\x89PNG\r\n\x1a\n")
    png.extend(chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0)))
    png.extend(chunk(b"IDAT", zlib.compress(bytes(raw), level=6)))
    png.extend(chunk(b"IEND", b""))
    return bytes(png)


def render_png_bytes(size: int) -> bytes:
    # Eye-comfort deep forest-teal palette
    bg_top = (22, 90, 76)      # #165A4C deep forest-teal
    bg_bot = (15, 64, 54)      # #0F4036 darker calm base
    white = (255, 255, 255)
    spine = (239, 237, 231)
    ink = (22, 90, 76)
    green = (28, 122, 84)      # #1C7A54 calm botanical sage
    red = (181, 61, 52)        # #B53D34 restrained brick

    rows = []
    for y in range(size):
        row = bytearray(size * 3)
        t = y / float(max(1, size - 1))
        base = (
            int(bg_top[0] * (1.0 - t) + bg_bot[0] * t),
            int(bg_top[1] * (1.0 - t) + bg_bot[1] * t),
            int(bg_top[2] * (1.0 - t) + bg_bot[2] * t),
        )
        for x in range(size):
            px = x / float(size)
            py = y / float(size)

            dist_glow = math.hypot(px - 0.25, py - 0.18)
            glow = max(0.0, 1.0 - dist_glow * 1.5) * 0.12
            col = blend(base, (96, 145, 204), glow)

            d_shadow = sdf_round_rect(px, py, 0.50, 0.525, 0.225, 0.275, 0.045)
            col = blend(col, (8, 16, 30), clamp(0.5 - d_shadow * size * 0.22) * 0.35)

            d_book = sdf_round_rect(px, py, 0.50, 0.50, 0.225, 0.275, 0.045)
            col = blend(col, white, clamp(0.5 - d_book * size))

            if d_book < 0:
                d_spine = sdf_round_rect(px, py, 0.325, 0.50, 0.05, 0.275, 0.01)
                col = blend(col, spine, clamp(0.5 - d_spine * size))

                d_div = abs(px - 0.375) - 0.004
                col = blend(col, (205, 212, 222), clamp(0.5 - d_div * size))

                for ry, rw, dot_col, alpha in [
                    (0.39, 0.115, None, 0.85),
                    (0.49, 0.095, green, 0.24),
                    (0.585, 0.11, red, 0.24),
                    (0.675, 0.075, None, 0.18),
                ]:
                    cx = 0.435 + rw
                    d_line = sdf_round_rect(px, py, cx, ry, rw, 0.014, 0.014)
                    col = blend(col, ink, clamp(0.5 - d_line * size) * alpha)
                    if dot_col is not None:
                        d_dot = math.hypot(px - 0.435, py - ry) - 0.016
                        if d_dot < 0.005:
                            col = blend(col, dot_col, clamp(0.5 - d_dot * size) * 0.95)

            i = x * 3
            row[i] = col[0]
            row[i + 1] = col[1]
            row[i + 2] = col[2]
        rows.append(row)

    return make_png_bytes(size, size, rows)


def write_file(path: str, data: bytes):
    os.makedirs(os.path.dirname(path) or ".", exist_ok=True)
    with open(path, "wb") as f:
        f.write(data)
    print(f"Generated {path} ({len(data)} bytes)")


def write_ico(path: str, sizes=(16, 32, 48, 64, 256)):
    entries = []
    images = []
    offset = 6 + 16 * len(sizes)
    for sz in sizes:
        png = render_png_bytes(sz)
        w = 0 if sz >= 256 else sz
        h = 0 if sz >= 256 else sz
        entries.append(struct.pack("<BBBBHHII", w, h, 0, 0, 1, 32, len(png), offset))
        images.append(png)
        offset += len(png)
    header = struct.pack("<HHH", 0, 1, len(sizes))
    write_file(path, header + b"".join(entries) + b"".join(images))


def main():
    if "--all" in sys.argv:
        write_file("assets/icon/icon.png", render_png_bytes(512))
        for folder, sz in [
            ("mipmap-mdpi", 48),
            ("mipmap-hdpi", 72),
            ("mipmap-xhdpi", 96),
            ("mipmap-xxhdpi", 144),
            ("mipmap-xxxhdpi", 192),
        ]:
            write_file(f"android/app/src/main/res/{folder}/ic_launcher.png", render_png_bytes(sz))
        write_ico("windows/runner/resources/app_icon.ico")
    else:
        out = sys.argv[1] if len(sys.argv) > 1 else "assets/icon/icon.png"
        write_file(out, render_png_bytes(512))


if __name__ == "__main__":
    main()
