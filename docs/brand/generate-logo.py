#!/usr/bin/env python3
"""Draws the Screen Control logo assets from one geometry definition.

Run from this directory: python3 generate-logo.py
Writes screen-control-icon.svg and screen-control-logo.svg.
"""

import math
import pathlib

OUT = pathlib.Path(__file__).parent
CHARCOAL = "#22201C"
TILE_FILL = "#262420"
TILE_BORDER = "#3D3932"
BEIGE = "#E9DFC6"
BEIGE_SHADE = "#CFC3A6"
PHOSPHOR = "#7CFFB2"
PHOSPHOR_DEEP = "#12B463"
GLASS = "#14140F"
GLASS_LIT = "#1E241C"
AMBER = "#FFB000"

TILE = (100, 100, 824, 824)
TILE_RADIUS = 185.4
ICON_MARK_SCALE = 0.74
BEZEL = (112, 162, 800, 620)
SCREEN = (196, 250, 632, 424)
SUN = (354, 462, 74)

PIXEL_FONT = {
    "S": ["01110", "10000", "10000", "01110", "00001", "00001", "01110"],
    "C": ["01110", "10001", "10000", "10000", "10000", "10001", "01110"],
    "R": ["11110", "10001", "10001", "11110", "10100", "10010", "10001"],
    "E": ["11111", "10000", "10000", "11110", "10000", "10000", "11111"],
    "N": ["10001", "11001", "10101", "10011", "10001", "10001", "10001"],
    "O": ["01110", "10001", "10001", "10001", "10001", "10001", "01110"],
    "T": ["11111", "00100", "00100", "00100", "00100", "00100", "00100"],
    "L": ["10000", "10000", "10000", "10000", "10000", "10000", "11111"],
}


def fmt(value):
    return f"{value:.2f}".rstrip("0").rstrip(".")


def rect(x, y, width, height, radius=0, fill="none", stroke=None, stroke_width=0, opacity=None):
    parts = [f'<rect x="{fmt(x)}" y="{fmt(y)}" width="{fmt(width)}" height="{fmt(height)}"']
    if radius:
        parts.append(f'rx="{fmt(radius)}"')
    parts.append(f'fill="{fill}"')
    if stroke:
        parts.append(f'stroke="{stroke}" stroke-width="{fmt(stroke_width)}"')
    if opacity is not None:
        parts.append(f'opacity="{opacity}"')
    return " ".join(parts) + "/>"


def circle(cx, cy, r, fill="none", stroke=None, stroke_width=0, opacity=None):
    parts = [f'<circle cx="{fmt(cx)}" cy="{fmt(cy)}" r="{fmt(r)}"', f'fill="{fill}"']
    if stroke:
        parts.append(f'stroke="{stroke}" stroke-width="{fmt(stroke_width)}" stroke-linecap="round"')
    if opacity is not None:
        parts.append(f'opacity="{opacity}"')
    return " ".join(parts) + "/>"


def screen_glow(scale=1.0, tx=0.0, ty=0.0):
    x, y, width, height = SCREEN
    return (
        f'<clipPath id="screen"><rect x="{fmt(tx + x * scale)}" y="{fmt(ty + y * scale)}" '
        f'width="{fmt(width * scale)}" height="{fmt(height * scale)}" rx="{fmt(26 * scale)}"/></clipPath>'
    )


def sun_spokes(cx, cy, r, scale):
    inner = (r + 26) * scale
    outer = (r + 60) * scale
    cap = 8 * scale
    parts = []
    for angle in range(0, 360, 45):
        radians = math.radians(angle)
        ux, uy = math.sin(radians), -math.cos(radians)
        px, py = math.cos(radians) * cap, math.sin(radians) * cap
        x1, y1 = cx + inner * ux, cy + inner * uy
        x2, y2 = cx + outer * ux, cy + outer * uy
        points = " ".join(
            f"{fmt(x)},{fmt(y)}"
            for x, y in (
                (x1 + px, y1 + py),
                (x2 + px, y2 + py),
                (x2 - px, y2 - py),
                (x1 - px, y1 - py),
            )
        )
        parts.append(f'<polygon points="{points}" fill="#F2FFF6"/>')
        parts.append(circle(x1, y1, cap, fill="#F2FFF6"))
        parts.append(circle(x2, y2, cap, fill="#F2FFF6"))
    return "".join(parts)


