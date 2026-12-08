# Fabrique les artboards du canvas « Calamity : les phases d'une calamité » (project/*.dc.html + canvas.json).
# Usage : python gen.py   (les fonds sont déjà envoyés dans le canvas, leurs adresses /_blob/ sont ci-dessous)
import json, pathlib

OUT = pathlib.Path(__file__).parent / 'project'
OUT.mkdir(exist_ok=True)

BLOB = {
    'jour-0': '7bf5bb7dc7bbbfb8d751fccdc6241213', 'jour-1': 'cbf73aa1889c119de745f6ee482f97a4',
    'jour-2': 'bc9dc8527facf07e562ee453028fea70', 'jour-3': '006e23033611ce1970dcbeb1d4e4458e',
    'jour-4': '1dcd1376be4438f2dfe51ac124ac9333', 'jour-5': '95457bcf8b309a6798bcca6a00964ec0',
    'jour-6': '9329028b8c3dc1d445dec050ac8b97e0', 'jour-7': 'd944a43de5d297be6af924b7ed305c94',
    'jour-seisme': 'ac96c30e89a053d6d1b77ff499eb2f8b',
    'nuit-0': '107f8c81161136fdacf7b880f9501f7b', 'nuit-1': '4067ff743c574d78918a705093d63799',
    'nuit-2': '0dcff407c1ee2dc70944da449e8a39c9', 'nuit-3': '80986d3c1aa1de53754c0c0a0ac41d35',
    'nuit-4': 'ee3a3e46b50b289862e97ad4df78ded6', 'nuit-5': '295687ebbc07bf0be845cebf28e920b1',
    'nuit-6': '3cbfdba5b2c6f19b2c9729854b1815cc', 'nuit-7': '6b8220a69e8bf449a3355fa8513544e4',
    'nuit-crue': '287ec7693cc79e1f0ad48f6169d52f8c',
}

