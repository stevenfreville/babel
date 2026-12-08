# Itération 4 : cinq propositions tirées de 1 (Lumière affinée), 3 (Une ligne) et 5 (Cadran), boutons à plat.
# Steven, 8 décembre : « j'aime bien 1, 3 et 5 mais pas le gradiant sur les boutons. Et pour l'icône, le 1. »
# A Cadran et ligne : petit cadran à gauche, la ligne des matières, le palier en fil d'or, Bâtir seul au centre.
# B Grand cadran : la Menace en cadran au centre, Bâtir au centre en bas dans un double anneau.
# C Coins et cadran : cadran en haut à gauche, matières à droite, palier au milieu, deux anneaux étiquetés.
# D Ligne et anneaux : la ligne et le fil d'or en haut, deux anneaux étiquetés en bas.
# E Bâtir au cadran : le palier devient l'arc autour de Bâtir ; la Menace en grand chiffre à gauche.
import json, os
from maquette import P, PAL, MARKS, TAG, ITEMS, ic, page, bg, veil, cost_line, gain_line

OUT = os.path.join(os.path.dirname(__file__), 'project')

# ---------------------------------------------------------------- pièces
def arc(size, r, frac, t, sw=2):
    v = PAL[t]
    c = 2 * 3.14159 * r
    m = size / 2
    return (f'<svg width="{size}" height="{size}" viewBox="0 0 {size} {size}" aria-hidden="true" style="position: absolute; left: 0; top: 0">'
            f'<circle cx="{m}" cy="{m}" r="{r}" fill="none" stroke="{v["ring"]}" stroke-width="1"></circle>'
            f'<circle cx="{m}" cy="{m}" r="{r}" fill="none" stroke="{v["ic"]}" stroke-width="{sw}" stroke-linecap="round" stroke-dasharray="{c * frac:.1f} {c:.1f}" transform="rotate(-90 {m} {m})" style="filter: drop-shadow(0 0 2px {v["ig"]})"></circle></svg>')

def cadran(t, x, y, size, num, label):
    v = PAL[t]
    lab = (f'<span class="h cap dim" style="position: absolute; left: 0; right: 0; top: {size * .62:.0f}px; text-align: center; font-size: 8px; letter-spacing: .3em; padding-left: .3em">Menace</span>'
           if label else '')
    top = size * (.22 if label else .5) - (num * 1.12 / 2 if not label else 0)
    return (f'<button aria-label="Menace 34 sur 100. Voir ce que rapporte ta cité" style="position: absolute; left: {x}px; top: {y}px; width: {size}px; height: {size}px; border-radius: 50%; background: {v["flat"]}">'
            f'{arc(size, size / 2 - 4, .34, t)}'
            f'<span class="h" style="position: absolute; left: 0; right: 0; top: {top:.0f}px; text-align: center; font-size: {num}px; line-height: {num * 1.12:.0f}px; font-weight: 300">34</span>{lab}</button>')

def stats_line(t, x, y, menace=True):
    m = f'<span class="r" style="gap: 6px">{ic("menace", 20)}34</span>' if menace else ''
    return (f'<button class="h r" aria-label="{"Menace 34, " if menace else ""}bois 85, briques 67. Voir ce que rapporte ta cité" style="position: absolute; left: {x}px; top: {y}px; gap: 18px; font-size: 18px; line-height: 24px">'
            f'{m}<span class="r" style="gap: 6px">{ic("bois", 18)}85</span><span class="r" style="gap: 6px">{ic("briques", 18)}67</span></button>')

def hair_palier(top):
    return f'''<button aria-label="Bourg, 162 habitants sur 250. Voir les paliers" style="position: absolute; left: 24px; right: 24px; top: {top}px; height: 36px; display: flex; flex-direction: column; gap: 7px">
<span class="hair" style="align-self: stretch"><span style="width: 41%"></span></span>
<span class="r h" style="align-self: stretch; justify-content: space-between"><span class="cap">Bourg</span><span class="cap dim r" style="gap: 6px">{ic('population', 12)}162 / 250</span></span>
</button>'''

