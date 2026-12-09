# Maquettes « production et habitants » (8 déc.) : A taux visible, B récap au toucher, B au retour, C le +1 qui monte.
# Génère project/*.dc.html et project/canvas.json pour le canevas Claude (jour et nuit).
import json, os, datetime

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, 'project')
os.makedirs(OUT, exist_ok=True)

BG = {'jour': '/_blob/b8a7c003e90f206bb01fba52be7ea2ed', 'nuit': '/_blob/a069b4c751397e8caaac35907dbff2ea'}

THEME = {
    'jour': """.scr{color:#3b2a1b}
.dim{color:#74604b}
.gain{color:#137a57}
.pill{background:rgba(255,250,241,.62);backdrop-filter:blur(12px);-webkit-backdrop-filter:blur(12px);border:1px solid rgba(206,150,70,.55);color:#3b2a1b;box-shadow:0 4px 18px rgba(120,80,30,.12),inset 0 1px 0 rgba(255,255,255,.8)}
.ic{color:#c98424;filter:drop-shadow(0 0 3px rgba(255,190,90,.85))}
.glow{background:linear-gradient(#fff6e4,#f2d29a);color:#4a2e18;border:0;box-shadow:0 0 0 1px rgba(205,150,70,.45),0 6px 20px rgba(190,130,50,.3),0 0 26px rgba(255,215,150,.7),inset 0 1px 0 #fff}
.disc{background:rgba(255,250,241,.62);backdrop-filter:blur(12px);-webkit-backdrop-filter:blur(12px);border:1px solid rgba(206,150,70,.55);color:#c98424}
.track{background:rgba(120,90,50,.18)}
.fill{background:#d49a45}
.scrim{background:linear-gradient(rgba(255,247,234,.45),rgba(255,247,234,0) 24%,rgba(255,247,234,0) 72%,rgba(255,240,220,.35))}""",
    'nuit': """.scr{color:#f3ebdd}
.dim{color:#aeaac4}
.gain{color:#6fe3b4}
.pill{background:rgba(16,20,42,.55);backdrop-filter:blur(10px);-webkit-backdrop-filter:blur(10px);border:1px solid rgba(232,190,130,.38);color:#f3ebdd}
.ic{color:#eab97a;filter:drop-shadow(0 0 4px rgba(242,190,110,.6))}
.glow{background:linear-gradient(#f8e8cb,#e8c48e);color:#4a2e18;border:0;box-shadow:0 0 26px rgba(255,200,130,.55),inset 0 1px 0 rgba(255,255,255,.8)}
.disc{background:rgba(16,20,42,.5);backdrop-filter:blur(10px);-webkit-backdrop-filter:blur(10px);border:1px solid rgba(232,190,130,.4);color:#eab97a}
.track{background:rgba(240,230,210,.16)}
.fill{background:#eab97a}
.scrim{background:linear-gradient(rgba(10,12,30,.5),rgba(10,12,30,0) 24%,rgba(10,12,30,0) 72%,rgba(10,12,30,.55))}""",
}


def O(cx, cy, r):
    return f'M{cx - r} {cy}a{r} {r} 0 1 0 {2 * r} 0a{r} {r} 0 1 0 {-2 * r} 0'


