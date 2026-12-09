# Icône et logo de Calamity : trois propositions.
# Écrit les SVG dans svg/, puis Chrome headless les rend en PNG dans png/.
# Usage : python art/ui/icone-logo/gen.py           les planches
#         python art/ui/icone-logo/gen.py appli     l'icône choisie (A) dans app/assets
import pathlib
import subprocess

ICI = pathlib.Path(__file__).parent
SVG = ICI / 'svg'
PNG = ICI / 'png'
CHROME = 'C:/Program Files/Google/Chrome/Application/chrome.exe'

OR = '#F2C27E'


def svg(corps, defs='', w=1024, h=1024):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}" width="{w}" height="{h}">'
            f'<defs>{defs}</defs>{corps}</svg>')


# ---------- 1. Néon de nuit : la tour en trait d'or qui luit ----------

ETAGES = [  # (bas y, haut y, demi-largeur bas, demi-largeur haut, arcades)
    (800, 665, 206, 196, 4),
    (665, 545, 160, 151, 3),
    (545, 440, 118, 111, 3),
    (440, 352, 80, 75, 2),
]
CABANE = (352, 292, 34)


def arcade(cx, yb, h, w):
    """Une arche en trait : deux montants et un demi-cercle."""
    return f'M{cx - w},{yb} L{cx - w},{yb - h + w} A{w},{w} 0 0 1 {cx + w},{yb - h + w} L{cx + w},{yb}'


def tour_trait(x=512, sol=800, s=1.0):
    """Tour en trait : quatre gradins, rebords, arcades, cabane au sommet."""
    def X(d):
        return x + d * s

    def Y(v):
        return sol - (800 - v) * s

    traits, arches = [], []
    for yb, yh, lb, lh, n in ETAGES:
        traits.append(f'M{X(-lb)},{Y(yb)} L{X(-lh)},{Y(yh)} L{X(lh)},{Y(yh)} L{X(lb)},{Y(yb)}')
        pas = (lb + lh) / n
        haut = (yb - yh) * 0.46
        for k in range(n):
            cx = -((n - 1) * pas) / 2 + k * pas
            arches.append(arcade(X(cx), Y(yb), haut * s, 13 * s))
    yb, yh, w = CABANE
    traits.append(f'M{X(-w)},{Y(yb)} L{X(-w)},{Y(yh)} L{X(w)},{Y(yh)} L{X(w)},{Y(yb)}')
    sol_trait = f'M{X(-280)},{Y(800)} L{X(280)},{Y(800)}'
    return ' '.join(traits), ' '.join(arches), sol_trait


GLOW = ('<filter id="glow" x="-40%" y="-40%" width="180%" height="180%">'
        '<feGaussianBlur in="SourceGraphic" stdDeviation="16" result="b"/>'
        '<feColorMatrix in="b" type="matrix" values="1 0 0 0 0  0 1 0 0 0  0 0 1 0 0  0 0 0 .85 0" result="b2"/>'
        '<feMerge><feMergeNode in="b2"/><feMergeNode in="SourceGraphic"/></feMerge></filter>')


def p1_tour(trait=30, couleur=OR, lueur=True, **k):
    t, r, sl = tour_trait(**k)
    filtre = ' filter="url(#glow)"' if lueur else ''
    return (f'<g fill="none" stroke="{couleur}" stroke-linecap="round" stroke-linejoin="round"{filtre}>'
            f'<path d="{t} {sl}" stroke-width="{trait}"/>'
            f'<path d="{r}" stroke-width="{trait * 0.62:.0f}" opacity=".85"/></g>')


def p1_fond_defs():
    return ('<radialGradient id="fond" cx="50%" cy="62%" r="72%">'
            '<stop offset="0" stop-color="#26305C"/><stop offset="1" stop-color="#121731"/></radialGradient>'
            + GLOW +
            '<mask id="lune"><rect width="1024" height="1024" fill="#000"/>'
            '<circle cx="772" cy="236" r="62" fill="#fff"/><circle cx="800" cy="214" r="54" fill="#000"/></mask>')


def p1_fond():
    etoiles = ''.join(f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="#F7E3BF" opacity="{o}"/>'
                      for cx, cy, r, o in [(230, 210, 6, .8), (330, 120, 4, .55), (640, 150, 5, .6),
                                           (180, 420, 4, .45), (860, 420, 5, .5), (900, 130, 4, .5)])
    return (f'<rect width="1024" height="1024" fill="url(#fond)"/>{etoiles}'
            f'<rect width="1024" height="1024" fill="{OR}" mask="url(#lune)" filter="url(#glow)"/>')


