# Les candidates de l'icône « Bâtir », au trait fin sur la grille de 24 du kit (viewBox -1 -1 26 26).
# Chaque outil est dessiné debout dans son repère, puis tourné et posé : les chemins sortent en coordonnées finales.
import math

def _f(v):
    s = f'{v:.2f}'.rstrip('0').rstrip('.')
    return '0' if s in ('-0', '') else s

def place(pts, ang, cx, cy):
    """Tourne des points (x, y vers le bas) de ang degrés dans le sens des aiguilles, puis les pose en (cx, cy)."""
    a = math.radians(ang)
    c, s = math.cos(a), math.sin(a)
    return [(cx + x * c - y * s, cy + x * s + y * c) for x, y in pts]

def poly(pts, closed=True):
    d = 'M' + 'L'.join(f'{_f(x)} {_f(y)}' for x, y in pts)
    return d + ('Z' if closed else '')

def tool(shapes, ang, cx, cy):
    """shapes : liste de (points, fermé)."""
    return ''.join(poly(place(p, ang, cx, cy), cl) for p, cl in shapes)

# --- les outils, debout, la tête en haut, l'origine au croisement ---
def marteau(L=9):
    tete = [(-4.6, -8.6), (4.6, -8.6), (4.6, -5.1), (-3.4, -5.1), (-4.6, -6.3)]
    manche = [(0, -5.1), (0, L)]
    return [(tete, True), (manche, False)]

def truelle(L=9):
    d = [(0, -11.5), (1.5, -9.7), (2.5, -7.8), (3, -6), (2.7, -4.6), (1.4, -3.9), (0, -3.7)]
    lame = d + [(-x, y) for x, y in reversed(d[1:-1])]
    col = [(0, -3.6), (0, 0.6)]
    manche = [(-1.1, 0.6), (1.1, 0.6), (1.1, L), (-1.1, L)]
    return [(lame, True), (col, False), (manche, True)]

def maillet(L=9):
    tete = [(-4.3, -9.6), (4.3, -9.6), (4.3, -4.8), (-4.3, -4.8)]
    manche = [(0, -4.8), (0, L)]
    return [(tete, True), (manche, False)]

def ciseau(L=9):
    lame = [(0, 1.5), (0, -8.2), (-1.2, -8.2), (0, -10.6), (1.2, -8.2), (0, -8.2)]
    manche = [(-1.5, 1.5), (1.5, 1.5), (1.5, L), (-1.5, L)]
    return [(lame, False), (manche, True)]

ICONES = {}

# 1. Marteau et truelle croisés
ICONES['marteau-truelle'] = tool(marteau(), 45, 12, 12) + tool(truelle(), -45, 12, 12)

# 2. La truelle seule, en grand
ICONES['truelle'] = tool(truelle(L=9.5), 45, 11.6, 12.4)

# 3. Truelle et brique : une brique posée, la truelle au-dessus
brique = 'M3 14.5h11v5.5H3zM3 17.25h4.5M9.5 17.25H14'
ICONES['truelle-brique'] = brique + tool(truelle(L=6), 225, 15.9, 5.9)

# 4. La grue : mât, flèche, tirants, crochet et sa charge
ICONES['grue'] = ('M8 21V2M4.5 21h7M3 5.5h18M8 2L21 5.5M8 2L3 5.5'
                  'M17 5.5v5M14.8 10.5h4.4v3.7h-4.4z')

# 5. Le marteau seul, en grand
ICONES['marteau'] = tool(marteau(L=10.5), 45, 11, 13)

# 6. Le mur et le plus : trois rangs de briques en quinconce, un « + » au-dessus
ICONES['mur-plus'] = ('M3 20.5h13M3 20.5v-9h13v9M3 14.5h13M3 17.5h13M9.5 11.5v3M6.5 14.5v3M12.5 14.5v3M9.5 17.5v3'
                      'M19 3.5v6M16 6.5h6')

NOMS = {
    'marteau-truelle': 'Marteau et truelle',
    'truelle': 'La truelle seule',
    'truelle-brique': 'Truelle et brique',
    'grue': 'La grue',
    'marteau': 'Le marteau seul',
    'mur-plus': 'Le mur et le plus',
}

if __name__ == '__main__':
    # Une planche HTML locale pour vérifier le dessin (pas le canevas).
    import os, sys
    out = sys.argv[1]
    cells = []
    for k, d in ICONES.items():
        row = ''
        for bgc, col, glow in (('#141a33', '#EAB97A', 'rgba(242,190,110,.7)'), ('#f3e6d0', '#A8691E', 'rgba(255,190,90,.6)')):
            for sz in (22, 34, 64):
                row += (f'<div style="background:{bgc};width:96px;height:96px;display:flex;align-items:center;justify-content:center">'
                        f'<svg width="{sz}" height="{sz}" viewBox="-1 -1 26 26" style="fill:none;stroke:{col};stroke-width:1.5;stroke-linecap:round;stroke-linejoin:round;filter:drop-shadow(0 0 2px {glow})"><path d="{d}"/></svg></div>')
        cells.append(f'<div style="display:flex;gap:4px;align-items:center"><div style="width:150px;font:14px sans-serif">{NOMS[k]}</div>{row}</div>')
    open(out, 'w', encoding='utf-8').write('<html><body style="margin:8px;background:#fff">' + ''.join(cells) + '</body></html>')
