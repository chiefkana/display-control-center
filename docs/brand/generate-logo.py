#!/usr/bin/env python3
"""Draws the Display Control Center logo assets from one geometry definition."""

import math
import pathlib

OUT = pathlib.Path(__file__).parent
CHARCOAL = "#22201C"
BEIGE = "#E9DFC6"
BEIGE_SHADE = "#CFC3A6"
CASING = "#EAE0C8"
CASING_HIGHLIGHT = "#F5EEDB"
CASING_CHIN = "#DDD0B4"
CASING_SEAM = "#C5B799"
CASING_BEVEL = "#CFC2A5"
CASING_VENT = "#C2B496"
CASING_LED_RING = "#BFB193"
CASING_EJECT = "#B8AA8C"
BEZEL_OUTER = "#2A2622"
BEZEL_INNER = "#1B1816"
FLOPPY_SLOT = "#3D372F"
FLOPPY_RECESS = "#2D2822"
GLASS = "#140A1E"
SCANLINE = "#08030C"
NEON_GLOW = "#6B21A8"
NEON_BLOOM = "#7E22CE"
NEON_PURPLE = "#BF40FF"
AMBER = "#FFB000"

TILE = (100, 100, 824, 824)
TILE_RADIUS = 185.4
ICON_SCREEN = (192, 226, 640, 444)
ICON_SCREEN_RADIUS = 54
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


def clip_rect(clip_id, bounds, radius):
    x, y, width, height = bounds
    return (
        f'<clipPath id="{clip_id}"><rect x="{fmt(x)}" y="{fmt(y)}" '
        f'width="{fmt(width)}" height="{fmt(height)}" rx="{fmt(radius)}"/></clipPath>'
    )


def arc_cubic(cx, cy, r, start_angle, end_angle):
    alpha = (4.0 / 3.0) * math.tan((end_angle - start_angle) / 4.0)
    x0, y0 = cx + r * math.cos(start_angle), cy + r * math.sin(start_angle)
    x3, y3 = cx + r * math.cos(end_angle), cy + r * math.sin(end_angle)
    x1, y1 = x0 - alpha * r * math.sin(start_angle), y0 + alpha * r * math.cos(start_angle)
    x2, y2 = x3 + alpha * r * math.sin(end_angle), y3 - alpha * r * math.cos(end_angle)
    return f"C {fmt(x1)} {fmt(y1)} {fmt(x2)} {fmt(y2)} {fmt(x3)} {fmt(y3)}"


def rounded_x_span(bounds, radius, py):
    x, y, width, height = bounds
    if py < y + radius:
        dy = (y + radius) - py
        dx = math.sqrt(max(0.0, radius * radius - dy * dy))
        return x + radius - dx, x + width - radius + dx
    if py > y + height - radius:
        dy = py - (y + height - radius)
        dx = math.sqrt(max(0.0, radius * radius - dy * dy))
        return x + radius - dx, x + width - radius + dx
    return x, x + width