# Recopiés de app/src/ui/kit/Icon.tsx (ICON_PATHS), plus le chevron du récap.
P = {
    'temps': 'M6 3h12M6 21h12M7 3c0 5 4 6 5 9-1 3-5 4-5 9M17 3c0 5-4 6-5 9 1 3 5 4 5 9M9.5 18.5h5',
    'bois': f'{O(7.5, 15.5, 3.5)}{O(7.5, 15.5, 1.2)}M5.4 12.7L14.2 6.1A3.5 3.5 0 0 1 18.4 11.7L9.6 18.3',
    'briques': 'M3 13.5h8.5v5.5H3zM12.5 13.5H21v5.5h-8.5zM7.5 7.5H16v6H7.5z',
    'population': f'{O(9, 8, 3)}M3.5 19c0-3 2.5-5 5.5-5s5.5 2 5.5 5{O(17, 9, 2.4)}M15.5 14.2c2.8-.3 5 1.6 5 4.8',
    'maison': 'M4 11l8-6 8 6M6 10v9h12v-9M10 19v-5h4v5',
    'maisonBrique': 'M4 11l8-6 8 6M6 10v9h12v-9M6 13.2h12M6 16.2h4M14 16.2h4M9 10.4v2.8M15 10.4v2.8M10 19v-3.6h4V19',
    'scierie': 'M5.2 16.5L3.7 14.1L5.9 13.5L5.6 10.8L7.8 11.2L8.7 8.6L10.5 9.9L12.5 7.9L13.5 9.9L16.1 9L16.2 11.2L19 11.5L18.1 13.5L20.5 15L18.8 16.5M10.2 16.5a1.8 1.8 0 0 1 3.6 0M2.5 16.5h19M5 16.5v4.5M19 16.5v4.5',
    'briqueterie': 'M4 19a8 8 0 0 1 16 0zM10 19v-3a2 2 0 0 1 4 0v3M13 8c1-1.2 0-2.3 1-3.5',
    'etage': 'M7 20v-7h10v7M8.5 13V9h7v4M10 9V5h4v4M5 20h14',
    'palier': 'M4 20V9l4-3 4 3 4-3 4 3v11M3 20h18M9 20v-4a3 3 0 0 1 6 0v4',
    'reglages': f'M4 7h10M18 7h2M4 17h4M12 17h8{O(16, 7, 2)}{O(10, 17, 2)}',
    'fermer': 'M6 6l12 12M18 6L6 18',
    'fleche': 'M5 12h13M13 6l6 6-6 6',
    'bas': 'M7 9.5l5 5 5-5',
    'haut': 'M7 14.5l5-5 5 5',
}


def ic(name, size=22, cls='ic', label=None):
    a = f'role="img" aria-label="{label}"' if label else 'aria-hidden="true"'
    return (f'<svg class="{cls}" width="{size}" height="{size}" viewBox="0 0 24 24" fill="none" stroke="currentColor" '
            f'stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round" {a}><path d="{P[name]}"></path></svg>')


def stat(icon, label, value, extra=''):
    return f'<span style="display: flex; align-items: center; gap: 6px">{ic(icon, label=label)}{value}</span>{extra}'


def rate_stat(icon, label, value, rate):
    return (f'<span style="display: flex; align-items: center; gap: 6px">{ic(icon, label=label)}'
            f'<span style="display: flex; flex-direction: column; line-height: 1.1">{value}'
            f'<span class="gain" style="font-size: 12px; font-weight: 600">{rate}</span></span></span>')


TIME = (f'<span style="display: flex; align-items: center; gap: 6px; flex: 1; min-width: 0">{ic("temps", label="Temps d&#39;applis aujourd&#39;hui")}'
        '<span>52 min <span class="dim">/ 1 h 30</span></span></span>')

PILL_STYLE = ('position: absolute; top: 56px; left: 16px; width: 358px; height: {h}px; box-sizing: border-box; border-radius: {r}px; '
              'display: flex; align-items: center; padding: 0 {pr}px 0 18px; gap: {g}px; font-size: 17px; font-weight: 500; white-space: nowrap')