THEME = {
    'nuit': """.scr{color:#f3ebdd}
.dim{color:#b9b4cc}
.loss{color:#ff9a66}
.pill{background:rgba(16,20,42,.55);backdrop-filter:blur(10px);-webkit-backdrop-filter:blur(10px);border:1px solid rgba(232,190,130,.38);color:#f3ebdd}
.sheet{background:rgba(14,17,36,.78);backdrop-filter:blur(14px);-webkit-backdrop-filter:blur(14px);border-top:1px solid rgba(240,200,140,.65);box-shadow:0 -12px 34px -14px rgba(255,200,130,.4),inset 0 1px 0 rgba(255,225,170,.35)}
.ic{color:#eab97a;filter:drop-shadow(0 0 4px rgba(242,190,110,.6))}
.ic.warm{color:#f6a56c;filter:drop-shadow(0 0 4px rgba(255,160,100,.65))}
.ic.hot{color:#ff9a66;filter:drop-shadow(0 0 5px rgba(255,140,90,.8))}
.cal{background:rgba(34,16,24,.58);backdrop-filter:blur(10px);-webkit-backdrop-filter:blur(10px);border:1px solid rgba(255,150,100,.6);color:#f8ece0;box-shadow:0 0 18px rgba(255,130,80,.28)}
.glow{background:linear-gradient(#f8e8cb,#e8c48e);color:#4a2e18;box-shadow:0 0 26px rgba(255,200,130,.55),inset 0 1px 0 rgba(255,255,255,.8)}
.disc{background:rgba(16,20,42,.5);backdrop-filter:blur(10px);-webkit-backdrop-filter:blur(10px);border:1px solid rgba(232,190,130,.4);color:#eab97a}
.shade{text-shadow:0 1px 6px rgba(10,12,30,.9)}
.name{color:#ffe6c8;text-shadow:0 0 22px rgba(255,140,80,.8),0 2px 12px rgba(10,8,20,.95)}
.veil{background:rgba(8,10,24,.5)}
.fade{background:linear-gradient(rgba(12,14,32,0),rgba(12,14,32,.8) 45%,rgba(12,14,32,.9))}
.notif{background:rgba(22,24,44,.66);backdrop-filter:blur(14px);-webkit-backdrop-filter:blur(14px);border:1px solid rgba(240,225,200,.18)}
.track{background:rgba(240,230,210,.2)}""",
    'jour': """.scr{color:#3b2a1b}
.dim{color:#6e5a45}
.loss{color:#b3441a}
.pill{background:rgba(255,250,241,.66);backdrop-filter:blur(12px);-webkit-backdrop-filter:blur(12px);border:1px solid rgba(206,150,70,.55);color:#3b2a1b;box-shadow:0 4px 18px rgba(120,80,30,.12),inset 0 1px 0 rgba(255,255,255,.8)}
.sheet{background:rgba(255,249,238,.84);backdrop-filter:blur(16px);-webkit-backdrop-filter:blur(16px);border-top:1px solid rgba(214,160,80,.85);box-shadow:0 -12px 34px -14px rgba(230,160,70,.5),inset 0 1px 0 #fff}
.ic{color:#c98424;filter:drop-shadow(0 0 3px rgba(255,190,90,.85))}
.ic.warm{color:#c4672a;filter:drop-shadow(0 0 3px rgba(255,170,100,.85))}
.ic.hot{color:#c9531f;filter:drop-shadow(0 0 4px rgba(255,140,80,.8))}
.cal{background:rgba(255,244,234,.72);backdrop-filter:blur(12px);-webkit-backdrop-filter:blur(12px);border:1px solid rgba(201,83,31,.6);color:#3b2a1b;box-shadow:0 4px 18px rgba(170,70,20,.2),inset 0 1px 0 rgba(255,255,255,.8)}
.glow{background:linear-gradient(#fff6e4,#f2d29a);color:#4a2e18;box-shadow:0 0 0 1px rgba(205,150,70,.45),0 6px 20px rgba(190,130,50,.3),0 0 26px rgba(255,215,150,.7),inset 0 1px 0 #fff}
.disc{background:rgba(255,250,241,.66);backdrop-filter:blur(12px);-webkit-backdrop-filter:blur(12px);border:1px solid rgba(206,150,70,.55);color:#c98424}
.shade{text-shadow:0 1px 6px rgba(255,248,235,.95)}
.name{color:#fff4e2;text-shadow:0 0 20px rgba(255,170,90,.9),0 2px 12px rgba(70,35,10,.85)}
.veil{background:rgba(70,45,20,.3)}
.fade{background:linear-gradient(rgba(255,247,234,0),rgba(255,247,234,.8) 45%,rgba(255,247,234,.92))}
.notif{background:rgba(255,250,241,.76);backdrop-filter:blur(14px);-webkit-backdrop-filter:blur(14px);border:1px solid rgba(206,150,70,.4)}
.track{background:rgba(120,90,50,.2)}""",
}

