#!/usr/bin/env python3
"""Draws the Display Control Center logo assets from one geometry definition."""

import pathlib

OUT = pathlib.Path(__file__).parent
CHARCOAL = "#22201C"
TILE_FILL = "#262420"
TILE_BORDER = "#3D3932"
BEIGE = "#E9DFC6"
BEIGE_SHADE = "#CFC3A6"
GLASS = "#140A1E"
SCANLINE = "#08030C"
NEON_GLOW = "#6B21A8"
NEON_BLOOM = "#7E22CE"
NEON_PURPLE = "#BF40FF"
AMBER = "#FFB000"

TILE = (100, 100, 824, 824)
TILE_RADIUS = 185.4
ICON_MARK_SCALE = 0.74
BEZEL = (112, 162, 800, 620)
SCREEN = (196, 250, 632, 424)
WORDMARK_TEXT = "DISPLAY CONTROL CENTER"

PIXEL_FONT = {
    "A": ["01110", "10001", "10001", "11111", "10001", "10001", "10001"],
    "C": ["01110", "10001", "10000", "10000", "10000", "10001", "01110"],
    "D": ["11110", "10001", "10001", "10001", "10001", "10001", "11110"],
    "E": ["11111", "10000", "10000", "11110", "10000", "10000", "11111"],
    "I": ["11111", "00100", "00100", "00100", "00100", "00100", "11111"],
    "L": ["10000", "10000", "10000", "10000", "10000", "10000", "11111"],
    "N": ["10001", "11001", "10101", "10011", "10001", "10001", "10001"],
    "O": ["01110", "10001", "10001", "10001", "10001", "10001", "01110"],
    "P": ["11110", "10001", "10001", "11110", "10000", "10000", "10000"],
    "R": ["11110", "10001", "10001", "11110", "10100", "10010", "10001"],
    "S": ["01110", "10000", "10000", "01110", "00001", "00001", "01110"],
    "T": ["11111", "00100", "00100", "00100", "00100", "00100", "00100"],
    "Y": ["10001", "10001", "01010", "00100", "00100", "00100", "00100"],
}