def top_pill(kind, wood='240', brick='85', handler=''):
    """kind : plain, rates (A), toggle (B, chevron), plus (C)."""
    if kind == 'rates':
        inner = TIME + rate_stat('bois', 'Bois', wood, '+3/h') + rate_stat('briques', 'Briques', brick, '+2/h')
        return f'<div class="pill" style="{PILL_STYLE.format(h=60, r=30, pr=18, g=16)}">{inner}</div>'
    inner = TIME + stat('bois', 'Bois', wood) + stat('briques', 'Briques', brick)
    if kind == 'toggle':
        chev = ('<sc-if value="{{ open }}" hint-placeholder-val="{{ true }}">' + ic('haut', 16, 'dim') + '</sc-if>'
                '<sc-if value="{{ closed }}" hint-placeholder-val="{{ false }}">' + ic('bas', 16, 'dim') + '</sc-if>')
        return (f'<button class="pill" aria-label="Voir ce que rapporte ta cité" onClick="{{{{ toggle }}}}" '
                f'style="{PILL_STYLE.format(h=54, r=27, pr=14, g=14)}">{inner}{chev}</button>')
    if kind == 'still':
        return (f'<button class="pill" aria-label="Voir ce que rapporte ta cité" '
                f'style="{PILL_STYLE.format(h=54, r=27, pr=14, g=14)}">{inner}{ic("bas", 16, "dim")}</button>')
    return f'<div class="pill" style="{PILL_STYLE.format(h=54, r=27, pr=18, g=16)}">{inner}</div>'


def tier_pill(top=122):
    return (f'<button class="pill" aria-label="Village, 62 habitants sur 100. Voir les paliers" style="position: absolute; top: {top}px; left: 50%; '
            'transform: translateX(-50%); height: 54px; border-radius: 27px; padding: 0 14px 0 16px; display: flex; align-items: center; gap: 12px">'
            + ic('palier') +
            '<span style="display: flex; flex-direction: column; gap: 5px">'
            '<span style="display: flex; align-items: center; gap: 12px; font-size: 17px; font-weight: 500; white-space: nowrap">Village'
            f'<span class="dim" style="display: flex; align-items: center; gap: 5px; font-size: 15px">{ic("population", 18)}62/100</span></span>'
            '<span class="track" style="display: block; height: 4px; border-radius: 2px; overflow: hidden">'
            '<span class="fill" style="display: block; width: 62%; height: 100%"></span></span></span>'
            + ic('fleche', 18) + '</button>')


BOTTOM = ('<button class="glow" style="position: absolute; left: 95px; width: 200px; bottom: 44px; height: 70px; border-radius: 35px; '
          'display: flex; flex-direction: column; align-items: center; justify-content: center; gap: 1px">'
          '<span style="font-size: 22px; font-weight: 600; line-height: 1.1">Bâtir</span>'
          '<span style="font-size: 13px; font-weight: 500; opacity: .8">2 chantiers</span></button>'
          '<button class="disc" aria-label="Réglages" style="position: absolute; right: 18px; bottom: 55px; width: 48px; height: 48px; '
          'border-radius: 24px; display: flex; align-items: center; justify-content: center">' + ic('reglages', cls='') + '</button>')


def src(icon, n, label):
    return f'<span style="display: flex; align-items: center; gap: 3px" aria-label="{label}">{ic(icon, 18)}{n}</span>'


def res_row(icon, label, value, sources, rate):
    return ('<div style="display: flex; align-items: center; height: 34px; gap: 12px">'
            f'<span style="display: flex; align-items: center; gap: 7px; flex: 1; font-size: 17px; font-weight: 500">{ic(icon, label=label)}{value}</span>'
            f'<span class="dim" style="display: flex; align-items: center; gap: 10px; font-size: 15px; font-weight: 500">{sources}</span>'
            f'<span class="gain" style="width: 58px; text-align: right; font-size: 17px; font-weight: 600">{rate}</span></div>')


