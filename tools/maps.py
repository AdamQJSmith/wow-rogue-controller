"""Build the printable controller diagrams and the searchable index from Layout.lua."""
from argparse import ArgumentParser
from html import escape
from pathlib import Path
from xml.etree import ElementTree
from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]
PAGES = ("Combat", "Special", "Utility")
PADS = (
    ("Xbox", ("LT", "RT"), ("X", "Y", "B", "A")),
    ("Switch", ("ZL", "ZR"), ("Y", "X", "A", "B")),
    ("PlayStation", ("L2", "R2"), ("Square", "Triangle", "Circle", "Cross")),
)
DIRS = ("Left", "Up", "Right", "Down")
NATIVE = ("Interact", "Inspect", "Back", "Jump")
DISPLAY = dict(Builder="Sinister Strike*", Potion="Healing potion", Bandage="Self bandage",
               Trinket1="Top trinket", Trinket2="Bottom trinket", Hearth="Hearthstone")
COLORS = ("#f7c768", "#54dec5", "#b8adff")
lua = LuaRuntime()
lua.execute("SlashCmdList={};function CreateFrame() return {SetScript=function() end,RegisterEvent=function() end} end")
lua.execute((ROOT/"AdamController"/"Layout.lua").read_text(encoding="utf-8-sig"))
ac = lua.globals().AdamController


def spell(page, unit):
    name = ac.sets[page][unit] or ac.shared[unit]
    if 5 <= unit <= 8:
        assert not name
        return NATIVE[unit-5]
    assert name, (page, unit)
    return DISPLAY.get(name, name)


def chord(unit, pad):
    _, (left, right), face = pad
    group, key = divmod(unit-1, 8)
    mod = ("", left+" + ", right+" + ", left+" + "+right+" + ")[group]
    return mod + ("D-pad "+DIRS[key] if key < 4 else face[key-4])


def index():
    lines = [
        "# Find a button", "",
        "[Setup](../README.md) · [Combat](#combat) · [Special](#special) · [Utility](#utility) · [Troubleshooting](setup.md)",
        "",
        "Search this page for a spell, or look up the set and slot from `/aclayout check`. "
        "**1/24** means Combat, slot 24. Hold the triggers first. "
        "The charts show default positions. The advisor follows moved spells on Set 1.",
        "",
        "Hold both bumpers and tap D-pad Left or Right to change sets. Release both bumpers to play.",
        "",
        "| Face position | Xbox | Switch | PlayStation | No trigger |",
        "|---|---|---|---|---|",
    ]
    for i, direction in enumerate(("Left", "Top", "Right", "Bottom")):
        lines.append("| "+" | ".join([direction, *(p[2][i] for p in PADS), NATIVE[i]])+" |")
    lines += ["", "Slots 5–8 belong to WoW. Their functions depend on the current screen.",
              "", "**Sinister Strike\\*** uses Mutilate if learned, then Hemorrhage, then Sinister Strike. "
              "Blind reserves its place until trained. Empty slots usually mean you lack a skill, item or talent.",
              "", "Shadowmeld and Elune's Light depend on your character. "
              "Trinket buttons require an on-use effect. Self bandage targets your Rogue."]
    for page, title in enumerate(PAGES, 1):
        lines += ["", "## "+title, "", f"![Set {page} · {title}]({title.lower()}.svg)", "",
                  "| Set/slot | Action | Xbox | Switch | PlayStation |",
                  "|---|---|---|---|---|"]
        for u in range(1, 33):
            if 5 <= u <= 8:
                continue
            name = spell(page, u).replace("*", "\\*")
            lines.append("| "+" | ".join([f"{page}/{u}", name, *(chord(u, pad) for pad in PADS)])+" |")
        lines += ["", "[Back to the top](#find-a-button)"]
    return "\n".join(lines)+"\n"


def diagram(page, title):
    color = COLORS[page-1]
    out = ['<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1120 764" width="1120" height="764" role="img">',
           f'<title>Set {page} • {title} controller map</title>',
           '<desc>Each group mirrors the buttons in your hand. Hold the triggers in the center column.</desc>',
           '<rect width="1120" height="764" rx="24" fill="#0c1320"/>',
           '<g font-family="Arial, Helvetica, sans-serif" text-anchor="middle">']
    def label(x, y, value, size=18, fill="#f0f5fc", weight=600, anchor="middle"):
        out.append(f'<text x="{x}" y="{y}" fill="{fill}" font-size="{size}" font-weight="{weight}" '
                   f'text-anchor="{anchor}">{escape(value)}</text>')

    def box(x, y, w, h, fill, r=12):
        out.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{fill}"/>')

    label(32, 42, "ROGUE   /   0"+str(page), 18, color, 700, "start")
    label(200, 44, title, 29, anchor="start")
    label(1087, 41, "Change sets   ·   Both bumpers + D-pad Left or Right", 17, "#c4d2e5", 500, "end")
    for x, text in ((239, "D-PAD"), (560, "HOLD"), (881, "FACE BUTTONS")):
        label(x, 85, text, 15, color, 700)
    for row, (hold, keys) in enumerate((("No trigger", "Default"), ("Left trigger", "LT / ZL / L2"),
                                         ("Right trigger", "RT / ZR / R2"), ("Both triggers", "Left + right"))):
        y = 172 + row*150
        box(18, y-72, 1084, 144, "#141f31" if row % 2 == 0 else "#192639")
        box(466, y-55, 188, 110, "#0d1727")
        label(560, y-6, hold, 20, color, 700)
        label(560, y+22, keys, 16, "#c4d2e5", 500)
        for cluster, x in enumerate((239, 881)):
            if cluster == 0:
                box(x-7, y-23, 14, 46, "#8098b7", 3)
                box(x-23, y-7, 46, 14, "#8098b7", 3)
            else:
                for dx, dy in ((0,-17), (-17,0), (17,0), (0,17)):
                    out.append(f'<circle cx="{x+dx}" cy="{y+dy}" r="6.5" fill="{color}"/>')
            for i, (dx, dy) in enumerate(((-122,0), (0,-45), (122,0), (0,45))):
                u = row*8 + cluster*4 + i+1
                txt = spell(page,u)
                native = 5 <= u <= 8
                label(x+dx, y+dy+6, txt, 18 if len(txt)<15 else 16,
                      "#aec0d5" if native else "#f0f5fc", 500 if native else 600)
    label(32, 737, "Face order   /   left, top, right, bottom", 15, "#aec0d5", 500, "start")
    label(1086, 737, "Xbox   X Y B A      •      Switch   Y X A B      •      PS   Square  Triangle  Circle  Cross", 16, color, 600, "end")
    out += ["</g>", "</svg>"]
    svg = "\n".join(out)+"\n"
    ElementTree.fromstring(svg)
    return svg


if __name__ == "__main__":
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    files = {"buttons.md": index()}
    for n, name in enumerate(PAGES, 1):
        files[name.lower()+".svg"] = diagram(n, name)
    for name, body in files.items():
        dest = ROOT/"docs"/name
        if args.check:
            if not dest.exists() or dest.read_text(encoding="utf-8") != body:
                raise SystemExit(f"Outdated {name}. Run python tools/maps.py")
        else:
            dest.write_text(body, encoding="utf-8", newline="\n")
    print("PASS: 84 controller positions mapped across three sets and three button styles.")