def p1_icone():
    return svg(p1_fond() + p1_tour(sol=810), p1_fond_defs())


def p1_marque():
    # la tour seule, fond transparent, pour le logo
    return svg(p1_tour(sol=860, s=1.0), GLOW, 1024, 1024)


# ---------- 3. Aplat : tour pleine, l'éclair inverse les couleurs ----------

TERRE = '#B4512D'
TERRE_SOMBRE = '#9A4226'
CREME = '#F5E8D2'


def tour_pleine(x=512, sol=812, s=1.0):
    """Gradins pleins (un chemin) et arcades en creux (un autre chemin)."""
    def Y(v):
        return sol - (800 - v) * s
    d, creux = [], []
    for yb, yh, lb, lh, n in ETAGES:
        d.append(f'M{x - lb * s},{Y(yb)} L{x - lh * s},{Y(yh) + 12 * s} L{x + lh * s},{Y(yh) + 12 * s} L{x + lb * s},{Y(yb)} Z')
        pas = (lb + lh) / n
        haut = (yb - yh) * 0.5
        for k in range(n):
            cx = x + (-((n - 1) * pas) / 2 + k * pas) * s
            w = 17 * s
            creux.append(f'M{cx - w},{Y(yb)} L{cx - w},{Y(yb) - haut * s + w} A{w},{w} 0 0 1 {cx + w},{Y(yb) - haut * s + w} L{cx + w},{Y(yb)} Z')
    yb, yh, w = CABANE
    d.append(f'M{x - w * s},{Y(yb) + 12 * s} L{x - w * s},{Y(yh)} L{x + w * s},{Y(yh)} L{x + w * s},{Y(yb) + 12 * s} Z')
    return ' '.join(d), ' '.join(creux)


# la fissure : une ligne brisée du sommet à la base, un peu à droite du centre
FISSURE = [(548, 250), (520, 352), (560, 440), (522, 545), (566, 665), (530, 820)]


def p3_dessin(fond, tour, x=512, sol=812, s=1.0):
    t, creux = tour_pleine(x, sol, s)
    f = ' L'.join(f'{x + (a - 512) * s:.1f},{sol - (812 - b) * s:.1f}' for a, b in FISSURE)
    defs = (f'<mask id="fendu"><rect width="1024" height="1024" fill="#fff"/>'
            f'<path d="{creux}" fill="#000"/>'
            f'<path d="M{f}" fill="none" stroke="#000" stroke-width="{26 * s:.1f}" stroke-linejoin="miter" stroke-linecap="butt"/></mask>')
    corps = (f'<g mask="url(#fendu)"><path d="{t}" fill="{tour}" stroke="{tour}" stroke-width="10" stroke-linejoin="round"/></g>')
    return defs, corps


def p3_icone():
    defs, corps = p3_dessin(TERRE, CREME, sol=858, s=1.17)
    dune = f'<path d="M0,872 Q512,822 1024,872 L1024,1024 L0,1024 Z" fill="{TERRE_SOMBRE}"/>'
    return svg(f'<rect width="1024" height="1024" fill="{TERRE}"/>{dune}{corps}', defs)


def p3_marque(fond, tour):
    defs, corps = p3_dessin(fond, tour)
    return svg(corps, defs)


# ---------- Néon, deux autres versions ----------

# B. La tour de l'écran de chargement : le chemin de l'icône « tour » du kit (app/src/ui/kit/Icon.tsx),
# sur la grille 0..24, centrée et agrandie. Fond uni #141A33 comme le splash natif.
TOUR_KIT = 'M5 20h14M7.5 20l1-5h7l1 5M9 15l.7-4h4.6l.7 4M10 11l.5-4h3l.5 4M11 7V4h2v3'
NUIT = '#141A33'
OR_KIT = '#EAB97A'


def tour_kit(echelle=36, cy=512, trait=0.8, couleur=OR_KIT, lueur=True):
    filtre = ' filter="url(#glow)"' if lueur else ''
    return (f'<g{filtre}><g transform="translate(512 {cy}) scale({echelle}) translate(-12 -12)" fill="none" '
            f'stroke="{couleur}" stroke-width="{trait}" stroke-linecap="round" stroke-linejoin="round">'
            f'<path d="{TOUR_KIT}"/></g></g>')


def b_icone():
    return svg(f'<rect width="1024" height="1024" fill="{NUIT}"/>' + tour_kit(), GLOW)


