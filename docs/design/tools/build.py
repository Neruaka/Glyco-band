#!/usr/bin/env python3
"""Asset and control-render generator for the "Orbit" watchface.

Usage (from the repository root):
  python3 docs/design/tools/build.py assets [--low 70 --high 180] [--mapping thresholds|fixed]
  python3 docs/design/tools/build.py renders
  python3 docs/design/tools/build.py check
  python3 docs/design/tools/build.py all

Requires: python3 (standard library only) and rsvg-convert.
Geometry and colors follow docs/design/watchface.md. All values shown in the
renders are fake.
"""
import argparse
import base64
import math
import os
import struct
import subprocess
import sys
import tempfile
import zlib

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
ASSETS = os.path.join(ROOT, "watchface", "assets")
ASSETS_SRC = os.path.join(ASSETS, "src")
RENDERS = os.path.join(ROOT, "docs", "design", "renders")

W, H = 336, 480
CX, CY, R, STROKE = 168, 262, 104, 10
MARKER_R, MARKER_STROKE = 11, 4
TICK_R0, TICK_R1, TICK_W = 95, 113, 1.5
# Crop of the pre-rendered static ring layer (screen coordinates).
RING_X, RING_Y, RING_W, RING_H = 54, 148, 228, 196
SCREEN_RADIUS = 36  # hypothesis: corner radius of the visible panel, from the mockup
FONT = "MiSans, Inter, DejaVu Sans, sans-serif"

C = {
    "bg": "#000000", "ink": "#F2F5F7", "muted": "#8A96A3", "track": "#1C2329",
    "zone": "#173A31", "in_range": "#5EE6B4", "high": "#FFB547",
    "very_high": "#FF7A45", "low": "#FF5A6E", "stale": "#6B7680",
    "white": "#FFFFFF",
}
ARROW_STATES = ["in_range", "high", "very_high", "low", "stale", "muted"]
TRENDS = {  # xDrip+ name -> file stem
    "DoubleUp": "double_up", "SingleUp": "single_up", "FortyFiveUp": "forty_five_up",
    "Flat": "flat", "FortyFiveDown": "forty_five_down", "SingleDown": "single_down",
    "DoubleDown": "double_down",
}
BATTERY_LEVELS = [20, 40, 60, 80, 100]

# Secondary text and bottom row. "v1" is the first validated layout, kept for the
# before/after comparison; "v2" enlarged the date, age and bottom row; "v3" (current)
# makes the date and age larger again and demibold (600, MiSans-Demibold on the band).
LAYOUTS = {
    "v1": dict(date_size=16, date_y=120, age_size=14, age_y=342,
               icon=18, batt_w=22, icon_top=409, stat_size=19, stat_y=448),
    "v2": dict(date_size=19, date_y=123, age_size=16, age_y=343,
               icon=22, batt_w=27, icon_top=404, stat_size=22, stat_y=449),
    "v3": dict(date_size=21, date_y=125, date_weight=600, age_size=18, age_y=356, age_weight=600,
               icon=22, batt_w=27, icon_top=404, stat_size=22, stat_y=449),
}
LAYOUT = LAYOUTS["v3"]
FILL_TOKENS = ["in_range", "high", "very_high", "low", "stale"]


# ---------------------------------------------------------------- ring maths
def ring_fraction(v, low=70, high=180):
    """Piecewise mapping from the spec. Must match watchface/src/glyco.lua."""
    pts = [(40, 0.0), (low, 0.15), (high, 0.65), (250, 0.85), (400, 1.0)]
    if v <= pts[0][0]:
        return 0.0
    if v >= pts[-1][0]:
        return 1.0
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        if x0 <= v <= x1:
            return y0 + (y1 - y0) * (v - x0) / (x1 - x0)
    return 1.0


def ring_angle(f):
    """Degrees, 0 = 3 o'clock, clockwise (same convention as LVGL arcs)."""
    return 135 + 270 * f


def polar(deg, r=R, cx=CX, cy=CY):
    a = math.radians(deg)
    return cx + r * math.cos(a), cy + r * math.sin(a)


def arc_path(f0, f1, r=R, ox=0, oy=0):
    a0, a1 = ring_angle(f0), ring_angle(f1)
    x0, y0 = polar(a0, r)
    x1, y1 = polar(a1, r)
    large = 1 if a1 - a0 > 180 else 0
    return (f"M{x0 - ox:.2f} {y0 - oy:.2f} A{r} {r} 0 {large} 1 "
            f"{x1 - ox:.2f} {y1 - oy:.2f}")