# Exo 2 Black 900 Italic outlines for "DCC" in unscaled SCREEN coordinates.
DCC_COMMANDS = (
    ("M", 339.89, 358.79),
    ("Q", 372.45, 358.79, 392.8, 367.95),
    ("Q", 413.15, 377.11, 420.86, 400.08),
    ("Q", 428.56, 423.04, 422.75, 464.33),
    ("Q", 418.39, 494.27, 411.41, 514.04),
    ("Q", 404.43, 533.81, 392.8, 544.86),
    ("Q", 381.18, 555.9, 363.44, 560.55),
    ("Q", 345.71, 565.21, 320.12, 565.21),
    ("Q", 293.67, 565.21, 271.86, 564.33),
    ("Q", 250.06, 563.46, 230, 562.3),
    ("L", 259.94, 517.53),
    ("Q", 269.83, 518.69, 286.11, 519.13),
    ("Q", 302.39, 519.56, 319.25, 519.56),
    ("Q", 326.81, 519.56, 332.62, 517.24),
    ("Q", 338.44, 514.91, 342.95, 508.52),
    ("Q", 347.45, 502.12, 350.79, 490.35),
    ("Q", 354.14, 478.57, 356.46, 459.67),
    ("Q", 358.79, 442.81, 359.23, 432.06),
    ("Q", 359.66, 421.3, 357.77, 415.19),
    ("Q", 355.88, 409.09, 351.09, 406.76),
    ("Q", 346.29, 404.44, 337.86, 404.44),
    ("Q", 326.81, 404.44, 317.22, 404.44),
    ("Q", 307.62, 404.44, 299.05, 404.29),
    ("Q", 290.47, 404.15, 282.62, 404.15),
    ("L", 258.2, 361.7),
    ("Q", 269.54, 360.83, 282.62, 360.1),
    ("Q", 295.7, 359.38, 310.24, 359.08),
    ("Q", 324.78, 358.79, 339.89, 358.79),
    ("Z",),
    ("M", 321.29, 361.7),
    ("L", 293.09, 562.3),
    ("L", 230, 562.3),
    ("L", 258.2, 361.7),
    ("Z",),
    ("M", 549.79, 358.21),
    ("Q", 564.91, 358.21, 576.1, 359.08),
    ("Q", 587.3, 359.96, 596.75, 361.7),
    ("Q", 606.19, 363.45, 615.79, 366.35),
    ("L", 608.52, 412),
    ("Q", 598.05, 411.71, 588.9, 411.71),
    ("Q", 579.74, 411.71, 569.85, 411.56),
    ("Q", 559.97, 411.41, 546.6, 411.41),
    ("Q", 538.75, 411.41, 533.51, 413.16),
    ("Q", 528.28, 414.9, 524.65, 420.14),
    ("Q", 521.01, 425.37, 518.54, 435.98),
    ("Q", 516.07, 446.59, 513.74, 464.33),
    ("Q", 511.13, 484.09, 510.98, 494.56),
    ("Q", 510.84, 505.03, 515.2, 508.81),
    ("Q", 519.56, 512.59, 530.32, 512.59),
    ("Q", 552.12, 512.59, 566.36, 512),
    ("Q", 580.61, 511.42, 594.56, 510.26),
    ("L", 596.89, 556.48),
    ("Q", 580.9, 561.43, 565.2, 563.61),
    ("Q", 549.5, 565.79, 527.41, 565.79),
    ("Q", 493.98, 565.79, 474.64, 555.76),
    ("Q", 455.31, 545.73, 448.91, 522.47),
    ("Q", 442.52, 499.21, 448.04, 459.67),
    ("Q", 452.4, 429.44, 459.52, 409.67),
    ("Q", 466.65, 389.9, 478.13, 378.71),
    ("Q", 489.61, 367.52, 507.2, 362.86),
    ("Q", 524.79, 358.21, 549.79, 358.21),
    ("Z",),
    ("M", 728.01, 358.21),
    ("Q", 743.12, 358.21, 754.32, 359.08),
    ("Q", 765.51, 359.96, 774.96, 361.7),
    ("Q", 784.41, 363.45, 794, 366.35),
    ("L", 786.73, 412),
    ("Q", 776.27, 411.71, 767.11, 411.71),
    ("Q", 757.95, 411.71, 748.07, 411.56),
    ("Q", 738.18, 411.41, 724.81, 411.41),
    ("Q", 716.96, 411.41, 711.73, 413.16),
    ("Q", 706.49, 414.9, 702.86, 420.14),
    ("Q", 699.22, 425.37, 696.75, 435.98),
    ("Q", 694.28, 446.59, 691.96, 464.33),
    ("Q", 689.34, 484.09, 689.19, 494.56),
    ("Q", 689.05, 505.03, 693.41, 508.81),
    ("Q", 697.77, 512.59, 708.53, 512.59),
    ("Q", 730.33, 512.59, 744.58, 512),
    ("Q", 758.82, 511.42, 772.78, 510.26),
    ("L", 775.1, 556.48),
    ("Q", 759.11, 561.43, 743.41, 563.61),
    ("Q", 727.72, 565.79, 705.62, 565.79),
    ("Q", 672.19, 565.79, 652.85, 555.76),
    ("Q", 633.52, 545.73, 627.13, 522.47),
    ("Q", 620.73, 499.21, 626.25, 459.67),
    ("Q", 630.61, 429.44, 637.74, 409.67),
    ("Q", 644.86, 389.9, 656.34, 378.71),
    ("Q", 667.83, 367.52, 685.42, 362.86),
    ("Q", 703, 358.21, 728.01, 358.21),
    ("Z",),
)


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


def ellipse(cx, cy, rx, ry, fill="none", opacity=None):
    parts = [
        f'<ellipse cx="{fmt(cx)}" cy="{fmt(cy)}" rx="{fmt(rx)}" ry="{fmt(ry)}"',
        f'fill="{fill}"',
    ]
    if opacity is not None:
        parts.append(f'opacity="{opacity}"')
    return " ".join(parts) + "/>"


def path(d, fill, fill_rule="nonzero", opacity=None):
    parts = [f'<path d="{d}"', f'fill="{fill}"', f'fill-rule="{fill_rule}"']
    if opacity is not None:
        parts.append(f'opacity="{opacity}"')
    return " ".join(parts) + "/>"