ICONS = {
    'sablier': '<path d="M6 3h12M6 21h12M7 3c0 5 4 6 5 9-1 3-5 4-5 9M17 3c0 5-4 6-5 9 1 3 5 4 5 9M9.5 18.5h5"></path>',
    'bois': '<circle cx="7.5" cy="15.5" r="3.5"></circle><circle cx="7.5" cy="15.5" r="1.2"></circle><path d="M5.4 12.7L14.2 6.1A3.5 3.5 0 0 1 18.4 11.7L9.6 18.3"></path>',
    'briques': '<path d="M3 13.5h8.5v5.5H3zM12.5 13.5H21v5.5h-8.5zM7.5 7.5H16v6H7.5z"></path>',
    'palier': '<path d="M4 20h16M6 20v-5h12v5M8 15v-4.5h8V15M10 10.5V6h4v4.5"></path>',
    'population': '<circle cx="12" cy="8" r="3.2"></circle><path d="M5.5 20c.6-3.8 3.2-6 6.5-6s5.9 2.2 6.5 6"></path>',
    'fleche': '<path d="M9.5 6l6 6-6 6"></path>',
    'spirale': '<path d="M12 12a1.5 1.5 0 0 1 3 0a3 3 0 0 1-6 0a4.5 4.5 0 0 1 9 0a6 6 0 0 1-12 0a7.5 7.5 0 0 1 7.5-7.5"></path>',
    'ruine': '<path d="M3 20h18M5 20v-8h3l1.5 2.5L11 11v9M14 20v-5l2-2.5 1.5 1.5L19 12v8"></path>',
    'feu': '<path d="M12 21c-3.5 0-5.5-2.4-5.5-5.3 0-3.2 2.6-4.6 3.3-7.7 1.9 1.3 2.6 3 2.6 4.4.8-.7 1.3-1.8 1.4-3 1.7 1.6 3.7 3.7 3.7 6.3 0 2.9-2 5.3-5.5 5.3zM17.5 3l-1.6 2.6M20.5 5l-1.6 2.6"></path>',
    'sable': '<path d="M3 8h10a2.5 2.5 0 1 0-2.5-2.5M3 12h14a2.5 2.5 0 1 1-2.5 2.5M3 16h6M12 16h2M3 20h9"></path>',
    'seisme': '<path d="M3 20h18M3 13h4l2-4 3 8 2.5-6 1.5 2H21"></path>',
    'crue': '<path d="M3 9c1.5-1.5 3-1.5 4.5 0s3 1.5 4.5 0 3-1.5 4.5 0 3 1.5 4.5 0M3 14c1.5-1.5 3-1.5 4.5 0s3 1.5 4.5 0 3-1.5 4.5 0 3 1.5 4.5 0M3 19c1.5-1.5 3-1.5 4.5 0s3 1.5 4.5 0 3-1.5 4.5 0 3 1.5 4.5 0"></path>',
    'foudre': '<path d="M13 3L5 13.5h6L10 21l8-10.5h-6z"></path>',
    'tour': '<path d="M8 21V9.5L12 4l4 5.5V21M5.5 21h13M10.5 13h3M10.5 17h3"></path>',
    'cadenas': '<rect x="5" y="11" width="14" height="9" rx="2"></rect><path d="M8 11V8a4 4 0 0 1 8 0v3"></path>',
    'reglages': '<path d="M4 7h10M18 7h2M4 17h4M12 17h8"></path><circle cx="16" cy="7" r="2"></circle><circle cx="10" cy="17" r="2"></circle>',
}


def svg(name, size=22, cls='ic', label=None, sw=1.5, style=None):
    a = f'role="img" aria-label="{label}"' if label else 'aria-hidden="true"'
    c = f' class="{cls}"' if cls else ''
    if style:
        c += f' style="{style}"'
    return (f'<svg{c} width="{size}" height="{size}" viewBox="0 0 24 24" fill="none" stroke="currentColor" '
            f'stroke-width="{sw}" stroke-linecap="round" stroke-linejoin="round" {a}>{ICONS[name]}</svg>')


def page(title, theme, body, w=390, h=844, bg='#141a33'):
    return f"""<!doctype html>
<html lang="fr">
<head>
<meta charset="utf-8">
<title>{title}</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
<link href="https://fonts.googleapis.com/css2?family=Quicksand:wght@300;400;500;600;700&display=swap" rel="stylesheet">
<style>
body{{margin:0;font-family:Quicksand,'Segoe UI',system-ui,sans-serif}}
a{{text-decoration:none;color:inherit}}button{{font-family:inherit;color:inherit;cursor:pointer}}
{THEME[theme]}
</style>
</helmet>
<div class="scr" style="position: relative; width: {w}px; height: {h}px; overflow: hidden; background: {bg}">
{body}
</div>
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{{"$preview":{{"width":{w},"height":{h}}}}}'>
class Component extends DCLogic {{
  renderVals() {{
    return {{}};
  }}
}}
</script>
</body>
</html>
"""


def bg(key, alt):
    return f'<img src="/_blob/{BLOB[key]}" alt="{alt}" style="position: absolute; inset: 0; width: 100%; height: 100%; object-fit: cover">'