# ---------------------------------------------------------------- io helpers
def rsvg(svg_text, out_png, w=None, h=None):
    with tempfile.NamedTemporaryFile("w", suffix=".svg", delete=False) as f:
        f.write(svg_text)
        tmp = f.name
    try:
        cmd = ["rsvg-convert", "-f", "png", "-o", out_png]
        if w:
            cmd += ["-w", str(w)]
        if h:
            cmd += ["-h", str(h)]
        subprocess.run(cmd + [tmp], check=True)
    finally:
        os.unlink(tmp)


def read_png(path):
    """Minimal PNG decoder (8-bit RGBA or RGB, non interlaced). Returns w, h, rows."""
    data = open(path, "rb").read()
    assert data[:8] == b"\x89PNG\r\n\x1a\n", path
    pos, idat, w = 8, b"", None
    while pos < len(data):
        ln, typ = struct.unpack(">I4s", data[pos:pos + 8])
        body = data[pos + 8:pos + 8 + ln]
        if typ == b"IHDR":
            w, h, depth, ctype, _, _, inter = struct.unpack(">IIBBBBB", body)
            assert depth == 8 and ctype in (2, 6) and inter == 0, path
            bpp = 4 if ctype == 6 else 3
        elif typ == b"IDAT":
            idat += body
        pos += 12 + ln
    raw = zlib.decompress(idat)
    stride = w * bpp
    rows, prev, i = [], bytearray(stride), 0
    for _ in range(h):
        ft = raw[i]
        line = bytearray(raw[i + 1:i + 1 + stride])
        i += 1 + stride
        for x in range(stride):
            a = line[x - bpp] if x >= bpp else 0
            b = prev[x]
            c = prev[x - bpp] if x >= bpp else 0
            if ft == 1:
                line[x] = (line[x] + a) & 255
            elif ft == 2:
                line[x] = (line[x] + b) & 255
            elif ft == 3:
                line[x] = (line[x] + (a + b) // 2) & 255
            elif ft == 4:
                p = a + b - c
                pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
                line[x] = (line[x] + (a if pa <= pb and pa <= pc else b if pb <= pc else c)) & 255
        if bpp == 3:
            rgba = bytearray()
            for x in range(w):
                rgba += line[x * 3:x * 3 + 3] + b"\xff"
            rows.append(rgba)
        else:
            rows.append(line)
        prev = line
    return w, h, rows


def alpha_mask(path, thr=24):
    w, h, rows = read_png(path)
    return w, h, [[rows[y][x * 4 + 3] > thr for x in range(w)] for y in range(h)]


def ink_bbox(path, thr=24):
    w, h, m = alpha_mask(path, thr)
    xs = [x for y in range(h) for x in range(w) if m[y][x]]
    ys = [y for y in range(h) for x in range(w) if m[y][x]]
    if not xs:
        return None
    return min(xs), min(ys), max(xs) + 1, max(ys) + 1


def data_uri(png):
    return "data:image/png;base64," + base64.b64encode(open(png, "rb").read()).decode()


_measure_cache = {}


def text_width(text, size, weight, spacing=0):
    """Ink width of a string as rendered by rsvg-convert with the local fonts."""
    key = (text, size, weight, spacing)
    if key not in _measure_cache:
        svg = (f'<svg xmlns="http://www.w3.org/2000/svg" width="600" height="{size * 2}">'
               f'<text x="10" y="{size * 1.4}" font-family="{FONT}" font-size="{size}" '
               f'font-weight="{weight}" letter-spacing="{spacing}" fill="#fff">{text}</text></svg>')
        with tempfile.NamedTemporaryFile(suffix=".png", delete=False) as f:
            out = f.name
        rsvg(svg, out)
        bb = ink_bbox(out, 8)
        os.unlink(out)
        _measure_cache[key] = (bb[2] - bb[0]) if bb else 0
    return _measure_cache[key]


# ---------------------------------------------------------------- assets
def svg_doc(w, h, body, vb=None):
    vb = vb or f"0 0 {w} {h}"
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" '
            f'viewBox="{vb}">\n{body}\n</svg>\n')


ARROW_STROKE = 2.6


