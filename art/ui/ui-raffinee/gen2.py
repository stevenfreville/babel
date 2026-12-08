# Itération 2 : trois langages visuels vraiment différents (Steven, 8 décembre : « vraiment 3 UI différentes »).
# A Lumière : aucun fond, du texte fin et de la lumière posés sur la cité, comme un générique de film.
# B Carnet : papier, encre et sceau de cire ; Bâtir devient une page de registre.
# C Jouet : boutons pleins en relief, pastilles de couleur, police ronde ; rien de transparent.
# Chaque style : accueil de jour, accueil de nuit, Bâtir de jour. Les écrans « Aujourd'hui » viennent de gen.py.
import json, os

OUT = os.path.join(os.path.dirname(__file__), 'project')

BG = {
    'jour': '/_blob/1748f4327911216cf78558cfda6f24be',
    'nuit': '/_blob/dfd66d9c1af386e4cc4da9a27cb252a0',
}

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
    'outils': 'M13.2 5.2L18.8 10.8L16.8 12.8L11.2 7.2ZM14 10L4.5 19.5M13 13L10.6 6.4L4 4L6.4 10.6ZM13 13L19.5 19.5',
    'haut': 'M7 14.5l5-5 5 5',
}

MARKS = [(114, 354), (148, 336), (197, 328), (238, 339), (280, 374)]
TAG = (251, 308)

def ic(name, size, sw=None, style=''):
    """Une icône au trait, couleur du texte autour (currentColor). sw : épaisseur du trait en unités de la grille."""
    s = f'stroke-width: {sw}; ' if sw else ''
    return (f'<svg class="i" width="{size}" height="{size}" viewBox="-1 -1 26 26" aria-hidden="true" style="{s}{style}">'
            f'<path d="{P[name]}"></path></svg>')

def page(title, fonts, style, body):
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
<link href="https://fonts.googleapis.com/css2?{fonts}&amp;display=swap" rel="stylesheet">
<style>
body{{margin:0}}
button{{font:inherit;color:inherit;padding:0;margin:0;border:0;background:none;cursor:pointer}}
{style}
</style>
</helmet>
<div class="ph">
{body}
</div>
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{{"$preview":{{"width":390,"height":844}}}}'>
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
    return f'<img src="{BG[kind]}" alt="{alt}" style="position: absolute; left: 0; top: {top}px; width: 390px; height: 845px">'

ITEMS = [  # icône, nom, prix, gain, état
    ('etage', 'Étage 13', [('briques', 90), ('temps', 65)], ('population', '+5'), 'on'),
    ('maisonBrique', 'Maison de brique', [('bois', 40), ('briques', 30), ('temps', 45)], ('population', '+7'), 'up'),
    ('maison', 'Maison', [('bois', 40), ('temps', 25)], ('population', '+5'), ''),
    ('scierie', 'Scierie', [('bois', 40), ('temps', 25)], ('bois', '+3/h'), ''),
]

# =====================================================================
# A · Lumière
# =====================================================================
LUM = {
    'jour': dict(tx='#2A2119', dim='#5B4D3D', halo='rgba(255,246,228,.95)', acc='#9E6119', accg='rgba(255,190,100,.45)',
                 on='#FFF7EA', gain='#1B7455', veil='255,243,224', ring='rgba(42,33,25,.42)'),
    'nuit': dict(tx='#F4EDE2', dim='#BDB6C9', halo='rgba(6,8,22,.92)', acc='#F0C487', accg='rgba(255,200,130,.38)',
                 on='#2A1D10', gain='#7FE3BC', veil='8,10,26', ring='rgba(244,237,226,.45)'),
}