def menace_number():
    return f'''<button class="h" aria-label="Menace 34 sur 100. Voir ce que rapporte ta cité" style="position: absolute; left: 24px; top: 50px; display: flex; flex-direction: column; align-items: flex-start">
<span class="cap dim">Menace</span>
<span class="r" style="gap: 8px">{ic('menace', 24)}<span style="font-size: 42px; line-height: 48px; font-weight: 300">34</span></span>
</button>'''

def materials_column():
    return f'''<div class="h" style="position: absolute; right: 24px; top: 56px; display: flex; flex-direction: column; align-items: flex-end; gap: 8px; font-size: 18px; line-height: 22px">
<span class="r" style="gap: 8px">85{ic('bois', 18)}</span>
<span class="r" style="gap: 8px">67{ic('briques', 18)}</span>
</div>'''

def palier_capsule(t, left=137, top=58):
    v = PAL[t]
    return f'''<button class="h" aria-label="Bourg, 162 habitants sur 250. Voir les paliers" style="position: absolute; left: {left}px; top: {top}px; width: 116px; padding: 10px 0 11px; border: 1px solid {v['ring']}; border-radius: 30px; background: {v['flat']}; display: flex; flex-direction: column; align-items: center; gap: 6px">
<span class="cap" style="letter-spacing: .4em; padding-left: .4em">Bourg</span>
<span class="hair" style="width: 64px"><span style="width: 41%"></span></span>
<span class="dim r" style="font-size: 12px; line-height: 14px; gap: 4px">{ic('population', 13)}162 / 250</span>
</button>'''

def palier_column(t):
    return f'''<button class="h" aria-label="Bourg, 162 habitants sur 250. Voir les paliers" style="position: absolute; left: 125px; top: 146px; width: 140px; display: flex; flex-direction: column; align-items: center; gap: 5px">
<span class="cap" style="letter-spacing: .4em; padding-left: .4em">Bourg</span>
<span class="hair" style="width: 80px"><span style="width: 41%"></span></span>
<span class="cap dim r" style="gap: 5px; letter-spacing: .12em">{ic('population', 12)}162 / 250</span>
</button>'''

def reglages(x=None, right=None, top=56, size=44):
    pos = f'left: {x}px' if x is not None else f'right: {right}px'
    return f'<button class="ring h" aria-label="Réglages" style="position: absolute; {pos}; top: {top}px; width: {size}px; height: {size}px">{ic("reglages", 20)}</button>'

def count(top=-6, right=-14):
    return f'<span class="h acc" style="position: absolute; top: {top}px; right: {right}px; font-size: 14px; font-weight: 500">2</span>'

def pair_bottom():
    return f'''<div style="position: absolute; left: 26px; bottom: 36px; display: flex; flex-direction: column; align-items: center; gap: 8px">
<button class="ring p" aria-label="Bâtir, 2 chantiers" style="position: relative; width: 64px; height: 64px">{ic('batir', 30)}{count(-8, -12)}</button>
<span class="cap h acc">Bâtir</span>
</div>
<div style="position: absolute; right: 26px; bottom: 36px; display: flex; flex-direction: column; align-items: center; gap: 8px">
<button class="ring h" aria-label="Réglages" style="width: 64px; height: 64px">{ic('reglages', 24)}</button>
<span class="cap h dim">Réglages</span>
</div>'''

def center_ring():
    return f'''<div style="position: absolute; left: 157px; bottom: 34px; width: 76px; display: flex; flex-direction: column; align-items: center; gap: 10px">
<button class="ring p" aria-label="Bâtir, 2 chantiers" style="position: relative; width: 76px; height: 76px">{ic('batir', 36)}{count()}</button>
<span class="cap h acc" style="letter-spacing: .4em; padding-left: .4em">Bâtir</span>
</div>'''