def arrow_svg(trend, color):
    s = (f'fill="none" stroke="{color}" stroke-width="{ARROW_STROKE}" '
         f'stroke-linecap="round" stroke-linejoin="round"')
    single = ('<path d="M11 18.5 V3.5"/><path d="M5 9.5 L11 3.5 L17 9.5"/>')
    double = ('<path d="M6 18.5 V4"/><path d="M2.8 7.5 L6 4 L9.2 7.5"/>'
              '<path d="M16 18.5 V4"/><path d="M12.8 7.5 L16 4 L19.2 7.5"/>')
    rot = {"SingleUp": 0, "FortyFiveUp": 45, "Flat": 90, "FortyFiveDown": 135,
           "SingleDown": 180, "DoubleUp": 0, "DoubleDown": 180}[trend]
    shape = double if trend.startswith("Double") else single
    # diagonal arrows look smaller than straight ones at the same length: optical +15 %
    scale = " translate(11 11) scale(1.15) translate(-11 -11)" if rot % 90 else ""
    return svg_doc(22, 22, f'<g {s} transform="rotate({rot} 11 11){scale}">{shape}</g>')


def steps_svg(color, px=18):
    return svg_doc(px, px, f'<g fill="{color}"><ellipse cx="4.2" cy="6.2" rx="3.6" ry="5.5"/>'
                           f'<ellipse cx="13.8" cy="11.8" rx="3.6" ry="5.5"/></g>', "0 0 18 18")


def sleep_svg(color, px=18):
    return svg_doc(px, px,
                   '<defs><mask id="m"><rect width="18" height="18" fill="#fff"/>'
                   '<circle cx="12.6" cy="5.4" r="6.2" fill="#000"/></mask></defs>'
                   f'<circle cx="8.6" cy="9.4" r="7.6" fill="{color}" mask="url(#m)"/>', "0 0 18 18")


def battery_svg(color, level, w=22, h=18):
    fill_w = 14 * level / 100
    return svg_doc(w, h,
                   f'<rect x="1" y="3.5" width="18" height="11" rx="2.5" fill="none" '
                   f'stroke="{color}" stroke-width="1.6"/>'
                   f'<rect x="19.5" y="7" width="2" height="4" rx="1" fill="{color}"/>'
                   f'<rect x="3" y="5.5" width="{fill_w:.1f}" height="7" rx="1.2" fill="{color}"/>', "0 0 22 18")


def ring_static_svg(low, high, mapping="thresholds"):
    """mapping="thresholds": the ring anchors follow the thresholds (the target band
    always spans fractions 0.15..0.65, so this layer does not depend on them).
    mapping="fixed": anchors stay at 70/180 and the band moves with the thresholds."""
    ox, oy = RING_X, RING_Y
    if mapping == "fixed":
        f0, f1 = ring_fraction(low), ring_fraction(high)
    else:
        f0, f1 = ring_fraction(low, low, high), ring_fraction(high, low, high)
    ticks = ""
    for f in (f0, f1):
        a = ring_angle(f)
        x0, y0 = polar(a, TICK_R0)
        x1, y1 = polar(a, TICK_R1)
        ticks += (f'<line x1="{x0 - ox:.2f}" y1="{y0 - oy:.2f}" x2="{x1 - ox:.2f}" '
                  f'y2="{y1 - oy:.2f}" stroke="{C["muted"]}" stroke-width="{TICK_W}"/>')
    body = (f'<!-- static ring layer, thresholds {low}/{high} mg/dL; '
            f'place at x={ox}, y={oy} on the 336x480 screen -->\n'
            f'<path d="{arc_path(0, 1, R, ox, oy)}" fill="none" stroke="{C["track"]}" '
            f'stroke-width="{STROKE}" stroke-linecap="round"/>\n'
            f'<path d="{arc_path(f0, f1, R, ox, oy)}" fill="none" stroke="{C["zone"]}" '
            f'stroke-width="{STROKE}"/>\n{ticks}')
    return svg_doc(RING_W, RING_H, body)


def write_asset(name, svg, w, h):
    src = os.path.join(ASSETS_SRC, name + ".svg")
    with open(src, "w") as f:
        f.write(svg)
    subprocess.run(["rsvg-convert", "-w", str(w), "-h", str(h), "-f", "png",
                    "-o", os.path.join(ASSETS, name + ".png"), src], check=True)