def lum_css(t):
    v = LUM[t]
    return f'''body{{font-family:Jost,system-ui,sans-serif}}
.ph{{position:relative;width:390px;height:844px;overflow:hidden;color:{v['tx']};background:#111}}
.h{{text-shadow:0 0 10px {v['halo']},0 0 3px {v['halo']}}}
.i{{fill:none;stroke:currentColor;stroke-width:1.3;stroke-linecap:round;stroke-linejoin:round;filter:drop-shadow(0 0 4px {v['halo']});flex:none}}
.cap{{font-size:10px;line-height:14px;letter-spacing:.32em;text-transform:uppercase;font-weight:500}}
.dim{{color:{v['dim']}}}.acc{{color:{v['acc']}}}.gn{{color:{v['gain']}}}
.ring{{border-radius:50%;border:1px solid {v['ring']};display:flex;align-items:center;justify-content:center;box-sizing:border-box;background:radial-gradient(circle,rgba({v['veil']},.35),rgba({v['veil']},0) 72%)}}
.ring.p{{border:1.5px solid {v['acc']};color:{v['acc']};background:radial-gradient(circle,{v['accg']},rgba(0,0,0,0) 70%);box-shadow:0 0 16px {v['accg']}}}
.ring.d{{border-style:dashed;border-color:{v['acc']}}}'''

def lum_top(t):
    v = LUM[t]
    return f'''<div aria-hidden="true" style="position: absolute; inset: 0; background: linear-gradient(rgba({v['veil']},.72) 0%, rgba({v['veil']},0) 26%, rgba({v['veil']},0) 66%, rgba({v['veil']},.6) 100%)"></div>
<button class="h" aria-label="Menace 34 sur 100. Voir ce que rapporte ta cité" style="position: absolute; left: 24px; top: 50px; display: flex; flex-direction: column; align-items: flex-start; gap: 0">
<span class="cap dim">Menace</span>
<span style="display: flex; align-items: center; gap: 8px">{ic('menace', 24)}<span style="font-size: 42px; line-height: 48px; font-weight: 300">34</span></span>
</button>
<div class="h" style="position: absolute; right: 24px; top: 56px; display: flex; flex-direction: column; align-items: flex-end; gap: 8px; font-size: 18px; line-height: 22px">
<span style="display: flex; align-items: center; gap: 8px">85{ic('bois', 18)}</span>
<span style="display: flex; align-items: center; gap: 8px">67{ic('briques', 18)}</span>
</div>
<button class="h" aria-label="Bourg, 162 habitants sur 250. Voir les paliers" style="position: absolute; left: 137px; top: 58px; width: 116px; padding: 10px 0 11px; border: 1px solid {v['ring']}; border-radius: 30px; display: flex; flex-direction: column; align-items: center; gap: 6px">
<span class="cap" style="letter-spacing: .4em; padding-left: .4em">Bourg</span>
<span style="display: block; width: 64px; height: 1px; background: {v['ring']}"><span style="display: block; width: 41%; height: 1px; background: {v['acc']}; box-shadow: 0 0 6px {v['acc']}"></span></span>
<span class="dim" style="font-size: 12px; line-height: 14px; display: flex; align-items: center; gap: 4px">{ic('population', 13)}162 / 250</span>
</button>'''

def lum_bottom():
    return f'''<div style="position: absolute; left: 26px; bottom: 36px; display: flex; flex-direction: column; align-items: center; gap: 8px">
<button class="ring p" aria-label="Bâtir, 2 chantiers" style="position: relative; width: 62px; height: 62px">{ic('outils', 28, 1.4)}<span class="h" style="position: absolute; top: -8px; right: -12px; font-size: 14px">2</span></button>
<span class="cap h acc">Bâtir</span>
</div>
<div style="position: absolute; right: 26px; bottom: 36px; display: flex; flex-direction: column; align-items: center; gap: 8px">
<button class="ring h" aria-label="Réglages" style="width: 62px; height: 62px">{ic('reglages', 24)}</button>
<span class="cap h dim">Réglages</span>
</div>'''

