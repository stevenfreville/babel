# Le kit presse de Calamity (T8) : remplit art/press/kit/ (le dossier) et écrit art/press/calamity-press-kit.zip.
#   python art/press/gen.py
# Ensuite `python site/build.py` recopie le kit dans site/public/press/, dont la page /press se sert.
#
# Rien n'est dessiné ici à la main :
# - captures et bannière : art/store/v2/en/ (la série du 14 décembre 2026, nouveaux modèles), copiées telles quelles ;
# - écrans sans légende : les captures brutes de l'émulateur (art/store/v2/src/en/), barre d'état coupée ;
# - rendus de la cité sans interface : art/store/v2/src/ (Godot, tools/rendus/store.py) ;
# - icône : app/assets/icon.png, art/store/final/icon-512x512.png et sa source art/ui/icone-logo/svg/appli-icon.svg ;
# - logo : la composition du canevas choisi le 9 décembre (Néon A, art/ui/icone-logo/project/Neon-A.dc.html) :
#   la tour de art/ui/icone-logo/gen.py (p1_tour, sa lueur GLOW) au-dessus du mot CALAMITY en Jost 300, espacé de
#   .42 em, or #F2C27E avec sa lueur sur fond sombre, tour #8A5A22 et mot #7A5226 sur fond clair. Le mot est mis
#   en contours depuis site/src/fonts/Jost_300Light.ttf (avances et crénage de la police), pour que le SVG
#   s'ouvre partout sans police installée. Les PNG sont rendus par Chrome sans fenêtre, fond transparent ;
# - textes : site/src/press.html, tout sauf les blocs marqués data-hors-texte, dans about-calamity.txt.
import datetime
import html
import importlib.util
import pathlib
import re
import shutil
import subprocess
import sys
import tempfile
import zipfile
from html.parser import HTMLParser

from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.ttLib import TTFont
from PIL import Image

ICI = pathlib.Path(__file__).resolve().parent
RACINE = ICI.parent.parent
KIT = ICI / 'kit'
ZIP = ICI / 'calamity-press-kit.zip'
RACINE_ZIP = 'calamity-press-kit'
CHROME = 'C:/Program Files/Google/Chrome/Application/chrome.exe'
JOST = RACINE / 'site' / 'src' / 'fonts' / 'Jost_300Light.ttf'
STORE = RACINE / 'art' / 'store' / 'final'
V2 = RACINE / 'art' / 'store' / 'v2'
PRESSE_HTML = RACINE / 'site' / 'src' / 'press.html'
BUILD = RACINE / 'site' / 'build.py'
PLAY_URL = 'https://play.google.com/store/apps/details?id=app.calamity'

# (dossier du kit, nom, source, ce qu'on en fait)
FICHIERS = [
    ('screenshots', 'calamity-screenshot-01-build.png', V2 / 'en' / 'phone-01-bloque.png', None),
    ('screenshots', 'calamity-screenshot-02-brick-by-brick.png', V2 / 'en' / 'phone-02-blocage.png', None),
    ('screenshots', 'calamity-screenshot-03-tower.png', V2 / 'en' / 'phone-03-tour.png', None),
    ('screenshots', 'calamity-screenshot-04-decorate.png', V2 / 'en' / 'phone-04-embellir.png', None),
    ('screenshots', 'calamity-screenshot-05-calamity-coming.png', V2 / 'en' / 'phone-05-presage.png', None),
    ('screenshots', 'calamity-screenshot-06-calamity.png', V2 / 'en' / 'phone-06-calamite.png', None),
    ('screenshots', 'calamity-screenshot-07-rebuild.png', V2 / 'en' / 'phone-07-relever.png', None),
    ('screenshots', 'calamity-screenshot-08-lock-widget.png', V2 / 'en' / 'phone-08-verrou.png', None),
    # les écrans 1080 x 2400 de l'émulateur : la barre d'état (heure, icônes de l'émulateur) tient dans les 64
    # premières lignes ; l'interface commence en dessous.
    ('screens', 'calamity-screen-blocking.jpg', V2 / 'src' / 'en' / 'blocage.jpg', 'barre'),
    ('screens', 'calamity-screen-calamity-coming.jpg', V2 / 'src' / 'en' / 'presage.jpg', 'barre'),
    ('screens', 'calamity-screen-after-a-calamity.jpg', V2 / 'src' / 'en' / 'matin.jpg', 'barre'),
    ('screens', 'calamity-screen-tower.jpg', V2 / 'src' / 'en' / 'tour.jpg', 'barre'),
    ('screens', 'calamity-screen-lock-screen.png', V2 / 'src' / 'en' / 'verrou.png', None),
    ('screens', 'calamity-screen-widget.png', V2 / 'src' / 'widget.png', None),
    ('artwork', 'calamity-feature-graphic-1024x500.png', V2 / 'en' / 'feature-graphic-1024x500.png', None),
    ('artwork', 'calamity-city-wide.jpg', V2 / 'src' / 'large-matin.jpg', None),
    ('artwork', 'calamity-city-morning.jpg', V2 / 'src' / 'cite-matin.jpg', None),
    ('artwork', 'calamity-tower-top.jpg', V2 / 'src' / 'sommet.jpg', None),
    ('artwork', 'calamity-rain-of-fire.jpg', V2 / 'src' / 'pluie-de-feu.jpg', None),
    ('icon', 'calamity-icon-1024.png', RACINE / 'app' / 'assets' / 'icon.png', None),
    ('icon', 'calamity-icon-512.png', STORE / 'icon-512x512.png', None),
    ('icon', 'calamity-icon.svg', RACINE / 'art' / 'ui' / 'icone-logo' / 'svg' / 'appli-icon.svg', None),
]
BARRE = 64