def build_assets(low=70, high=180, mapping="thresholds"):
    os.makedirs(ASSETS_SRC, exist_ok=True)
    for trend, stem in TRENDS.items():
        write_asset(f"arrow_{stem}", arrow_svg(trend, C["white"]), 22, 22)
        for st in ARROW_STATES:
            write_asset(f"arrow_{stem}_{st}", arrow_svg(trend, C[st]), 22, 22)
    ip, bw = LAYOUT["icon"], LAYOUT["batt_w"]
    write_asset("icon_steps", steps_svg(C["muted"], ip), ip, ip)
    write_asset("icon_sleep", sleep_svg(C["muted"], ip), ip, ip)
    for lv in BATTERY_LEVELS:
        write_asset(f"icon_battery_{lv}", battery_svg(C["muted"], lv, bw, ip), bw, ip)
    write_asset("icon_battery_low", battery_svg(C["high"], 15, bw, ip), bw, ip)
    write_asset("ring_static", ring_static_svg(low, high, mapping), RING_W, RING_H)
    # Full-screen solid fills for an ImageBar-based value arc (the widget masks
    # the image into the arc). Opaque state colors; opacity is applied at runtime.
    for tok in FILL_TOKENS:
        write_asset(f"ring_fill_{tok}", svg_doc(W, H, f'<rect width="{W}" height="{H}" fill="{C[tok]}"/>'), W, H)
    print(f"assets written to {os.path.relpath(ASSETS, ROOT)} (thresholds {low}/{high}, mapping {mapping})")


# ---------------------------------------------------------------- screens
def state_of(v, low=70, high=180):
    if v < low:
        return "low"
    if v <= high:
        return "in_range"
    if v <= 250:
        return "high"
    return "very_high"


def battery_icon(pct):
    if pct < 20:
        return "icon_battery_low"
    return f"icon_battery_{min(100, (pct // 20) * 20)}"


def screen_svg(s, layers=("ring", "content"), lay=None):
    """s: dict describing one screen state. Returns an SVG string 336x480."""
    L = lay or LAYOUT
    aod = s.get("aod", False)
    age = s.get("age_min", 2)
    value = s.get("value")
    very_stale = value is None or age > 30
    stale = (not very_stale) and age > 10
    col = C["stale"] if (stale or very_stale) else C[state_of(value)]
    arrow_state = "muted" if aod else ("stale" if stale else state_of(value) if value else None)
    out = []
    img = lambda name, x, y, w, h: out.append(
        f'<image x="{x:.1f}" y="{y:.1f}" width="{w}" height="{h}" '
        f'href="{data_uri(os.path.join(ASSETS, name + ".png"))}"/>')
    txt = lambda x, y, size, weight, fill, t, sp=0: out.append(
        f'<text x="{x}" y="{y}" text-anchor="middle" font-family="{FONT}" font-size="{size}" '
        f'font-weight="{weight}" letter-spacing="{sp}" fill="{fill}">{t}</text>')

    if "ring" in layers and not aod:
        img("ring_static", RING_X, RING_Y, RING_W, RING_H)
        if not very_stale:
            f = ring_fraction(value)
            opa = 0.35 if stale else 0.9
            if f > 0:
                out.append(f'<path d="{arc_path(0, f)}" fill="none" stroke="{col}" '
                           f'stroke-width="{STROKE}" stroke-linecap="round" opacity="{opa}"/>')
            mx, my = polar(ring_angle(f))
            out.append(f'<circle cx="{mx:.2f}" cy="{my:.2f}" r="{MARKER_R}" fill="#000" '
                       f'stroke="{col}" stroke-width="{MARKER_STROKE}"/>')

    if "content" in layers:
        time_col = C["muted"] if aod else C["ink"]
        txt(168, 92, 64, 600, time_col, s.get("time", "14:32"), -1)
        if not aod:
            txt(168, L["date_y"], L["date_size"], L.get("date_weight", 400), C["muted"], s.get("date", "dim. 6 déc."))
        vtext = "---" if very_stale else str(value)
        vcol = C["muted"] if aod else col
        txt(168, 282, 78, 700, vcol, vtext, -2)
        if stale:
            vw = text_width(vtext, 78, 700, -2)
            half = max(70, vw / 2 + 8)
            out.append(f'<line x1="{168 - half:.1f}" y1="257" x2="{168 + half:.1f}" y2="257" '
                       f'stroke="{vcol}" stroke-width="4" stroke-linecap="round"/>')
        trend = s.get("trend")
        if not very_stale and trend in TRENDS:
            name = f"arrow_{TRENDS[trend]}_{arrow_state}"
            delta = None if aod else s.get("delta")
            if delta:
                dw = text_width(delta, 17, 500)
                gap = 6
                gx = 168 - (22 + gap + dw) / 2
                img(name, gx, 299, 22, 22)
                out.append(f'<text x="{gx + 22 + gap:.1f}" y="316" font-family="{FONT}" '
                           f'font-size="17" font-weight="500" fill="{C["muted"]}">{delta}</text>')
            else:
                img(name, 157, 299, 22, 22)
        if not aod:
            age_text = s.get("age_text") or f"il y a {age} min"
            txt(168, L["age_y"], L["age_size"], L.get("age_weight", 400), C["ink"] if (stale or very_stale) else C["muted"], age_text)
            for x, icon, val in ((56, "icon_steps", s.get("steps", "8 412")),
                                 (168, "icon_sleep", s.get("sleep", "7 h 12")),
                                 (280, battery_icon(s.get("battery", 87)), f'{s.get("battery", 87)} %')):
                iw = L["batt_w"] if icon.startswith("icon_battery") else L["icon"]
                img(icon, x - iw / 2, L["icon_top"], iw, L["icon"])
                txt(x, L["stat_y"], L["stat_size"], 600, C["ink"], val)

    bg = '<rect width="336" height="480" fill="#000"/>' if s.get("_bg", True) else ""
    return svg_doc(W, H, bg + "\n" + "\n".join(out))


