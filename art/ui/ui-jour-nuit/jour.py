# Fabrique la version de jour d'un écran de nuit : même code, thème clair, fonds de jour.
# Usage : python jour.py project/Batir-nuit.dc.html  (Main.dc.html donne Accueil-jour.dc.html)
import re, sys, pathlib

JOUR = """/*theme*/
.scr{color:#3b2a1b}
.dim{color:#74604b}
.gain{color:#137a57}
.loss{color:#b8471b}
.pill{background:rgba(255,250,241,.62);backdrop-filter:blur(12px);-webkit-backdrop-filter:blur(12px);border:1px solid rgba(206,150,70,.55);color:#3b2a1b;box-shadow:0 4px 18px rgba(120,80,30,.12),inset 0 1px 0 rgba(255,255,255,.8)}
.sheet{background:rgba(255,249,238,.8);backdrop-filter:blur(16px);-webkit-backdrop-filter:blur(16px);border-top:1px solid rgba(214,160,80,.85);box-shadow:0 -12px 34px -14px rgba(230,160,70,.5),inset 0 1px 0 #fff}
.card{background:rgba(255,255,255,.5);border:1px solid rgba(200,150,80,.32)}
.card.on{border:1.5px solid #d49a45;box-shadow:0 0 20px rgba(240,180,90,.45),inset 0 1px 0 #fff}
.ic{color:#c98424;filter:drop-shadow(0 0 3px rgba(255,190,90,.85))}
.ic.hot{color:#c9531f;filter:drop-shadow(0 0 4px rgba(255,140,80,.8))}
.glow{background:linear-gradient(#fff6e4,#f2d29a);color:#4a2e18;box-shadow:0 0 0 1px rgba(205,150,70,.45),0 6px 20px rgba(190,130,50,.3),0 0 26px rgba(255,215,150,.7),inset 0 1px 0 #fff}
.disc{background:rgba(255,250,241,.62);backdrop-filter:blur(12px);-webkit-backdrop-filter:blur(12px);border:1px solid rgba(206,150,70,.55);color:#c98424}
.shade{text-shadow:0 1px 6px rgba(255,248,235,.95)}
.fade{background:linear-gradient(rgba(255,247,234,0),rgba(255,247,234,.8) 45%,rgba(255,247,234,.92))}
.tile{fill:rgba(255,255,255,.22);stroke:rgba(196,130,40,.85)}
.tile.on{fill:rgba(255,205,120,.6);stroke:#b87418}
.track{background:rgba(120,90,50,.18)}
/*fin*/"""

FONDS = {
    'f291a5e7674bdb9aa29b2d7a4b31d6ff': '4a54d41eac575aca568bc8488be03481',  # accueil
    'e9828eabf61a78df4106ae15f07bc52c': '5c84e79c5a60e5c035245a46b9644382',  # focus
    '67a1aa4408541c2af217e0063933d69c': 'adc2710e38902e1423d726de78b9db95',  # orage
}

src = pathlib.Path(sys.argv[1])
s = src.read_text(encoding='utf-8')
s = re.sub(r'/\*theme\*/.*?/\*fin\*/', lambda m: JOUR, s, flags=re.S)
for a, b in FONDS.items():
    s = s.replace(a, b)
s = s.replace('href="Main.dc.html"', 'href="Accueil-jour.dc.html"').replace('-nuit.dc.html', '-jour.dc.html')
s = s.replace(' · nuit</title>', ' · jour</title>').replace('background: #141a33', 'background: #e9dcc4')
s = s.replace('de nuit', 'de jour')
out = src.with_name('Accueil-jour.dc.html' if src.name == 'Main.dc.html' else src.name.replace('-nuit', '-jour'))
out.write_text(s, encoding='utf-8')
print(out)
