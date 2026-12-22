#!/usr/bin/env python3
"""Generates a crisp, minimal Hisobly app icon (1024x1024 PNG) using pure stdlib + zlib."""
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


def write_png(path, width, height, rows):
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

    os.makedirs(os.path.dirname(path) or ".", exist_ok=True)
    with open(path, "wb") as f:
        f.write(png)


def render_icon(out: str, size: int):
    # Editorial Hisobly palette
    bg_top = (15, 76, 58)      # #0F4C3A deep heritage emerald
    bg_bot = (10, 54, 42)      # #0A362A darker base
    cream = (246, 244, 239)    # #F6F4EF warm ledger paper
    paper_shade = (231, 226, 215)
    ink_line = (15, 76, 58)
    gold = (217, 164, 65)      # #D9A441 warm brass bookmark
    terracotta = (184, 66, 43) # #B8422B subtle accent dot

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

            dist_glow = math.hypot(px - 0.25, py - 0.2)
            glow = max(0.0, 1.0 - dist_glow * 1.45) * 0.14
            col = blend(base, (72, 168, 134), glow)

            d_back = sdf_round_rect(px, py, 0.525, 0.485, 0.225, 0.27, 0.045)
            col = blend(col, (231, 226, 215), clamp(0.5 - d_back * size) * 0.24)

            d_shadow = sdf_round_rect(px, py, 0.50, 0.525, 0.228, 0.275, 0.048)
            col = blend(col, (4, 24, 18), clamp(0.5 - d_shadow * size * 0.22) * 0.32)

            d_book = sdf_round_rect(px, py, 0.495, 0.50, 0.225, 0.275, 0.048)
            col = blend(col, cream, clamp(0.5 - d_book * size))

            if d_book < 0:
                d_spine = sdf_round_rect(px, py, 0.32, 0.50, 0.055, 0.275, 0.015)
                col = blend(col, paper_shade, clamp(0.5 - d_spine * size))

                d_div = abs(px - 0.372) - 0.004
                col = blend(col, (206, 200, 188), clamp(0.5 - d_div * size))

                row_ys = [0.43, 0.515, 0.60, 0.675]
                row_ws = [0.11, 0.09, 0.11, 0.065]
                for ry, rw in zip(row_ys, row_ws):
                    cx = 0.43 + rw
                    d_line = sdf_round_rect(px, py, cx, ry, rw, 0.013, 0.013)
                    col = blend(col, ink_line, clamp(0.5 - d_line * size) * (0.85 if ry == 0.43 else 0.24))

                d_dot1 = math.hypot(px - 0.43, py - 0.515) - 0.015
                d_dot2 = math.hypot(px - 0.43, py - 0.60) - 0.015
                if d_dot1 < 0.005:
                    col = blend(col, ink_line, clamp(0.5 - d_dot1 * size) * 0.9)
                if d_dot2 < 0.005:
                    col = blend(col, terracotta, clamp(0.5 - d_dot2 * size) * 0.9)

            d_rib = sdf_round_rect(px, py, 0.625, 0.295, 0.032, 0.075, 0.008)
            if d_rib < 0.004:
                in_notch = py > 0.338 and abs(px - 0.625) < (py - 0.338) * 1.0
                if not in_notch:
                    col = blend(col, gold, clamp(0.5 - d_rib * size))

            i = x * 3
            row[i] = col[0]
            row[i + 1] = col[1]
            row[i + 2] = col[2]
        rows.append(row)

    write_png(out, size, size, rows)
    print(f"Generated {out} ({size}x{size})")


def main():
    if "--android" in sys.argv:
        render_icon("assets/icon/icon.png", 512)
        densities = {
            "mipmap-mdpi": 48,
            "mipmap-hdpi": 72,
            "mipmap-xhdpi": 96,
            "mipmap-xxhdpi": 144,
            "mipmap-xxxhdpi": 192,
        }
        for folder, sz in densities.items():
            render_icon(f"android/app/src/main/res/{folder}/ic_launcher.png", sz)
    else:
        out = sys.argv[1] if len(sys.argv) > 1 else "assets/icon/icon.png"
        render_icon(out, 512)


if __name__ == "__main__":
    main()
