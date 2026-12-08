# Itération 3 : cinq propositions dans la famille « Lumière » (itération 2, A) et « Aujourd'hui » (l'appli),
# plus la planche de l'icône Bâtir. Steven, 8 décembre : « Le 1 et aujourd'hui sont pas mal. Refais-moi
# 5 propositions avec ce style. Et il faut faire l'icône bâtir. »
# 1 Lumière affinée : rien derrière, les coins, deux anneaux étiquetés.
# 2 Verre et lumière : les pilules de verre d'aujourd'hui, en îlots dans les coins, disque crème étiqueté.
# 3 Une ligne : une seule ligne en haut, le palier en fil d'or sur toute la largeur, Bâtir seul au centre.
# 4 Sous-titres : le haut vide, tout en bas comme des sous-titres, une rangée de trois de même hauteur.
# 5 Cadran : la Menace en cadran fin au centre, les matières de part et d'autre, disques à double anneau.
import json, os
from icones_batir import ICONES, NOMS

OUT = os.path.join(os.path.dirname(__file__), 'project')
BG = {'jour': '/_blob/1748f4327911216cf78558cfda6f24be', 'nuit': '/_blob/dfd66d9c1af386e4cc4da9a27cb252a0'}

def O(cx, cy, r):
    return f'M{cx - r} {cy}a{r} {r} 0 1 0 {2 * r} 0a{r} {r} 0 1 0 {-2 * r} 0'

P = {
    'temps': 'M6 3h12M6 21h12M7 3c0 5 4 6 5 9-1 3-5 4-5 9M17 3c0 5-4 6-5 9 1 3 5 4 5 9M9.5 18.5h5',
    'bois': f'{O(7.5, 15.5, 3.5)}{O(7.5, 15.5, 1.2)}M5.4 12.7L14.2 6.1A3.5 3.5 0 0 1 18.4 11.7L9.6 18.3',
    'briques': 'M3 13.5h8.5v5.5H3zM12.5 13.5H21v5.5h-8.5zM7.5 7.5H16v6H7.5z',
    'population': f'{O(9, 8, 3)}M3.5 19c0-3 2.5-5 5.5-5s5.5 2 5.5 5{O(17, 9, 2.4)}M15.5 14.2c2.8-.3 5 1.6 5 4.8',
    'maison': 'M4 11l8-6 8 6M6 10v9h12v-9M10 19v-5h4v5',
    'maisonBrique': 'M4 11l8-6 8 6M6 10v9h12v-9M6 13.2h12M6 16.2h4M14 16.2h4M9 10.4v2.8M15 10.4v2.8M10 19v-3.6h4V19',
    'scierie': 'M5.2 16.5L3.7 14.1L5.9 13.5L5.6 10.8L7.8 11.2L8.7 8.6L10.5 9.9L12.5 7.9L13.5 9.9L16.1 9L16.2 11.2L19 11.5L18.1 13.5L20.5 15L18.8 16.5M10.2 16.5a1.8 1.8 0 0 1 3.6 0M2.5 16.5h19M5 16.5v4.5M19 16.5v4.5',
    'etage': 'M7 20v-7h10v7M8.5 13V9h7v4M10 9V5h4v4M5 20h14',
    'chantier': 'M7 20V4h12M7 8l4-4M17 4v5M15.5 9h3v3h-3zM4 20h6',
    'menace': f'M5.5 19A3.5 3.5 0 0 1 4.2 12.3A4 4 0 0 1 8.5 6.6A4.6 4.6 0 0 1 16.4 6.8A4 4 0 0 1 19.8 12.3A3.5 3.5 0 0 1 18.5 19zM7 13Q12 8.5 17 13Q12 17.5 7 13z{O(12, 13, 2.1)}',
    'palier': 'M4 20V9l4-3 4 3 4-3 4 3v11M3 20h18M9 20v-4a3 3 0 0 1 6 0v4',
    'reglages': f'M4 7h10M18 7h2M4 17h4M12 17h8{O(16, 7, 2)}{O(10, 17, 2)}',
    'fermer': 'M6 6l12 12M18 6L6 18',
    'fleche': 'M5 12h13M13 6l6 6-6 6',
    'chevron': 'M7 9.5l5 5 5-5',
    'haut': 'M7 14.5l5-5 5 5',
    'batir': ICONES['marteau-truelle'],
}
MARKS = [(114, 354), (148, 336), (197, 328), (238, 339), (280, 374)]
TAG = (251, 308)
ITEMS = [
    ('etage', 'Étage 13', [('briques', 90), ('temps', 65)], ('population', '+5'), 'on'),
    ('maisonBrique', 'Maison de brique', [('bois', 40), ('briques', 30), ('temps', 45)], ('population', '+7'), 'up'),
    ('maison', 'Maison', [('bois', 40), ('temps', 25)], ('population', '+5'), ''),
    ('scierie', 'Scierie', [('bois', 40), ('temps', 25)], ('bois', '+3/h'), ''),
]