def top_pill(time, limit, tone='ic'):
    over = ' class="loss" style="font-weight: 700"' if tone == 'ic hot' else ''
    return f"""<div class="pill" style="position: absolute; top: 58px; left: 18px; right: 18px; height: 54px; box-sizing: border-box; border-radius: 27px; display: flex; align-items: center; padding: 0 18px; gap: 14px; font-size: 17px; font-weight: 500; white-space: nowrap">
<span style="display: flex; align-items: center; gap: 7px; flex: 1">{svg('sablier', 22, tone, "Temps d'applis aujourd'hui")}<span><span{over}>{time}</span> <span class="dim" style="font-weight: 400">/ {limit}</span></span></span>
<span style="display: flex; align-items: center; gap: 6px">{svg('bois', 22, 'ic', 'Bois')}240</span>
<span style="display: flex; align-items: center; gap: 6px">{svg('briques', 22, 'ic', 'Briques')}85</span>
</div>"""


def tier_pill(pop='300/500', gauge=20):
    return f"""<div style="position: absolute; top: 122px; left: 0; right: 0; display: flex; justify-content: center">
<a href="#" class="pill" style="height: 44px; box-sizing: border-box; border-radius: 22px; padding: 0 12px 0 14px; display: flex; align-items: center; gap: 9px; font-size: 15px; font-weight: 600; white-space: nowrap">
{svg('palier', 20, 'ic', 'Palier')}<span>Ville</span>
<span style="display: flex; align-items: center; gap: 4px; font-weight: 500">{svg('population', 18, 'ic', 'Habitants')}{pop}</span>
<span class="track" style="width: 40px; height: 3px; border-radius: 2px; display: flex"><span class="ic" style="width: {gauge}%; border-radius: 2px; background: currentColor"></span></span>
{svg('fleche', 16, 'ic')}
</a>
</div>"""


def cal_pill(text, count=None, top=178):
    n = ''
    if count is not None:
        n = f'<span class="dim" style="font-weight: 400">·</span><span style="display: flex; align-items: center; gap: 3px">{svg("sablier", 17, "ic hot", "Minutes d'applis avant qu'elle frappe")}{count}</span>'
    return f"""<div style="position: absolute; top: {top}px; left: 0; right: 0; display: flex; justify-content: center">
<a href="#" class="cal" style="height: 42px; box-sizing: border-box; border-radius: 21px; padding: 0 16px 0 13px; display: flex; align-items: center; gap: 8px; font-size: 15px; font-weight: 600; white-space: nowrap">
{svg('spirale', 20, 'ic hot', 'Calamité')}<span>{text}</span>{n}
</a>
</div>"""


def build(sub='2 chantiers'):
    return f"""<a href="#" class="glow" style="position: absolute; left: 100px; right: 100px; bottom: 56px; height: 70px; border-radius: 35px; display: flex; flex-direction: column; align-items: center; justify-content: center; gap: 1px">
<span style="font-size: 24px; font-weight: 600; line-height: 1.1">Bâtir</span>
<span style="font-size: 13px; font-weight: 500; opacity: .8">{sub}</span>
</a>
<button class="disc" aria-label="Réglages" style="position: absolute; right: 22px; bottom: 67px; width: 48px; height: 48px; border-radius: 24px; padding: 0; display: flex; align-items: center; justify-content: center">{svg('reglages', 22, None)}</button>"""


def skip():
    return '<a href="#" class="pill" style="position: absolute; right: 22px; bottom: 44px; width: 112px; height: 48px; border-radius: 24px; display: flex; align-items: center; justify-content: center; font-size: 15px; font-weight: 600">Passer</a>'


def title_card(icon, name, line=None, dots=None, top=150):
    d = ''
    if dots:
        n, on = dots
        spans = ''.join(
            f'<span class="ic{" hot" if k + 1 == on else ""}" style="width: {22 if k + 1 == on else 8}px; height: 8px; border-radius: 4px; background: currentColor; opacity: {1 if k + 1 <= on else .45}"></span>'
            for k in range(n))
        d = f'<span aria-label="Frappe {on} sur {n}" role="img" style="display: flex; gap: 6px; margin-bottom: 14px">{spans}</span>'
    ln = f'<p class="name" style="margin: 4px 0 0; font-size: 16px; font-weight: 600">{line}</p>' if line else ''
    return f"""<div style="position: absolute; top: {top}px; left: 24px; right: 24px; display: flex; flex-direction: column; align-items: center; text-align: center">
{d}{svg(icon, 40, 'ic hot', None, 1.4)}
<p class="name" style="margin: 10px 0 0; font-size: 32px; font-weight: 600; line-height: 38px">{name}</p>
{ln}
</div>"""