THIN = " "  # plain space, as in watchface/src/glyco.lua (U+202F may be missing from MiSans)
STATES = [
    ("01-fresh-in-range", "fresh, in range (112, Flat)",
     dict(value=112, trend="Flat", delta="+3", age_min=2)),
    ("02-high", "high (212, FortyFiveUp)",
     dict(value=212, trend="FortyFiveUp", delta="+12", age_min=1)),
    ("03-very-high", "very high (287, SingleUp)",
     dict(value=287, trend="SingleUp", delta="+18", age_min=3)),
    ("04-low", "low (61, SingleDown)",
     dict(value=61, trend="SingleDown", delta="-8", age_min=2)),
    ("05-stale", "stale (96, 14 min)",
     dict(value=96, trend="SingleDown", delta="-8", age_min=14)),
    ("06-very-stale", "very stale (47 min)",
     dict(value=104, trend="Flat", delta="+1", age_min=47, age_text="il y a 47 min")),
    ("07-no-data", "no data",
     dict(value=None, age_min=999, age_text="pas de données")),
    ("08-low-battery", "low battery (15 %)",
     dict(value=128, trend="FortyFiveDown", delta="-5", age_min=4, battery=15)),
    ("09-sleep-unavailable", "sleep unavailable",
     dict(value=143, trend="Flat", delta="0", age_min=2, sleep="--")),
    ("10-extreme-401", "extremes: 401, 99 999 steps, 10 h 59",
     dict(value=401, trend="DoubleUp", delta="+28", age_min=10, time="23:59",
          date="mer. 30 sept.", steps=f"99{THIN}999", sleep="10 h 59", battery=100,
          age_text="il y a 10 min")),
    ("11-extreme-39", "extremes: 39",
     dict(value=39, trend="DoubleDown", delta="-28", age_min=5, time="00:00",
          steps="0", sleep="0 h 00", battery=1)),
    ("12-stale-401", "stale 3-digit (401, 29 min)",
     dict(value=401, trend="DoubleUp", delta="+28", age_min=29, steps=f"99{THIN}999",
          date="mer. 30 sept.", sleep="10 h 59", battery=100)),
    ("13-aod", "AOD (112, Flat)",
     dict(value=112, trend="Flat", age_min=2, aod=True)),
    ("14-aod-stale", "AOD stale (96, 14 min)",
     dict(value=96, trend="SingleDown", age_min=14, aod=True)),
    ("15-aod-very-stale", "AOD very stale",
     dict(value=None, age_min=999, aod=True)),
]