PAL = {
    'jour': dict(tx='#2E2216', dim='#5E4E3B', halo='rgba(255,246,228,.95)', ic='#A8691E', ig='rgba(255,190,100,.6)',
                 accg='rgba(255,190,100,.45)', gain='#1B7455', veil='255,243,224', ring='rgba(46,34,22,.38)',
                 gl='rgba(252,241,222,.58)', gb='rgba(176,122,52,.42)', sh='rgba(250,239,219,.84)', se='rgba(176,122,52,.5)',
                 cd='rgba(255,250,240,.5)', cb='rgba(176,122,52,.24)', db='rgba(168,106,30,.55)',
                 c1='#FFF4DE', c2='#EDC98C', cg='rgba(224,160,70,.42)', track='rgba(110,80,40,.18)', onacc='#FFF7EA'),
    'nuit': dict(tx='#F4EDE2', dim='#BDB6C9', halo='rgba(6,8,22,.92)', ic='#EAB97A', ig='rgba(242,190,110,.65)',
                 accg='rgba(255,200,130,.38)', gain='#7FE3BC', veil='8,10,26', ring='rgba(244,237,226,.42)',
                 gl='rgba(16,20,42,.58)', gb='rgba(232,190,130,.4)', sh='rgba(14,17,36,.8)', se='rgba(240,200,140,.55)',
                 cd='rgba(255,245,225,.06)', cb='rgba(240,225,200,.14)', db='rgba(234,185,122,.6)',
                 c1='#F8E8CB', c2='#E8C48E', cg='rgba(255,200,130,.45)', track='rgba(240,230,210,.16)', onacc='#2A1D10'),
}
FONT = {
    'jost': ('family=Jost:wght@300;400;500', 'Jost'),
    'quick': ('family=Quicksand:wght@400;500;600;700', 'Quicksand'),
}

def ic(name, size, cls='ic', sw=None, style=''):
    s = (f'stroke-width: {sw}; ' if sw else '') + style
    st = f' style="{s}"' if s else ''
    return f'<svg class="{cls}" width="{size}" height="{size}" viewBox="-1 -1 26 26" aria-hidden="true"{st}><path d="{P[name]}"></path></svg>'

def css(t, font):
    v = PAL[t]
    return f'''body{{font-family:{FONT[font][1]},system-ui,sans-serif}}
.ph{{position:relative;width:390px;height:844px;overflow:hidden;color:{v['tx']};background:#111}}
.h{{text-shadow:0 0 10px {v['halo']},0 0 3px {v['halo']}}}
.ic{{fill:none;stroke:{v['ic']};stroke-width:1.5;stroke-linecap:round;stroke-linejoin:round;filter:drop-shadow(0 0 2px {v['ig']});flex:none}}
.ic.g{{stroke:{v['gain']};filter:none}}
.ink{{fill:none;stroke:#4A2E18;stroke-width:1.7;stroke-linecap:round;stroke-linejoin:round;flex:none}}
.cap{{font-size:10px;line-height:14px;letter-spacing:.32em;text-transform:uppercase;font-weight:500}}
.dim{{color:{v['dim']}}}.acc{{color:{v['ic']}}}.gn{{color:{v['gain']}}}
.r{{display:flex;align-items:center}}
.gl{{background:{v['gl']};border:1px solid {v['gb']};backdrop-filter:blur(18px) saturate(1.15);-webkit-backdrop-filter:blur(18px) saturate(1.15);box-sizing:border-box}}
.pill{{display:flex;align-items:center;border-radius:999px;box-sizing:border-box}}
.disc{{border-radius:50%;display:flex;align-items:center;justify-content:center;box-sizing:border-box}}
.gl.disc{{border-color:{v['db']}}}
.ring{{border-radius:50%;border:1px solid {v['ring']};display:flex;align-items:center;justify-content:center;box-sizing:border-box;background:radial-gradient(circle,rgba({v['veil']},.35),rgba({v['veil']},0) 72%)}}
.ring.p{{border:1.5px solid {v['ic']};background:radial-gradient(circle,{v['accg']},rgba(0,0,0,0) 70%);box-shadow:0 0 16px {v['accg']}}}
.ring.d{{border-style:dashed;border-color:{v['ic']}}}
.cream{{background:linear-gradient({v['c1']},{v['c2']});box-shadow:0 0 24px {v['cg']};color:#4A2E18}}
.sheet{{position:absolute;left:0;right:0;bottom:0;background:{v['sh']};border-top:1px solid {v['se']};border-radius:30px 30px 0 0;backdrop-filter:blur(18px);-webkit-backdrop-filter:blur(18px);box-sizing:border-box}}
.bar{{display:block;height:4px;border-radius:2px;background:{v['track']};overflow:hidden}}.bar span{{display:block;height:4px;border-radius:2px;background:{v['ic']}}}
.hair{{display:block;height:1px;background:{v['ring']}}}.hair span{{display:block;height:1px;background:{v['ic']};box-shadow:0 0 6px {v['ic']}}}
.am{{display:inline-flex;align-items:center;gap:3px}}
.cnt{{position:absolute;top:-4px;right:-4px;min-width:22px;height:22px;border-radius:11px;background:{v['tx']};color:{'#2B1C10' if t == 'nuit' else '#FFF4DE'};font-size:12px;font-weight:600;line-height:22px;text-align:center;box-sizing:border-box;padding:0 6px}}'''

def page(title, t, font, body, w=390, h=844, bgc='#111'):
    return f'''<!doctype html>
<html lang="fr">
<head>
<meta charset="utf-8">
<title>{title}</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
<link href="https://fonts.googleapis.com/css2?{FONT[font][0]}&amp;display=swap" rel="stylesheet">
<style>
body{{margin:0}}
button{{font:inherit;color:inherit;padding:0;margin:0;border:0;background:none;cursor:pointer}}
{css(t, font)}
</style>
</helmet>
<div class="ph" style="width: {w}px; height: {h}px; background: {bgc}">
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
'''

def bg(kind, top=0):
    alt = 'La tour et la cité dans le désert, la nuit' if kind == 'nuit' else 'La tour et la cité dans le désert, de jour'
    img = f'<img src="{BG[kind]}" alt="{alt}" style="position: absolute; left: 0; top: {top}px; width: 390px; height: 845px">'
    if top < 0:  # la cité remontée : le sable continue en miroir sous l'image
        img += f'\n<img src="{BG[kind]}" alt="" style="position: absolute; left: 0; top: {top + 844}px; width: 390px; height: 845px; transform: scaleY(-1)">'
    return img