def rounded_band_path(bounds, radius, top, bottom):
    x, y, width, height = bounds
    left, right = x, x + width
    cy_top, cy_bot = y + radius, y + height - radius
    cx_left, cx_right = left + radius, right - radius

    tl, tr = rounded_x_span(bounds, radius, top)
    bl, _ = rounded_x_span(bounds, radius, bottom)
    parts = [f"M {fmt(tl)} {fmt(top)}", f"L {fmt(tr)} {fmt(top)}"]

    cur_y = top
    if cur_y < cy_top and bottom > cur_y:
        seg_end = min(bottom, cy_top)
        a = math.atan2(cur_y - cy_top, rounded_x_span(bounds, radius, cur_y)[1] - cx_right)
        b = math.atan2(seg_end - cy_top, rounded_x_span(bounds, radius, seg_end)[1] - cx_right)
        parts.append(arc_cubic(cx_right, cy_top, radius, a, b))
        cur_y = seg_end
    if cur_y < cy_bot and bottom > cur_y:
        seg_end = min(bottom, cy_bot)
        parts.append(f"L {fmt(right)} {fmt(seg_end)}")
        cur_y = seg_end
    if bottom > cur_y:
        a = math.atan2(cur_y - cy_bot, rounded_x_span(bounds, radius, cur_y)[1] - cx_right)
        b = math.atan2(bottom - cy_bot, rounded_x_span(bounds, radius, bottom)[1] - cx_right)
        parts.append(arc_cubic(cx_right, cy_bot, radius, a, b))

    parts.append(f"L {fmt(bl)} {fmt(bottom)}")

    cur_y = bottom
    if cur_y > cy_bot and top < cur_y:
        seg_end = max(top, cy_bot)
        a = math.atan2(cur_y - cy_bot, rounded_x_span(bounds, radius, cur_y)[0] - cx_left)
        b = math.atan2(seg_end - cy_bot, rounded_x_span(bounds, radius, seg_end)[0] - cx_left)
        parts.append(arc_cubic(cx_left, cy_bot, radius, a, b))
        cur_y = seg_end
    if cur_y > cy_top and top < cur_y:
        seg_end = max(top, cy_top)
        parts.append(f"L {fmt(left)} {fmt(seg_end)}")
        cur_y = seg_end
    if top < cur_y:
        a = math.atan2(cur_y - cy_top, rounded_x_span(bounds, radius, cur_y)[0] - cx_left)
        b = math.atan2(top - cy_top, rounded_x_span(bounds, radius, top)[0] - cx_left)
        parts.append(arc_cubic(cx_left, cy_top, radius, a, b))

    parts.append("Z")
    return " ".join(parts)


def icon_crt_screen():
    sx, sy, sw, sh = ICON_SCREEN
    lines = "".join(
        path(
            rounded_band_path(ICON_SCREEN, ICON_SCREEN_RADIUS, sy + offset, sy + offset + 4),
            fill=SCANLINE,
            opacity=0.24,
        )
        for offset in range(10, sh - 4, 12)
    )
    bloom_d = transform_path(DCC_COMMANDS, 1.0, 0.0, -8.0)
    letters_d = transform_path(DCC_COMMANDS, 1.0, 0.0, -14.0)
    return f"""<g clip-path="url(#icon-screen)">
      {rect(sx, sy, sw, sh, radius=ICON_SCREEN_RADIUS, fill=GLASS)}
      {rect(224, 254, 576, 388, radius=40, fill=NEON_GLOW, opacity=0.18)}
      {lines}
      {path(bloom_d, fill=NEON_BLOOM, opacity=0.45)}
      {path(letters_d, fill=NEON_PURPLE)}
    </g>"""


def icon_casing():
    tx, ty, tw, th = TILE
    vents = "".join(
        rect(vx, 148, 56, 14, radius=7, fill=CASING_VENT)
        for vx in (342, 412, 482, 552, 622)
    )
    return f"""<g clip-path="url(#squircle)">
    {rect(tx, ty, tw, th, radius=TILE_RADIUS, fill=CASING)}
    {path(rounded_band_path(TILE, TILE_RADIUS, 100, 154), fill=CASING_HIGHLIGHT)}
    {path(rounded_band_path(TILE, TILE_RADIUS, 738, 924), fill=CASING_CHIN)}
    {path(rounded_band_path(TILE, TILE_RADIUS, 736, 740), fill=CASING_SEAM)}
    {path(rounded_band_path(TILE, TILE_RADIUS, 898, 924), fill=CASING_BEVEL)}
    {vents}
    {rect(166, 200, 692, 496, radius=74, fill=BEZEL_OUTER)}
    {rect(180, 214, 664, 468, radius=62, fill=BEZEL_INNER)}
    {icon_crt_screen()}
    {rect(218, 796, 250, 22, radius=11, fill=FLOPPY_SLOT)}
    {rect(308, 790, 70, 34, radius=8, fill=FLOPPY_RECESS)}
    {rect(488, 799, 28, 16, radius=6, fill=CASING_EJECT)}
    {circle(768, 807, 22, fill=CASING_LED_RING)}
    {circle(768, 807, 28, fill=AMBER, opacity=0.26)}
    {circle(768, 807, 13, fill=AMBER)}
  </g>"""


def icon_svg():
    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" width="1024" height="1024">
  <defs>
    {clip_rect("squircle", TILE, TILE_RADIUS)}
    {clip_rect("icon-screen", ICON_SCREEN, ICON_SCREEN_RADIUS)}
  </defs>
  {icon_casing()}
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
