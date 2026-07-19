#!/usr/bin/env python3
"""Generate pixel-art SpriteSheets for all enemies in the Survivors-like demo.

Each sheet uses a consistent 16-frame grid (4 directions x 4 walk frames),
plus a special idle frame for stationary enemies (spore).

Grid layout per enemy:
  - Slime/Bat/Beetle: 4 cols x 4 rows (16 frames, each 32x32 px) -> 128x128 sheet
  - Spore: 4 cols x 1 row (4 idle frames, 32x32 px) -> 128x32 sheet
  - Boss: 4 cols x 4 rows (16 frames, each 48x48 px) -> 192x192 sheet

Uses only stdlib -- no Pillow required.
"""
import struct, zlib, os, pathlib


def make_chunk(chunk_type: bytes, data: bytes) -> bytes:
    chunk = chunk_type + data
    crc = struct.pack(">I", zlib.crc32(chunk) & 0xFFFFFFFF)
    return struct.pack(">I", len(data)) + chunk + crc


def create_png(width: int, height: int, pixels: list, filename: str) -> None:
    signature = b"\x89PNG\r\n\x1a\n"
    ihdr = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    raw = b""
    for y in range(height):
        raw += b"\x00"
        for x in range(width):
            r, g, b, a = pixels[y * width + x]
            raw += struct.pack("BBBB", r, g, b, a)
    compressed = zlib.compress(raw)
    with open(filename, "wb") as f:
        f.write(signature)
        f.write(make_chunk(b"IHDR", ihdr))
        f.write(make_chunk(b"IDAT", compressed))
        f.write(make_chunk(b"IEND", b""))


# ---------------------------------------------------------------------------
# Helper: draw a filled rectangle on a pixel canvas
# ---------------------------------------------------------------------------
def rect(pixels, w, x0, y0, rw, rh, color):
    for y in range(max(0, y0), min(y0 + rh, w)):
        for x in range(max(0, x0), min(x0 + rw, w)):
            if y < len(pixels):
                if x < len(pixels[y]):
                    pixels[y][x] = color


# ---------------------------------------------------------------------------
# Sprite drawing primitives
# ---------------------------------------------------------------------------
def _c(r, g, b, a=255):
    """Shortcut for RGBA color tuple."""
    return (r, g, b, a)


def _draw_pixel_row(canvas, y, x_start, x_end, color):
    for x in range(x_start, x_end):
        if 0 <= y < len(canvas) and 0 <= x < len(canvas[y]):
            canvas[y][x] = color


def _draw_rect(canvas, x0, y0, w, h, color):
    for dy in range(h):
        for dx in range(w):
            px, py = x0 + dx, y0 + dy
            if 0 <= py < len(canvas) and 0 <= px < len(canvas[py]):
                canvas[py][px] = color


def _draw_circle(canvas, cx, cy, rx, ry, color):
    for dy in range(-ry - 1, ry + 2):
        for dx in range(-rx - 1, rx + 2):
            if (dx * dx) / (rx * rx) + (dy * dy) / (ry * ry) <= 1.0:
                px, py = cx + dx, cy + dy
                if 0 <= py < len(canvas) and 0 <= px < len(canvas[py]):
                    canvas[py][px] = color


def _draw_oval(canvas, cx, cy, rx, ry, color):
    for dy in range(-ry - 1, ry + 2):
        for dx in range(-rx - 1, rx + 2):
            if ((dx * dx) / (rx * rx) + (dy * dy) / (ry * ry)) <= 1.0:
                px, py = cx + dx, cy + dy
                if 0 <= py < len(canvas) and 0 <= px < len(canvas[py]):
                    canvas[py][px] = color


def _draw_eye(canvas, ex, ey, dir_x, dir_y, eye_color=(255, 255, 255, 255), pupil_color=(20, 20, 20, 255)):
    _draw_rect(canvas, ex - 2, ey - 2, 4, 4, eye_color)
    _draw_rect(canvas, ex - 1 + dir_x, ey - 1 + dir_y, 2, 2, pupil_color)


