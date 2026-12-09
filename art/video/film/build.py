"""Calamity, film C « Étage par étage » : écrit les deux projets HyperFrames (wide 16:9, tall 9:16) depuis
src/index.template.html, pose la musique, et rend les quatre fichiers dans art/video/final/.

    python build.py                      # écrit les projets et rend tout
    python build.py tall --low-memory    # un seul format, un seul Chrome (la machine manque de mémoire)
    python build.py --no-render

La musique : UNE ligne à changer (MUSIC). Tant que art/video/music/sanctum.mp3 n'existe pas, la piste
provisoire « Desert City » sert de calage.
"""
import json, shutil, subprocess, sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
VIDEO = HERE.parent
FINAL = VIDEO / "final"

MUSIC = VIDEO / "music" / "sanctum.mp3"   # <- la piste du film (« Sanctum », Scott Buckley, CC BY 4.0)
MUSIC_START = 0.0                          # où le film commence dans la piste, en secondes

STAND_IN = VIDEO / "animatic" / "assets" / "desert-city.mp3"
CREDITS = {
    "sanctum.mp3": "« Sanctum », Scott Buckley, CC BY 4.0 (crédit dans la description YouTube, voir scripts.md)",
    "desert-city.mp3": "PROVISOIRE « Desert City », Kevin MacLeod (incompetech.com), CC BY 4.0",
}
CLI = Path.home() / ".claude/plugins/cache/hyperframes/hyperframes/0.9.2/skills/hyperframes/scripts/plugin-cli.mjs"

FORMATS = {
    "wide": {"W": 1920, "H": 1080, "out": "16x9", "css": """
      #s1-veil { background: linear-gradient(to right, rgba(250,242,228,1) 0, rgba(250,242,228,1) 240px, rgba(250,242,228,.74) 600px, rgba(250,242,228,0) 980px); }
      #s1-shift { transform-origin: 0 50%; transform: translateX(200px) scale(1.2); }
      #s1-t { left: 120px; top: 380px; width: 1100px; font-size: 88px; }
      #s2-shi, #s6-shi, #s2-ph, #s6-ph { left: 1250px; top: 60px; width: 455px; height: 960px; border-radius: 40px; }
      .side { left: 120px; top: 400px; width: 1000px; font-size: 92px; }
      #s2-tap { left: 1525px; top: 961px; }
      #s6-tap { left: 1478px; top: 889px; }
      #s3-veil { background: linear-gradient(to right, rgba(250,242,228,.86) 0, rgba(250,242,228,.6) 440px, rgba(250,242,228,0) 820px); }
      .num { left: 112px; top: 200px; font-size: 320px; }
      #s3-lab { left: 124px; top: 540px; font-size: 44px; }
      #s3-t { left: 120px; top: 660px; width: 900px; font-size: 76px; }
      #s4-veil { background: linear-gradient(to right, rgba(79,70,71,.8) 0, rgba(79,70,71,.5) 560px, rgba(79,70,71,.12) 1100px, rgba(79,70,71,0) 1400px); }
      #s4-t { left: 120px; top: 360px; font-size: 96px; }
      .pill { left: 1640px; top: 60px; width: 220px; height: 200px; }
      #s4-coming { left: 1185px; top: 290px; width: 635px; height: 150px; }
      #s4-omen { left: 1180px; top: 600px; width: 702px; height: 468px; }
      #s5-veil { background: linear-gradient(to right, rgba(10,13,32,.72) 0, rgba(10,13,32,.4) 600px, rgba(10,13,32,0) 1100px); }
      #s5-t { left: 120px; top: 380px; font-size: 92px; }
      #s7-veil { background: linear-gradient(to right, rgba(250,242,228,.95) 0, rgba(250,242,228,.88) 700px, rgba(250,242,228,0) 1180px); }
      #s7-iconw { position: absolute; left: 120px; top: 150px; } #s7-icon { width: 104px; height: 104px; display: block; }
      #s7-name { left: 252px; top: 180px; font-size: 34px; }
      #s7-tag { left: 120px; top: 330px; width: 820px; font-size: 76px; line-height: 1.14; }
      #s7-avail { left: 120px; top: 680px; font-size: 46px; }
      #s7-badge { left: 96px; top: 640px; } #s7-badge img { height: 170px; display: block; }
      #s7-site { left: 120px; top: 762px; font-size: 42px; } .badge #s7-site { top: 830px; }
"""},
    "tall": {"W": 1080, "H": 1920, "out": "9x16", "css": """
      #s1-veil { background: linear-gradient(to bottom, rgba(250,242,228,.92) 0, rgba(250,242,228,.7) 380px, rgba(250,242,228,0) 720px); }
      #s1-t { left: 80px; top: 150px; width: 920px; font-size: 84px; }
      #s2-shi, #s6-shi, #s2-ph, #s6-ph { left: 180px; top: 380px; width: 720px; height: 1520px; border-radius: 56px; }
      .side { left: 80px; top: 120px; width: 920px; font-size: 80px; }
      #s2-tap { left: 615px; top: 1806px; }
      #s6-tap { left: 540px; top: 1692px; }
      #s3-veil { background: linear-gradient(to bottom, rgba(250,242,228,.86) 0, rgba(250,242,228,.6) 420px, rgba(250,242,228,0) 760px); }
      .num { left: 72px; top: 110px; font-size: 280px; }
      #s3-lab { left: 84px; top: 410px; font-size: 44px; }
      #s3-t { left: 80px; top: 490px; width: 520px; font-size: 72px; }
      #s4-veil { background: linear-gradient(to bottom, rgba(79,70,71,.8) 0, rgba(79,70,71,.45) 520px, rgba(79,70,71,0) 900px); }
      #s4-t { left: 80px; top: 150px; font-size: 88px; }
      .pill { left: 820px; top: 130px; width: 200px; height: 182px; }
      #s4-coming { left: 222px; top: 520px; width: 635px; height: 150px; }
      #s4-omen { left: 0; top: 1200px; width: 1080px; height: 720px; }
      #s5-veil { background: linear-gradient(to bottom, rgba(10,13,32,.75) 0, rgba(10,13,32,.4) 420px, rgba(10,13,32,0) 760px); }
      #s5-t { left: 80px; top: 150px; font-size: 84px; }
      #s7-veil { background: linear-gradient(to bottom, rgba(250,242,228,.95) 0, rgba(250,242,228,.9) 760px, rgba(250,242,228,0) 1150px); }
      #s7-iconw { position: absolute; left: 80px; top: 150px; } #s7-icon { width: 120px; height: 120px; display: block; }
      #s7-name { left: 228px; top: 188px; font-size: 38px; }
      #s7-tag { left: 80px; top: 340px; width: 940px; font-size: 84px; line-height: 1.14; }
      #s7-avail { left: 80px; top: 700px; font-size: 44px; }
      #s7-badge { left: 56px; top: 660px; } #s7-badge img { height: 190px; display: block; }
      #s7-site { left: 80px; top: 790px; font-size: 40px; } .badge #s7-site { top: 870px; }
"""},
}