def transform_path(commands, scale, tx, ty):
    parts = []
    for command in commands:
        op = command[0]
        if op == "Z":
            parts.append("Z")
            continue
        coords = []
        for index in range(1, len(command), 2):
            coords.append(fmt(tx + command[index] * scale))
            coords.append(fmt(ty + command[index + 1] * scale))
        parts.append(f"{op} {' '.join(coords)}")
    return " ".join(parts)


def screen_clip(scale=1.0, tx=0.0, ty=0.0):
    x, y, width, height = SCREEN
    return (
        f'<clipPath id="screen"><rect x="{fmt(tx + x * scale)}" y="{fmt(ty + y * scale)}" '
        f'width="{fmt(width * scale)}" height="{fmt(height * scale)}" rx="{fmt(26 * scale)}"/></clipPath>'
    )


def crt_screen(scale=1.0, tx=0.0, ty=0.0):
    x, y, width, height = SCREEN
    sx, sy = tx + x * scale, ty + y * scale
    sw, sh = width * scale, height * scale
    lines = "".join(
        rect(sx, sy + offset * scale, sw, 4 * scale, fill=SCANLINE, opacity=0.24)
        for offset in range(10, height - 4, 12)
    )
    bloom_d = transform_path(DCC_COMMANDS, scale, tx, ty + 5 * scale)
    letters_d = transform_path(DCC_COMMANDS, scale, tx, ty)
    return f"""<g clip-path="url(#screen)">
      {rect(sx, sy, sw, sh, fill=GLASS)}
      {ellipse(sx + sw / 2, sy + sh / 2, sw * 0.44, sh * 0.42, fill=NEON_GLOW, opacity=0.18)}
      {lines}
      {path(bloom_d, fill=NEON_BLOOM, opacity=0.45)}
      {path(letters_d, fill=NEON_PURPLE)}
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
    {crt_screen(scale, tx, ty)}
    {circle(tx + (bx + bw - 58) * scale, ty + (by + bh - 46) * scale, 13 * scale, fill=AMBER)}
    {circle(tx + (bx + bw - 58) * scale, ty + (by + bh - 46) * scale, 26 * scale, fill=AMBER, opacity=0.22)}
    {rect(tx + (bx + bw / 2 - 62) * scale, ty + (by + bh) * scale, 124 * scale, 52 * scale,
          fill=BEIGE, stroke=CHARCOAL, stroke_width=22 * scale)}
    {rect(tx + (bx + bw / 2 - 148) * scale, ty + (by + bh + 44) * scale, 296 * scale, 36 * scale,
          radius=18 * scale, fill=BEIGE, stroke=CHARCOAL, stroke_width=22 * scale)}
  </g>"""


def glyph_rects(glyph, pixel, origin_x, origin_y, fill):
    rects = []
    for row, line in enumerate(glyph):
        for column, cell in enumerate(line):
            if cell == "1":
                rects.append(rect(origin_x + column * pixel, origin_y + row * pixel, pixel, pixel, fill=fill))
    return rects


def wordmark(text, pixel, x, y, fill):
    columns = len(text) * 6 - 1
    body = []
    cursor = 0
    for character in text:
        glyph = PIXEL_FONT.get(character.upper())
        if glyph:
            body.extend(glyph_rects(glyph, pixel, x + cursor * pixel, y, fill))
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
  <defs>{screen_clip(ICON_MARK_SCALE, offset, offset)}</defs>
  {squircle_tile()}
  {monitor_mark(ICON_MARK_SCALE, offset, offset)}
</svg>
"""


def logo_svg():
    pixel = 20
    mark_scale = 0.42
    mark_width = 1024 * mark_scale
    mark_height = 1024 * mark_scale
    width = int(mark_width) + 90 + (len(WORDMARK_TEXT) * 6 - 1) * pixel
    height = 560
    mark_y = height / 2 - mark_height / 2
    word_y = height / 2 - (7 * pixel) / 2
    word, _ = wordmark(WORDMARK_TEXT, pixel, mark_width + 70, word_y, CHARCOAL)
    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {width} {height}" width="{width}" height="{height}">
  <defs>{screen_clip(mark_scale, 20, mark_y)}</defs>
  {monitor_mark(mark_scale, 20, mark_y)}
  {word}
</svg>
"""


(OUT / "screen-control-icon.svg").write_text(icon_svg())
(OUT / "screen-control-logo.svg").write_text(logo_svg())
print("wrote screen-control-icon.svg and screen-control-logo.svg")