RECAP = ('<div class="pill" style="position: absolute; top: 118px; left: 16px; right: 16px; border-radius: 26px; '
         'padding: 8px 8px 16px 18px; display: flex; flex-direction: column">'
         '<div style="display: flex; align-items: center; justify-content: space-between">'
         '<span style="font-size: 15px; font-weight: 600">Ta cité</span>'
         '<button class="disc" aria-label="Fermer" onClick="{{ close }}" style="width: 44px; height: 44px; border-radius: 22px; '
         'display: flex; align-items: center; justify-content: center">' + ic('fermer', 20, '') + '</button></div>'
         '<div style="padding-right: 10px; display: flex; flex-direction: column">'
         + res_row('bois', 'Bois', '240', src('scierie', 1, '1 scierie'), '+3/h')
         + res_row('briques', 'Briques', '85', src('briqueterie', 1, '1 briqueterie'), '+2/h')
         + '<span class="dim" style="font-size: 13px; font-weight: 500; margin-top: 2px">Ça monte tout seul, même appli fermée.</span>'
         '<div style="display: flex; align-items: center; height: 34px; gap: 12px; margin-top: 14px">'
         f'<span style="display: flex; align-items: center; gap: 7px; flex: 1; font-size: 17px; font-weight: 500">{ic("population", label="Habitants")}62</span>'
         '<span class="dim" style="display: flex; align-items: center; gap: 10px; font-size: 15px; font-weight: 500">'
         + src('maison', 5, '5 maisons') + src('maisonBrique', 1, '1 maison de brique') + src('etage', 5, '5 étages de la tour')
         + '</span></div>'
         '<span class="dim" style="font-size: 13px; font-weight: 500; margin-top: 2px">Chaque maison et chaque étage en loge.</span>'
         '</div></div>')

RETOUR = ('<div class="pill" style="position: absolute; top: 196px; left: 50%; transform: translateX(-50%); border-radius: 28px; '
          'padding: 10px 24px 12px; display: flex; flex-direction: column; align-items: center; gap: 4px; white-space: nowrap">'
          '<span class="dim" style="font-size: 13px; font-weight: 500">Pendant ton absence</span>'
          '<span class="gain" style="display: flex; align-items: center; gap: 18px; font-size: 19px; font-weight: 600">'
          f'<span style="display: flex; align-items: center; gap: 6px">{ic("bois", label="Bois")}+18</span>'
          f'<span style="display: flex; align-items: center; gap: 6px">{ic("briques", label="Briques")}+12</span></span></div>')


def float_badge(icon, label, text, pos):
    # Le badge qui monte, et deux échos plus bas qui s'effacent : on lit le mouvement sans animation.
    ghosts = ''.join(
        f'<span class="gain" style="position: absolute; {pos}; transform: translateY({dy}px); opacity: {op}; font-size: 15px; font-weight: 600; '
        f'padding: 0 12px 0 31px; height: 32px; display: flex; align-items: center">{text}</span>'
        for dy, op in ((22, .35), (40, .15)))
    return (ghosts + f'<span class="pill gain" style="position: absolute; {pos}; height: 32px; border-radius: 16px; padding: 0 12px 0 8px; '
            f'display: flex; align-items: center; gap: 5px; font-size: 15px; font-weight: 600">{ic(icon, 18, label=label)}{text}</span>')


PLUS_PILL = ('<span class="gain" style="position: absolute; top: 114px; left: 262px; font-size: 15px; font-weight: 600">+1</span>'
             '<span class="gain" style="position: absolute; top: 128px; left: 262px; font-size: 15px; font-weight: 600; opacity: .3">+1</span>')

HEAD = """<!doctype html>
<html lang="fr">
<head>
<meta charset="utf-8">
<title>{title}</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
<link href="https://fonts.googleapis.com/css2?family=Quicksand:wght@400;500;600;700&display=swap" rel="stylesheet">
<style>
body{{margin:0;font-family:Quicksand,'Segoe UI',system-ui,sans-serif}}
button{{font:inherit;color:inherit;cursor:pointer;margin:0;padding:0;text-align:left}}
{theme}
</style>
</helmet>
<div class="scr" style="position: relative; width: 390px; height: 844px; overflow: hidden; background: {bgc}">
<img src="{bg}" alt="{alt}" style="position: absolute; inset: 0; width: 100%; height: 100%; object-fit: cover">
<div class="scrim" style="position: absolute; inset: 0"></div>
"""

TAIL = """</div>
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{{"$preview":{{"width":390,"height":844}}}}'>
class Component extends DCLogic {{
  renderVals() {{
{body}
  }}
}}
</script>
</body>
</html>
"""

STATIC = '    return {};'
TOGGLE = """    const open = !(this.state && this.state.open === false);
    return {
      open,
      closed: !open,
      toggle: () => this.setState({ open: !open }),
      close: () => this.setState({ open: false }),
    };"""