# C. Tour et cadran : la tour à gradins dans l'anneau de la jauge de l'accueil.
def anneau(cx=512, cy=512, r=388, couleur=OR):
    return (f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="none" stroke="{couleur}" stroke-width="10" opacity=".28"/>'
            f'<g filter="url(#glow)" fill="none" stroke="{couleur}" stroke-linecap="round">'
            f'<path d="M{cx},{cy - r} A{r},{r} 0 1 1 {cx - r},{cy}" stroke-width="22"/>'
            f'<circle cx="{cx - r}" cy="{cy}" r="20" fill="{couleur}" stroke="none"/></g>')


def c_icone():
    defs = ('<radialGradient id="fond" cx="50%" cy="55%" r="72%">'
            '<stop offset="0" stop-color="#26305C"/><stop offset="1" stop-color="#121731"/></radialGradient>' + GLOW)
    return svg('<rect width="1024" height="1024" fill="url(#fond)"/>' + anneau()
               + p1_tour(trait=26, sol=702, s=0.62), defs)


def c_marque(couleur=OR, lueur=True):
    return svg(anneau(couleur=couleur) + p1_tour(trait=26, sol=702, s=0.62, couleur=couleur, lueur=lueur), GLOW)


def rogner(nom):
    from PIL import Image
    f = PNG / f'{nom}.png'
    im = Image.open(f).convert('RGBA')
    b = im.getchannel('A').point(lambda a: 255 if a > 8 else 0).getbbox()
    im.crop((b[0] - 6, b[1] - 6, b[2] + 6, b[3] + 6)).save(f)


def rendre(nom, contenu, taille=1024):
    SVG.mkdir(exist_ok=True)
    PNG.mkdir(exist_ok=True)
    f = SVG / f'{nom}.svg'
    f.write_text(contenu, encoding='utf-8')
    sortie = PNG / f'{nom}.png'
    subprocess.run([CHROME, '--headless=new', '--disable-gpu', '--hide-scrollbars',
                    '--default-background-color=00000000', f'--window-size={taille},{taille}',
                    f'--screenshot={sortie}', f.resolve().as_uri()],
                   check=True, capture_output=True)
    print(sortie)


# ---------- Export vers l'appli : l'icône A (gradins et arcades), choisie le 2026-12-09 ----------

ASSETS = ICI.parent.parent.parent / 'app' / 'assets'
ZONE = 0.667  # Android : seuls les 72 dp du centre d'un calque de 108 dp se voient


def dans_la_zone(contenu):
    return f'<g transform="translate(512 512) scale({ZONE}) translate(-512 -512)">{contenu}</g>'


def exporter_appli():
    from PIL import Image
    import shutil
    calques = {
        'icon': p1_icone(),
        'android-icon-background': svg('<rect width="1024" height="1024" fill="#121731"/>' + dans_la_zone(p1_fond()), p1_fond_defs()),
        'android-icon-foreground': svg(dans_la_zone(p1_tour(sol=810)), GLOW),
        'android-icon-monochrome': svg(dans_la_zone(p1_tour(sol=810, couleur='#FFFFFF', lueur=False)), GLOW),
    }
    for nom, contenu in calques.items():
        rendre(f'appli-{nom}', contenu)
        shutil.copy(PNG / f'appli-{nom}.png', ASSETS / f'{nom}.png')
    # iOS refuse la transparence : l'icône est enregistrée sans alpha
    Image.open(ASSETS / 'icon.png').convert('RGB').save(ASSETS / 'icon.png')
    Image.open(ASSETS / 'icon.png').resize((48, 48), Image.LANCZOS).save(ASSETS / 'favicon.png')
    print('assets de l\'appli à jour')


if __name__ == '__main__':
    import sys
    if sys.argv[1:] == ['appli']:
        exporter_appli()
        sys.exit()
    rendre('p1-icone', p1_icone())
    rendre('p1-marque', p1_marque())
    rendre('p1-marque-encre', svg(p1_tour(sol=860, couleur='#8A5A22', lueur=False), GLOW))
    rendre('p3-icone', p3_icone())
    rendre('p3-marque-creme', p3_marque(TERRE, CREME))
    rendre('p3-marque-terre', p3_marque(CREME, TERRE))
    rendre('b-icone', b_icone())
    rendre('b-marque', svg(tour_kit(echelle=40, cy=520), GLOW))
    rendre('b-marque-encre', svg(tour_kit(echelle=40, cy=520, couleur='#8A5A22', lueur=False), GLOW))
    rendre('c-icone', c_icone())
    rendre('c-marque', c_marque())
    rendre('c-marque-encre', c_marque('#8A5A22', False))
    for m in ['p1-marque', 'p1-marque-encre', 'p3-marque-creme', 'p3-marque-terre',
              'b-marque', 'b-marque-encre', 'c-marque', 'c-marque-encre']:
        rogner(m)
