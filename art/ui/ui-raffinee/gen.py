# Génère les écrans du canevas « UI raffinée, 3 propositions » (art/ui/ui-raffinee/project).
# Aujourd'hui (l'appli telle qu'elle est), puis A, B, C : accueil de jour, accueil de nuit, Bâtir de jour.
import json, os

OUT = os.path.join(os.path.dirname(__file__), 'project')
os.makedirs(OUT, exist_ok=True)

BG = {
    'jour': '/_blob/1748f4327911216cf78558cfda6f24be',
    'nuit': '/_blob/dfd66d9c1af386e4cc4da9a27cb252a0',
    'fleches': '/_blob/db210da72668721f58fe8ebc75bbae70',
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
    'fleche': 'M5 12h13M13 6l6 6-6 6',
    'chevron': 'M7 9.5l5 5 5-5',
    'batir': 'M14.5 4.5l5 5-2.5 2.5-5-5zM13.2 8.8L4.5 17.5l2 2 8.7-8.7',
    # nouveau : le marteau et la truelle croisés
    'outils': 'M13.2 5.2L18.8 10.8L16.8 12.8L11.2 7.2ZM14 10L4.5 19.5M13 13L10.6 6.4L4 4L6.4 10.6ZM13 13L19.5 19.5',
    'haut': 'M7 14.5l5-5 5 5',
    'haut2': 'M7 11.5l5-5 5 5M7 17.5l5-5 5 5',
    'recentrer': f'{O(12, 12, 6.5)}{O(12, 12, 1.6)}M12 2.5v3M12 18.5v3M2.5 12h3M18.5 12h3',
}

def ic(name, size=22, cls='ic', style=''):
    st = f' style="{style}"' if style else ''
    return (f'<svg class="{cls}" width="{size}" height="{size}" viewBox="-1 -1 26 26" aria-hidden="true"{st}>'
            f'<path d="{P[name]}"></path></svg>')