def stat(icon, txt, cls='ic', label=''):
    return f'<span style="display: flex; align-items: center; gap: 5px">{svg(icon, 22, cls, label)}{txt}</span>'


ROWS = {
    'jour': {'cal': ('sable', 'La tempête de sable'), 'bloque': '16 h 30', 'clock': '16:52', 'stamp': ['15:58', '16:10', '16:20', '16:50', '17:20']},
    'nuit': {'cal': ('feu', 'La pluie de feu'), 'bloque': '23 h 30', 'clock': '23:42', 'stamp': ['22:15', '22:30', '22:41', '23:11', '23:40']},
}


def row(t):
    r = ROWS[t]
    icon, name = r['cal']
    lieu = 'le désert' if t == 'jour' else 'la nuit'
    boards = []

    boards.append(('1-calme', '1 · Calme', page('Calme', t, '\n'.join([
        bg(f'{t}-0', 'La cité au calme, horizon vide'), top_pill('22 min', '1 h'), tier_pill(), build()]))))

    boards.append(('2-ombre', '2 · Une ombre au loin (30 min)', page('Une ombre au loin', t, '\n'.join([
        bg(f'{t}-1', "Une tache sombre est apparue tout au fond de l'horizon"), top_pill('31 min', '1 h', 'ic warm'), tier_pill(), build()]))))

    boards.append(('3-approche', '3 · Elle approche (45 min)', page('Elle approche', t, '\n'.join([
        bg(f'{t}-2', 'Une masse sombre traverse la plaine vers la cité'), top_pill('46 min', '1 h', 'ic warm'), tier_pill(),
        cal_pill('Une calamité approche'), build()]))))

    boards.append(('4-presage', '4 · Le présage (1 h)', page('Le présage', t, '\n'.join([
        bg(f'{t}-3', 'La masse sombre touche les premières maisons'), top_pill('1 h', '1 h', 'ic hot'), tier_pill(),
        cal_pill('Une calamité approche', '10'), build()]))))

    boards.append(('5-panneau', '5 · Panneau du présage', page('Panneau du présage', t, '\n'.join([
        bg(f'{t}-3', 'La masse sombre touche les premières maisons'),
        top_pill('1 h', '1 h', 'ic hot'),
        f"""<div class="pill" style="position: absolute; top: 140px; left: 30px; right: 30px; border-radius: 26px; padding: 20px 22px; display: flex; flex-direction: column; align-items: center; gap: 6px; text-align: center">
{svg('spirale', 32, 'ic hot', None, 1.4)}
<p style="margin: 4px 0 0; font-size: 22px; font-weight: 600; line-height: 27px">Une calamité approche</p>
<p class="dim" style="margin: 0; font-size: 15px; font-weight: 600">Encore 10 min d'applis et elle frappe.</p>
</div>
<a href="#" class="glow" style="position: absolute; left: 60px; right: 60px; bottom: 112px; height: 70px; border-radius: 35px; display: flex; flex-direction: column; align-items: center; justify-content: center; gap: 1px">
<span style="display: flex; align-items: center; gap: 8px; font-size: 22px; font-weight: 600; line-height: 1.1">{svg('cadenas', 20, None, None, 1.8)}Bloquer 1 h</span>
<span style="font-size: 12px; font-weight: 600; opacity: .8">Elle s'éloigne, tes chantiers avancent</span>
</a>
<a href="#" class="pill" style="position: absolute; left: 125px; right: 125px; bottom: 44px; height: 50px; border-radius: 25px; display: flex; align-items: center; justify-content: center; font-size: 15px; font-weight: 600">Plus tard</a>"""]))))

    boards.append(('6-recule', '6 · Bloquer 1 h : elle recule', page('Elle recule', t, '\n'.join([
        bg(f'{t}-1', "La masse repart vers l'horizon, la lumière revient"),
        '<div class="fade" style="position: absolute; left: 0; right: 0; bottom: 0; height: 320px"></div>',
        f"""<div class="pill" style="position: absolute; top: 58px; left: 18px; right: 18px; height: 54px; box-sizing: border-box; border-radius: 27px; display: flex; align-items: center; justify-content: center; padding: 0 18px; gap: 8px; font-size: 17px; font-weight: 500; white-space: nowrap">
{svg('cadenas', 22)}<span>Applis bloquées <span class="dim" style="font-weight: 400">jusqu'à {r['bloque']}</span></span>
</div>
<div style="position: absolute; top: 132px; left: 0; right: 0; display: flex; justify-content: center">
<p class="cal" style="margin: 0; height: 42px; box-sizing: border-box; border-radius: 21px; padding: 0 16px 0 13px; display: flex; align-items: center; gap: 8px; font-size: 15px; font-weight: 600; white-space: nowrap">{svg('spirale', 20, 'ic hot')}La calamité s'éloigne</p>
</div>
<div style="position: absolute; left: 0; right: 0; bottom: 128px; display: flex; flex-direction: column; align-items: center; gap: 4px">
<span style="font-size: 60px; font-weight: 300; line-height: 64px; letter-spacing: 1px">59:48</span>
<span class="dim" style="font-size: 14px; font-weight: 600">Maison de brique en chantier</span>
<span class="track" style="margin-top: 10px; width: 220px; height: 4px; border-radius: 2px; display: flex"><span class="ic" style="width: 2%; border-radius: 2px; background: currentColor"></span></span>
</div>
<a href="#" class="pill" style="position: absolute; left: 85px; right: 85px; bottom: 44px; height: 54px; border-radius: 27px; display: flex; align-items: center; justify-content: center; font-size: 16px; font-weight: 600">Arrêter le chantier</a>"""]))))

    boards.append(('7-frappe', '7 · Elle frappe (rejouée au retour)', page('Elle frappe', t, '\n'.join([
        bg(f'{t}-4', f'{name} s\'abat sur la cité, deux maisons s\'écroulent'),
        title_card(icon, name), skip()]))))

    boards.append(('8-carte', '8 · La carte', page('La carte', t, '\n'.join([
        bg(f'{t}-5', 'La calamité rôde encore au-dessus de la cité, deux maisons en ruines'),
        '<div class="veil" style="position: absolute; inset: 0"></div>',
        f"""<div class="sheet" style="position: absolute; left: 0; right: 0; bottom: 0; border-radius: 30px 30px 0 0; padding: 26px 24px 40px; display: flex; flex-direction: column; align-items: center; gap: 14px; text-align: center">
<span class="pill" style="width: 60px; height: 60px; border-radius: 30px; display: flex; align-items: center; justify-content: center">{svg(icon, 30, 'ic hot', None, 1.4)}</span>
<p style="margin: 0; font-size: 24px; font-weight: 600; line-height: 29px">{name}</p>
<div style="display: flex; gap: 22px; font-size: 18px; font-weight: 600">
{stat('ruine', '2', 'ic hot', 'Bâtiments en ruines')}{stat('population', '−10', 'ic hot', 'Habitants')}{stat('sablier', '+12', 'ic hot', 'Minutes au-delà de ta limite')}
</div>
<p class="dim" style="margin: 0; font-size: 15px; font-weight: 600">Elle rôde encore au-dessus de ta cité.</p>
<a href="#" class="glow" style="margin-top: 6px; width: 270px; height: 70px; border-radius: 35px; display: flex; flex-direction: column; align-items: center; justify-content: center; gap: 1px">
<span style="display: flex; align-items: center; gap: 8px; font-size: 22px; font-weight: 600; line-height: 1.1">{svg('cadenas', 20, None, None, 1.8)}Bloquer 1 h</span>
<span style="font-size: 12px; font-weight: 600; opacity: .8">Elle s'éloigne, tes ruines se relèvent</span>
</a>
<a href="#" class="pill" style="width: 160px; height: 50px; border-radius: 25px; display: flex; align-items: center; justify-content: center; font-size: 15px; font-weight: 600">Voir ma cité</a>
</div>"""]))))

    boards.append(('9-rode', '9 · Elle rôde (entre deux frappes)', page('Elle rôde', t, '\n'.join([
        bg(f'{t}-5', 'La calamité rôde au-dessus de la cité, deux maisons en ruines'),
        top_pill('1 h 12', '1 h', 'ic hot'), tier_pill('290/500', 16),
        cal_pill('La calamité rôde', '28'), build('2 ruines · 2 chantiers')]))))

    boards.append(('10-tour', '10 · La tour (rejouée au retour)', page('La tour', t, '\n'.join([
        bg(f'{t}-6', 'La foudre frappe le dernier étage de la tour'),
        title_card('foudre', 'La foudre', 'Ta tour perd son dernier étage', (3, 3), 120), skip()]))))

    boards.append(('11-lendemain', '11 · Le lendemain', page('Le lendemain', t, '\n'.join([
        bg(f'{t}-7', 'La cité au calme, des ruines et le haut de la tour cassé'),
        top_pill('0 min', '1 h'), tier_pill('265/500', 6), build('Ruines à relever')]))))

    return [(f'{t}-{k}.dc.html', title, html) for k, title, html in boards]