def lum_batir():
    v = LUM['jour']
    marks = '\n'.join(
        f'<button aria-label="Améliorer ce bâtiment" style="position: absolute; left: {x - 14}px; top: {y - 22}px; width: 28px; height: 46px; display: flex; flex-direction: column; align-items: center">'
        f'<span class="ring p" style="width: 24px; height: 24px; background: rgba({v["veil"]},.55)">{ic("haut", 14, 2.2)}</span>'
        f'<span style="width: 1px; height: 18px; background: linear-gradient({v["acc"]}, rgba(0,0,0,0))"></span></button>'
        for x, y in MARKS)
    items = []
    for icon, name, cost, (gi, gt), state in ITEMS:
        ring = 'ring p' if state == 'on' else ('ring d' if state == 'up' else 'ring')
        c = ''.join(f'<span style="display: flex; align-items: center; gap: 2px">{ic(i, 12)}{n}</span>' for i, n in cost)
        items.append(f'''<button aria-label="{name}" style="flex: none; width: 100px; display: flex; flex-direction: column; align-items: center; gap: 6px; text-align: center">
<span class="{ring}" style="width: 64px; height: 64px">{ic(icon, 32, 1.2)}</span>
<span style="font-size: 14px; line-height: 18px; height: 36px; display: flex; align-items: center">{name}</span>
<span class="dim" style="font-size: 11.5px; line-height: 16px; display: flex; gap: 6px">{c}</span>
<span class="gn" style="font-size: 12px; line-height: 16px; display: flex; align-items: center; gap: 2px">{gt}{ic(gi, 12)}</span>
</button>''')
    return f'''{bg('jour', -170)}
{lum_top('jour')}
{marks}
<span class="h" style="position: absolute; left: {TAG[0] - 20}px; top: {TAG[1] - 11}px; display: flex; align-items: center; gap: 4px; font-size: 15px; line-height: 22px">{ic('temps', 15)}13</span>
<div aria-hidden="true" style="position: absolute; left: 0; right: 0; bottom: 0; top: 420px; background: linear-gradient(rgba({v['veil']},0) 0%, rgba({v['veil']},.86) 24%, rgba({v['veil']},.95) 100%)"></div>
<div style="position: absolute; left: 24px; right: 0; top: 506px; bottom: 28px; display: flex; flex-direction: column; gap: 16px">
<div style="display: flex; align-items: center; gap: 14px; height: 44px; padding-right: 24px">
<span class="cap" style="font-size: 12px; letter-spacing: .42em; flex: 1">Bâtir</span>
<span style="display: flex; align-items: center; gap: 4px; font-size: 14px">{ic('chantier', 15)}2</span>
<span style="display: flex; align-items: center; gap: 4px; font-size: 14px">{ic('temps', 15)}38</span>
<button class="ring" aria-label="Fermer Bâtir" style="width: 44px; height: 44px">{ic('fermer', 18)}</button>
</div>
<div style="display: flex; gap: 14px; overflow: hidden">
{chr(10).join(items)}
</div>
<button style="height: 54px; margin-right: 24px; border-radius: 27px; background: {v['acc']}; color: {v['on']}; display: flex; flex-direction: column; align-items: center; justify-content: center; box-shadow: 0 0 22px {v['accg']}">
<span class="cap" style="font-size: 13px; letter-spacing: .3em; padding-left: .3em">Reprendre</span>
<span style="font-size: 12px; line-height: 16px; opacity: .8">Maison de brique</span>
</button>
</div>'''

# =====================================================================
# B · Carnet
# =====================================================================
CAR = {
    'jour': dict(paper='#F5EBD6', paper2='#E8D7B8', ink='#3A2A1E', dim='#6E5A45', edge='#CDB287', gain='#2E6B4C',
                 shadow='rgba(60,40,20,.34)', wash='rgba(168,67,42,.1)', pole='#3A2A1E'),
    'nuit': dict(paper='#262B4A', paper2='#1C2039', ink='#EBD7AE', dim='#A9A08C', edge='#4A507A', gain='#93D3AF',
                 shadow='rgba(0,0,0,.55)', wash='rgba(226,185,112,.1)', pole='#D9C39A'),
}
RED, RED_HI, RED_LO = '#A8432A', '#C65C40', '#86331F'