# ---------- les palettes ----------
# Chaque thème : texte, texte pâle, verre, bord du verre, icône, lueur, crème, panneau, bord du panneau, carte,
# bord de carte, carte choisie, bord choisi, gain, manque, rail, voile haut, voile bas, bord des disques.
T = {
    # l'appli aujourd'hui (theme.ts)
    'auj-jour': dict(tx='#3B2A1B', dim='#7A6550', gl='rgba(255,250,241,.62)', gb='rgba(206,150,70,.55)', ic='#C98424',
                     ig='rgba(255,190,90,.75)', c1='#FFF6E4', c2='#F2D29A', cg='rgba(230,170,80,.45)',
                     sh='rgba(255,249,238,.8)', se='rgba(214,160,80,.85)', cd='rgba(255,255,255,.5)', cb='rgba(200,150,80,.3)',
                     con='rgba(255,234,196,.95)', cob='#D49A45', gain='#137A57', loss='#B8471B', tr='rgba(120,90,50,.16)',
                     s1='rgba(255,247,234,.3)', s2='rgba(255,247,234,.4)', db='rgba(201,132,36,.7)', blur=16),
    # A : verre couleur sable, or ocre
    'a-jour': dict(tx='#3A2816', dim='#76603F', gl='rgba(245,226,196,.56)', gb='rgba(168,116,48,.42)', ic='#A86A1E',
                   ig='rgba(255,190,100,.6)', c1='#FFF4DE', c2='#EDC98C', cg='rgba(224,160,70,.42)',
                   sh='rgba(243,225,197,.8)', se='rgba(168,116,48,.5)', cd='rgba(255,247,234,.5)', cb='rgba(168,116,48,.22)',
                   con='rgba(255,243,222,.92)', cob='#B98436', gain='#1D7656', loss='#B0441B', tr='rgba(110,80,40,.18)',
                   s1='rgba(250,238,218,.22)', s2='rgba(250,238,218,.3)', db='rgba(168,106,30,.55)', blur=18),
    'a-nuit': dict(tx='#F3EBDD', dim='#B4B0C8', gl='rgba(16,20,42,.58)', gb='rgba(232,190,130,.38)', ic='#EAB97A',
                   ig='rgba(242,190,110,.65)', c1='#F8E8CB', c2='#E8C48E', cg='rgba(255,200,130,.45)',
                   sh='rgba(14,17,36,.78)', se='rgba(240,200,140,.5)', cd='rgba(255,245,225,.06)', cb='rgba(240,225,200,.14)',
                   con='rgba(242,200,140,.12)', cob='#F2D39A', gain='#6FE3B4', loss='#FF9A66', tr='rgba(240,230,210,.16)',
                   s1='rgba(12,14,32,.42)', s2='rgba(12,14,32,.5)', db='rgba(234,185,122,.55)', blur=16),
    # B : verre clair, filet blanc, l'or seulement sur les icônes et le crème
    'b-jour': dict(tx='#2B241D', dim='#6B6055', gl='rgba(255,255,255,.36)', gb='rgba(255,255,255,.78)', ic='#9A6114',
                   ig='rgba(255,205,130,.55)', c1='#FFF8EA', c2='#F2D5A0', cg='rgba(230,170,80,.35)',
                   sh='rgba(255,252,247,.6)', se='rgba(255,255,255,.95)', cd='rgba(255,255,255,.5)', cb='rgba(255,255,255,.95)',
                   con='linear-gradient(#FFF8EA,#F2D5A0)', cob='#E0B064', gain='#16765A', loss='#B2441A', tr='rgba(80,60,40,.15)',
                   s1='rgba(255,255,255,.12)', s2='rgba(255,255,255,.18)', db='rgba(255,255,255,.85)', blur=22),
    'b-nuit': dict(tx='#F4EEE6', dim='#B9B6C8', gl='rgba(22,26,50,.46)', gb='rgba(255,255,255,.2)', ic='#EDBE80',
                   ig='rgba(242,190,110,.6)', c1='#F8E8CB', c2='#E8C48E', cg='rgba(255,200,130,.42)',
                   sh='rgba(18,21,42,.7)', se='rgba(255,255,255,.28)', cd='rgba(255,255,255,.07)', cb='rgba(255,255,255,.16)',
                   con='linear-gradient(#F8E8CB,#E8C48E)', cob='#F2D39A', gain='#6FE3B4', loss='#FF9A66', tr='rgba(255,255,255,.16)',
                   s1='rgba(12,14,32,.36)', s2='rgba(12,14,32,.44)', db='rgba(255,255,255,.3)', blur=22),
    # C : verre fumé jour et nuit, brun chaud le jour, bleu nuit la nuit
    'c-jour': dict(tx='#F7ECDC', dim='#DCCBB2', gl='rgba(62,40,22,.44)', gb='rgba(244,206,150,.42)', ic='#F2C47F',
                   ig='rgba(255,196,110,.6)', c1='#FBEBCF', c2='#EAC48A', cg='rgba(255,196,120,.5)',
                   sh='rgba(56,36,20,.74)', se='rgba(244,206,150,.55)', cd='rgba(255,240,220,.08)', cb='rgba(255,235,205,.18)',
                   con='rgba(242,200,140,.16)', cob='#F2D39A', gain='#86E8C0', loss='#FFA374', tr='rgba(255,240,220,.2)',
                   s1='rgba(70,44,22,.16)', s2='rgba(70,44,22,.22)', db='rgba(242,196,127,.6)', blur=16),
    'c-nuit': dict(tx='#F3EBDD', dim='#B4B0C8', gl='rgba(16,20,42,.56)', gb='rgba(232,190,130,.4)', ic='#EAB97A',
                   ig='rgba(242,190,110,.65)', c1='#F8E8CB', c2='#E8C48E', cg='rgba(255,200,130,.48)',
                   sh='rgba(14,17,36,.78)', se='rgba(240,200,140,.55)', cd='rgba(255,245,225,.06)', cb='rgba(240,225,200,.14)',
                   con='rgba(242,200,140,.12)', cob='#F2D39A', gain='#6FE3B4', loss='#FF9A66', tr='rgba(240,230,210,.16)',
                   s1='rgba(12,14,32,.42)', s2='rgba(12,14,32,.5)', db='rgba(234,185,122,.6)', blur=16),
}

