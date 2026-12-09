"""Planches de comparaison des rendus : python planches.py <shots> <out>"""
import os
import sys
from PIL import Image, ImageDraw, ImageFont

shots, out = sys.argv[1], sys.argv[2]
os.makedirs(out, exist_ok=True)
FONT = ImageFont.truetype("C:/Windows/Fonts/segoeui.ttf", 26)
DAYS = {1: "Jour 1", 7: "1 semaine", 30: "1 mois", 90: "3 mois", 365: "1 an"}


def tile(name, shot, w=360):
    p = os.path.join(shots, name, shot + ".png")
    if not os.path.exists(p):
        return None
    im = Image.open(p).convert("RGB")
    return im.resize((w, int(im.height * w / im.width)), Image.LANCZOS)


def sheet(rows, shot, path, labels_col):
    """rows : [(titre de ligne, [noms])]"""
    tw = 300
    th = int(1280 * tw / 720)
    left = 170
    top = 44
    W = left + tw * max(len(r[1]) for r in rows)
    H = top + th * len(rows)
    img = Image.new("RGB", (W, H), (245, 240, 232))
    d = ImageDraw.Draw(img)
    for c, lab in enumerate(labels_col):
        d.text((left + c * tw + 10, 8), lab, fill=(60, 50, 40), font=FONT)
    for r, (title, names) in enumerate(rows):
        d.text((10, top + r * th + th // 2 - 30), title, fill=(60, 50, 40), font=FONT)
        for c, n in enumerate(names):
            t = tile(n, shot, tw)
            if t:
                img.paste(t, (left + c * tw, top + r * th))
    img.save(path, quality=86)


days = [1, 7, 30, 90, 365]
strats = ["proche", "hasard", "quartiers", "rues"]
for shot in ["jour", "nuit", "pres", "ville", "ville-nuit", "plan"]:
    rows = [(s, [f"thomas-{s}-j{d:03d}" for d in days]) for s in strats]
    sheet(rows, shot, os.path.join(out, f"thomas-{shot}.jpg"), [DAYS[d] for d in days])
rows = [("Léa", ["lea-proche-j030", "lea-proche-j365"]), ("Thomas", ["thomas-proche-j030", "thomas-proche-j365"]),
        ("Sophie", ["sophie-proche-j030", "sophie-proche-j365"])]
for shot in ["jour", "ville", "plan"]:
    sheet(rows, shot, os.path.join(out, f"joueurs-{shot}.jpg"), ["1 mois", "1 an"])