def veil(t, a, b, top_end=26, bot_start=66):
    v = PAL[t]['veil']
    return (f'<div aria-hidden="true" style="position: absolute; inset: 0; background: linear-gradient(rgba({v},{a}) 0%, '
            f'rgba({v},0) {top_end}%, rgba({v},0) {bot_start}%, rgba({v},{b}) 100%)"></div>')

def cost_line(cost, size=12, gap=6):
    return ''.join(f'<span class="am" style="gap: 2px">{ic(i, size)}{n}</span>' for i, n in cost)

def gain_line(g, size=12):
    gi, gt = g
    return f'<span class="am gn">{gt}{ic(gi, size, "ic g")}</span>'

def tray_rings(t, top=506, glass=False):
    """Bâtir en anneaux : sur un voile (Lumière) ou dans le panneau de verre (Verre et lumière)."""
    v = PAL[t]
    items = []
    for icon, name, cost, g, state in ITEMS:
        ring = {'on': 'ring p', 'up': 'ring d'}.get(state, 'ring')
        items.append(f'''<button aria-label="{name}" style="flex: none; width: 100px; display: flex; flex-direction: column; align-items: center; gap: 6px; text-align: center">
<span class="{ring}" style="width: 64px; height: 64px">{ic(icon, 30)}</span>
<span style="font-size: 14px; line-height: 18px; height: 36px; display: flex; align-items: center">{name}</span>
<span class="dim" style="font-size: 11.5px; line-height: 16px; display: flex; gap: 6px">{cost_line(cost)}</span>
<span style="font-size: 12px; line-height: 16px">{gain_line(g)}</span>
</button>''')
    if glass:
        wrap = f'<div class="sheet" style="top: {top - 18}px"></div>'
        head = f'<span style="font-size: 22px; font-weight: 600; flex: 1">Bâtir</span>'
        close = f'<button class="gl disc" aria-label="Fermer Bâtir" style="width: 44px; height: 44px">{ic("fermer", 18)}</button>'
        primary = f'''<button class="cream pill" style="height: 58px; margin-right: 24px; flex-direction: column; justify-content: center"><span style="font-size: 19px; font-weight: 600; line-height: 23px">Reprendre</span><span style="font-size: 13px; font-weight: 500; opacity: .75">Maison de brique</span></button>'''
    else:
        wrap = (f'<div aria-hidden="true" style="position: absolute; left: 0; right: 0; bottom: 0; top: {top - 86}px; '
                f'background: linear-gradient(rgba({v["veil"]},0) 0%, rgba({v["veil"]},.86) 24%, rgba({v["veil"]},.95) 100%)"></div>')
        head = '<span class="cap" style="font-size: 12px; letter-spacing: .42em; flex: 1">Bâtir</span>'
        close = f'<button class="ring" aria-label="Fermer Bâtir" style="width: 44px; height: 44px">{ic("fermer", 18)}</button>'
        primary = f'''<button style="height: 54px; margin-right: 24px; border-radius: 27px; background: {v['ic']}; color: {v['onacc']}; display: flex; flex-direction: column; align-items: center; justify-content: center; box-shadow: 0 0 22px {v['accg']}"><span class="cap" style="font-size: 13px; letter-spacing: .3em; padding-left: .3em">Reprendre</span><span style="font-size: 12px; line-height: 16px; opacity: .8">Maison de brique</span></button>'''
    return f'''{wrap}
<div style="position: absolute; left: 24px; right: 0; top: {top}px; bottom: 28px; display: flex; flex-direction: column; gap: 14px">
<div class="r" style="gap: 14px; height: 44px; padding-right: 24px">{head}
<span class="am" style="font-size: 14px; gap: 4px">{ic('chantier', 16)}2</span><span class="am" style="font-size: 14px; gap: 4px">{ic('temps', 16)}38</span>{close}</div>
<div style="display: flex; gap: 14px; overflow: hidden">
{chr(10).join(items)}
</div>
{primary}
</div>'''

# =====================================================================
# 1 · Lumière affinée
# =====================================================================
def p1_top(t):
    v = PAL[t]
    return f'''<button class="h" aria-label="Menace 34 sur 100. Voir ce que rapporte ta cité" style="position: absolute; left: 24px; top: 50px; display: flex; flex-direction: column; align-items: flex-start">
<span class="cap dim">Menace</span>
<span class="r" style="gap: 8px">{ic('menace', 24)}<span style="font-size: 42px; line-height: 48px; font-weight: 300">34</span></span>
</button>
<div class="h" style="position: absolute; right: 24px; top: 56px; display: flex; flex-direction: column; align-items: flex-end; gap: 8px; font-size: 18px; line-height: 22px">
<span class="r" style="gap: 8px">85{ic('bois', 18)}</span>
<span class="r" style="gap: 8px">67{ic('briques', 18)}</span>
</div>
<button class="h" aria-label="Bourg, 162 habitants sur 250. Voir les paliers" style="position: absolute; left: 137px; top: 58px; width: 116px; padding: 10px 0 11px; border: 1px solid {v['ring']}; border-radius: 30px; display: flex; flex-direction: column; align-items: center; gap: 6px">
<span class="cap" style="letter-spacing: .4em; padding-left: .4em">Bourg</span>
<span class="hair" style="width: 64px"><span style="width: 41%"></span></span>
<span class="dim r" style="font-size: 12px; line-height: 14px; gap: 4px">{ic('population', 13)}162 / 250</span>
</button>'''