def center_double(t):
    v = PAL[t]
    return f'''<div style="position: absolute; left: 149px; bottom: 30px; width: 92px; display: flex; flex-direction: column; align-items: center; gap: 8px">
<span style="width: 92px; height: 92px; border-radius: 46px; border: 1px solid {v['ring']}; display: flex; align-items: center; justify-content: center; box-sizing: border-box">
<button class="ring p" aria-label="Bâtir, 2 chantiers" style="position: relative; width: 72px; height: 72px">{ic('batir', 34)}{count(-12, -18)}</button></span>
<span class="cap h acc" style="letter-spacing: .4em; padding-left: .4em">Bâtir</span>
</div>'''

def center_arc(t):
    return f'''<div style="position: absolute; left: 141px; bottom: 54px; width: 108px; height: 108px">
{arc(108, 50, .41, t)}
<button class="ring p" aria-label="Bâtir, 2 chantiers. Bourg, 162 habitants sur 250" style="position: absolute; left: 14px; top: 14px; width: 80px; height: 80px">{ic('batir', 36)}</button>
<span class="h acc" style="position: absolute; top: 0; right: -6px; font-size: 14px; font-weight: 500">2</span>
</div>
<span class="cap h" style="position: absolute; right: 262px; bottom: 100px; letter-spacing: .4em">Bourg</span>
<span class="cap h dim r" style="position: absolute; left: 262px; bottom: 100px; gap: 5px; letter-spacing: .12em">{ic('population', 12)}162 / 250</span>
<span class="cap h acc" style="position: absolute; left: 0; right: 0; bottom: 28px; text-align: center; letter-spacing: .4em; padding-left: .4em">Bâtir</span>'''

# ---------------------------------------------------------------- marques d'amélioration
def m_orb(t):
    return '\n'.join(
        f'<button aria-label="Améliorer ce bâtiment" style="position: absolute; left: {x - 16}px; top: {y - 20}px; width: 32px; height: 40px">'
        f'<span style="position: absolute; left: 9px; top: 2px; display: flex">{ic("haut", 14, sw=2.4)}</span>'
        f'<span style="position: absolute; left: 12px; top: 20px; width: 8px; height: 8px; border-radius: 4px; background: #FFF0CF; box-shadow: 0 0 5px 2px rgba(255,190,90,.85)"></span></button>'
        for x, y in MARKS)

def m_target(t):
    v = PAL[t]
    return '\n'.join(
        f'<button aria-label="Améliorer ce bâtiment" style="position: absolute; left: {x - 14}px; top: {y - 14}px; width: 28px; height: 28px; border-radius: 14px; border: 1px solid {v["ic"]}; background: {v["flat"]}; display: flex; align-items: center; justify-content: center; box-sizing: border-box">'
        f'<span class="cream" style="width: 16px; height: 16px; border-radius: 8px; display: flex; align-items: center; justify-content: center">{ic("haut", 11, "ink", sw=3)}</span></button>'
        for x, y in MARKS)

def m_needle(t):
    v = PAL[t]
    return '\n'.join(
        f'<button aria-label="Améliorer ce bâtiment" style="position: absolute; left: {x - 14}px; top: {y - 22}px; width: 28px; height: 46px; display: flex; flex-direction: column; align-items: center">'
        f'<span class="ring p" style="width: 24px; height: 24px">{ic("haut", 14, sw=2.2)}</span>'
        f'<span style="width: 1px; height: 16px; background: {v["ic"]}; opacity: .7"></span></button>'
        for x, y in MARKS)

def m_diamond(t):
    v = PAL[t]
    return '\n'.join(
        f'<button aria-label="Améliorer ce bâtiment" style="position: absolute; left: {x - 15}px; top: {y - 15}px; width: 30px; height: 30px; display: flex; align-items: center; justify-content: center">'
        f'<span style="width: 20px; height: 20px; transform: rotate(45deg); border: 1.5px solid {v["ic"]}; background: {v["pfill"]}; box-sizing: border-box; display: flex; align-items: center; justify-content: center">'
        f'<span style="transform: rotate(-45deg); display: flex">{ic("haut", 12, sw=2.6)}</span></span></button>'
        for x, y in MARKS)