def lock(t):
    r = ROWS[t]
    s = r['stamp']
    notes = [
        (s[4], 'La calamité frappe ta tour : elle perd son dernier étage.', True),
        (s[3], 'Elle frappe encore : 4 bâtiments en ruines. La prochaine visera ta tour.', False),
        (s[2], 'Une calamité a frappé ta cité : 2 bâtiments en ruines. Elle reviendra plus forte.', False),
        (s[1], "Une calamité approche de ta cité. Lâche tes applis dans les 10 min pour l'éloigner.", False),
        (s[0], "Quelque chose se lève à l'horizon de ta cité.", False),
    ]
    items = []
    for when, txt, act in notes:
        a = ''
        if act:
            a = f'<a href="#" class="glow" style="align-self: flex-start; margin-top: 8px; height: 34px; padding: 0 14px; border-radius: 17px; display: flex; align-items: center; gap: 6px; font-size: 13px; font-weight: 600">{svg("cadenas", 15, None, None, 1.8)}Bloquer 1 h</a>'
        items.append(f"""<div class="notif" style="border-radius: 20px; padding: 11px 14px; display: flex; flex-direction: column">
<span style="display: flex; align-items: center; gap: 6px; font-size: 12px; font-weight: 600">{svg('spirale', 14, 'ic hot')}<span>Calamity</span><span class="dim" style="font-weight: 500; margin-left: auto">{when}</span></span>
<span style="margin-top: 3px; font-size: 14px; font-weight: 500; line-height: 18px">{txt}</span>{a}
</div>""")
    body = '\n'.join([
        bg(f'{t}-3', 'La masse sombre touche la cité, en fond d\'écran'),
        '<div class="veil" style="position: absolute; inset: 0"></div>',
        f"""<div style="position: absolute; top: 70px; left: 0; right: 0; display: flex; flex-direction: column; align-items: center" class="shade">
<span style="font-size: 16px; font-weight: 600">Mardi 8 décembre</span>
<span style="font-size: 76px; font-weight: 300; line-height: 84px">{r['clock']}</span>
</div>
<div style="position: absolute; top: 236px; left: 14px; right: 14px; display: flex; flex-direction: column; gap: 8px">
{chr(10).join(items)}
</div>"""])
    return (f'{t}-verrouille.dc.html', f'Écran verrouillé · {"jour" if t == "jour" else "nuit"}', page('Écran verrouillé', t, body))