def car_css(t):
    v = CAR[t]
    return f'''body{{font-family:'EB Garamond',Georgia,serif}}
.ph{{position:relative;width:390px;height:844px;overflow:hidden;color:{v['ink']};background:#111}}
.pp{{background:linear-gradient(170deg,{v['paper']},{v['paper2']});color:{v['ink']}}}
.sh{{filter:drop-shadow(0 3px 5px {v['shadow']})}}
.i{{fill:none;stroke:currentColor;stroke-width:1.6;stroke-linecap:round;stroke-linejoin:round;flex:none}}
.cg{{font-family:'Cormorant Garamond',Georgia,serif}}
.dim{{color:{v['dim']}}}.gn{{color:{v['gain']}}}
.it{{display:flex;align-items:center;gap:5px}}
.seal{{border-radius:48% 52% 50% 50% / 53% 47% 52% 48%;background:radial-gradient(circle at 38% 32%,{RED_HI},{RED} 58%,{RED_LO});box-shadow:0 3px 6px rgba(50,15,5,.45),inset 0 0 0 5px rgba(0,0,0,.1),inset 0 0 0 7px rgba(255,230,210,.12);display:flex;align-items:center;justify-content:center;color:rgba(255,228,205,.92)}}
.tok{{border-radius:50%;border:1px solid {v['edge']};display:flex;align-items:center;justify-content:center;box-sizing:border-box}}'''

def car_top():
    return f'''<div class="sh" style="position: absolute; left: 0; top: 54px">
<button class="pp" aria-label="Menace 34 sur 100. Voir ce que rapporte ta cité" style="height: 52px; width: 292px; clip-path: polygon(0 0, 100% 0, calc(100% - 18px) 50%, 100% 100%, 0 100%); display: flex; align-items: center; gap: 18px; padding: 0 36px 0 22px; box-sizing: border-box; font-size: 21px; line-height: 24px; font-weight: 500">
<span class="it">{ic('menace', 22)}34</span><span class="it">{ic('bois', 20)}85</span><span class="it">{ic('briques', 20)}67</span>
</button>
</div>
<div class="sh" style="position: absolute; left: 0; top: 114px">
<button class="pp" aria-label="Bourg, 162 habitants sur 250. Voir les paliers" style="height: 40px; width: 236px; clip-path: polygon(0 0, 100% 0, calc(100% - 14px) 50%, 100% 100%, 0 100%); display: flex; align-items: center; gap: 10px; padding: 0 30px 0 22px; box-sizing: border-box">
{ic('palier', 18)}<span class="cg" style="font-size: 21px; line-height: 24px; font-style: italic; font-weight: 600">Bourg</span><span class="it dim" style="font-size: 16px; gap: 3px">{ic('population', 15)}162/250</span>
</button>
</div>'''

def car_bottom(t):
    v = CAR[t]
    return f'''<button class="seal" aria-label="Bâtir, 2 chantiers" style="position: absolute; left: 24px; bottom: 40px; width: 70px; height: 70px">{ic('outils', 32, 1.9, 'filter: drop-shadow(0 -1px 0 rgba(0,0,0,.35))')}</button>
<span class="pp sh it" style="position: absolute; left: 82px; bottom: 98px; transform: rotate(-6deg); padding: 1px 8px; border: 1px solid {v['edge']}; font-size: 16px; line-height: 20px; gap: 3px">{ic('chantier', 14)}2</span>
<button class="pp tok sh" aria-label="Réglages" style="position: absolute; right: 24px; bottom: 40px; width: 70px; height: 70px">{ic('reglages', 26)}</button>'''

