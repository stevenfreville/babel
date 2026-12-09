"""Plans schématiques vus de haut, tournés comme la vue d'accueil (le joueur en bas) : python cartes.py sims out"""
import json
import math
import os
import sys
from PIL import Image, ImageDraw, ImageFont

src, out = sys.argv[1], sys.argv[2]
os.makedirs(out, exist_ok=True)
Y = 0.62
T = (math.sin(Y), math.cos(Y))
R = (math.cos(Y), -math.sin(Y))
S = 15  # pixels par case
W = H = 26 * S + 40
COL = {"house": (214, 170, 120), "brickHouse": (176, 98, 70), "villa": (196, 120, 80), "palace": (236, 236, 244),
       "sawmill": (130, 96, 60), "brickworks": (150, 110, 80), "quarry": (190, 190, 200)}
FONT = ImageFont.truetype("C:/Windows/Fonts/segoeui.ttf", 20)


def to_px(x, z):
    return (W / 2 + (x * R[0] + z * R[1]) * S, H / 2 + (x * T[0] + z * T[1]) * S)


def draw(d, title):
    img = Image.new("RGB", (W, H + 34), (236, 212, 168))
    g = ImageDraw.Draw(img)
    r = d["radius"]
    c = to_px(0, 0)
    g.ellipse([c[0] - (r + 0.5) * S, c[1] - (r + 0.5) * S, c[0] + (r + 0.5) * S, c[1] + (r + 0.5) * S],
              outline=(190, 160, 110), width=2)
    pr = 2.5 * S
    g.ellipse([c[0] - pr, c[1] - pr, c[0] + pr, c[1] + pr], fill=(160, 104, 64))
    for b in d["buildings"]:
        x0, z0 = b["i"] - 0.5, b["j"] - 0.5
        x1, z1 = x0 + b["w"], z0 + b["d"]
        poly = [to_px(x0 + 0.06, z0 + 0.06), to_px(x1 - 0.06, z0 + 0.06), to_px(x1 - 0.06, z1 - 0.06), to_px(x0 + 0.06, z1 - 0.06)]
        col = COL[b["type"]]
        if b["state"] == "ruin":
            g.polygon(poly, fill=(120, 110, 100), outline=(60, 50, 40))
        elif b["state"] == "site":
            g.polygon(poly, outline=(110, 80, 50), width=2)
        else:
            g.polygon(poly, fill=col, outline=(90, 70, 50))
    g.text((10, H + 4), title, fill=(60, 45, 30), font=FONT)
    g.text((W - 150, H + 4), "joueur ↓", fill=(60, 45, 30), font=FONT)
    return img


names = sys.argv[3:] or ["thomas-proche-j365", "thomas-hasard-j365", "thomas-quartiers-j365", "thomas-rues-j365",
                         "sophie-proche-j365"]
tiles = []
for n in names:
    d = json.load(open(os.path.join(src, n + ".json"), encoding="utf-8"))
    tiles.append(draw(d, n.replace("-j365", " · 1 an").replace("-", " · ")))
sheet = Image.new("RGB", (W * len(tiles), H + 34), (245, 240, 232))
for k, t in enumerate(tiles):
    sheet.paste(t, (k * W, 0))
sheet.save(os.path.join(out, "plans-1an.jpg"), quality=90)