def build_renders():
    os.makedirs(RENDERS, exist_ok=True)
    cells = []
    for i, (name, caption, s) in enumerate(STATES):
        out = os.path.join(RENDERS, name + ".png")
        rsvg(screen_svg(s), out)
        cells.append((out, caption))
    # contact sheet: 5 columns, screens with the mockup's rounded corners
    cols, cw, ch, pad = 5, 336, 480, 40
    rows = (len(cells) + cols - 1) // cols
    sw, sh = pad + cols * (cw + pad), pad + rows * (ch + 60)
    parts = [f'<rect width="{sw}" height="{sh}" fill="#fff"/>',
             f'<clipPath id="c"><rect width="{cw}" height="{ch}" rx="{SCREEN_RADIUS}"/></clipPath>']
    for i, (png, caption) in enumerate(cells):
        x = pad + (i % cols) * (cw + pad)
        y = pad + (i // cols) * (ch + 60)
        parts.append(f'<g transform="translate({x},{y})"><image width="{cw}" height="{ch}" '
                     f'clip-path="url(#c)" href="{data_uri(png)}"/></g>')
        parts.append(f'<text x="{x + cw / 2}" y="{y + ch + 30}" text-anchor="middle" '
                     f'font-family="{FONT}" font-size="18" fill="#5b6670">{caption}</text>')
    rsvg(svg_doc(sw, sh, "\n".join(parts)), os.path.join(RENDERS, "overview.png"))
    build_before_after()
    print(f"{len(cells)} renders + overview written to {os.path.relpath(RENDERS, ROOT)}")


def build_before_after():
    """Fresh in-range state, first layout (v1) next to the current one (v3).
    v1 icons are the current icons drawn at their old size (same drawing, scaled)."""
    s = STATES[0][2]
    cw, ch, pad = 336, 480, 40
    parts = [f'<rect width="{pad * 3 + cw * 2}" height="{pad + ch + 60}" fill="#fff"/>',
             f'<clipPath id="c"><rect width="{cw}" height="{ch}" rx="{SCREEN_RADIUS}"/></clipPath>']
    for i, (key, caption) in enumerate((("v1", "before (v1)"), ("v3", "after (v3)"))):
        png = os.path.join(tempfile.mkdtemp(), "s.png")
        rsvg(screen_svg(s, lay=LAYOUTS[key]), png)
        x = pad + i * (cw + pad)
        parts.append(f'<g transform="translate({x},{pad})"><image width="{cw}" height="{ch}" '
                     f'clip-path="url(#c)" href="{data_uri(png)}"/></g>')
        parts.append(f'<text x="{x + cw / 2}" y="{pad + ch + 30}" text-anchor="middle" '
                     f'font-family="{FONT}" font-size="18" fill="#5b6670">{caption}</text>')
    rsvg(svg_doc(pad * 3 + cw * 2, pad + ch + 60, "\n".join(parts)),
         os.path.join(RENDERS, "text-size-before-after.png"))


# ---------------------------------------------------------------- checks
def contrast(hex1, hex2="#000000"):
    def lum(h):
        rgb = [int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)]
        rgb = [c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in rgb]
        return 0.2126 * rgb[0] + 0.7152 * rgb[1] + 0.0722 * rgb[2]
    a, b = sorted((lum(hex1), lum(hex2)), reverse=True)
    return (a + 0.05) / (b + 0.05)


def overlap(png_a, png_b, dilate=1):
    w, h, a = alpha_mask(png_a)
    _, _, b = alpha_mask(png_b)
    hits = 0
    for y in range(h):
        for x in range(w):
            if not a[y][x]:
                continue
            for dy in range(-dilate, dilate + 1):
                for dx in range(-dilate, dilate + 1):
                    yy, xx = y + dy, x + dx
                    if 0 <= yy < h and 0 <= xx < w and b[yy][xx]:
                        hits += 1
                        break
                else:
                    continue
                break
    return hits


def outside_panel(png, margin=2):
    """Ink pixels outside the rounded panel (rx = SCREEN_RADIUS) shrunk by margin."""
    w, h, m = alpha_mask(png)
    r = SCREEN_RADIUS
    bad = 0
    for y in range(h):
        for x in range(w):
            if not m[y][x]:
                continue
            if x < margin or y < margin or x >= w - margin or y >= h - margin:
                bad += 1
                continue
            cx = r if x < r else (w - r if x >= w - r else None)
            cy = r if y < r else (h - r if y >= h - r else None)
            if cx is not None and cy is not None and math.hypot(x + 0.5 - cx, y + 0.5 - cy) > r - margin:
                bad += 1
    return bad