def car_batir():
    v = CAR['jour']
    marks = '\n'.join(
        f'<button aria-label="Améliorer ce bâtiment" style="position: absolute; left: {x - 6}px; top: {y - 24}px; width: 32px; height: 42px">'
        f'<span style="position: absolute; left: 5px; top: 2px; width: 1.5px; height: 36px; background: {v["pole"]}"></span>'
        f'<span class="sh" style="position: absolute; left: 6px; top: 2px; width: 24px; height: 15px; background: {RED}; clip-path: polygon(0 0, 100% 0, 72% 50%, 100% 100%, 0 100%)"></span></button>'
        for x, y in MARKS)
    rows = []
    for icon, name, cost, (gi, gt), state in ITEMS:
        wash = f' background: {v["wash"]};' if state == 'on' else ''
        sub = '<span class="dim" style="font-size: 14px; line-height: 16px; font-style: italic">sur une maison</span>' if state == 'up' else ''
        c = ''.join(f'<span class="it" style="gap: 2px">{ic(i, 14)}{n}</span>' for i, n in cost)
        rows.append(f'''<button aria-label="{name}" style="display: flex; align-items: center; gap: 12px; height: 50px; padding: 0 12px; border-radius: 12px; text-align: left;{wash}">
{ic(icon, 28, 1.4)}
<span style="flex: 1; display: flex; flex-direction: column"><span class="cg" style="font-size: 20px; line-height: 22px; font-weight: 600">{name}</span>{sub}</span>
<span style="display: flex; flex-direction: column; align-items: flex-end; gap: 1px"><span style="display: flex; gap: 8px; font-size: 16px; line-height: 20px">{c}</span><span class="it gn" style="font-size: 15px; line-height: 18px; gap: 3px">{gt}{ic(gi, 14)}</span></span>
</button>''')
    return f'''{bg('jour', -170)}
{car_top()}
{marks}
<span class="pp sh it" style="position: absolute; left: {TAG[0] - 24}px; top: {TAG[1] - 12}px; transform: rotate(3deg); padding: 1px 8px; border: 1px solid {v['edge']}; font-size: 16px; line-height: 20px; gap: 3px">{ic('temps', 14)}13</span>
<div class="pp" style="position: absolute; left: 0; right: 0; bottom: 0; top: 460px; border-top: 1px solid {v['edge']}; border-radius: 16px 16px 0 0; box-shadow: 0 -6px 18px {v['shadow']}; padding: 18px 20px 24px; box-sizing: border-box; display: flex; flex-direction: column; gap: 6px">
<div style="display: flex; align-items: center; gap: 12px; height: 44px; margin-bottom: 4px">
<span class="cg" style="font-size: 30px; line-height: 34px; font-weight: 600; flex: 1">Bâtir</span>
<span class="it" style="font-size: 17px; gap: 3px">{ic('chantier', 16)}2</span><span class="it" style="font-size: 17px; gap: 3px">{ic('temps', 16)}38</span>
<button class="tok" aria-label="Fermer Bâtir" style="width: 44px; height: 44px">{ic('fermer', 18)}</button>
</div>
{chr(10).join(rows)}
<button style="height: 56px; margin-top: 8px; border-radius: 28px; background: linear-gradient({RED_HI},{RED}); color: #FFF1E2; box-shadow: 0 3px 8px rgba(80,25,10,.35); display: flex; flex-direction: column; align-items: center; justify-content: center">
<span class="cg" style="font-size: 22px; line-height: 24px; font-weight: 600">Reprendre</span>
<span style="font-size: 14px; line-height: 17px; font-style: italic; opacity: .85">Maison de brique</span>
</button>
</div>'''

# =====================================================================
# C · Jouet
# =====================================================================
JOU = {
    'jour': dict(surf='#FFFDF8', surf2='#F3ECE2', lip='#E2D6C6', ink='#3B3341', dim='#7C7383', shadow='rgba(90,60,30,.22)',
                 track='rgba(59,51,65,.12)', gain='#138A7B'),
    'nuit': dict(surf='#323851', surf2='#2A2F46', lip='#1C2034', ink='#F2EEF7', dim='#AAA6BE', shadow='rgba(0,0,0,.42)',
                 track='rgba(255,255,255,.14)', gain='#3FD0BD'),
}
TERRA, TERRA_HI, TERRA_LO = '#EC7A50', '#F4936C', '#C4562F'
TEAL = '#22B3A1'
DOT = {'menace': '#7B5CC6', 'bois': '#C9853F', 'briques': '#D45F45', 'temps': '#F0AE33', 'chantier': TERRA,
       'population': TEAL, 'etage': '#F0AE33', 'maisonBrique': '#D45F45', 'maison': '#C9853F', 'scierie': '#5FAE5A'}