def lit_half(scale=1.0, tx=0.0, ty=0.0):
    x, y, width, height = SCREEN
    sx, sy = tx + x * scale, ty + y * scale
    sw, sh = width * scale, height * scale
    half_w = sw / 2
    cx, cy, r = SUN
    scx, scy, sr = tx + cx * scale, ty + cy * scale, r * scale
    lines = "".join(
        rect(sx, sy + offset * scale, half_w, 4 * scale, fill=CHARCOAL, opacity=0.12)
        for offset in range(10, height - 4, 12)
    )
    spokes = sun_spokes(scx, scy, r, scale)
    return f"""<g clip-path="url(#screen)">
      {rect(sx, sy, half_w, sh, fill=PHOSPHOR)}
      {rect(sx, sy + sh * 0.66, half_w, sh * 0.34, fill=PHOSPHOR_DEEP, opacity=0.45)}
      {lines}
      {spokes}
      {circle(scx, scy, sr, fill="#F2FFF6")}
      {circle(scx, scy, sr, fill=GLASS, opacity=0.06)}
      {rect(sx + half_w, sy, half_w, sh, fill=GLASS_LIT)}
      {rect(sx + half_w - 6 * scale, sy, 12 * scale, sh, fill=CHARCOAL)}
    </g>"""


def monitor_mark(scale=1.0, tx=0.0, ty=0.0):
    bx, by, bw, bh = BEZEL
    sx, sy, sw, sh = SCREEN
    return f"""<g>
    {rect(tx + bx * scale, ty + by * scale, bw * scale, bh * scale,
          radius=74 * scale, fill=BEIGE, stroke=CHARCOAL, stroke_width=26 * scale)}
    {rect(tx + (bx + 26) * scale, ty + (by + 26) * scale, (bw - 52) * scale, 34 * scale,
          radius=17 * scale, fill=BEIGE_SHADE)}
    {rect(tx + sx * scale, ty + sy * scale, sw * scale, sh * scale,
          radius=26 * scale, fill=GLASS, stroke=CHARCOAL, stroke_width=22 * scale)}
    {lit_half(scale, tx, ty)}
    {circle(tx + (bx + bw - 58) * scale, ty + (by + bh - 46) * scale, 13 * scale, fill=AMBER)}
    {circle(tx + (bx + bw - 58) * scale, ty + (by + bh - 46) * scale, 26 * scale, fill=AMBER, opacity=0.22)}
    {rect(tx + (bx + bw / 2 - 62) * scale, ty + (by + bh) * scale, 124 * scale, 52 * scale,
          fill=BEIGE, stroke=CHARCOAL, stroke_width=22 * scale)}
    {rect(tx + (bx + bw / 2 - 148) * scale, ty + (by + bh + 44) * scale, 296 * scale, 36 * scale,
          radius=18 * scale, fill=BEIGE, stroke=CHARCOAL, stroke_width=22 * scale)}
  </g>"""


def wordmark(text, pixel, x, y, fill):
    columns = len(text) * 6 - 1
    body = []
    cursor = 0
    for character in text:
        glyph = PIXEL_FONT.get(character.upper())
        if glyph:
            for row, line in enumerate(glyph):
                for column, cell in enumerate(line):
                    if cell == "1":
                        body.append(
                            rect(x + (cursor + column) * pixel, y + row * pixel,
                                 pixel, pixel, fill=fill)
                        )
        cursor += 6
    return f'<g>{"".join(body)}</g>', columns * pixel


def squircle_tile():
    x, y, width, height = TILE
    inset = 8
    ring = 4
    inner = inset + ring
    return f"""<g>
    {rect(x, y, width, height, radius=TILE_RADIUS, fill=TILE_FILL)}
    {rect(x + inset, y + inset, width - inset * 2, height - inset * 2,
          radius=TILE_RADIUS - inset, fill=TILE_BORDER)}
    {rect(x + inner, y + inner, width - inner * 2, height - inner * 2,
          radius=TILE_RADIUS - inner, fill=TILE_FILL)}
  </g>"""


def icon_svg():
    offset = 512 * (1 - ICON_MARK_SCALE)
    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" width="1024" height="1024">
  <defs>{screen_glow(ICON_MARK_SCALE, offset, offset)}</defs>
  {squircle_tile()}
  {monitor_mark(ICON_MARK_SCALE, offset, offset)}
</svg>
"""


def logo_svg():
    pixel = 20
    mark_scale = 0.42
    mark_width = 1024 * mark_scale
    mark_height = 1024 * mark_scale
    width = int(mark_width) + 90 + (len("SCREEN CONTROL") * 6 - 1) * pixel
    height = 560
    mark_y = height / 2 - mark_height / 2
    word_y = height / 2 - (7 * pixel) / 2
    word, _ = wordmark("SCREEN CONTROL", pixel, mark_width + 70, word_y, CHARCOAL)
    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {width} {height}" width="{width}" height="{height}">
  <defs>{screen_glow(mark_scale, 20, mark_y)}</defs>
  {monitor_mark(mark_scale, 20, mark_y)}
  {word}
</svg>
"""


(OUT / "screen-control-icon.svg").write_text(icon_svg())
(OUT / "screen-control-logo.svg").write_text(logo_svg())
print("wrote screen-control-icon.svg and screen-control-logo.svg")