def css(t):
    v = T[t]
    con = v['con']
    con_rule = f'background:{con};color:#3A2616' if con.startswith('linear') else f'background:{con}'
    return f'''<link href="https://fonts.googleapis.com/css2?family=Quicksand:wght@400;500;600;700&amp;display=swap" rel="stylesheet">
<style>
body{{margin:0;font-family:Quicksand,system-ui,sans-serif}}
button{{font:inherit;color:inherit;padding:0;margin:0;cursor:pointer;border:0;background:none}}
a{{color:{v['ic']}}}a:hover{{color:{v['tx']}}}
.ph{{position:relative;width:390px;height:844px;overflow:hidden;color:{v['tx']};background:#1a1a22}}
.gl{{background:{v['gl']};border:1px solid {v['gb']};backdrop-filter:blur({v['blur']}px) saturate(1.15);-webkit-backdrop-filter:blur({v['blur']}px) saturate(1.15);box-sizing:border-box}}
.pill{{display:flex;align-items:center;border-radius:999px;box-sizing:border-box}}
.ic{{fill:none;stroke:{v['ic']};stroke-width:1.5;stroke-linecap:round;stroke-linejoin:round;filter:drop-shadow(0 0 2px {v['ig']});flex:none}}
.ic.g{{stroke:{v['gain']};filter:none}}.ic.l{{stroke:{v['loss']};filter:none}}
.ink{{fill:none;stroke:#4A2E18;stroke-width:1.7;stroke-linecap:round;stroke-linejoin:round;flex:none}}
.st{{display:flex;align-items:center;gap:6px}}.v{{font-size:17px;font-weight:500;line-height:22px}}
.am{{display:inline-flex;align-items:center;gap:3px;font-size:13px;font-weight:500;line-height:18px}}
.dim{{color:{v['dim']}}}.gn{{color:{v['gain']}}}
.bar{{display:block;height:4px;border-radius:2px;background:{v['tr']};overflow:hidden}}.bar span{{display:block;height:4px;border-radius:2px;background:{v['ic']}}}
.cream{{background:linear-gradient({v['c1']},{v['c2']});box-shadow:0 0 24px {v['cg']};color:#4A2E18}}
.disc{{border-radius:50%;display:flex;align-items:center;justify-content:center;border-color:{v['db']}}}
.sheet{{position:absolute;left:0;right:0;bottom:0;background:{v['sh']};border-top:1px solid {v['se']};border-radius:30px 30px 0 0;backdrop-filter:blur({v['blur']}px);-webkit-backdrop-filter:blur({v['blur']}px);box-sizing:border-box;padding:20px 20px 24px;display:flex;flex-direction:column;gap:12px}}
.tile{{flex:none;width:140px;min-height:150px;border-radius:22px;padding:12px;box-sizing:border-box;display:flex;flex-direction:column;align-items:flex-start;gap:3px;text-align:left;background:{v['cd']};border:1px solid {v['cb']}}}
.tile.on{{{con_rule};border:1.5px solid {v['cob']}}}.tile.up{{border:1.5px dashed {v['cob']}}}
.nm{{font-size:15px;font-weight:600;line-height:19px}}
.cnt{{position:absolute;top:-3px;right:-3px;min-width:22px;height:22px;border-radius:11px;background:{v['tx']};color:{'#2B1C10' if v['tx'].upper().startswith('#F') else '#FFF4DE'};font-size:12px;font-weight:700;line-height:22px;text-align:center;box-sizing:border-box;padding:0 6px}}
</style>'''

def page(title, t, body, w=390, h=844):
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
{css(t)}
</helmet>
<div class="ph">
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

# ---------- les pièces ----------
def bg(kind, top=0):
    alt = 'La tour et la cité dans le désert, la nuit' if kind == 'nuit' else 'La tour et la cité dans le désert, de jour'
    return f'<img src="{BG[kind]}" alt="{alt}" style="position: absolute; left: 0; top: {top}px; width: 390px; height: 845px">'

def scrim(t):
    v = T[t]
    return (f'<div aria-hidden="true" style="position: absolute; inset: 0; pointer-events: none; '
            f'background: linear-gradient({v["s1"]} 0%, rgba(0,0,0,0) 24%, rgba(0,0,0,0) 72%, {v["s2"]} 100%)"></div>')

def top_pill(right=16, h=52, top=56):
    return f'''<button class="gl pill" aria-label="Voir ce que rapporte ta cité" style="position: absolute; left: 16px; right: {right}px; top: {top}px; height: {h}px; padding: 0 16px 0 18px; gap: 16px">
<span class="st" style="flex: 1">{ic('menace')}<span class="v">34</span></span>
<span class="st">{ic('bois')}<span class="v">85</span></span>
<span class="st">{ic('briques')}<span class="v">67</span></span>
{ic('chevron', 18, style='margin-left: -6px')}
</button>'''