# ---------------------------------------------------------------------------
# SLIME - green blob, bounces slightly
# ---------------------------------------------------------------------------
def _slime_frame(frame_idx):
    """Generate a 32x32 slime frame. frame_idx 0-3 = walk cycle."""
    canvas = [[(0, 0, 0, 0)] * 32 for _ in range(32)]
    bounce = [0, 1, 0, -1][frame_idx]
    squash = [1.0, 0.9, 1.0, 0.9][frame_idx]

    cx, cy = 16, 18 + bounce

    # Body (green oval)
    body_color = _c(50, 180, 50)
    border_color = _c(30, 120, 30)
    highlight = _c(100, 220, 100)

    for dy in range(-10, 11):
        rx = int(10 * (1.0 - (dy * dy) / 121.0))
        if rx < 0:
            continue
        for dx in range(-rx, rx + 1):
            px, py = cx + dx, cy + dy
            if 0 <= py < 32 and 0 <= px < 32:
                dist_from_center = abs(dx) / max(1, rx)
                if dist_from_center > 0.7:
                    canvas[py][px] = border_color
                elif dist_from_center > 0.4:
                    canvas[py][px] = body_color
                else:
                    canvas[py][px] = highlight

    # Eyes
    _draw_eye(canvas, 12, cy - 4, -1, 0)
    _draw_eye(canvas, 20, cy - 4, -1, 0)

    return canvas


def slime_sheet():
    frames = []
    for row in range(4):
        for col in range(4):
            idx = col  # 4 walk frames repeated across rows
            frames.append(_slime_frame(idx))
    return frames, 4, 4


# ---------------------------------------------------------------------------
# BAT - purple winged creature, flapping
# ---------------------------------------------------------------------------
def _bat_frame(frame_idx):
    canvas = [[(0, 0, 0, 0)] * 32 for _ in range(32)]
    wing_angle = [0.3, 0.8, 0.3, -0.8][frame_idx]

    body_color = _c(140, 60, 180)
    dark_color = _c(100, 30, 140)
    wing_color = _c(160, 80, 200)
    wing_border = _c(120, 50, 160)
    eye_color = (255, 50, 50, 255)

    # Body
    _draw_oval(canvas, 16, 18, 4, 6, body_color)
    _draw_oval(canvas, 16, 18, 3, 5, dark_color)

    # Head
    _draw_oval(canvas, 16, 12, 4, 3, body_color)

    # Wings
    for side in [-1, 1]:
        wx = 16 + side * 4
        wy = 16
        for dy in range(-6, 7):
            wx_span = int(6 + wing_angle * 4)
            for dx in range(-wx_span, 0 if side < 0 else wx_span + 1):
                px = wx + side * (1 + abs(dx))
                py = wy + dy
                if 0 <= py < 32 and 0 <= px < 32:
                    if abs(dx) == wx_span or dy in (-6, 6):
                        canvas[py][px] = wing_border
                    else:
                        canvas[py][px] = wing_color

    # Eyes (red glowing)
    _draw_rect(canvas, 14, 11, 2, 2, eye_color)
    _draw_rect(canvas, 17, 11, 2, 2, eye_color)

    # Fangs
    _draw_rect(canvas, 15, 14, 1, 2, (255, 255, 255, 255))
    _draw_rect(canvas, 17, 14, 1, 2, (255, 255, 255, 255))

    return canvas


def bat_sheet():
    frames = []
    for row in range(4):
        for col in range(4):
            frames.append(_bat_frame(col))
    return frames, 4, 4


