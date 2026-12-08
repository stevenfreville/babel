"""Ramène la teinte d'une texture de modèle (game/models/*.png) vers une autre, sans repasser par Blender.

Même calcul que tools/blender/meshy_import.py : un gain par canal, en linéaire, qui fait passer la teinte
--from (celle visée à l'import, --clay ou --leaf) à la teinte --to, à luminosité égale. Le gain est appliqué
en sRGB avec l'exposant 1 / 2,2, comme à l'import. Relancer l'import avec --to à la place de --from donne
donc la même texture (à --bright près, que l'import n'a pas).

  python tools/retint_texture.py game/models/carriere_carriere.png --from "#ece8e4" --to "#e2d4c1" [--bright 0.92]
  python tools/retint_texture.py game/models/palmier_palmier.png --from "#a3b464" --to "#a0a178" --leaf 1.2

--leaf K : ne touche que le feuillage (texels où rouge / vert < K, passage doux jusqu'à K + 0,2), comme --keep
à l'import. --bright : multiplie la texture (sRGB) après le gain, pour éteindre un blanc trop vif.
Ensuite : Godot --headless --path game --import, puis une capture (res://kingdom.tscn -- --kshots=<dossier>).
"""
import argparse

import numpy as np
from PIL import Image


def lin(hex_color):
    h = hex_color.lstrip("#")
    c = np.array([int(h[k:k + 2], 16) / 255.0 for k in (0, 2, 4)])
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("png")
    ap.add_argument("--from", dest="src", required=True)
    ap.add_argument("--to", dest="dst", required=True)
    ap.add_argument("--leaf", type=float, default=0.0)
    ap.add_argument("--bright", type=float, default=1.0)
    a = ap.parse_args()

    old = lin(a.src) / lin(a.src).mean()
    new = lin(a.dst) / lin(a.dst).mean()
    gain = new / old
    gain = gain / gain.mean()
    g = gain ** (1 / 2.2) * a.bright
    print("gain (linéaire)", np.round(gain, 3), "luminosité", a.bright)

    im = Image.open(a.png)
    mode = im.mode
    rgb = np.asarray(im.convert("RGB")).astype(np.float32) / 255.0
    if a.leaf > 0:
        rg = rgb[:, :, 0] / np.maximum(rgb[:, :, 1], 1e-3)
        trunk = np.clip((rg - a.leaf) / 0.2, 0.0, 1.0)[:, :, None]
        out = rgb * (g * (1.0 - trunk) + trunk)
    else:
        out = rgb * g
    res = Image.fromarray((np.clip(out, 0.0, 1.0) * 255.0 + 0.5).astype(np.uint8))
    if mode == "RGBA":
        res.putalpha(im.getchannel("A"))
    res.save(a.png)


if __name__ == "__main__":
    main()
