"""The menu art for game 7, Lanternmoor: panel frame, menu buttons and icons.

Run from the repository root:
    python3 tools/art/make_rpg_menu_art.py
Output: game/assets/images/rpg/ui/*.svg (drawings written as text, which Godot
turns into pictures when it imports them). The icons are in one sheet, 5 across,
in the order of ICONS; rpg_ui.gd reads the same order.
"""
import math
import os

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/assets/images/rpg/ui")
COPPER = '<linearGradient id="cu" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#ffd9a8"/><stop offset="0.35" stop-color="#d58d55"/><stop offset="0.7" stop-color="#8d4c2b"/><stop offset="1" stop-color="#e9ae78"/></linearGradient>'


def save(name, w, h, body, defs=""):
    with open(os.path.join(OUT, name), "w") as file:
        file.write(f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}"><defs>{COPPER}{defs}</defs>{body}</svg>\n')


def line(d, width, colour, extra=""):
    return f'<path d="{d}" fill="none" stroke="{colour}" stroke-width="{width}" stroke-linecap="round" stroke-linejoin="round" {extra}/>'


def shape(d, fill, edge="#1a1220", width=2.5, extra=""):
    return f'<path d="{d}" fill="{fill}" stroke="{edge}" stroke-width="{width}" stroke-linejoin="round" {extra}/>'


def dot(x, y, r, fill, extra=""):
    return f'<circle cx="{x}" cy="{y}" r="{r}" fill="{fill}" {extra}/>'


def panel():
    """A 108 pixel frame: 30 pixel corners round a 48 pixel tile that repeats."""
    body = '<rect x="7" y="7" width="94" height="94" fill="#0e2340" fill-opacity="0.9"/>'
    for cx in (30, 78):  # a quiet pattern of crossing lamp-light arcs
        for cy in (30, 78):
            body += f'<path d="M{cx} {cy - 24}Q{cx + 5} {cy - 5} {cx + 24} {cy}Q{cx + 5} {cy + 5} {cx} {cy + 24}Q{cx - 5} {cy + 5} {cx - 24} {cy}Q{cx - 5} {cy - 5} {cx} {cy - 24}Z" fill="#7fb4ee" fill-opacity="0.05"/>'
    body += '<rect x="5.5" y="5.5" width="97" height="97" fill="none" stroke="#170d12" stroke-width="7"/>'
    body += '<rect x="4.5" y="4.5" width="99" height="99" fill="none" stroke="#d58d55" stroke-width="1.8"/><rect x="8" y="8" width="92" height="92" fill="none" stroke="#a8663c" stroke-width="1.4"/>'
    corner = ("M2 2H13Q20 3 23 9Q17 8 13.5 10.5Q17 13 16.5 16.5Q13 17 10.5 13.5Q8 17 9 23Q3 20 2 13Z")
    for sx, sy, x, y in ((1, 1, 0, 0), (-1, 1, 108, 0), (1, -1, 0, 108), (-1, -1, 108, 108)):
        body += f'<g transform="matrix({sx} 0 0 {sy} {x} {y})">{shape(corner, "url(#cu)", "#2a1512", 1.4)}{line("M5 5L13 13", 1.1, "#6b3520")}{dot(7.5, 7.5, 2.1, "#ffe2b4")}{dot(7.5, 7.5, 0.9, "#8d4c2b")}</g>'
    save("panel.svg", 108, 108, body)


def lantern(x, y, s, glow):
    return (f'<g transform="translate({x} {y}) scale({s})">' + line("M-4 -11Q0 -17 4 -11", 2, "url(#cu)") + shape("M-7 -11H7L5 -7H-5Z", "url(#cu)", "#2a1512", 1)
            + shape("M-5.5 -7H5.5L7 7H-7Z", glow, "#2a1512", 1) + line("M0 -7V7", 1.2, "#7a4428") + shape("M-8 7H8L6 11H-6Z", "url(#cu)", "#2a1512", 1) + "</g>")


def button(name, top, bottom, glow, edge):
    """A 200 x 56 banner. The left end stretches; the lantern end does not."""
    defs = f'<linearGradient id="bg" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{top}"/><stop offset="1" stop-color="{bottom}"/></linearGradient>'
    body = '<path d="M0 3H172L197 28L172 53H0Z" fill="#150c14" fill-opacity="0.75"/>'
    body += '<path d="M0 6H170L192 28L170 50H0Z" fill="url(#bg)"/><path d="M0 6H170L181 17H0Z" fill="#ffffff" fill-opacity="0.07"/>'
    body += line("M0 5.5H170.5L193 28L170.5 50.5H0", 2.6, edge) + line("M0 10.5H150M0 45.5H150", 1, edge, 'stroke-opacity="0.45"')
    body += shape("M168 9L187 28L168 47L149 28Z", "#14223c", edge, 2.2) + line("M168 14L182 28L168 42L154 28Z", 1, edge, 'stroke-opacity="0.6"') + lantern(168, 28.5, 0.82, glow)
    save(name, 200, 56, body, defs)