def extra_hits():
    out = []
    out.append(('jour-seisme.dc.html', 'Le séisme (rejoué au retour)', page('Le séisme', 'jour', '\n'.join([
        bg('jour-seisme', 'Le sol se fend, deux maisons s\'écroulent'), title_card('seisme', 'Le séisme'), skip()]))))
    out.append(('nuit-crue.dc.html', 'La crue (rejouée au retour)', page('La crue', 'nuit', '\n'.join([
        bg('nuit-crue', 'Le fleuve sort de son lit et noie le fond de la cité'), title_card('crue', 'La crue'), skip()]))))
    return out


def icon_sheet():
    names = [('spirale', 'Une calamité'), ('feu', 'Pluie de feu'), ('sable', 'Tempête de sable'), ('seisme', 'Séisme'),
             ('crue', 'Crue'), ('foudre', 'Foudre'), ('ruine', 'Ruine'), ('tour', 'Étage perdu')]

    def band(theme_bg, txt, cls_label):
        cells = ''.join(
            f'<div style="display: flex; flex-direction: column; align-items: center; gap: 12px"><span style="width: 76px; height: 76px; border-radius: 38px; display: flex; align-items: center; justify-content: center" class="{cls_label}">{svg(n, 38, "ic hot", None, 1.4)}</span><span style="font-size: 15px; font-weight: 600; color: {txt}">{label}</span></div>'
            for n, label in names)
        return f'<div style="background: {theme_bg}; border-radius: 28px; padding: 30px 20px; display: grid; grid-template-columns: repeat(8, minmax(0, 1fr)); gap: 12px">{cells}</div>'
    # Une seule feuille : la bande de nuit avec le thème de nuit, la bande de jour peinte à la main.
    body = f"""<div style="position: absolute; inset: 0; padding: 40px; box-sizing: border-box; display: flex; flex-direction: column; gap: 24px; background: #0f1328">
<p style="margin: 0; font-size: 15px; font-weight: 600; color: #b9b4cc">Avant la frappe, seule la spirale. Les autres icônes n'apparaissent qu'après.</p>
{band('#1a2040', '#f3ebdd', 'pill')}
<div style="background: #f3e6cf; border-radius: 28px; padding: 30px 20px; display: grid; grid-template-columns: repeat(8, minmax(0, 1fr)); gap: 12px">
{''.join(f'<div style="display: flex; flex-direction: column; align-items: center; gap: 12px"><span style="width: 76px; height: 76px; border-radius: 38px; display: flex; align-items: center; justify-content: center; background: rgba(255,250,241,.75); border: 1px solid rgba(206,150,70,.55)">{svg(n, 38, None, None, 1.4, "color: #c9531f; filter: drop-shadow(0 0 4px rgba(255,140,80,.8))")}</span><span style="font-size: 15px; font-weight: 600; color: #3b2a1b">{label}</span></div>' for n, label in names)}
</div>
</div>"""
    return ('icones.dc.html', 'Les icônes de calamité', page('Les icônes de calamité', 'nuit', body, 1100, 580, '#0f1328'))