def m_small_ring(t):
    v = PAL[t]
    return '\n'.join(
        f'<button class="ring p" aria-label="Améliorer ce bâtiment" style="position: absolute; left: {x - 13}px; top: {y - 13}px; width: 26px; height: 26px; background: {v["flat"]}">{ic("haut", 15, sw=2.2)}</button>'
        for x, y in MARKS)

def site_tag():
    return f'<span class="h r" style="position: absolute; left: {TAG[0] - 20}px; top: {TAG[1] - 11}px; gap: 4px; font-size: 15px; line-height: 22px">{ic("temps", 15)}13</span>'

# ---------------------------------------------------------------- Bâtir
def veil_tray(t, top=420):
    v = PAL[t]['veil']
    return (f'<div aria-hidden="true" style="position: absolute; left: 0; right: 0; bottom: 0; top: {top}px; '
            f'background: linear-gradient(rgba({v},0) 0%, rgba({v},.86) 24%, rgba({v},.95) 100%)"></div>')

def primary(t, kind, extra=''):
    v = PAL[t]
    if kind == 'cream':
        return f'<button class="cream" style="height: 56px; border-radius: 28px; display: flex; flex-direction: column; align-items: center; justify-content: center; {extra}"><span class="cap" style="font-size: 13px; letter-spacing: .3em; padding-left: .3em; font-weight: 600">Reprendre</span><span style="font-size: 12px; line-height: 16px; opacity: .75">Maison de brique</span></button>'
    return f'<button style="height: 54px; border-radius: 27px; background: {v["ic"]}; color: {v["onacc"]}; display: flex; flex-direction: column; align-items: center; justify-content: center; {extra}"><span class="cap" style="font-size: 13px; letter-spacing: .3em; padding-left: .3em">Reprendre</span><span style="font-size: 12px; line-height: 16px; opacity: .8">Maison de brique</span></button>'

def head_row(close_size=44):
    return (f'<div class="r" style="gap: 14px; height: 44px; padding-right: 24px"><span class="cap" style="font-size: 12px; letter-spacing: .42em; flex: 1">Bâtir</span>'
            f'<span class="am" style="font-size: 14px; gap: 4px">{ic("chantier", 16)}2</span><span class="am" style="font-size: 14px; gap: 4px">{ic("temps", 16)}38</span>'
            f'<button class="ring" aria-label="Fermer Bâtir" style="width: {close_size}px; height: {close_size}px">{ic("fermer", 18)}</button></div>')

def tray_rings(t, top=506):
    items = []
    for icon, name, cost, g, state in ITEMS:
        ring = {'on': 'ring p', 'up': 'ring d'}.get(state, 'ring')
        items.append(f'''<button aria-label="{name}" style="flex: none; width: 100px; display: flex; flex-direction: column; align-items: center; gap: 6px; text-align: center">
<span class="{ring}" style="width: 64px; height: 64px">{ic(icon, 30)}</span>
<span style="font-size: 14px; line-height: 18px; height: 36px; display: flex; align-items: center">{name}</span>
<span class="dim" style="font-size: 11.5px; line-height: 16px; display: flex; gap: 6px">{cost_line(cost)}</span>
<span style="font-size: 12px; line-height: 16px">{gain_line(g)}</span>
</button>''')
    return f'''{veil_tray(t)}
<div style="position: absolute; left: 24px; right: 0; top: {top}px; bottom: 28px; display: flex; flex-direction: column; gap: 14px">
{head_row()}
<div style="display: flex; gap: 14px; overflow: hidden">
{chr(10).join(items)}
</div>
{primary(t, 'acc', 'margin-right: 24px')}
</div>'''