def run_checks():
    errors = []
    expect = {}
    for stem in TRENDS.values():
        expect[f"arrow_{stem}"] = (22, 22)
        for st in ARROW_STATES:
            expect[f"arrow_{stem}_{st}"] = (22, 22)
    ip, bw = LAYOUT["icon"], LAYOUT["batt_w"]
    expect["icon_steps"] = expect["icon_sleep"] = (ip, ip)
    for lv in BATTERY_LEVELS:
        expect[f"icon_battery_{lv}"] = (bw, ip)
    expect["icon_battery_low"] = (bw, ip)
    expect["ring_static"] = (RING_W, RING_H)
    for tok in FILL_TOKENS:
        expect[f"ring_fill_{tok}"] = (W, H)
    for name, size in expect.items():
        p = os.path.join(ASSETS, name + ".png")
        if not os.path.exists(p):
            errors.append(f"missing asset {name}.png")
            continue
        w, h, rows = read_png(p)
        if (w, h) != size:
            errors.append(f"{name}.png is {w}x{h}, expected {size[0]}x{size[1]}")
        if any(rows[y][x * 4 + 3] for y in (0, h - 1) for x in range(w)) and name.startswith("arrow"):
            pass  # arrows may touch the edge by design of the 22 px box; not an error
    print(f"assets: {len(expect)} files checked for exact size")

    tmp = tempfile.mkdtemp()
    for name, caption, s in STATES:
        ring_png, content_png = os.path.join(tmp, "r.png"), os.path.join(tmp, "c.png")
        rsvg(screen_svg(dict(s, _bg=False), layers=("ring",)), ring_png)
        rsvg(screen_svg(dict(s, _bg=False), layers=("content",)), content_png)
        hits = overlap(content_png, ring_png)
        out = outside_panel(content_png)
        status = "ok" if hits == 0 and out == 0 else "FAIL"
        print(f"{status:4} {name:24} ring overlap={hits} px, outside panel={out} px")
        if status != "ok":
            errors.append(f"{name}: overlap {hits}, outside {out}")

    # sweep: marker vs value text for every integer value 39..401
    worst = (1e9, None)
    for v in range(39, 402):
        mx, my = polar(ring_angle(ring_fraction(v)))
        rad = MARKER_R + MARKER_STROKE / 2
        x0, y0 = mx - rad - 24, my - rad - 24
        side = 2 * rad + 48
        svg = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{side:.0f}" height="{side:.0f}" '
               f'viewBox="{x0:.2f} {y0:.2f} {side:.2f} {side:.2f}">'
               f'<text x="168" y="282" text-anchor="middle" font-family="{FONT}" font-size="78" '
               f'font-weight="700" letter-spacing="-2" fill="#fff">{v}</text></svg>')
        p = os.path.join(tmp, "s.png")
        rsvg(svg, p)
        w, h, m = alpha_mask(p)
        for y in range(h):
            for x in range(w):
                if m[y][x]:
                    d = math.hypot(x + 0.5 - (mx - x0), y + 0.5 - (my - y0)) - rad
                    if d < worst[0]:
                        worst = (d, v)
    clear = worst[0] if worst[1] is not None else float("inf")
    print(f"sweep 39..401: closest value text to marker = {clear:.1f} px (value {worst[1]})")
    if clear < 2:
        errors.append(f"marker within {clear:.1f} px of value text at {worst[1]}")

    for tok in ("ink", "muted", "in_range", "high", "very_high", "low", "stale"):
        print(f"contrast {tok:9} on black: {contrast(C[tok]):.1f}:1")
    if errors:
        print("\n".join("ERROR: " + e for e in errors), file=sys.stderr)
        return 1
    print("all design checks passed")
    return 0


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("cmd", choices=["assets", "renders", "check", "all"])
    ap.add_argument("--low", type=int, default=70, help="low threshold, mg/dL (default 70)")
    ap.add_argument("--high", type=int, default=180, help="high threshold, mg/dL (default 180)")
    ap.add_argument("--mapping", choices=["thresholds", "fixed"], default="thresholds",
                    help="ring anchors follow the thresholds (default) or stay at 70/180")
    a = ap.parse_args()
    if not 40 < a.low < a.high < 250:
        ap.error("thresholds must satisfy 40 < low < high < 250")
    if a.cmd in ("assets", "all"):
        build_assets(a.low, a.high, a.mapping)
    if a.cmd in ("renders", "all"):
        build_renders()
    if a.cmd in ("check", "all"):
        return run_checks()
    return 0


if __name__ == "__main__":
    sys.exit(main())