# ---------------------------------------------------------------------------
# SPORE - stationary, pulsing green blob with tentacles
# ---------------------------------------------------------------------------
def _spore_frame(frame_idx):
    canvas = [[(0, 0, 0, 0)] * 32 for _ in range(32)]
    pulse = [0, 1, 0, -1][frame_idx]

    outer_color = _c(200, 130, 50)
    inner_color = _c(240, 160, 60)
    tentacle_color = _c(180, 100, 30)
    eye_color = (255, 255, 255, 255)
    pupil_color = _c(30, 30, 30)

    cx, cy = 16, 16 + pulse

    # Main body
    _draw_oval(canvas, cx, cy, 8, 7, outer_color)
    _draw_oval(canvas, cx, cy, 6, 5, inner_color)

    # Tentacles (bottom)
    for tx in range(-3, 4):
        t_len = 3 + (tx % 2)
        for ty in range(0, t_len):
            px, py = cx + tx, cy + 5 + ty
            if 0 <= py < 32 and 0 <= px < 32:
                if ty == t_len - 1:
                    canvas[py][px] = inner_color
                else:
                    canvas[py][px] = tentacle_color

    # Eyes
    _draw_rect(canvas, cx - 4, cy - 3, 3, 3, eye_color)
    _draw_rect(canvas, cx + 2, cy - 3, 3, 3, eye_color)
    _draw_rect(canvas, cx - 3, cy - 2, 1, 2, pupil_color)
    _draw_rect(canvas, cx + 3, cy - 2, 1, 2, pupil_color)

    return canvas


def spore_sheet():
    frames = []
    for row in range(1):  # Only 1 row for stationary enemy
        for col in range(4):
            frames.append(_spore_frame(col))
    return frames, 1, 4


# ---------------------------------------------------------------------------
# BEETLE - armored green bug with mandibles
# ---------------------------------------------------------------------------
def _beetle_frame(frame_idx):
    canvas = [[(0, 0, 0, 0)] * 32 for _ in range(32)]
    leg_offset = [0, 2, 0, -2][frame_idx]

    shell_color = _c(30, 80, 30)
    shell_highlight = _c(50, 120, 50)
    shell_border = _c(20, 50, 20)
    mandible_color = _c(180, 160, 40)
    eye_color = _c(255, 60, 60)
    leg_color = _c(25, 60, 25)

    cx, cy = 16, 16

    # Shell (oval body)
    _draw_oval(canvas, cx, cy, 7, 9, shell_color)
    _draw_oval(canvas, cx, cy, 5, 7, shell_highlight)

    # Shell line
    _draw_rect(canvas, cx - 1, cy - 8, 2, 16, shell_border)

    # Legs (6 legs, 3 per side)
    for side in [-1, 1]:
        for ly in range(-6, 7, 4):
            lx = side * 7
            l_off = leg_offset if ly % 4 == 0 else -leg_offset
            _draw_rect(canvas, cx + lx + l_off, cy + ly, 3, 2, leg_color)

    # Mandibles
    _draw_rect(canvas, cx - 3, cy - 10, 2, 3, mandible_color)
    _draw_rect(canvas, cx + 2, cy - 10, 2, 3, mandible_color)

    # Eyes
    _draw_rect(canvas, cx - 3, cy - 6, 2, 2, eye_color)
    _draw_rect(canvas, cx + 2, cy - 6, 2, 2, eye_color)

    return canvas


def beetle_sheet():
    frames = []
    for row in range(4):
        for col in range(4):
            frames.append(_beetle_frame(col))
    return frames, 4, 4