files = []
for t in ('jour', 'nuit'):
    files.append(row(t))
extras = [lock('jour'), lock('nuit')] + extra_hits() + [icon_sheet()]

boards, order = {}, []
for ri, rowfiles in enumerate(files):
    for i, (fn, title, html) in enumerate(rowfiles):
        name = 'Main.dc.html' if (ri == 0 and i == 0) else fn
        (OUT / name).write_text(html.replace('\r\n', '\n'), encoding='utf-8')
        boards[name] = {'x': i * 470, 'y': ri * 1264, 'w': 390, 'h': 844, 'title': title}
        order.append(name)
x = 0
for fn, title, html in extras:
    (OUT / fn).write_text(html, encoding='utf-8')
    w, h = (1100, 580) if fn == 'icones.dc.html' else (390, 844)
    boards[fn] = {'x': x, 'y': 2528, 'w': w, 'h': h, 'title': title}
    order.append(fn)
    x += w + 80

canvas = {
    'v': 3, 'createdOnFiles': {'v': 1, 'at': '2026-12-08T17:00:00Z'},
    'title': "Calamity : les phases d'une calamité", 'launch': {'view': 'canvas'}, 'pages': [],
    'boards': boards, 'order': order,
    'notes': {
        'titreJour': {'x': 0, 'y': -300, 'text': 'Jour · la tempête de sable', 'kind': 'title1', 'maxW': 5090},
        'titreNuit': {'x': 0, 'y': 964, 'text': 'Nuit · la pluie de feu', 'kind': 'title1', 'maxW': 5090},
        'titreAutres': {'x': 0, 'y': 2228, 'text': "Les notifications, les autres calamités, les icônes", 'kind': 'title1', 'maxW': 3200},
    },
    'designSystems': [],
}
(OUT / 'canvas.json').write_text(json.dumps(canvas, ensure_ascii=False, indent=2), encoding='utf-8')
print(len(order), 'artboards')