def p1_home(t):
    return '\n'.join([bg(t), veil(t, .72, .6), p1_top(t), f'''<div style="position: absolute; left: 26px; bottom: 36px; display: flex; flex-direction: column; align-items: center; gap: 8px">
<button class="ring p" aria-label="Bâtir, 2 chantiers" style="position: relative; width: 64px; height: 64px">{ic('batir', 30)}<span class="h acc" style="position: absolute; top: -8px; right: -12px; font-size: 14px">2</span></button>
<span class="cap h acc">Bâtir</span>
</div>
<div style="position: absolute; right: 26px; bottom: 36px; display: flex; flex-direction: column; align-items: center; gap: 8px">
<button class="ring h" aria-label="Réglages" style="width: 64px; height: 64px">{ic('reglages', 24)}</button>
<span class="cap h dim">Réglages</span>
</div>'''])

def p1_batir():
    t = 'jour'
    v = PAL[t]
    marks = '\n'.join(
        f'<button aria-label="Améliorer ce bâtiment" style="position: absolute; left: {x - 14}px; top: {y - 22}px; width: 28px; height: 46px; display: flex; flex-direction: column; align-items: center">'
        f'<span class="ring p" style="width: 24px; height: 24px; background: rgba({v["veil"]},.55)">{ic("haut", 14, sw=2.2)}</span>'
        f'<span style="width: 1px; height: 18px; background: linear-gradient({v["ic"]}, rgba(0,0,0,0))"></span></button>'
        for x, y in MARKS)
    tag = f'<span class="h r" style="position: absolute; left: {TAG[0] - 20}px; top: {TAG[1] - 11}px; gap: 4px; font-size: 15px; line-height: 22px">{ic("temps", 15)}13</span>'
    return '\n'.join([bg(t, -170), veil(t, .72, 0), p1_top(t), marks, tag, tray_rings(t)])

# =====================================================================
# 2 · Verre et lumière
# =====================================================================
def p2_top():
    return f'''<button class="gl pill" aria-label="Menace 34 sur 100" style="position: absolute; left: 16px; top: 56px; height: 52px; padding: 0 18px 0 14px; gap: 8px">{ic('menace', 24)}<span style="font-size: 22px; line-height: 26px; font-weight: 500">34</span></button>
<button class="gl pill" aria-label="Voir ce que rapporte ta cité" style="position: absolute; right: 16px; top: 56px; height: 52px; padding: 0 14px 0 18px; gap: 14px">
<span class="r" style="gap: 6px">{ic('bois', 20)}<span style="font-size: 17px; font-weight: 500">85</span></span>
<span class="r" style="gap: 6px">{ic('briques', 20)}<span style="font-size: 17px; font-weight: 500">67</span></span>{ic('chevron', 16, style='margin-left: -6px')}
</button>
<button class="gl pill" aria-label="Bourg, 162 habitants sur 250. Voir les paliers" style="position: absolute; left: 50%; transform: translateX(-50%); top: 120px; height: 44px; padding: 0 14px; gap: 10px; white-space: nowrap">
{ic('palier', 20)}<span style="font-size: 15px; font-weight: 600">Bourg</span><span class="bar" style="width: 36px"><span style="width: 41%"></span></span><span class="am" style="font-size: 13px; font-weight: 500">{ic('population', 16)}162/250</span>{ic('fleche', 16)}
</button>'''

def p2_home(t):
    return '\n'.join([bg(t), veil(t, .3, .36), p2_top(), f'''<div style="position: absolute; left: 24px; bottom: 32px; display: flex; flex-direction: column; align-items: center; gap: 6px">
<button class="cream disc" aria-label="Bâtir, 2 chantiers" style="position: relative; width: 64px; height: 64px">{ic('batir', 30, 'ink')}<span class="cnt">2</span></button>
<span class="h" style="font-size: 13px; font-weight: 600">Bâtir</span>
</div>
<div style="position: absolute; right: 24px; bottom: 32px; display: flex; flex-direction: column; align-items: center; gap: 6px">
<button class="gl disc" aria-label="Réglages" style="width: 64px; height: 64px">{ic('reglages', 24)}</button>
<span class="h dim" style="font-size: 13px; font-weight: 600">Réglages</span>
</div>'''])

def p2_batir():
    t = 'jour'
    marks = '\n'.join(
        f'<button class="gl disc" aria-label="Améliorer ce bâtiment" style="position: absolute; left: {x - 16}px; top: {y - 16}px; width: 32px; height: 32px; box-shadow: 0 2px 6px rgba(60,40,20,.18)">{ic("haut", 20, sw=2)}</button>'
        for x, y in MARKS)
    tag = f'<span class="gl pill" style="position: absolute; left: {TAG[0] - 30}px; top: {TAG[1] - 14}px; width: 60px; height: 28px; justify-content: center; gap: 4px; font-size: 14px; font-weight: 500">{ic("temps", 16)}13</span>'
    return '\n'.join([bg(t, -170), veil(t, .3, 0), p2_top(), marks, tag, tray_rings(t, top=516, glass=True)])

# =====================================================================
# 3 · Une ligne
# =====================================================================
def p3_top(t):
    return f'''<button class="h r" aria-label="Menace 34, bois 85, briques 67. Voir ce que rapporte ta cité" style="position: absolute; left: 24px; top: 58px; gap: 18px; font-size: 18px; line-height: 24px">
<span class="r" style="gap: 6px">{ic('menace', 20)}34</span><span class="r" style="gap: 6px">{ic('bois', 18)}85</span><span class="r" style="gap: 6px">{ic('briques', 18)}67</span>
</button>
<button class="ring h" aria-label="Réglages" style="position: absolute; right: 20px; top: 48px; width: 44px; height: 44px">{ic('reglages', 20)}</button>
<button aria-label="Bourg, 162 habitants sur 250. Voir les paliers" style="position: absolute; left: 24px; right: 24px; top: 100px; height: 36px; display: flex; flex-direction: column; gap: 7px">
<span class="hair" style="align-self: stretch"><span style="width: 41%"></span></span>
<span class="r h" style="align-self: stretch; justify-content: space-between"><span class="cap">Bourg</span><span class="cap dim r" style="gap: 6px">{ic('population', 12)}162 / 250</span></span>
</button>'''