def tray_focus(t):
    v = PAL[t]
    def side(icon, x, cls, name):
        return f'<button class="{cls}" aria-label="{name}" style="position: absolute; left: {x - 28}px; top: 586px; width: 56px; height: 56px; opacity: .75">{ic(icon, 26)}</button>'
    return f'''{veil_tray(t)}
<span class="cap" style="position: absolute; left: 0; right: 0; top: 514px; text-align: center; font-size: 12px; letter-spacing: .42em; padding-left: .42em">Bâtir</span>
<span class="r dim" style="position: absolute; left: 0; right: 0; top: 534px; justify-content: center; gap: 14px; font-size: 13px"><span class="am" style="gap: 4px">{ic('chantier', 14)}2</span><span class="am" style="gap: 4px">{ic('temps', 14)}38</span></span>
<button class="ring" aria-label="Fermer Bâtir" style="position: absolute; right: 20px; top: 506px; width: 40px; height: 40px">{ic('fermer', 16)}</button>
{side('maison', 80, 'ring', 'Maison')}
<button class="ring p" aria-label="Étage 13" style="position: absolute; left: 153px; top: 572px; width: 84px; height: 84px">{ic('etage', 40)}</button>
{side('maisonBrique', 310, 'ring d', 'Maison de brique')}
<span style="position: absolute; left: 0; right: 0; top: 666px; text-align: center; font-size: 19px; line-height: 24px">Étage 13</span>
<span class="r dim" style="position: absolute; left: 0; right: 0; top: 692px; justify-content: center; gap: 10px; font-size: 13px">{cost_line([('briques', 90), ('temps', 65)], 14)}<span style="font-size: 13px">{gain_line(('population', '+5'), 14)}</span></span>
<div style="position: absolute; left: 48px; right: 48px; top: 730px; display: flex; flex-direction: column">{primary(t, 'acc')}</div>'''

def tray_tiles(t, sheet):
    v = PAL[t]
    tiles = []
    for icon, name, cost, g, state in ITEMS:
        edge = {'on': f'border: 1.5px solid {v["ic"]}; background: {v["pfill"]}',
                'up': f'border: 1px dashed {v["ic"]}'}.get(state, f'border: 1px solid {v["ring"]}')
        tiles.append(f'''<button aria-label="{name}" style="flex: none; width: 132px; min-height: 148px; border-radius: 20px; padding: 12px; box-sizing: border-box; display: flex; flex-direction: column; align-items: flex-start; gap: 4px; text-align: left; {edge}">
{ic(icon, 30, style='margin-bottom: 4px')}<span style="font-size: 15px; line-height: 19px">{name}</span>
<span class="dim" style="display: flex; flex-wrap: wrap; gap: 2px 6px; font-size: 12.5px">{cost_line(cost, 13)}</span>
<span style="font-size: 12.5px">{gain_line(g, 13)}</span>
</button>''')
    body = f'''{head_row()}
<div style="display: flex; gap: 10px; margin-right: -20px; overflow: hidden">
{chr(10).join(tiles)}
</div>
{primary(t, 'acc', 'margin-right: 20px')}'''
    if sheet:
        return f'<div class="sheet" style="top: 500px; padding: 18px 0 24px 20px; display: flex; flex-direction: column; gap: 14px">{body}</div>'
    return f'''{veil_tray(t)}
<div style="position: absolute; left: 20px; right: 0; top: 506px; bottom: 26px; display: flex; flex-direction: column; gap: 14px">{body}</div>'''

# ---------------------------------------------------------------- les cinq
def A_top(t):
    return '\n'.join([cadran(t, 20, 46, 64, 22, False), stats_line(t, 98, 66, menace=False), reglages(right=20, top=56), hair_palier(124)])