DOSSIERS = {  # pour about-calamity.txt
    'screenshots': 'The eight Google Play screenshots with their captions, 1080 x 1920, in story order.',
    'screens': 'The app without captions, on an Android phone (status bar removed), plus the home screen widget.',
    'artwork': 'The Google Play banner (1024 x 500) and renders of the city from the game, with no interface.',
    'logo': 'The logo and the tower on its own, for dark and for light backgrounds, PNG (transparent) and SVG.',
    'icon': 'The app icon, PNG 1024 and 512, and SVG.',
}


# ---------------------------------------------------------------- le logo

def module_logo():
    spec = importlib.util.spec_from_file_location('icone_logo', RACINE / 'art' / 'ui' / 'icone-logo' / 'gen.py')
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


LOGO = module_logo()
OR = LOGO.OR            # #F2C27E
TOUR_ENCRE = '#8A5A22'  # la tour brune du canevas, sur fond clair
MOT_ENCRE = '#7A5226'   # le mot brun du canevas

# La tour de p1_tour(sol=860) occupe, trait compris, x 512 ± 295 et y 337..875 dans le carré de 1024.
TOUR_BOITE = (512 - 295, 337, 590, 538)
TOUR_LARGEUR = 100      # au trait, à l'échelle du canevas (mot en 40 px)
MOT_TAILLE = 40
ESPACEMENT = .42        # letter-spacing du canevas, en em
ECART = 30              # du pied de la tour au haut des capitales (canevas : 18 px de marge sous l'image)
MARGE = 22              # autour, pour que la lueur ne soit pas coupée


def crenage(police, a, b):
    """Le crénage GPOS de la paire (a, b), en unités de la police (paires simples et par classes)."""
    for lookup in police['GPOS'].table.LookupList.Lookup:
        for st in lookup.SubTable:
            if st.LookupType == 9:
                st = st.ExtSubTable
            if getattr(st, 'LookupType', 2) != 2:
                continue
            glyphes = st.Coverage.glyphs
            if a not in glyphes:
                continue
            if st.Format == 1:
                for pv in st.PairSet[glyphes.index(a)].PairValueRecord:
                    if pv.SecondGlyph == b and pv.Value1 is not None:
                        return getattr(pv.Value1, 'XAdvance', 0) or 0
            elif st.Format == 2:
                c1 = st.ClassDef1.classDefs.get(a, 0)
                c2 = st.ClassDef2.classDefs.get(b, 0)
                v = st.Class1Record[c1].Class2Record[c2].Value1
                if v is not None and getattr(v, 'XAdvance', 0):
                    return v.XAdvance
    return 0


def nombre(v):
    s = f'{v:.2f}'.rstrip('0').rstrip('.')
    return '0' if s in ('-0', '') else s


def mot(texte='CALAMITY'):
    """Le mot en contours, ligne de base en y = 0, à partir de x = 0. Rend (chemin, largeur, hauteur des capitales)."""
    police = TTFont(JOST)
    glyphes = police.getGlyphSet()
    cmap = police.getBestCmap()
    upm = police['head'].unitsPerEm
    k = MOT_TAILLE / upm
    noms = [cmap[ord(c)] for c in texte]
    x, morceaux = 0.0, []
    for i, n in enumerate(noms):
        stylo = SVGPathPen(glyphes, ntos=nombre)
        glyphes[n].draw(TransformPen(stylo, (k, 0, 0, -k, x, 0)))
        morceaux.append(stylo.getCommands())
        x += police['hmtx'][n][0] * k
        if i < len(noms) - 1:  # l'espacement suit chaque lettre sauf la dernière (margin-right: -.42em du canevas)
            x += crenage(police, n, noms[i + 1]) * k + ESPACEMENT * MOT_TAILLE
    return ' '.join(morceaux), x, police['OS/2'].sCapHeight * k


