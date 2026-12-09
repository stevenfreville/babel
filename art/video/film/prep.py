"""Calamity, film C « Étage par étage » : prépare les plans des deux projets HyperFrames (wide 16:9, tall 9:16).

Sources (scratchpad de la session T6, voir art/video/final/README.md) :
- MOV : plans Godot en Movie Maker (copie de game/, mode --kvideo, script t6/vrun.sh), 30 i/s ;
- EMU : enregistrements de l'appli en anglais sur l'émulateur (screenrecord), aussi gardés dans art/video/footage/.
Usage : python prep.py [dossier_scratchpad_t6]
"""
import subprocess, sys, shutil
from pathlib import Path
from PIL import Image, ImageFilter, ImageEnhance

HERE = Path(__file__).resolve().parent
VIDEO = HERE.parent
T6 = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(r"C:/Users/Steven-PC/AppData/Local/Temp/claude/s/814774549718/scratchpad/t6")
MOV, EMU = T6 / "movies", T6 / "emu"
FOOT = VIDEO / "footage"
STORE = VIDEO.parent / "store" / "final"
TMP = T6 / "prep-tmp"
for d in (TMP, FOOT):
    d.mkdir(parents=True, exist_ok=True)


def ff(*a):
    subprocess.run(["ffmpeg", "-v", "error", "-y", *map(str, a)], check=True)


def cut(src, out, ss, dur, rate=1.0, vf=""):
    """`dur` secondes de sortie, prises à `ss` dans la source et accélérées de `rate`."""
    chain = f"setpts=PTS/{rate}," if rate != 1.0 else ""
    chain += "fps=30" + ("," + vf if vf else "") + ",format=yuv420p"
    ff("-ss", ss, "-t", dur * rate + 0.1, "-i", src, "-vf", chain, "-t", dur, "-an",
       "-c:v", "libx264", "-crf", 17, "-preset", "slow", "-movflags", "+faststart", out)


def concat(parts, out):
    lst = TMP / (Path(out).stem + ".txt")
    lst.write_text("".join(f"file '{p.as_posix()}'\n" for p in parts))
    ff("-f", "concat", "-safe", 0, "-i", lst, "-c", "copy", out)


# Le téléphone sans barre d'état ni barre de geste : 1080 x 2280.
PHONE = "crop=1080:2280:0:72"


def frame(src, t, out_png):
    ff("-ss", t, "-i", src, "-frames:v", 1, out_png)
    return Image.open(out_png).convert("RGB")


def build(fmt, res, bolt_hit):
    A = HERE / fmt / "assets"
    A.mkdir(parents=True, exist_ok=True)
    w, h = res
    sc = f"scale={w}:{h}"
    m = lambda n: MOV / f"{n}-{'169' if fmt == 'wide' else '916'}.avi"
    # 1. La tour entière : la caméra monte du pied au sommet (4 s jouées en 3,2 s).
    cut(m("rise"), A / "rise.mp4", 1.8, 3.2, 1.25, sc)
    # 3. La montée : cinq cités (jours 1, 7, 30, 90, 365), 1,3 s chacune.
    parts = []
    for k, f0 in enumerate([47, 100, 153, 206, 259]):
        p = TMP / f"climb-{fmt}-{k}.mp4"
        cut(m("climb"), p, (f0 + 2) / 30, 1.3, 1.0, sc)
        parts.append(p)
    concat(parts, A / "climb.mp4")
    # 4. La masse qui marche vers la cité (4 s jouées en 3,1 s).
    cut(m("mass"), A / "mass.mp4", 1.8, 3.1, 1.29, sc)
    # 5. La pluie de feu de nuit, puis la foudre qui fait tomber le dernier étage.
    cut(m("strike"), A / "fire.mp4", 5.3, 2.0, 1.0, sc)
    cut(m("strike"), A / "bolt.mp4", bolt_hit - 0.4, 1.4, 1.0, sc)
    # 2 et 6. Les vrais écrans (les mêmes dans les deux formats).
    cut(EMU / "rec-focus.mp4", A / "app-focus.mp4", 7.0, 4.8, 1.0, PHONE)
    p1, p2 = TMP / "morning-1.mp4", TMP / "morning-2.mp4"
    cut(EMU / "rec-morning.mp4", p1, 7.6, 2.0, 1.0, PHONE)
    cut(EMU / "rec-morning.mp4", p2, 21.2, 2.0, 1.0, PHONE)
    concat([p1, p2], A / "app-repair.mp4")
    # Les morceaux d'interface de la Menace (vrais, anglais) : la pilule à 75 et à 100, le bandeau, le présage.
    f75 = frame(EMU / "rec-threat.mp4", 28.0, TMP / "t75.png")
    f100 = frame(EMU / "rec-threat.mp4", 45.0, TMP / "t100.png")
    feather(f75.crop((20, 70, 240, 270)), 30).save(A / "ui-threat75.png")
    feather(f100.crop((20, 70, 240, 270)), 30).save(A / "ui-threat100.png")
    feather(f75.crop((250, 395, 885, 545)), 40).save(A / "ui-coming.png")
    feather(f100.crop((0, 1610, 1080, 2330)), 50).save(A / "ui-omen.png")
    # Fonds flous pour les plans de l'appli, tirés de la fin de la montée de la tour.
    last = frame(A / "rise.mp4", 3.1, TMP / f"rise-end-{fmt}.png")
    bg = last.filter(ImageFilter.GaussianBlur(44))
    bg = Image.blend(bg, Image.new("RGB", bg.size, (250, 242, 228)), 0.6)
    bg.save(A / "bg-soft.jpg", quality=88)
    # Fin : le désert de jour des visuels du store.
    if fmt == "wide":
        im = Image.open(STORE / "src" / "wide-day.jpg").convert("RGB")
        k = 1080 / im.height
        im = im.resize((round(im.width * k), 1080), Image.LANCZOS)
        x = (im.width - 1920) // 2 + 60
        im.crop((x, 0, x + 1920, 1080)).save(A / "end.jpg", quality=90)
    else:
        Image.open(STORE / "src" / "city-morning.jpg").convert("RGB").save(A / "end.jpg", quality=90)
    # Polices, icône.
    (A / "fonts").mkdir(exist_ok=True)
    for f in ("Jost_300Light.ttf", "Jost_400Regular.ttf"):
        shutil.copy(STORE / "fonts" / f, A / "fonts" / f)
    Image.open(VIDEO.parent.parent / "app" / "assets" / "icon.png").convert("RGBA").resize((256, 256), Image.LANCZOS).save(A / "icon.png")


def feather(im, r):
    from PIL import ImageDraw
    mask = Image.new("L", im.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((r // 2, r // 2, im.width - r // 2, im.height - r // 2), r, fill=255)
    out = im.convert("RGBA")
    out.putalpha(mask.filter(ImageFilter.GaussianBlur(r / 2)))
    return out


if __name__ == "__main__":
    # Le coup de foudre (image du rendu Godot où l'éclair touche) : 388 en 16:9, 389 en 9:16.
    build("wide", (1920, 1080), 388 / 30)
    build("tall", (1080, 1920), 389 / 30)
    # Les enregistrements de l'émulateur, gardés (compressés) : ils ne se refont pas en deux minutes.
    for n in ("rec-focus", "rec-threat", "rec-morning", "rec-block"):
        ff("-i", EMU / f"{n}.mp4", "-vf", "fps=30,format=yuv420p", "-an", "-c:v", "libx264", "-crf", 22,
           "-preset", "slow", FOOT / f"{n.replace('rec-', 'app-')}.mp4")
    print("ok")