def tier_pill(top=120, h=54, bar=True):
    inner = (f'<span style="display: flex; flex-direction: column; gap: 5px; padding: 8px 0">'
             f'<span style="display: flex; align-items: center; gap: 12px"><span class="v">Bourg</span>'
             f'<span class="am">{ic("population", 18)}162/250</span></span>'
             f'<span class="bar"><span style="width: 41%"></span></span></span>') if bar else (
             f'<span class="v" style="font-size: 15px">Bourg</span>'
             f'<span class="bar" style="width: 36px"><span style="width: 41%"></span></span>'
             f'<span class="am">{ic("population", 18)}162/250</span>')
    return f'''<button class="gl pill" aria-label="Bourg, 162 habitants sur 250. Voir les paliers" style="position: absolute; left: 50%; transform: translateX(-50%); top: {top}px; height: {h}px; padding: 0 14px 0 16px; gap: 12px; white-space: nowrap">
{ic('palier')}{inner}{ic('fleche', 18)}
</button>'''

def tag(x, y, cls='gl', extra=''):
    # l'étiquette du chantier en cours, centrée sur (x, y)
    return f'''<span class="{cls} pill" style="position: absolute; left: {x - 30}px; top: {y - 14}px; width: 60px; height: 28px; justify-content: center; gap: 4px{extra}">{ic('temps', 16)}<span class="am" style="font-size: 14px">13</span></span>'''

MARKS = [(114, 354), (148, 336), (197, 328), (238, 339), (280, 374)]
TAG = (251, 308)

def tile(icon, name, cost, gain, cls='', sub=None):
    c = ''.join(f'<span class="am">{ic(i, 16)}{n}</span>' for i, n in cost)
    s = f'<span class="am dim">{sub}</span>' if sub else ''
    return f'''<button class="tile {cls}" aria-label="{name}">
{ic(icon, 30, style='margin-bottom: 4px')}
<span class="nm">{name}</span>{s}
<span style="display: flex; gap: 2px 6px; flex-wrap: wrap">{c}</span>
<span class="am gn">{gain}</span>
</button>'''

def tray(close_cls='gl disc', on='on'):
    g_pop = lambda n: f'{ic("population", 16, "ic g")}+{n}'
    return f'''<div class="sheet" style="top: 508px">
<div style="display: flex; align-items: center; gap: 12px; height: 48px">
<span style="font-size: 22px; font-weight: 600; flex: 1">Bâtir</span>
<span class="am">{ic('chantier', 18)}2</span><span class="am">{ic('temps', 18)}38</span>
<button class="{close_cls}" aria-label="Fermer Bâtir" style="width: 48px; height: 48px">{ic('fermer')}</button>
</div>
<div style="display: flex; gap: 10px; margin-right: -20px; overflow: hidden">
{tile('etage', 'Étage 13', [('briques', 90), ('temps', 65)], g_pop(5), on)}
{tile('maisonBrique', 'Maison de brique', [('bois', 40), ('briques', 30), ('temps', 45)], g_pop(7), 'up')}
{tile('maison', 'Maison', [('bois', 40), ('temps', 25)], g_pop(5))}
{tile('scierie', 'Scierie', [('bois', 40), ('temps', 25)], f'{ic("bois", 16, "ic g")}+3/h')}
</div>
<button class="cream pill" style="height: 60px; flex-direction: column; justify-content: center"><span style="font-size: 19px; font-weight: 600; line-height: 23px">Reprendre</span><span style="font-size: 13px; font-weight: 500; opacity: .75">Maison de brique</span></button>
</div>'''

# ---------- les bas d'écran ----------
def bottom_today():
    return f'''<button class="cream pill" aria-label="Bâtir, 2 chantiers" style="position: absolute; left: 95px; bottom: 40px; width: 200px; height: 70px; flex-direction: column; justify-content: center"><span style="font-size: 22px; font-weight: 600; line-height: 27px">Bâtir</span><span style="font-size: 13px; font-weight: 500; opacity: .75">2 chantiers</span></button>
<button class="gl disc" aria-label="Réglages" style="position: absolute; right: 18px; bottom: 51px; width: 48px; height: 48px">{ic('reglages')}</button>'''