def tour(nuit, x_centre, y_haut):
    """La tour de l'icône, ramenée à TOUR_LARGEUR px au trait, son haut en y_haut."""
    s = TOUR_LARGEUR / TOUR_BOITE[2]
    corps = LOGO.p1_tour(sol=860, couleur=OR if nuit else TOUR_ENCRE, lueur=nuit)
    return (f'<g transform="translate({nombre(x_centre)} {nombre(y_haut)}) scale({s:.6f}) '
            f'translate({-(TOUR_BOITE[0] + TOUR_BOITE[2] / 2)} {-TOUR_BOITE[1]})">{corps}</g>'), TOUR_BOITE[3] * s


def lueur_mot():
    # text-shadow: 0 0 14px rgba(242,194,126,.55) du canevas : un flou gaussien d'écart-type 7
    return ('<filter id="lueur-mot" x="-20%" y="-80%" width="140%" height="260%">'
            '<feGaussianBlur in="SourceAlpha" stdDeviation="7" result="flou"/>'
            f'<feFlood flood-color="{OR}" flood-opacity=".55"/>'
            '<feComposite in2="flou" operator="in" result="halo"/>'
            '<feMerge><feMergeNode in="halo"/><feMergeNode in="SourceGraphic"/></feMerge></filter>')


def logo_svg(nuit, avec_mot=True):
    """Le logo (tour + mot) ou la tour seule, en SVG ; rend (svg, largeur, hauteur) en unités du canevas."""
    defs = LOGO.GLOW + (lueur_mot() if nuit and avec_mot else '')
    if not avec_mot:
        g, h = tour(nuit, 0, 0)
        x0, y0, w, hh = -TOUR_LARGEUR / 2 - MARGE, -MARGE, TOUR_LARGEUR + 2 * MARGE, h + 2 * MARGE
        corps = g
    else:
        chemin, largeur, capitales = mot()
        g, h = tour(nuit, 0, 0)
        base = h + ECART + capitales
        filtre = ' filter="url(#lueur-mot)"' if nuit else ''
        couleur = OR if nuit else MOT_ENCRE
        corps = (g + f'<g{filtre}><path transform="translate({nombre(-largeur / 2)} {nombre(base)})" '
                     f'd="{chemin}" fill="{couleur}"/></g>')
        x0, y0 = -largeur / 2 - MARGE, -MARGE
        w, hh = largeur + 2 * MARGE, base + 2 * MARGE
    titre = 'Calamity' if avec_mot else 'Calamity tower'
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{nombre(x0)} {nombre(y0)} {nombre(w)} {nombre(hh)}" '
           f'width="{nombre(w)}" height="{nombre(hh)}"><title>{titre}</title><defs>{defs}</defs>{corps}</svg>')
    return svg, w, hh


def rendre_png(svg, w, h, largeur_px, sortie):
    """Le SVG rendu par Chrome sans fenêtre, fond transparent, à largeur_px de large."""
    W, H = largeur_px, round(largeur_px * h / w)
    svg = re.sub(r'width="[^"]+" height="[^"]+"', f'width="{W}" height="{H}"', svg, count=1)
    with tempfile.TemporaryDirectory() as tmp:
        f = pathlib.Path(tmp) / 'logo.svg'
        f.write_text(svg, encoding='utf-8')
        png = pathlib.Path(tmp) / 'logo.png'
        subprocess.run([CHROME, '--headless=new', '--disable-gpu', '--hide-scrollbars', '--no-first-run',
                        f'--user-data-dir={pathlib.Path(tmp) / "profil"}',
                        '--force-device-scale-factor=1', '--default-background-color=00000000',
                        f'--window-size={W},{H}', f'--screenshot={png}', f.as_uri()],
                       check=True, capture_output=True, timeout=120)
        im = Image.open(png).convert('RGBA').crop((0, 0, W, H))
        if im.getchannel('A').getbbox() is None:
            sys.exit(f'{sortie.name} : rendu vide')
        im.save(sortie, optimize=True)


def logos():
    dossier = KIT / 'logo'
    dossier.mkdir(parents=True, exist_ok=True)
    for nuit, fond in ((True, 'dark'), (False, 'light')):
        for avec_mot, nom, px in ((True, 'logo', 2000), (False, 'tower', 1000)):
            svg, w, h = logo_svg(nuit, avec_mot)
            base = f'calamity-{nom}-for-{fond}-backgrounds'
            (dossier / f'{base}.svg').write_text(svg, encoding='utf-8')
            rendre_png(svg, w, h, px, dossier / f'{base}.png')


# ---------------------------------------------------------------- les images