def p3_home(t):
    return '\n'.join([bg(t), veil(t, .68, .55), p3_top(t), f'''<div style="position: absolute; left: 157px; bottom: 34px; width: 76px; display: flex; flex-direction: column; align-items: center; gap: 10px">
<button class="ring p" aria-label="Bâtir, 2 chantiers" style="position: relative; width: 76px; height: 76px">{ic('batir', 36)}<span class="h acc" style="position: absolute; top: -6px; right: -14px; font-size: 15px">2</span></button>
<span class="cap h acc" style="letter-spacing: .4em; padding-left: .4em">Bâtir</span>
</div>'''])

def p3_batir():
    t = 'jour'
    v = PAL[t]
    marks = '\n'.join(
        f'<button aria-label="Améliorer ce bâtiment" style="position: absolute; left: {x - 16}px; top: {y - 20}px; width: 32px; height: 40px">'
        f'<span style="position: absolute; left: 9px; top: 2px; display: flex">{ic("haut", 14, sw=2.4)}</span>'
        f'<span style="position: absolute; left: 12px; top: 20px; width: 8px; height: 8px; border-radius: 4px; background: #FFF0CF; box-shadow: 0 0 6px 2px rgba(255,190,90,.9), 0 0 16px 6px rgba(255,180,70,.45)"></span></button>'
        for x, y in MARKS)
    tag = f'<span class="h r" style="position: absolute; left: {TAG[0] - 20}px; top: {TAG[1] - 11}px; gap: 4px; font-size: 15px; line-height: 22px">{ic("temps", 15)}13</span>'
    def side(icon, x, cls, name):
        return (f'<button class="{cls}" aria-label="{name}" style="position: absolute; left: {x - 28}px; top: 586px; width: 56px; height: 56px; opacity: .75">{ic(icon, 26)}</button>')
    return '\n'.join([bg(t, -170), veil(t, .68, 0), p3_top(t), marks, tag, f'''<div aria-hidden="true" style="position: absolute; left: 0; right: 0; bottom: 0; top: 420px; background: linear-gradient(rgba({v['veil']},0) 0%, rgba({v['veil']},.86) 24%, rgba({v['veil']},.95) 100%)"></div>
<span class="cap" style="position: absolute; left: 0; right: 0; top: 514px; text-align: center; font-size: 12px; letter-spacing: .42em; padding-left: .42em">Bâtir</span>
<span class="r dim" style="position: absolute; left: 0; right: 0; top: 534px; justify-content: center; gap: 14px; font-size: 13px"><span class="am" style="gap: 4px">{ic('chantier', 14)}2</span><span class="am" style="gap: 4px">{ic('temps', 14)}38</span></span>
<button class="ring" aria-label="Fermer Bâtir" style="position: absolute; right: 20px; top: 506px; width: 40px; height: 40px">{ic('fermer', 16)}</button>
{side('maison', 80, 'ring', 'Maison')}
<button class="ring p" aria-label="Étage 13" style="position: absolute; left: 153px; top: 572px; width: 84px; height: 84px">{ic('etage', 40)}</button>
{side('maisonBrique', 310, 'ring d', 'Maison de brique')}
<span style="position: absolute; left: 0; right: 0; top: 666px; text-align: center; font-size: 19px; line-height: 24px">Étage 13</span>
<span class="r dim" style="position: absolute; left: 0; right: 0; top: 692px; justify-content: center; gap: 10px; font-size: 13px">{cost_line([('briques', 90), ('temps', 65)], 14)}<span style="font-size: 13px">{gain_line(('population', '+5'), 14)}</span></span>
<button style="position: absolute; left: 48px; right: 48px; top: 730px; height: 54px; border-radius: 27px; background: {v['ic']}; color: {v['onacc']}; display: flex; flex-direction: column; align-items: center; justify-content: center; box-shadow: 0 0 22px {v['accg']}"><span class="cap" style="font-size: 13px; letter-spacing: .3em; padding-left: .3em">Reprendre</span><span style="font-size: 12px; line-height: 16px; opacity: .8">Maison de brique</span></button>'''])

# =====================================================================
# 4 · Sous-titres
# =====================================================================
def arc(size, r, frac, t, sw=2):
    v = PAL[t]
    c = 2 * 3.14159 * r
    m = size / 2
    return (f'<svg width="{size}" height="{size}" viewBox="0 0 {size} {size}" aria-hidden="true" style="position: absolute; left: 0; top: 0">'
            f'<circle cx="{m}" cy="{m}" r="{r}" fill="none" stroke="{v["ring"]}" stroke-width="1"></circle>'
            f'<circle cx="{m}" cy="{m}" r="{r}" fill="none" stroke="{v["ic"]}" stroke-width="{sw}" stroke-linecap="round" stroke-dasharray="{c * frac:.1f} {c:.1f}" transform="rotate(-90 {m} {m})" style="filter: drop-shadow(0 0 3px {v["ig"]})"></circle></svg>')

def p4_stats(top=None, bottom=None):
    pos = f'top: {top}px' if top is not None else f'bottom: {bottom}px'
    return f'''<button class="h r" aria-label="Menace 34, bois 85, briques 67. Voir ce que rapporte ta cité" style="position: absolute; left: 0; right: 0; {pos}; justify-content: center; gap: 22px; font-size: 17px; line-height: 22px; font-weight: 500">
<span class="r" style="gap: 6px">{ic('menace', 20)}34</span><span class="r" style="gap: 6px">{ic('bois', 18)}85</span><span class="r" style="gap: 6px">{ic('briques', 18)}67</span>
</button>'''

