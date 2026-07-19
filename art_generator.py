#!/usr/bin/env python3
"""Generate placeholder pixel-art PNG sprites for a Godot 4 survivors-like demo.

Uses only stdlib -- no Pillow required.
Each sprite is a simple colored shape (16x16 or 8x8 RGBA).
"""
import struct, zlib, os, pathlib


def make_chunk(chunk_type: bytes, data: bytes) -> bytes:
    chunk = chunk_type + data
    crc = struct.pack(">I", zlib.crc32(chunk) & 0xFFFFFFFF)
    return struct.pack(">I", len(data)) + chunk + crc


def create_png(width: int, height: int, pixels: list, filename: str) -> None:
    """Write a PNG file. `pixels` is a flat list of (R,G,B,A) tuples,
    row-major from top-left."""
    signature = b"\x89PNG\r\n\x1a\n"

    # IHDR: width, height, bit_depth=8, color_type=6 (RGBA)
    ihdr = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)

    raw = b""
    for y in range(height):
        raw += b"\x00"  # filter byte None
        for x in range(width):
            r, g, b, a = pixels[y * width + x]
            raw += struct.pack("BBBB", r, g, b, a)

    compressed = zlib.compress(raw)

    with open(filename, "wb") as f:
        f.write(signature)
        f.write(make_chunk(b"IHDR", ihdr))
        f.write(make_chunk(b"IDAT", compressed))
        f.write(make_chunk(b"IEND", b""))


def solid_square(w: int, h: int, r: int, g: int, b: int, a: int = 255,
                 border: bool = True) -> list:
    """Return RGBA pixel list for a solid-colour rectangle with optional
    1-pixel darker border to make it look like a game sprite."""
    pixels = []
    for y in range(h):
        for x in range(w):
            if border and (x == 0 or y == 0 or x == w - 1 or y == h - 1):
                # darker border
                br = max(0, r - 60)
                bg = max(0, g - 60)
                bb = max(0, b - 60)
                pixels.append((br, bg, bb, a))
            else:
                pixels.append((r, g, b, a))
    return pixels


def exp_orb_pixels() -> list:
    """A small 8x8 yellow diamond-ish exp orb."""
    pixels = []
    c, yc = 0xDD, 0xCC
    shape = [
        [0,0,0,c,c,0,0,0],
        [0,0,c,yc,yc,c,0,0],
        [0,c,yc,yc,yc,yc,c,0],
        [c,yc,yc,yc,yc,yc,yc,c],
        [c,yc,yc,yc,yc,yc,yc,c],
        [0,c,yc,yc,yc,yc,c,0],
        [0,0,c,yc,yc,c,0,0],
        [0,0,0,c,c,0,0,0],
    ]
    for row in shape:
        for v in row:
            if v:
                pixels.append((v, v, 0, 255))
            else:
                pixels.append((0, 0, 0, 0))
    return pixels


def bullet_pixels() -> list:
    """Small 6x6 bright yellow bullet."""
    y, w = 0xFF, 0xEE
    shape = [
        [0,0,w,w,0,0],
        [0,w,y,y,w,0],
        [w,y,y,y,y,w],
        [w,y,y,y,y,w],
        [0,w,y,y,w,0],
        [0,0,w,w,0,0],
    ]
    pixels = []
    for row in shape:
        for v in row:
            if v:
                pixels.append((v, v, 0, 255))
            else:
                pixels.append((0, 0, 0, 0))
    return pixels


ASSETS = [
    ("player.png",      16, 16, solid_square(16, 16, 0x44, 0x88, 0xFF)),
    ("slime.png",       16, 16, solid_square(16, 16, 0x44, 0xBB, 0x44)),
    ("bat.png",         16, 16, solid_square(16, 16, 0xAA, 0x44, 0xFF)),
    ("spore.png",       16, 16, solid_square(16, 16, 0xDD, 0x88, 0x44)),
    ("beetle.png",      16, 16, solid_square(16, 16, 0x22, 0x66, 0x22)),
    ("elite.png",       16, 16, solid_square(16, 16, 0xFF, 0x44, 0x22)),
    ("boss.png",        20, 20, solid_square(20, 20, 0x88, 0x22, 0x22)),
    ("exp_orb.png",      8,  8, exp_orb_pixels()),
    ("item_heal.png",   14, 14, solid_square(14, 14, 0x00, 0xFF, 0x66)),
    ("item_magnet.png", 14, 14, solid_square(14, 14, 0x00, 0xBB, 0xDD)),
    ("item_fury.png",   14, 14, solid_square(14, 14, 0xFF, 0x22, 0x22)),
    ("item_bomb.png",   14, 14, solid_square(14, 14, 0xFF, 0x00, 0xFF)),
    ("bullet.png",       6,  6, bullet_pixels()),
]


def main() -> None:
    out = pathlib.Path("art")
    out.mkdir(exist_ok=True)
    for name, w, h, data in ASSETS:
        pixels = data() if callable(data) else data
        path = out / name
        create_png(w, h, pixels, str(path))
        print(f"  created  {path}")


if __name__ == "__main__":
    main()