def copier():
    for dossier, nom, src, faire in FICHIERS:
        if not src.exists():
            sys.exit(f'Il manque {src}')
        cible = KIT / dossier / nom
        cible.parent.mkdir(parents=True, exist_ok=True)
        if faire == 'barre':
            im = Image.open(src).convert('RGB')
            im.crop((0, BARRE, im.width, im.height)).save(cible, 'JPEG', quality=92, optimize=True)
        else:
            shutil.copy(src, cible)


# ---------------------------------------------------------------- le texte

class Texte(HTMLParser):
    """La page presse en texte brut : titres, paragraphes, listes, fiche ; sans les blocs data-hors-texte."""
    VIDES = {'img', 'br', 'source', 'meta', 'link', 'input', 'hr', 'use'}
    BLOCS = {'h1', 'h2', 'h3', 'p', 'li', 'dt', 'dd'}

    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.pile, self.saut, self.bloc, self.etiquette, self.sortie = [], None, None, None, []

    def handle_starttag(self, tag, attrs):
        if tag in self.VIDES:
            return
        self.pile.append(tag)
        if self.saut is None and 'data-hors-texte' in dict(attrs):
            self.saut = len(self.pile)
        if self.saut is None and tag in self.BLOCS:
            self.bloc = [tag, '']

    def handle_endtag(self, tag):
        if tag in self.VIDES:
            return
        if self.saut is None and self.bloc and self.bloc[0] == tag:
            self.ecrire(tag, re.sub(r'\s+', ' ', self.bloc[1]).strip())
            self.bloc = None
        while self.pile and self.pile[-1] != tag:
            self.pile.pop()
        if self.pile:
            self.pile.pop()
        if self.saut is not None and len(self.pile) < self.saut:
            self.saut = None

    def handle_data(self, data):
        if self.saut is None and self.bloc:
            self.bloc[1] += data

    def ecrire(self, tag, t):
        if not t:
            return
        if tag == 'h1':
            self.sortie.append(('titre', f'{t.upper()}\n{"=" * len(t)}'))
        elif tag == 'h2':
            self.sortie.append(('titre', f'\n{t.upper()}\n{"-" * len(t)}'))
        elif tag == 'h3':
            self.sortie.append(('h3', f'{t}:'))
        elif tag == 'li':
            self.sortie.append(('li', f'- {t}'))
        elif tag == 'dt':
            self.etiquette = t
        elif tag == 'dd':
            self.sortie.append(('fiche', f'{self.etiquette}: {t}'))
        else:
            self.sortie.append(('para', t))


def etat_play():
    m = re.search(r"^PLAY = '(\w+)'", BUILD.read_text(encoding='utf-8'), re.M)
    return m.group(1) if m else 'soon'


def texte():
    page = PRESSE_HTML.read_text(encoding='utf-8')
    page = page.replace('{{play_fiche}}', 'Coming soon' if etat_play() == 'soon' else PLAY_URL)
    lecteur = Texte()
    lecteur.feed(page)
    # les lignes d'une même liste ou de la fiche restent collées, un sous-titre colle à ce qui le suit
    morceaux, avant = [], None
    for genre, ligne in lecteur.sortie:
        colle = avant == 'h3' or (genre == avant and genre in ('li', 'fiche'))
        morceaux.append((('\n' if colle else '\n\n') if morceaux else '') + ligne)
        avant = genre
    d = datetime.date.today()
    corps = ''.join(morceaux).strip()
    entete = f'Calamity press kit. Updated {d.strftime("%B")} {d.day}, {d.year}. https://calamityapp.com/press\n\n'
    contenu = ['\n\n\nWHAT\'S IN THIS KIT\n------------------']
    for dossier, phrase in DOSSIERS.items():
        noms = sorted(p.name for p in (KIT / dossier).iterdir())
        contenu.append(f'\n\n{dossier}/: {phrase}\n' + '\n'.join(f'- {n}' for n in noms))
    (KIT / 'about-calamity.txt').write_text(entete + corps + ''.join(contenu) + '\n', encoding='utf-8', newline='\r\n')


# ---------------------------------------------------------------- le zip

def zipper():
    ZIP.unlink(missing_ok=True)
    with zipfile.ZipFile(ZIP, 'w', zipfile.ZIP_DEFLATED, compresslevel=9) as z:
        for f in sorted(KIT.rglob('*')):
            if f.is_file():
                z.write(f, f'{RACINE_ZIP}/{f.relative_to(KIT).as_posix()}')


def main():
    if KIT.exists():
        shutil.rmtree(KIT)
    KIT.mkdir(parents=True)
    copier()
    logos()
    texte()
    zipper()
    n = sum(1 for f in KIT.rglob('*') if f.is_file())
    print(f'{n} fichiers dans kit/, {ZIP.name} : {ZIP.stat().st_size / 1e6:.1f} Mo')


if __name__ == '__main__':
    main()