def p4_home(t):
    return '\n'.join([bg(t), veil(t, .18, .72, 14, 58), p4_stats(bottom=118), f'''<div style="position: absolute; left: 20px; right: 20px; bottom: 40px; height: 56px; display: flex; align-items: center; justify-content: space-between">
<button class="gl disc" aria-label="Bourg, 162 habitants sur 250. Voir les paliers" style="position: relative; width: 56px; height: 56px">{arc(56, 25, .41, t)}{ic('palier', 22)}</button>
<button class="cream pill" aria-label="Bâtir, 2 chantiers" style="position: relative; height: 56px; width: 184px; justify-content: center; gap: 10px">{ic('batir', 26, 'ink')}<span style="font-size: 19px; font-weight: 600">Bâtir</span><span class="cnt" style="position: static; margin-left: 2px">2</span></button>
<button class="gl disc" aria-label="Réglages" style="width: 56px; height: 56px">{ic('reglages', 22)}</button>
</div>'''])

def p4_batir():
    t = 'jour'
    v = PAL[t]
    marks = '\n'.join(
        f'<button class="cream" aria-label="Améliorer ce bâtiment" style="position: absolute; left: {x - 14}px; top: {y - 10}px; width: 28px; height: 20px; border-radius: 10px; display: flex; align-items: center; justify-content: center; box-shadow: 0 0 10px {v["cg"]}, 0 2px 4px rgba(60,40,20,.25)">{ic("haut", 14, "ink", sw=2.4)}</button>'
        for x, y in MARKS)
    tag = f'<span class="cream pill" style="position: absolute; left: {TAG[0] - 24}px; top: {TAG[1] - 11}px; height: 22px; padding: 0 8px 0 6px; gap: 3px; font-size: 13px; font-weight: 600">{ic("temps", 13, "ink")}13</span>'
    rows = []
    for icon, name, cost, g, state in ITEMS:
        edge = {'on': f'border: 1.5px solid {v["ic"]}; box-shadow: 0 0 14px {v["accg"]}', 'up': f'border: 1.5px dashed {v["ic"]}'}.get(state, '')
        sub = '<span class="dim" style="font-size: 12px; line-height: 15px">sur une maison</span>' if state == 'up' else ''
        rows.append(f'''<button class="gl pill" aria-label="{name}" style="height: 52px; padding: 0 16px 0 14px; gap: 12px; text-align: left; {edge}">
{ic(icon, 24)}<span style="flex: 1; display: flex; flex-direction: column"><span style="font-size: 15px; line-height: 19px; font-weight: 600">{name}</span>{sub}</span>
<span style="display: flex; flex-direction: column; align-items: flex-end; gap: 1px; font-size: 13px; font-weight: 500"><span class="r" style="gap: 6px">{cost_line(cost, 13)}</span>{gain_line(g, 13)}</span>
</button>''')
    return '\n'.join([bg(t, -170), veil(t, .3, 0), p4_stats(top=60), marks, tag, f'''<div aria-hidden="true" style="position: absolute; left: 0; right: 0; bottom: 0; top: 420px; background: linear-gradient(rgba({v['veil']},0) 0%, rgba({v['veil']},.7) 22%, rgba({v['veil']},.88) 100%)"></div>
<div style="position: absolute; left: 16px; right: 16px; top: 452px; bottom: 26px; display: flex; flex-direction: column; gap: 8px">
<div class="r" style="gap: 12px; height: 44px; padding-left: 6px"><span style="font-size: 22px; font-weight: 600; flex: 1">Bâtir</span><span class="am" style="font-size: 14px; font-weight: 500; gap: 4px">{ic('chantier', 16)}2</span><span class="am" style="font-size: 14px; font-weight: 500; gap: 4px">{ic('temps', 16)}38</span><button class="gl disc" aria-label="Fermer Bâtir" style="width: 44px; height: 44px">{ic('fermer', 18)}</button></div>
{chr(10).join(rows)}
<button class="cream pill" style="height: 56px; margin-top: 6px; flex-direction: column; justify-content: center"><span style="font-size: 19px; font-weight: 600; line-height: 23px">Reprendre</span><span style="font-size: 13px; font-weight: 500; opacity: .75">Maison de brique</span></button>
</div>'''])

# =====================================================================
# 5 · Cadran
# =====================================================================
def p5_top(t):
    v = PAL[t]
    return f'''<button aria-label="Menace 34 sur 100. Voir ce que rapporte ta cité" style="position: absolute; left: 147px; top: 44px; width: 96px; height: 96px; border-radius: 48px; background: radial-gradient(circle, rgba({v['veil']},.5), rgba({v['veil']},0) 70%)">
{arc(96, 44, .34, t)}
<span class="h" style="position: absolute; left: 0; right: 0; top: 22px; text-align: center; font-size: 34px; line-height: 38px; font-weight: 300">34</span>
<span class="h cap dim" style="position: absolute; left: 0; right: 0; top: 60px; text-align: center; font-size: 8px; letter-spacing: .3em; padding-left: .3em">Menace</span>
</button>
<div class="h" style="position: absolute; left: 62px; top: 66px; width: 60px; display: flex; flex-direction: column; align-items: center; gap: 4px; font-size: 18px; line-height: 22px">{ic('bois', 20)}85</div>
<div class="h" style="position: absolute; right: 62px; top: 66px; width: 60px; display: flex; flex-direction: column; align-items: center; gap: 4px; font-size: 18px; line-height: 22px">{ic('briques', 20)}67</div>
<button class="h" aria-label="Bourg, 162 habitants sur 250. Voir les paliers" style="position: absolute; left: 125px; top: 146px; width: 140px; display: flex; flex-direction: column; align-items: center; gap: 5px">
<span class="cap" style="letter-spacing: .4em; padding-left: .4em">Bourg</span>
<span class="hair" style="width: 80px"><span style="width: 41%"></span></span>
<span class="cap dim r" style="gap: 5px; letter-spacing: .12em">{ic('population', 12)}162 / 250</span>
</button>'''