AVAIL_TEXT = ('      <div id="s7-avail" class="clip" data-start="25" data-duration="5" data-track-index="5">'
              '<span id="s7-avail-in" style="display:inline-block">Coming soon to Google Play</span></div>')
# Le badge officiel (play.google.com/intl/en_us/badges), tel quel, pour la sortie.
AVAIL_BADGE = ('      <div id="s7-badge" class="clip" data-start="25" data-duration="5" data-track-index="5">'
               '<img id="s7-avail-in" src="assets/google-play-badge.png" alt="Get it on Google Play" /></div>')


def write(fmt, badge):
    f = FORMATS[fmt]
    proj = HERE / fmt
    music = MUSIC if MUSIC.exists() else STAND_IN
    shutil.copy(music, proj / "assets" / "music.mp3")
    shutil.copy(HERE / "src" / "google-play-badge.png", proj / "assets" / "google-play-badge.png")
    html = (HERE / "src" / "index.template.html").read_text(encoding="utf-8")
    for k, v in {"{W}": f["W"], "{H}": f["H"], "{FMT}": f["out"], "{CSS}": f["css"],
                 "{AVAIL}": AVAIL_BADGE if badge else AVAIL_TEXT, "{MUSIC_CREDIT}": CREDITS.get(music.name, music.name),
                 "{MS_B}": round(MUSIC_START + 17.6, 2), "{MS_C}": round(MUSIC_START + 21, 2), "{MS}": MUSIC_START}.items():
        html = html.replace(k, str(v))
    if badge:
        html = html.replace('<div id="root"', '<div id="root" class="badge"', 1)
    (proj / "index.html").write_text(html, encoding="utf-8")
    for name, data in {"hyperframes.json": json.loads((VIDEO / "animatic" / "hyperframes.json").read_text()),
                       "meta.json": {"id": f"calamity-film-{fmt}", "name": f"calamity-film-{fmt}"}}.items():
        if not (proj / name).exists():
            (proj / name).write_text(json.dumps(data, indent=2))
    return music


def render(fmt, badge):
    out = FINAL / f"calamity-30s-{FORMATS[fmt]['out']}{'-badge' if badge else ''}.mp4"
    low = ["--low-memory-mode"] if "--low-memory" in sys.argv else []
    subprocess.run(["node", str(CLI), "render", "--quality", "delivery", *low, "-o", str(out)], cwd=HERE / fmt, check=True)
    return out


if __name__ == "__main__":
    FINAL.mkdir(exist_ok=True)
    only = [f for f in FORMATS if f in sys.argv] or list(FORMATS)
    for fmt in only:
        for badge in (True, False):   # le projet garde à la fin la version « Coming soon »
            m = write(fmt, badge)
            if "--no-render" not in sys.argv:
                print(render(fmt, badge), m.name)