def B_top(t):
    return '\n'.join([cadran(t, 147, 44, 96, 34, True),
                      f'<div class="h" style="position: absolute; left: 58px; top: 66px; width: 60px; display: flex; flex-direction: column; align-items: center; gap: 4px; font-size: 18px; line-height: 22px">{ic("bois", 20)}85</div>',
                      f'<div class="h" style="position: absolute; left: 272px; top: 66px; width: 60px; display: flex; flex-direction: column; align-items: center; gap: 4px; font-size: 18px; line-height: 22px">{ic("briques", 20)}67</div>',
                      palier_column(t), reglages(right=14, top=46, size=40)])

def C_top(t):
    return '\n'.join([cadran(t, 20, 46, 76, 26, True), materials_column(), palier_capsule(t)])

def D_top(t):
    return '\n'.join([stats_line(t, 24, 58), hair_palier(100)])

def E_top(t):
    return '\n'.join([menace_number(), materials_column(), reglages(x=173, top=60)])

PROPS = [
    ('A', 'Cadran et ligne', A_top, lambda t: center_ring(), m_orb, lambda t: tray_focus(t)),
    ('B', 'Grand cadran', B_top, center_double, m_target, lambda t: tray_tiles(t, True)),
    ('C', 'Coins et cadran', C_top, lambda t: pair_bottom(), m_needle, lambda t: tray_rings(t)),
    ('D', 'Ligne et anneaux', D_top, lambda t: pair_bottom(), m_diamond, lambda t: tray_tiles(t, False)),
    ('E', 'Bâtir au cadran', E_top, center_arc, m_small_ring, lambda t: tray_focus(t)),
]

made = {}
def write(name, title, t, body):
    with open(os.path.join(OUT, name), 'w', encoding='utf-8', newline='\n') as f:
        f.write(page(title, t, 'jost', body))
    made[name] = title

# ---------------------------------------------------------------- l'index
if __name__ == '__main__':
    for k, nom, top, bottom, marks, tray in PROPS:
        for th in ('jour', 'nuit'):
            write(f'Q{k}-{th.capitalize()}.dc.html', f'{k}, accueil de {th}', th,
                  '\n'.join([bg(th), veil(th, .68, .55), top(th), bottom(th)]))
        write(f'Q{k}-Batir.dc.html', f'{k}, Bâtir de jour', 'jour',
              '\n'.join([bg('jour', -170), veil('jour', .68, 0), top('jour'), marks('jour'), site_tag(), tray('jour')]))

    path = os.path.join(OUT, 'canvas.json')
    canvas = json.load(open(path, encoding='utf-8'))
    # La rangée du haut reste (Aujourd'hui, Lumière, l'icône) ; l'itération 3 (P1 à P5) laisse la place.
    old = [f for f in canvas['boards'] if f.startswith('P')]
    for f in old:
        del canvas['boards'][f]
    canvas['order'] = [f for f in canvas['order'] if f not in old]
    for n in range(1, 6):
        canvas['notes'].pop(f'titre-p{n}', None)
    print('retirés :', old)
    canvas['notes']['titre-icone']['text'] = 'L’icône Bâtir : la 1, marteau et truelle'
    for i, (k, nom, *_rest) in enumerate(PROPS, 1):
        y = 1300 * i
        for j, f in enumerate((f'Q{k}-Jour.dc.html', f'Q{k}-Nuit.dc.html', f'Q{k}-Batir.dc.html')):
            canvas['boards'][f] = {'x': 470 * j, 'y': y, 'w': 390, 'h': 844, 'title': made[f]}
            if f not in canvas['order']:
                canvas['order'].append(f)
        canvas['notes'][f'titre-q{k.lower()}'] = {'x': 0, 'y': y - 300, 'text': f'{k} · {nom}', 'kind': 'title1', 'maxW': 1330}
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        json.dump(canvas, f, ensure_ascii=False, indent=2)
    for k in sorted(os.listdir(OUT)):
        if k.startswith('Q'):
            print(k, os.path.getsize(os.path.join(OUT, k)))