# --- Icons, each drawn in a 64 x 64 square ---
GLASS, STEEL, LEATHER, GOLD = "#d5e6f2", "#cfd9e4", "#9a6238", "#f3c565"


def bottle(liquid, light):
    return (shape("M27 12H37V22Q49 28 49 41Q49 54 32 54Q15 54 15 41Q15 28 27 22Z", GLASS, extra='fill-opacity="0.35"') + shape("M18 37Q25 34 32 37T46 37Q48 51 32 51Q16 51 18 37Z", liquid, "none", 0)
            + line("M21 33Q23 28 28 26", 3, "#ffffff", 'stroke-opacity="0.8"') + dot(38, 44, 2.5, light) + dot(28, 42, 1.8, light) + shape("M26 8H38V15H26Z", "#b98a5c"))


def sword(blade, guard, curve=0, glow=""):
    edge = f"M49 8L54 10Q{48 + curve} {30 + curve} 29 43L21 35Q{34 - curve / 2} {16 + curve / 2} 49 8Z"
    return glow + shape(edge, blade) + line("M48 13L27 38", 2, "#ffffff", 'stroke-opacity="0.65"') + line("M16 33L31 48", 6.5, "#1a1220") + line("M16 33L31 48", 3.8, guard) + line("M22 42L13 51", 7.5, "#1a1220") + line("M22 42L13 51", 4.5, "#7a4a30") + dot(11.5, 52.5, 4.2, guard, 'stroke="#1a1220" stroke-width="2"')


def vest(fill, trim, extra=""):
    return shape("M19 10L27 14Q32 18 37 14L45 10L54 20L47 29L49 54H15L17 29L10 20Z", fill) + line("M32 19V52", 2, trim) + "".join(line(f"M28 {y}L36 {y + 5}M36 {y}L28 {y + 5}", 1.6, trim) for y in (23, 32, 41)) + extra


def ring(metal, stone):
    return f'<ellipse cx="32" cy="39" rx="16" ry="15" fill="none" stroke="#1a1220" stroke-width="9"/><ellipse cx="32" cy="39" rx="16" ry="15" fill="none" stroke="{metal}" stroke-width="5"/>' + shape("M32 8L42 17L32 28L22 17Z", stone) + line("M28 16L32 12", 2, "#ffffff")


def scroll(mark=""):
    return shape("M16 12H46V46Q46 53 52 53H23Q16 53 16 45Z", "#eedfb8") + shape("M46 46H58Q58 53 52 53Q46 53 46 46Z", "#c9b586") + "".join(line(f"M22 {y}H40", 2.2, "#94794f") for y in (21, 28, 35)) + mark


def star(x, y, r, points=4, inner=0.35):
    at = [(x + (r if i % 2 == 0 else r * inner) * math.sin(i * math.pi / points), y - (r if i % 2 == 0 else r * inner) * math.cos(i * math.pi / points)) for i in range(points * 2)]
    return "M" + "L".join(f"{a:.1f} {b:.1f}" for a, b in at) + "Z"


