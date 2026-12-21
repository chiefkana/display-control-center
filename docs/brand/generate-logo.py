#!/usr/bin/env python3
"""Draws the Screen Control logo assets from one geometry definition.

Run from this directory: python3 generate-logo.py
Writes screen-control-icon.svg and screen-control-logo.svg.
"""

import pathlib

OUT = pathlib.Path(__file__).parent
CHARCOAL = "#22201C"
BEIGE = "#E9DFC6"
BEIGE_SHADE = "#CFC3A6"
PHOSPHOR = "#7CFFB2"
PHOSPHOR_DEEP = "#12B463"
GLASS = "#14140F"
GLASS_LIT = "#1E241C"
AMBER = "#FFB000"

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


def rect(x, y, width, height, radius=0, fill="none", stroke=None, stroke_width=0, opacity=None):
    parts = [f'<rect x="{x}" y="{y}" width="{width}" height="{height}"']
    if radius:
        parts.append(f'rx="{radius}"')
    parts.append(f'fill="{fill}"')
    if stroke:
        parts.append(f'stroke="{stroke}" stroke-width="{stroke_width}"')
    if opacity is not None:
        parts.append(f'opacity="{opacity}"')
    return " ".join(parts) + "/>"


def circle(cx, cy, r, fill="none", stroke=None, stroke_width=0, opacity=None):
    parts = [f'<circle cx="{cx}" cy="{cy}" r="{r}"', f'fill="{fill}"']
    if stroke:
        parts.append(f'stroke="{stroke}" stroke-width="{stroke_width}" stroke-linecap="round"')
    if opacity is not None:
        parts.append(f'opacity="{opacity}"')
    return " ".join(parts) + "/>"


def screen_glow():
    x, y, width, height = SCREEN
    return f"""<clipPath id="screen"><rect x="{x}" y="{y}" width="{width}" height="{height}" rx="26"/></clipPath>"""


def lit_half():
    x, y, width, height = SCREEN
    cx, cy, r = SUN
    half = x + width / 2
    lines = "".join(
        rect(x, y + offset, half - x, 4, fill=CHARCOAL, opacity=0.12)
        for offset in range(10, height - 4, 12)
    )
    spokes = "".join(
        f'<line x1="{cx}" y1="{cy - r - 26}" x2="{cx}" y2="{cy - r - 60}" stroke="#F2FFF6" '
        f'stroke-width="16" stroke-linecap="round" transform="rotate({angle} {cx} {cy})"/>'
        for angle in range(0, 360, 45)
    )
    return f"""<g clip-path="url(#screen)">
      {rect(x, y, width / 2, height, fill=PHOSPHOR)}
      {rect(x, y + height * 0.66, width / 2, height * 0.34, fill=PHOSPHOR_DEEP, opacity=0.45)}
      {lines}
      {spokes}
      {circle(cx, cy, r, fill="#F2FFF6")}
      {circle(cx, cy, r, fill=GLASS, opacity=0.06)}
      {rect(x + width / 2, y, width / 2, height, fill=GLASS_LIT)}
      {rect(x + width / 2 - 6, y, 12, height, fill=CHARCOAL)}
    </g>"""


def monitor_mark():
    bx, by, bw, bh = BEZEL
    return f"""<g>
    {rect(bx, by, bw, bh, radius=74, fill=BEIGE, stroke=CHARCOAL, stroke_width=26)}
    {rect(bx + 26, by + 26, bw - 52, 34, radius=17, fill=BEIGE_SHADE)}
    {rect(*SCREEN, radius=26, fill=GLASS, stroke=CHARCOAL, stroke_width=22)}
    {lit_half()}
    {circle(bx + bw - 58, by + bh - 46, 13, fill=AMBER)}
    {circle(bx + bw - 58, by + bh - 46, 26, fill=AMBER, opacity=0.22)}
    {rect(bx + bw / 2 - 62, by + bh, 124, 52, fill=BEIGE, stroke=CHARCOAL, stroke_width=22)}
    {rect(bx + bw / 2 - 148, by + bh + 44, 296, 36, radius=18, fill=BEIGE, stroke=CHARCOAL, stroke_width=22)}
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


def icon_svg():
    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" width="1024" height="1024">
  <defs>{screen_glow()}</defs>
  {monitor_mark()}
</svg>
"""


def logo_svg():
    pixel = 20
    mark_scale = 0.42
    mark_width = 1024 * mark_scale
    mark_height = 1024 * mark_scale
    word, word_width = wordmark("SCREEN CONTROL", pixel, 0, 0, CHARCOAL)
    width = int(mark_width) + 90 + word_width
    height = 560
    word_y = height / 2 - (7 * pixel) / 2
    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {width} {height}" width="{width}" height="{height}">
  <defs>{screen_glow()}</defs>
  <g transform="translate(20 {height / 2 - mark_height / 2}) scale({mark_scale})">
    {monitor_mark()}
  </g>
  <g transform="translate({mark_width + 70} {word_y})">
    {word}
  </g>
</svg>
"""


(OUT / "screen-control-icon.svg").write_text(icon_svg())
(OUT / "screen-control-logo.svg").write_text(logo_svg())
print("wrote screen-control-icon.svg and screen-control-logo.svg")