def bottom_a():
    return f'''<button class="cream disc" aria-label="Bâtir, 2 chantiers" style="position: absolute; left: 24px; bottom: 40px; width: 64px; height: 64px">{ic('outils', 30, 'ink')}<span class="cnt">2</span></button>
<button class="gl disc" aria-label="Réglages" style="position: absolute; right: 24px; bottom: 40px; width: 64px; height: 64px">{ic('reglages', 24)}</button>'''

def bottom_b(t):
    v = T[t]
    ring = f'conic-gradient({v["ic"]} 0 41%, {v["tr"]} 41% 100%)'
    return f'''<div class="gl pill" style="position: absolute; left: 16px; right: 16px; bottom: 34px; height: 72px; padding: 0 10px; justify-content: space-between">
<button aria-label="Bourg, 162 habitants sur 250. Voir les paliers" style="width: 96px; height: 56px; border-radius: 28px; display: flex; align-items: center; justify-content: center; gap: 8px">
<span style="width: 40px; height: 40px; border-radius: 20px; background: {ring}; display: flex; align-items: center; justify-content: center"><span style="width: 34px; height: 34px; border-radius: 17px; background: {v['cd'] if t == 'b-nuit' else 'rgba(255,255,255,.7)'}; display: flex; align-items: center; justify-content: center">{ic('palier', 20)}</span></span>
<span class="v">162</span></button>
<button class="cream disc" aria-label="Bâtir, 2 chantiers" style="position: relative; width: 60px; height: 60px">{ic('outils', 28, 'ink')}<span class="cnt">2</span></button>
<button aria-label="Réglages" style="width: 96px; height: 56px; border-radius: 28px; display: flex; align-items: center; justify-content: center">{ic('reglages', 24)}</button>
</div>'''

def bottom_c():
    return f'''<div style="position: absolute; left: 20px; bottom: 34px; width: 80px; height: 80px; border-radius: 40px; border: 1.5px solid rgba(248,214,160,.85); box-shadow: 0 0 18px rgba(255,200,120,.35); box-sizing: border-box; display: flex; align-items: center; justify-content: center">
<button class="cream disc" aria-label="Bâtir, 2 chantiers" style="position: relative; width: 66px; height: 66px">{ic('outils', 32, 'ink')}<span class="cnt" style="top: -8px; right: -8px">2</span></button>
</div>'''

# ---------- les marques d'amélioration ----------
def marks_a():
    return '\n'.join(
        f'<button class="gl disc" aria-label="Améliorer ce bâtiment" style="position: absolute; left: {x - 16}px; top: {y - 16}px; width: 32px; height: 32px; box-shadow: 0 2px 6px rgba(60,40,20,.18)">{ic("haut", 20)}</button>'
        for x, y in MARKS)

def marks_b():
    return '\n'.join(
        f'<button aria-label="Améliorer ce bâtiment" style="position: absolute; left: {x - 20}px; top: {y - 22}px; width: 40px; height: 44px; display: flex; align-items: center; justify-content: center">'
        f'<svg width="24" height="24" viewBox="-1 -1 26 26" aria-hidden="true" style="fill: none; stroke: #FFF6E2; stroke-width: 2.2; stroke-linecap: round; stroke-linejoin: round; filter: drop-shadow(0 1px 1px rgba(90,50,10,.55)) drop-shadow(0 0 5px rgba(255,165,50,.95))"><path d="{P["haut2"]}"></path></svg></button>'
        for x, y in MARKS)

def marks_c():
    out = []
    for x, y in MARKS:
        gy = y + 24
        out.append(
            f'<button aria-label="Améliorer ce bâtiment" style="position: absolute; left: {x - 24}px; top: {y - 14}px; width: 48px; height: 52px">'
            f'<span aria-hidden="true" style="position: absolute; left: 2px; top: {gy - y + 14 - 9}px; width: 44px; height: 18px; border-radius: 50%; border: 1.5px solid rgba(255,222,160,.95); box-shadow: 0 0 10px rgba(255,190,90,.8), inset 0 0 8px rgba(255,200,110,.6); box-sizing: border-box"></span>'
            f'<svg width="18" height="18" viewBox="-1 -1 26 26" aria-hidden="true" style="position: absolute; left: 15px; top: 4px; fill: none; stroke: #FFE9C2; stroke-width: 2.2; stroke-linecap: round; stroke-linejoin: round; filter: drop-shadow(0 0 3px rgba(255,180,70,.95))"><path d="{P["haut"]}"></path></svg></button>')
    return '\n'.join(out)