def page(title, theme, body, logic=STATIC):
    alt = 'La cité de jour, la tour au centre' if theme == 'jour' else 'La cité de nuit, la tour au centre'
    bgc = '#e9dcc4' if theme == 'jour' else '#141834'
    return (HEAD.format(title=title, theme=THEME[theme], bg=BG[theme], alt=alt, bgc=bgc)
            + body + '\n' + TAIL.format(body=logic))


def board_a(t):
    return page(f'A · taux visible · {t}', t, top_pill('rates') + tier_pill(128) + BOTTOM)


def board_b(t):
    body = (top_pill('toggle')
            + '<sc-if value="{{ closed }}" hint-placeholder-val="{{ false }}">' + tier_pill() + '</sc-if>'
            + '<sc-if value="{{ open }}" hint-placeholder-val="{{ true }}">' + RECAP + '</sc-if>'
            + BOTTOM)
    return page(f'B · récap au toucher · {t}', t, body, TOGGLE)


def board_retour(t):
    return page(f'B · au retour · {t}', t, top_pill('still', '258', '97') + tier_pill() + RETOUR + BOTTOM)


def board_c(t):
    body = (top_pill('plain', '<span class="gain">241</span>') + tier_pill()
            + float_badge('bois', 'Bois', '+1', 'left: 22px; top: 498px')
            + float_badge('briques', 'Briques', '+1', 'right: 18px; top: 480px')
            + float_badge('population', 'Habitants', '+5', 'left: 92px; top: 384px')
            + BOTTOM)
    return page(f'C · le +1 qui monte · {t}', t, body)


BOARDS = [
    # fichier, titre, fabrique, thème, colonne, rangée, interactif
    ('Main.dc.html', 'A · Taux toujours visible · jour', board_a, 'jour', 0, 0, False),
    ('B-jour.dc.html', 'B · Récap au toucher · jour', board_b, 'jour', 1, 0, True),
    ('Retour-jour.dc.html', 'B · Message au retour · jour', board_retour, 'jour', 2, 0, False),
    ('C-jour.dc.html', 'C · Le +1 qui monte · jour', board_c, 'jour', 3, 0, False),
    ('A-nuit.dc.html', 'A · Taux toujours visible · nuit', board_a, 'nuit', 0, 1, False),
    ('B-nuit.dc.html', 'B · Récap au toucher · nuit', board_b, 'nuit', 1, 1, True),
    ('Retour-nuit.dc.html', 'B · Message au retour · nuit', board_retour, 'nuit', 2, 1, False),
    ('C-nuit.dc.html', 'C · Le +1 qui monte · nuit', board_c, 'nuit', 3, 1, False),
]

canvas = {
    'v': 3,
    'createdOnFiles': {'v': 1, 'at': datetime.datetime.now(datetime.timezone.utc).strftime('%Y-%m-%dT%H:%M:%SZ')},
    'title': 'Calamity : production et habitants',
    'launch': {'view': 'canvas'},
    'pages': [],
    'boards': {},
    'order': [],
    'notes': {
        'titreJour': {'x': 0, 'y': -300, 'text': 'Jour', 'kind': 'title1', 'maxW': 1800},
        'titreNuit': {'x': 0, 'y': 964, 'text': 'Nuit', 'kind': 'title1', 'maxW': 1800},
    },
    'designSystems': [],
}

for f, title, make, t, col, row, inter in BOARDS:
    with open(os.path.join(OUT, f), 'w', encoding='utf-8', newline='\n') as fh:
        fh.write(make(t))
    entry = {'x': col * 470, 'y': row * 1264, 'w': 390, 'h': 844, 'title': title}
    if inter:
        entry['is_interactive'] = True
    canvas['boards'][f] = entry
    canvas['order'].append(f)

with open(os.path.join(OUT, 'canvas.json'), 'w', encoding='utf-8', newline='\n') as fh:
    json.dump(canvas, fh, ensure_ascii=False, indent=2)
print('ok', len(BOARDS))