# ---------------------------------------------------------------------------
# BOSS (Molten Guardian) - large fiery guardian
# ---------------------------------------------------------------------------
def _boss_frame(frame_idx):
    canvas = [[(0, 0, 0, 0)] * 48 for _ in range(48)]
    sway = [0, 1, 0, -1][frame_idx]

    armor_color = _c(120, 40, 30)
    armor_dark = _c(80, 20, 15)
    armor_light = _c(160, 60, 40)
    fire_color = (255, 120, 20, 255)
    fire_core = (255, 200, 50, 255)
    eye_color = (255, 255, 100, 255)
    helmet_color = _c(100, 30, 20)

    cx, cy = 24, 24 + sway

    # Helmet
    _draw_oval(canvas, cx, cy - 8, 8, 6, helmet_color)
    _draw_oval(canvas, cx, cy - 8, 7, 5, armor_dark)

    # Horns
    _draw_rect(canvas, cx - 9, cy - 14, 2, 7, armor_light)
    _draw_rect(canvas, cx + 8, cy - 14, 2, 7, armor_light)
    _draw_rect(canvas, cx - 10, cy - 15, 2, 2, fire_color)
    _draw_rect(canvas, cx + 9, cy - 15, 2, 2, fire_color)

    # Eyes (glowing)
    _draw_rect(canvas, cx - 4, cy - 9, 3, 2, eye_color)
    _draw_rect(canvas, cx + 2, cy - 9, 3, 2, eye_color)

    # Body armor
    _draw_oval(canvas, cx, cy, 10, 12, armor_color)
    _draw_oval(canvas, cx, cy, 8, 10, armor_dark)
    _draw_oval(canvas, cx, cy, 5, 6, armor_light)

    # Fire core in chest
    flicker = [0, 1, 0, 1][frame_idx]
    core_r = 2 + flicker
    _draw_oval(canvas, cx, cy + 1, core_r, core_r, fire_core)
    _draw_oval(canvas, cx, cy + 1, core_r - 1, core_r - 1, fire_color)

    # Arms
    for side in [-1, 1]:
        _draw_rect(canvas, cx + side * 9, cy - 4, 3, 10, armor_color)
        _draw_rect(canvas, cx + side * 10, cy + 5, 2, 4, armor_dark)

    # Legs
    for side in [-1, 1]:
        _draw_rect(canvas, cx + side * 5, cy + 10, 3, 6, armor_dark)
        _draw_rect(canvas, cx + side * 4, cy + 15, 4, 2, armor_color)

    return canvas


def boss_sheet():
    frames = []
    for row in range(4):
        for col in range(4):
            frames.append(_boss_frame(col))
    return frames, 4, 4


# ---------------------------------------------------------------------------
# Tile Sheet builder
# ---------------------------------------------------------------------------
def build_sheet(frames, rows, cols, frame_w, frame_h):
    """Combine frames into a single PNG pixel array."""
    sheet_w = cols * frame_w
    sheet_h = rows * frame_h
    sheet = [[(0, 0, 0, 0)] * sheet_w for _ in range(sheet_h)]

    for idx, frame in enumerate(frames):
        col = idx % cols
        row = idx // cols
        for y in range(frame_h):
            for x in range(frame_w):
                if y < len(frame) and x < len(frame[y]):
                    sheet[row * frame_h + y][col * frame_w + x] = frame[y][x]

    return sheet, sheet_w, sheet_h


# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------
ENEMIES = [
    ("slime.png",     slime_sheet,  32, 4, 4),
    ("bat.png",       bat_sheet,    32, 4, 4),
    ("spore.png",     spore_sheet,  32, 1, 4),
    ("beetle.png",    beetle_sheet, 32, 4, 4),
    ("boss.png",      boss_sheet,   48, 4, 4),
]


def main():
    out = pathlib.Path("art")
    out.mkdir(exist_ok=True)

    for filename, factory, frame_w, rows, cols in ENEMIES:
        frames, sheet_rows, sheet_cols = factory()
        sheet, sw, sh = build_sheet(frames, sheet_rows, sheet_cols, frame_w, frame_h=frame_w)
        path = out / filename
        # Flatten 2D to 1D
        flat = []
        for row in sheet:
            for pixel in row:
                flat.append(pixel)
        create_png(sw, sh, flat, str(path))
        print(f"  created  {path}  ({sw}x{sh}, {sheet_rows * sheet_cols} frames)")


if __name__ == "__main__":
    main()