# ---------- les écrans ----------
boards = {}

def write(name, title, t, body):
    with open(os.path.join(OUT, name), 'w', encoding='utf-8', newline='\n') as f:
        f.write(page(title, t, body))
    boards[name] = title

# Aujourd'hui
write('Main.dc.html', 'Aujourd’hui, accueil de jour', 'auj-jour',
      '\n'.join([bg('jour'), scrim('auj-jour'), top_pill(), tier_pill(), bottom_today()]))
write('Aujourdhui-Batir.dc.html', 'Aujourd’hui, Bâtir de jour', 'auj-jour',
      '\n'.join([bg('fleches', -170), top_pill(), tier_pill(), tray()]))

# A : deux disques
for th in ('jour', 'nuit'):
    t = f'a-{th}'
    write(f'A-{th.capitalize()}.dc.html', f'A, accueil de {th}', t,
          '\n'.join([bg(th), scrim(t), top_pill(), tier_pill(top=120, h=46, bar=False), bottom_a()]))
write('A-Batir.dc.html', 'A, Bâtir de jour', 'a-jour',
      '\n'.join([bg('jour', -170), top_pill(), tier_pill(top=120, h=46, bar=False), marks_a(), tag(*TAG), tray()]))

# B : le dock
for th in ('jour', 'nuit'):
    t = f'b-{th}'
    write(f'B-{th.capitalize()}.dc.html', f'B, accueil de {th}', t,
          '\n'.join([bg(th), scrim(t), top_pill(), bottom_b(t)]))
write('B-Batir.dc.html', 'B, Bâtir de jour', 'b-jour',
      '\n'.join([bg('jour', -170), top_pill(), marks_b(), tag(*TAG), tray()]))

# C : le sceau, verre fumé jour et nuit
def gear_top():
    return f'<button class="gl disc" aria-label="Réglages" style="position: absolute; right: 16px; top: 56px; width: 52px; height: 52px">{ic("reglages")}</button>'

for th in ('jour', 'nuit'):
    t = f'c-{th}'
    write(f'C-{th.capitalize()}.dc.html', f'C, accueil de {th}', t,
          '\n'.join([bg(th), scrim(t), top_pill(right=78), gear_top(), tier_pill(top=120, h=46, bar=False), bottom_c()]))
write('C-Batir.dc.html', 'C, Bâtir de jour', 'c-jour',
      '\n'.join([bg('jour', -170), top_pill(right=78), gear_top(), tier_pill(top=120, h=46, bar=False), marks_c(), tag(*TAG), tray()]))

# ---------- l'index ----------
groups = [
    ('auj', 'Aujourd’hui', ['Main.dc.html', 'Aujourdhui-Batir.dc.html']),
    ('a', 'A · Deux disques, verre sable', ['A-Jour.dc.html', 'A-Nuit.dc.html', 'A-Batir.dc.html']),
    ('b', 'B · Le dock, verre clair', ['B-Jour.dc.html', 'B-Nuit.dc.html', 'B-Batir.dc.html']),
    ('c', 'C · Le sceau, verre fumé jour et nuit', ['C-Jour.dc.html', 'C-Nuit.dc.html', 'C-Batir.dc.html']),
]
canvas = {
    'v': 3, 'createdOnFiles': {'v': 1, 'at': '2026-12-08T15:10:00Z'},
    'title': 'Calamity : UI raffinée, 3 propositions', 'launch': {'view': 'canvas'}, 'pages': [],
    'boards': {}, 'order': [], 'notes': {}, 'designSystems': [],
}
x = 0
for key, title, files in groups:
    x0 = x
    for f in files:
        canvas['boards'][f] = {'x': x, 'y': 0, 'w': 390, 'h': 844, 'title': boards[f], 'is_interactive': False}
        canvas['order'].append(f)
        x += 470
    canvas['notes']['titre-' + key] = {'x': x0, 'y': -300, 'text': title, 'kind': 'title1', 'maxW': x - 80 - x0}
    x += 200
for b in canvas['boards'].values():
    del b['is_interactive']
with open(os.path.join(OUT, 'canvas.json'), 'w', encoding='utf-8', newline='\n') as f:
    json.dump(canvas, f, ensure_ascii=False, indent=2)
for n in sorted(os.listdir(OUT)):
    print(n, os.path.getsize(os.path.join(OUT, n)))