RED, BLUE, GREEN, BROWN, VIOLET = ("#7c2c36", "#3c141f"), ("#2d5a94", "#14294c"), ("#37714f", "#15342a"), ("#75553a", "#35241c"), ("#5d4389", "#281c46")
ICONS = [
    ("tonic", RED, bottle("#e0453f", "#ffb0a0")),
    ("moonwater", BLUE, bottle("#59b2f4", "#dff4ff") + shape("M50 9A9 9 0 1 0 57 22A11 11 0 0 1 50 9Z", "#fdf3c8", width=1.8)),
    ("repair_kit", BROWN, shape("M10 24H54V52H10Z", "#a06a3e") + line("M23 23V15H41V23", 4, "#5a3820") + line("M10 35H54", 2.4, "#4c2f1f") + shape("M27 31H37V40H27Z", GOLD)),
    ("flare", ("#a4652a", "#47240f"), shape(star(32, 33, 27, 8, 0.55), "#ffd35c", "#7c3c10") + dot(32, 33, 11, "#fff6cf") + lantern(32, 33, 0.95, "#fff1b0")),
    ("mend", GREEN, shape("M32 54C8 38 9 14 24 14Q30 14 32 21Q34 14 40 14C55 14 56 38 32 54Z", "#8fe3a5") + line("M32 27V43M24 35H40", 5, "#ffffff")),
    ("sunder", RED, line("M12 20Q36 6 54 30", 5, "#ffb871", 'stroke-opacity="0.8"') + sword(STEEL, GOLD) + shape("M36 48L42 40L45 46L54 44L48 52L53 58L43 56L38 60Z", "#ffd35c", "#7c3c10", 1.8)),
    ("wardens_blade", BROWN, sword(STEEL, "#b98a5c")),
    ("moor_falchion", RED, sword("#dfe5ea", GOLD, 12)),
    ("lantern_steel", ("#a4652a", "#47240f"), sword("#ffe7a3", "#e08a45", 0, line("M50 11L26 38", 16, "#ffcf5a", 'stroke-opacity="0.35"'))),
    ("wardens_leathers", BROWN, vest(LEATHER, "#4b2c1b")),
    ("studded_leathers", RED, vest("#6f4a36", "#2f1c16", "".join(dot(x, y, 2.3, STEEL) for x in (22, 42) for y in (24, 33, 42, 50)))),
    ("waxed_coat", GREEN, shape("M21 9H43L55 24L49 32L52 56H12L15 32L9 24Z", "#5d7448") + shape("M21 9L32 24L43 9L36 13H28Z", "#7f9762") + line("M32 24V55", 2, "#2c3a25") + "".join(dot(37, y, 2.2, GOLD) for y in (31, 39, 47))),
    ("swift_ribbon", BLUE, line("M14 48Q30 52 30 34Q30 14 48 16Q58 18 50 28Q42 36 24 24", 9, "#1a1220") + line("M14 48Q30 52 30 34Q30 14 48 16Q58 18 50 28Q42 36 24 24", 5.5, "#7cc8ff") + line("M15 47Q28 49 28 34", 1.6, "#ffffff")),
    ("ember_ring", RED, ring(GOLD, "#ff7a3c")),
    ("moss_ward", GREEN, shape("M32 9Q56 20 48 40Q43 53 32 57Q21 53 16 40Q8 20 32 9Z", "#75a552") + line("M32 16V52M32 30L42 23M32 30L22 23M32 42L41 35M32 42L23 35", 2.4, "#2f4d27")),
    ("iron_band", BROWN, ring("#aab4c0", "#7f8b99")),
    ("tusk_charm", VIOLET, line("M12 14Q32 30 52 14", 3, GOLD) + shape("M26 22H40Q44 42 24 56Q30 38 26 22Z", "#f2e6c8") + shape("M25 19H41V27H25Z", "#b98a5c")),
    ("mission", BROWN, scroll()),
    ("done", GREEN, scroll(line("M22 36L31 46L50 20", 8, "#1a1220") + line("M22 36L31 46L50 20", 4.6, "#6fe08a"))),
    ("coin", BROWN, dot(32, 32, 20, GOLD, 'stroke="#5a3010" stroke-width="3"') + dot(32, 32, 14.5, "none", 'stroke="#b87a2c" stroke-width="2"') + lantern(32, 32.5, 0.85, "#fff1b0")),
    ("clock", BLUE, dot(32, 32, 20, "#f2ead6", 'stroke="#1a1220" stroke-width="3"') + line("M32 20V32L41 38", 3.6, "#2b3c5e")),
    ("place", GREEN, shape("M32 57Q14 36 14 25A18 17 0 0 1 50 25Q50 36 32 57Z", "#ef8a5c") + dot(32, 25, 7, "#fff3dc")),
    ("objective", VIOLET, line("M32 10V56", 5, "#8d5c38") + shape("M14 15H44L53 22L44 29H14Z", "#e0b070") + shape("M50 33H21L13 40L21 47H50Z", "#c68f55")),
    ("empty", ("#26344f", "#131c30"), line("M22 32H42", 4, "#7f93b4")),
    ("optimise", BLUE, shape("M32 9L53 31H42V53H22V31H11Z", "#8fd0ff")),
]


def icons():
    body, defs = "", ""
    for i, (name, (light, dark), art) in enumerate(ICONS):
        defs += f'<linearGradient id="t{i}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{light}"/><stop offset="1" stop-color="{dark}"/></linearGradient>'
        body += f'<g transform="translate({i % 5 * 64} {i // 5 * 64})"><rect x="2" y="2" width="60" height="60" rx="9" fill="url(#t{i})" stroke="#150c14" stroke-width="3"/><rect x="4" y="4" width="56" height="56" rx="7" fill="none" stroke="#d8a272" stroke-width="1.8"/><g transform="translate(5.5 5.5) scale(0.83)">{art}</g></g>'
    save("icons.svg", 320, 64 * math.ceil(len(ICONS) / 5), body, defs)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    panel()
    button("button.svg", "#31508f", "#1a2c5c", "#f6c765", "#b9784a")
    button("button_lit.svg", "#5b82cf", "#2c4a93", "#fff0a8", "#ffce94")
    button("button_off.svg", "#333c52", "#1e2436", "#6a6a72", "#6d5a50")
    icons()
    print([name for name, _, _ in ICONS])