def p5_disc(inner_cls, icon, label, t, cnt=False):
    v = PAL[t]
    ink = 'ink' if 'cream' in inner_cls else 'ic'
    c = '<span class="cnt">2</span>' if cnt else ''
    return (f'<span style="width: 78px; height: 78px; border-radius: 39px; border: 1px solid {v["ring"]}; display: flex; align-items: center; justify-content: center; box-sizing: border-box">'
            f'<button class="{inner_cls} disc" aria-label="{label}" style="position: relative; width: 62px; height: 62px">{ic(icon, 28, ink)}{c}</button></span>')

def p5_home(t):
    return '\n'.join([bg(t), veil(t, .6, .5), p5_top(t),
                      f'<div style="position: absolute; left: 20px; bottom: 34px">{p5_disc("cream", "batir", "Bâtir, 2 chantiers", t, True)}</div>',
                      f'<div style="position: absolute; right: 20px; bottom: 34px">{p5_disc("gl", "reglages", "Réglages", t)}</div>'])

def p5_batir():
    t = 'jour'
    v = PAL[t]
    marks = '\n'.join(
        f'<button aria-label="Améliorer ce bâtiment" style="position: absolute; left: {x - 14}px; top: {y - 14}px; width: 28px; height: 28px; border-radius: 14px; border: 1px solid {v["ic"]}; background: rgba({v["veil"]},.4); display: flex; align-items: center; justify-content: center; box-sizing: border-box">'
        f'<span class="cream" style="width: 16px; height: 16px; border-radius: 8px; display: flex; align-items: center; justify-content: center; box-shadow: 0 0 10px {v["cg"]}">{ic("haut", 11, "ink", sw=3)}</span></button>'
        for x, y in MARKS)
    tag = f'<span class="gl pill" style="position: absolute; left: {TAG[0] - 30}px; top: {TAG[1] - 14}px; width: 60px; height: 28px; justify-content: center; gap: 4px; font-size: 14px">{ic("temps", 16)}13</span>'
    tiles = []
    for icon, name, cost, g, state in ITEMS:
        edge = {'on': f'border: 1.5px solid {v["ic"]}; box-shadow: 0 0 14px {v["accg"]}, inset 0 0 12px {v["accg"]}',
                'up': f'border: 1px dashed {v["ic"]}'}.get(state, f'border: 1px solid {v["ring"]}')
        tiles.append(f'''<button aria-label="{name}" style="flex: none; width: 132px; min-height: 148px; border-radius: 20px; padding: 12px; box-sizing: border-box; display: flex; flex-direction: column; align-items: flex-start; gap: 4px; text-align: left; {edge}">
{ic(icon, 30, style='margin-bottom: 4px')}<span style="font-size: 15px; line-height: 19px">{name}</span>
<span class="dim" style="display: flex; flex-wrap: wrap; gap: 2px 6px; font-size: 12.5px">{cost_line(cost, 13)}</span>
<span style="font-size: 12.5px">{gain_line(g, 13)}</span>
</button>''')
    return '\n'.join([bg(t, -170), veil(t, .6, 0), p5_top(t), marks, tag, f'''<div class="sheet" style="top: 500px; padding: 18px 20px 24px; display: flex; flex-direction: column; gap: 14px">
<div class="r" style="gap: 14px; height: 44px"><span class="cap" style="font-size: 12px; letter-spacing: .42em; flex: 1">Bâtir</span><span class="am" style="font-size: 14px; gap: 4px">{ic('chantier', 16)}2</span><span class="am" style="font-size: 14px; gap: 4px">{ic('temps', 16)}38</span><button class="ring" aria-label="Fermer Bâtir" style="width: 44px; height: 44px">{ic('fermer', 18)}</button></div>
<div style="display: flex; gap: 10px; margin-right: -20px; overflow: hidden">
{chr(10).join(tiles)}
</div>
<button class="cream pill" style="height: 56px; flex-direction: column; justify-content: center"><span class="cap" style="font-size: 13px; letter-spacing: .3em; padding-left: .3em; font-weight: 600">Reprendre</span><span style="font-size: 12px; opacity: .75">Maison de brique</span></button>
</div>'''])