def jou_css(t):
    v = JOU[t]
    return f'''body{{font-family:Fredoka,system-ui,sans-serif}}
.ph{{position:relative;width:390px;height:844px;overflow:hidden;color:{v['ink']};background:#111}}
.chip{{display:flex;align-items:center;gap:6px;height:40px;padding:0 14px 0 4px;border-radius:20px;background:{v['surf']};box-shadow:0 3px 0 {v['lip']},0 6px 12px {v['shadow']};box-sizing:border-box;font-weight:600;font-size:18px;line-height:22px}}
.dot{{width:32px;height:32px;border-radius:16px;display:flex;align-items:center;justify-content:center;flex:none;color:#fff}}
.i{{fill:none;stroke:currentColor;stroke-width:2;stroke-linecap:round;stroke-linejoin:round;flex:none}}
.b3{{border-radius:50%;display:flex;align-items:center;justify-content:center}}
.dim{{color:{v['dim']}}}.gn{{color:{v['gain']}}}'''

def chip(icon, n, small=False):
    if small:
        return (f'<span class="chip" style="height: 30px; font-size: 15px; padding: 0 10px 0 3px; box-shadow: none">'
                f'<span class="dot" style="width: 24px; height: 24px; background: {DOT[icon]}">{ic(icon, 14, 2.4)}</span>{n}</span>')
    return f'<span class="chip"><span class="dot" style="background: {DOT[icon]}">{ic(icon, 18, 2.2)}</span>{n}</span>'

def jou_top(t):
    v = JOU[t]
    return f'''<div style="position: absolute; left: 16px; top: 50px; display: flex; flex-direction: column; align-items: center; gap: 6px">
<button aria-label="Bourg, 162 habitants sur 250. Voir les paliers" style="width: 58px; height: 58px; border-radius: 29px; background: conic-gradient({TEAL} 0 41%, {v['track']} 41% 100%); display: flex; align-items: center; justify-content: center; box-shadow: 0 3px 0 {v['lip']}, 0 6px 12px {v['shadow']}">
<span style="width: 48px; height: 48px; border-radius: 24px; background: {v['surf']}; display: flex; align-items: center; justify-content: center; color: {TEAL}">{ic('palier', 26, 2)}</span>
</button>
<span style="font-size: 12px; line-height: 16px; font-weight: 600; background: {v['surf']}; border-radius: 9px; padding: 1px 8px; box-shadow: 0 2px 0 {v['lip']}">Bourg</span>
</div>
<button aria-label="Menace 34 sur 100. Voir ce que rapporte ta cité" style="position: absolute; left: 88px; top: 59px; display: flex; gap: 8px">
{chip('menace', 34)}{chip('bois', 85)}{chip('briques', 67)}
</button>'''

def jou_bottom(t):
    v = JOU[t]
    return f'''<button class="b3" aria-label="Bâtir, 2 chantiers" style="position: absolute; left: 22px; bottom: 46px; width: 76px; height: 76px; background: linear-gradient({TERRA_HI},{TERRA}); box-shadow: 0 6px 0 {TERRA_LO}, 0 12px 18px rgba(120,50,20,.35), inset 0 2px 0 rgba(255,255,255,.35); color: #fff">{ic('outils', 36, 2.2)}<span style="position: absolute; top: -6px; right: -6px; width: 28px; height: 28px; border-radius: 14px; background: {TEAL}; border: 2.5px solid #fff; box-sizing: border-box; font-size: 14px; font-weight: 600; line-height: 23px; text-align: center; color: #fff">2</span></button>
<button class="b3" aria-label="Réglages" style="position: absolute; right: 22px; bottom: 46px; width: 76px; height: 76px; background: linear-gradient({v['surf']},{v['surf2']}); box-shadow: 0 6px 0 {v['lip']}, 0 12px 18px {v['shadow']}, inset 0 2px 0 rgba(255,255,255,.4); color: {v['ink']}">{ic('reglages', 30, 2)}</button>'''

