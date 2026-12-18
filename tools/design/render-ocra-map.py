"""Render the actual Ocra terrain as an annotated SVG.

Run with GODOT=/path/to/godot python3 tools/design/render-ocra-map.py.
"""
import json
import os
from pathlib import Path
import subprocess
from xml.sax.saxutils import escape

root = Path(__file__).resolve().parents[2]
result = subprocess.run(
    [os.environ.get("GODOT", "godot"), "--headless", "--path", str(root),
     "-s", "res://tools/design/export-ocra-map.gd"],
    capture_output=True, text=True, check=True,
)
data = json.loads(next(line[9:] for line in result.stdout.splitlines()
                       if line.startswith("OCRA_MAP:")))
parts = ['<svg xmlns="http://www.w3.org/2000/svg" width="1720" height="1030" viewBox="0 0 1720 1030">',
         '<rect width="1720" height="1030" fill="#101a30"/>']


def label(x, y, value, size=18, color="#e5edf8", weight=400, anchor="start"):
    parts.append(f'<text x="{x}" y="{y}" font-family="Arial,sans-serif" font-size="{size}" '
                 f'font-weight="{weight}" text-anchor="{anchor}" fill="{color}">{escape(value)}</text>')


def rect(x, y, w, h, color):
    parts.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="{color}"/>')


scale, ox, oy = 14, 72, 152


def point(x, y):
    return ox + (x - data["left"]) * scale, oy - y * scale


label(72, 54, "OCRA  /  MAPPA DEL SOTTOSUOLO", 32, "#f7d497", 700)
label(72, 87, "Sezione verticale · lettere per indicare le zone · 1 blocco = 1 m", 19, "#a9bed6")
colors = {".": "#9e5e3c", "s": "#744d48", "#": "#394256", " ": "#14243a",
          "X": "#d49248", "P": "#d3d9d9", ":": "#14243a", "*": "#9e5e3c"}
for row_index, row in enumerate(data["rows"]):
    for col, symbol in enumerate(row):
        x, y = ox + col * scale, oy + row_index * scale
        rect(x, y, scale, scale, colors[symbol])
        if symbol == "*":
            parts.append(f'<path d="M{x+7} {y+1}l5 6-5 6-5-6z" fill="#56dafa" stroke="#d3fbff"/>')
        elif symbol == ":":
            parts.append(f'<path d="M{x+4} {y+1}v12m6-12v12m-6-8h6m-6 4h6" stroke="#e9b65b" stroke-width="1.5"/>')
        elif symbol == "X":
            parts.append(f'<path d="M{x+2} {y+12}l9-10" stroke="#ffe0a0" stroke-width="2"/>')

for x in range(-40, 48, 10):
    px, _ = point(x, 0)
    label(px, 140, f"{x} m", 13, "#a9bed6", anchor="middle")
for depth in range(0, 49, 5):
    _, py = point(0, -depth)
    label(62, py + 5, f"{depth}", 13, "#a9bed6", anchor="end")
    parts.append(f'<path d="M{ox} {py}h1344" stroke="#b6cee0" stroke-opacity=".13" stroke-dasharray="4 5"/>')

zones = [
    ("A", -41, -3, "Sacca alta a ovest"),
    ("B", 39, -14, "Sacca a est"),
    ("C", -23, -30, "Sacca profonda a ovest"),
    ("D", 13, -33, "Sacca profonda a est"),
    ("E", -3, -42, "Sacca più profonda"),
    ("F", -7, -2, "Ingresso dalla nave"),
    ("G", -9, -8, "Seconda galleria"),
    ("H", 21, -14, "Terza galleria"),
    ("I", -8, -21, "Galleria inferiore"),
]
new_zones = [
    ("J", -40, 40), ("K", 40, 40), ("L", 10, 45), ("M", -20, 42),
    ("N", -30, 13), ("O", 24, 5), ("P", -20, 17), ("Q", 0, 17),
]
for x, y in data["enemies"]:
    px, py = point(x, y)
    parts.append(f'<circle cx="{px}" cy="{py}" r="5" fill="#ff655e" stroke="#ffd4bc"/>')
for x, y in data["loose"]:
    px, py = point(x, y)
    parts.append(f'<path d="M{px} {py-6}l5 6-5 6-5-6z" fill="#b9ffff" stroke="#56dafa" stroke-width="2"/>')
for letter, x, y in [(letter,x,y) for letter,x,y,_ in zones]+[(a,x,-d+2) for a,x,d in new_zones]:
    px, py = point(x + .5, y - .5)
    parts.append(f'<circle cx="{px}" cy="{py}" r="15" fill="#101a30" stroke="#f8d08b" stroke-width="2"/>')
    label(px, py + 6, letter, 17, "#fff3d4", 700, "middle")

ship_x, _ = point(data["ship_x"], 0)
parts.append(f'<circle cx="{ship_x}" cy="111" r="13" fill="#e5e7db" stroke="#ff9a42" stroke-width="4"/>')
label(ship_x + 21, 117, "Sfera", 15, "#f7d497", 700)
label(1444, 142, "ZONE", 18, "#f7d497", 700)
for i, (letter, _, _, name) in enumerate(zones):
    label(1444, 181 + 36 * i, letter, 18, "#f7d497", 700)
    label(1470, 181 + 36 * i, name, 16)
label(1444, 535, "LEGENDA", 18, "#f7d497", 700)
for i, (color, name) in enumerate([
    ("#56dafa", "Diamante blu"), ("#d49248", "Breccia"), ("#394256", "Roccia indistruttibile"),
    ("#9e5e3c", "Terreno scavabile"), ("#e9b65b", "Pozzo per scala"),
    ("#14243a", "Spazio vuoto"),
]):
    rect(1444, 555 + i * 31, 19, 19, color)
    label(1473, 571 + i * 31, name, 15)
label(1444, 770, "●  Blob Rosso", 15, "#ff655e")
label(72, 864, "Le scale laterali della nave sono da costruire. Il tutorial ha una scala già montata.", 18, "#a9bed6")
label(72, 910, "NUOVE SACCHE", 19, "#f7d497", 700)
for i, (letter, x, depth) in enumerate(new_zones):
    label(72 + (i % 4) * 405, 950 + (i // 4) * 38,
          f"{letter} · x = {x} m · fondo {depth} m", 18, "#9cf5ca", 700)
parts.append("</svg>")
out = root / "docs/design/ocra-mappa-zone.svg"
out.write_text("\n".join(parts), encoding="utf-8")
print(out)