# =====================================================================
# La planche de l'icône Bâtir
# =====================================================================
def planche():
    n, d = PAL['nuit'], PAL['jour']
    rows = []
    for i, (k, path) in enumerate(ICONES.items(), 1):
        def sw(pal, bgc):
            cells = ''.join(
                f'<svg width="{s}" height="{s}" viewBox="-1 -1 26 26" aria-hidden="true" style="fill: none; stroke: {pal["ic"]}; stroke-width: 1.5; stroke-linecap: round; stroke-linejoin: round; filter: drop-shadow(0 0 2px {pal["ig"]})"><path d="{path}"></path></svg>'
                for s in (22, 34, 56))
            return f'<div style="width: 220px; height: 96px; border-radius: 16px; background: {bgc}; display: flex; align-items: center; justify-content: space-evenly">{cells}</div>'
        ctx = (f'<div style="width: 250px; height: 96px; border-radius: 16px; background: #141A33; display: flex; align-items: center; justify-content: space-evenly">'
               f'<span style="width: 62px; height: 62px; border-radius: 31px; border: 1.5px solid {n["ic"]}; box-shadow: 0 0 16px {n["accg"]}; background: radial-gradient(circle,{n["accg"]},rgba(0,0,0,0) 70%); display: flex; align-items: center; justify-content: center; box-sizing: border-box">'
               f'<svg width="30" height="30" viewBox="-1 -1 26 26" aria-hidden="true" style="fill: none; stroke: {n["ic"]}; stroke-width: 1.5; stroke-linecap: round; stroke-linejoin: round; filter: drop-shadow(0 0 2px {n["ig"]})"><path d="{path}"></path></svg></span>'
               f'<span style="width: 62px; height: 62px; border-radius: 31px; background: linear-gradient({n["c1"]},{n["c2"]}); box-shadow: 0 0 22px {n["cg"]}; display: flex; align-items: center; justify-content: center">'
               f'<svg width="30" height="30" viewBox="-1 -1 26 26" aria-hidden="true" style="fill: none; stroke: #4A2E18; stroke-width: 1.7; stroke-linecap: round; stroke-linejoin: round"><path d="{path}"></path></svg></span></div>')
        pick = ' · celle des maquettes' if k == 'marteau-truelle' else ''
        rows.append(f'''<div style="display: flex; align-items: center; gap: 16px">
<div style="width: 210px"><div style="font-size: 13px; color: #8A7A66; letter-spacing: .2em">{i:02d}</div><div style="font-size: 20px; line-height: 26px; color: #2E2216">{NOMS[k]}</div><div style="font-size: 13px; color: #8A7A66">{pick.strip(' ·')}</div></div>
{sw(n, '#141A33')}{sw(d, '#F3E6D0')}{ctx}
</div>''')
    return f'''<div style="position: absolute; inset: 0; background: #FBF6EE; padding: 40px 48px; box-sizing: border-box; display: flex; flex-direction: column; gap: 14px; color: #2E2216">
<h1 style="margin: 0 0 4px; font-size: 30px; line-height: 36px; font-weight: 400">L’icône Bâtir</h1>
<div style="display: flex; gap: 16px; font-size: 12px; letter-spacing: .2em; text-transform: uppercase; color: #8A7A66"><span style="width: 210px"></span><span style="width: 220px; text-align: center">Nuit · 22, 34, 56</span><span style="width: 220px; text-align: center">Jour · 22, 34, 56</span><span style="width: 250px; text-align: center">Anneau · disque crème</span></div>
{chr(10).join(rows)}
</div>'''

# =====================================================================
made = {}
def write(name, title, t, font, body, **kw):
    with open(os.path.join(OUT, name), 'w', encoding='utf-8', newline='\n') as f:
        f.write(page(title, t, font, body, **kw))
    made[name] = title

PROPS = [
    (1, 'Lumière affinée', 'jost', p1_home, p1_batir),
    (2, 'Verre et lumière', 'quick', p2_home, p2_batir),
    (3, 'Une ligne', 'jost', p3_home, p3_batir),
    (4, 'Sous-titres', 'quick', p4_home, p4_batir),
    (5, 'Cadran', 'jost', p5_home, p5_batir),
]
for n, nom, font, home, batir in PROPS:
    for th in ('jour', 'nuit'):
        write(f'P{n}-{th.capitalize()}.dc.html', f'{n}, accueil de {th}', th, font, home(th))
    write(f'P{n}-Batir.dc.html', f'{n}, Bâtir de jour', 'jour', font, batir())
write('Icone-Batir.dc.html', 'L’icône Bâtir, six pistes', 'jour', 'jost', planche(), w=1000, h=780, bgc='#FBF6EE')

# ---------- l'index ----------
path = os.path.join(OUT, 'canvas.json')
canvas = json.load(open(path, encoding='utf-8'))
old = [k for k in canvas['boards'] if k.startswith(('Carnet-', 'Jouet-', 'P', 'Icone-'))]
for k in old:
    del canvas['boards'][k]
canvas['order'] = [k for k in canvas['order'] if k not in old]
for k in list(canvas['notes']):
    if k in ('titre-b', 'titre-c') or k.startswith(('titre-p', 'titre-icone')):
        del canvas['notes'][k]
if 'titre-a' in canvas['notes']:
    canvas['notes']['titre-a']['text'] = 'Itération 2 · Lumière (la base gardée)'
canvas['boards']['Icone-Batir.dc.html'] = {'x': 2750, 'y': 0, 'w': 1000, 'h': 780, 'title': made['Icone-Batir.dc.html']}
canvas['order'].append('Icone-Batir.dc.html')
canvas['notes']['titre-icone'] = {'x': 2750, 'y': -300, 'text': 'L’icône Bâtir', 'kind': 'title1', 'maxW': 1000}
for n, nom, font, home, batir in PROPS:
    y = 1300 * n
    for j, f in enumerate((f'P{n}-Jour.dc.html', f'P{n}-Nuit.dc.html', f'P{n}-Batir.dc.html')):
        canvas['boards'][f] = {'x': 470 * j, 'y': y, 'w': 390, 'h': 844, 'title': made[f]}
        canvas['order'].append(f)
    canvas['notes'][f'titre-p{n}'] = {'x': 0, 'y': y - 300, 'text': f'{n} · {nom}', 'kind': 'title1', 'maxW': 1330}
with open(path, 'w', encoding='utf-8', newline='\n') as f:
    json.dump(canvas, f, ensure_ascii=False, indent=2)
for k in old:
    if k.startswith(('Carnet-', 'Jouet-')):
        p = os.path.join(OUT, k)
        if os.path.exists(p):
            os.remove(p)
print('retirés :', [k for k in old if k.startswith(('Carnet-', 'Jouet-'))])
for k in sorted(os.listdir(OUT)):
    print(k, os.path.getsize(os.path.join(OUT, k)))
