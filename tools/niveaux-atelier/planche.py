"""Planches de contrôle : python planche.py <look> -> shots/<look>/planche-<type>.jpg (les 5 niveaux côte à côte)."""
import sys
from PIL import Image
N = "C:/Users/Steven-PC/AppData/Local/Temp/claude/s/594037229401/scratchpad/niveaux"
look = sys.argv[1]
for t in ("sawmill", "brickworks", "quarry"):
    ims = [Image.open(f"{N}/shots/{look}/{t}-{l}.png").convert("RGB") for l in (1, 2, 3, 5, 8)]
    w = 520
    out = Image.new("RGB", (w * 5 + 4 * 6, w), "white")
    for k, im in enumerate(ims):
        out.paste(im.resize((w, w), Image.LANCZOS), (k * (w + 6), 0))
    out.save(f"{N}/shots/{look}/planche-{t}.jpg", quality=88)
print("ok")