def jou_batir():
    v = JOU['jour']
    marks = '\n'.join(
        f'<button aria-label="Améliorer ce bâtiment" style="position: absolute; left: {x - 17}px; top: {y - 26}px; width: 34px; height: 48px">'
        f'<span style="position: absolute; left: 9px; top: 39px; width: 16px; height: 6px; border-radius: 50%; background: rgba(60,40,20,.3)"></span>'
        f'<span style="position: absolute; left: 3px; top: 2px; width: 28px; height: 28px; border-radius: 50% 50% 50% 0; transform: rotate(-45deg); background: {TEAL}; border: 2.5px solid #fff; box-sizing: border-box; box-shadow: 0 2px 4px rgba(0,0,0,.2)"></span>'
        f'<span style="position: absolute; left: 7px; top: 5px; color: #fff; display: flex">{ic("haut", 20, 3)}</span></button>'
        for x, y in MARKS)
    tiles = []
    for icon, name, cost, (gi, gt), state in ITEMS:
        look = (f'box-shadow: 0 0 0 3px {TERRA}, 0 5px 0 {TERRA_LO}; transform: translateY(-3px)' if state == 'on'
                else f'box-shadow: 0 0 0 1.5px {v["lip"]}, 0 4px 0 {v["lip"]}')
        badge = (f'<span style="position: absolute; top: 6px; right: 6px; width: 24px; height: 24px; border-radius: 12px; background: {TEAL}; border: 2px solid #fff; box-sizing: border-box; display: flex; align-items: center; justify-content: center">{ic("haut", 13, 3.4)}</span>'
                 if state == 'up' else '')
        c = ''.join(f'<span style="display: flex; align-items: center; gap: 2px"><span style="color: {DOT[i]}; display: flex">{ic(i, 13, 2.2)}</span>{n}</span>' for i, n in cost)
        tiles.append(f'''<button aria-label="{name}" style="flex: none; width: 130px; border-radius: 20px; background: {v['surf']}; {look}; overflow: hidden; display: flex; flex-direction: column; text-align: left">
<span style="position: relative; height: 70px; align-self: stretch; background: {DOT[icon]}; display: flex; align-items: center; justify-content: center; color: #fff">{ic(icon, 40, 1.8)}{badge}</span>
<span style="padding: 8px 10px 10px; display: flex; flex-direction: column; gap: 4px">
<span style="font-size: 15px; line-height: 18px; font-weight: 600">{name}</span>
<span class="dim" style="display: flex; gap: 5px; font-size: 13px; line-height: 16px; font-weight: 500">{c}</span>
<span class="gn" style="display: flex; align-items: center; gap: 2px; font-size: 13px; line-height: 16px; font-weight: 600">{gt}{ic(gi, 13, 2.2)}</span>
</span>
</button>''')
    return f'''{bg('jour', -170)}
{jou_top('jour')}
{marks}
<span class="chip" style="position: absolute; left: {TAG[0] - 30}px; top: {TAG[1] - 15}px; height: 30px; font-size: 15px; padding: 0 10px 0 3px"><span class="dot" style="width: 24px; height: 24px; background: {DOT['temps']}">{ic('temps', 14, 2.4)}</span>13</span>
<div style="position: absolute; left: 0; right: 0; bottom: 0; top: 488px; background: {v['surf']}; border-radius: 28px 28px 0 0; box-shadow: 0 -8px 24px {v['shadow']}; padding: 16px 20px 24px; box-sizing: border-box; display: flex; flex-direction: column; gap: 14px">
<div style="display: flex; align-items: center; gap: 8px; height: 44px">
<span style="font-size: 24px; line-height: 28px; font-weight: 600; flex: 1">Bâtir</span>
{chip('chantier', 2, True)}{chip('temps', 38, True)}
<button class="b3" aria-label="Fermer Bâtir" style="width: 44px; height: 44px; background: {v['surf2']}; box-shadow: 0 3px 0 {v['lip']}">{ic('fermer', 18, 2.2)}</button>
</div>
<div style="display: flex; gap: 12px; margin: 0 -20px 0 -4px; padding: 4px 0 6px 4px; overflow: hidden">
{chr(10).join(tiles)}
</div>
<button style="height: 58px; border-radius: 29px; background: linear-gradient({TERRA_HI},{TERRA}); box-shadow: 0 5px 0 {TERRA_LO}; color: #fff; display: flex; flex-direction: column; align-items: center; justify-content: center">
<span style="font-size: 20px; line-height: 24px; font-weight: 600">Reprendre</span>
<span style="font-size: 13px; line-height: 16px; opacity: .9">Maison de brique</span>
</button>
</div>'''

