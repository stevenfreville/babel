# Les pièces communes des maquettes (itérations 3 et suivantes) : icônes, palettes, page, fond, voile.
# Boutons à plat (Steven, 8 décembre : « pas le gradiant sur les boutons ») : aplat translucide ou crème plat,
# bord net, pas de lueur autour ; seule l'icône garde sa lueur fine.
import json, os
from icones_batir import ICONES, NOMS

OUT = os.path.join(os.path.dirname(__file__), 'project')
BG = {'jour': '/_blob/1748f4327911216cf78558cfda6f24be', 'nuit': '/_blob/dfd66d9c1af386e4cc4da9a27cb252a0'}

def O(cx, cy, r):
    return f'M{cx - r} {cy}a{r} {r} 0 1 0 {2 * r} 0a{r} {r} 0 1 0 {-2 * r} 0'

P = {
    'temps': 'M6 3h12M6 21h12M7 3c0 5 4 6 5 9-1 3-5 4-5 9M17 3c0 5-4 6-5 9 1 3 5 4 5 9M9.5 18.5h5',
    'bois': f'{O(7.5, 15.5, 3.5)}{O(7.5, 15.5, 1.2)}M5.4 12.7L14.2 6.1A3.5 3.5 0 0 1 18.4 11.7L9.6 18.3',
    'marbre': 'M4 9l8-4 8 4-8 4zM4 9v6l8 4 8-4V9M12 13v6M7.5 10.6c1.2.4 2 1.2 2.6 2.2',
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
                 c1='#FFF4DE', c2='#EDC98C', cg='rgba(224,160,70,.42)', track='rgba(110,80,40,.18)', onacc='#FFF7EA',
                 pfill='rgba(168,105,30,.13)', cream='#F4DDB0', flat='rgba(255,243,224,.34)'),
    'nuit': dict(tx='#F4EDE2', dim='#BDB6C9', halo='rgba(6,8,22,.92)', ic='#EAB97A', ig='rgba(242,190,110,.65)',
                 accg='rgba(255,200,130,.38)', gain='#7FE3BC', veil='8,10,26', ring='rgba(244,237,226,.42)',
                 gl='rgba(16,20,42,.58)', gb='rgba(232,190,130,.4)', sh='rgba(14,17,36,.8)', se='rgba(240,200,140,.55)',
                 cd='rgba(255,245,225,.06)', cb='rgba(240,225,200,.14)', db='rgba(234,185,122,.6)',
                 c1='#F8E8CB', c2='#E8C48E', cg='rgba(255,200,130,.45)', track='rgba(240,230,210,.16)', onacc='#2A1D10',
                 pfill='rgba(234,185,122,.15)', cream='#F0D29E', flat='rgba(8,10,26,.34)'),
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
.ring{{border-radius:50%;border:1px solid {v['ring']};display:flex;align-items:center;justify-content:center;box-sizing:border-box;background:{v['flat']}}}
.ring.p{{border:1.5px solid {v['ic']};background:{v['pfill']}}}
.ring.d{{border-style:dashed;border-color:{v['ic']}}}
.cream{{background:{v['cream']};color:#4A2E18}}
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