# =====================================================================
FONTS = {
    'lum': 'family=Jost:wght@300;400;500',
    'car': 'family=Cormorant+Garamond:ital,wght@0,600;1,600&amp;family=EB+Garamond:ital,wght@0,400;0,500;1,400',
    'jou': 'family=Fredoka:wght@400;500;600',
}

made = {}
def write(name, title, fonts, style, body):
    with open(os.path.join(OUT, name), 'w', encoding='utf-8', newline='\n') as f:
        f.write(page(title, fonts, style, body))
    made[name] = title

for th in ('jour', 'nuit'):
    write(f'Lumiere-{th.capitalize()}.dc.html', f'A, accueil de {th}', FONTS['lum'], lum_css(th),
          '\n'.join([bg(th), lum_top(th), lum_bottom()]))
write('Lumiere-Batir.dc.html', 'A, Bâtir de jour', FONTS['lum'], lum_css('jour'), lum_batir())

for th in ('jour', 'nuit'):
    write(f'Carnet-{th.capitalize()}.dc.html', f'B, accueil de {th}', FONTS['car'], car_css(th),
          '\n'.join([bg(th), car_top(), car_bottom(th)]))
write('Carnet-Batir.dc.html', 'B, Bâtir de jour', FONTS['car'], car_css('jour'), car_batir())

for th in ('jour', 'nuit'):
    write(f'Jouet-{th.capitalize()}.dc.html', f'C, accueil de {th}', FONTS['jou'], jou_css(th),
          '\n'.join([bg(th), jou_top(th), jou_bottom(th)]))
write('Jouet-Batir.dc.html', 'C, Bâtir de jour', FONTS['jou'], jou_css('jour'), jou_batir())

# ---------- l'index : on garde « Aujourd'hui », les trois nouveaux styles remplacent l'itération 1 ----------
path = os.path.join(OUT, 'canvas.json')
canvas = json.load(open(path, encoding='utf-8'))
old = [k for k in canvas['boards'] if k[:2] in ('A-', 'B-', 'C-')]
for k in old:
    del canvas['boards'][k]
canvas['order'] = [k for k in canvas['order'] if k not in old]
for k in ('titre-a', 'titre-b', 'titre-c'):
    canvas['notes'].pop(k, None)
groups = [
    ('a', 'A · Lumière : pas de fond, du texte fin et de la lumière', ['Lumiere-Jour.dc.html', 'Lumiere-Nuit.dc.html', 'Lumiere-Batir.dc.html']),
    ('b', 'B · Carnet : papier, encre et sceau de cire', ['Carnet-Jour.dc.html', 'Carnet-Nuit.dc.html', 'Carnet-Batir.dc.html']),
    ('c', 'C · Jouet : boutons pleins, pastilles de couleur', ['Jouet-Jour.dc.html', 'Jouet-Nuit.dc.html', 'Jouet-Batir.dc.html']),
]
x = 1140
for key, title, files in groups:
    x0 = x
    for f in files:
        canvas['boards'][f] = {'x': x, 'y': 0, 'w': 390, 'h': 844, 'title': made[f]}
        canvas['order'].append(f)
        x += 470
    canvas['notes']['titre-' + key] = {'x': x0, 'y': -300, 'text': title, 'kind': 'title1', 'maxW': x - 80 - x0}
    x += 200
with open(path, 'w', encoding='utf-8', newline='\n') as f:
    json.dump(canvas, f, ensure_ascii=False, indent=2)
for k in old:
    p = os.path.join(OUT, k)
    if os.path.exists(p):
        os.remove(p)
print('retirés :', old)
for n in sorted(os.listdir(OUT)):
    print(n, os.path.getsize(os.path.join(OUT, n)))
