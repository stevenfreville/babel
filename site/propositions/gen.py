# Le site (T4), trois directions pour l'accueil : rend chaque maquette en PNG avec Chrome sans fenêtre.
#   mobile.png   390 px de large, toute la page (rendue à 2x, donc 780 px)
#   desktop.png  1440 px de large, les deux premiers écrans (1440 x 1800)
#   desktop-full.png  toute la page en 1440, pour vérifier
#   soon.png     le premier écran mobile dans l'état « Coming soon to Google Play »
# Avant de rendre, recopie les icônes au trait de l'appli (app/src/ui/kit/Icon.tsx) dans chaque page,
# entre les marqueurs <!-- icons --> et <!-- /icons -->.
# Usage : python site/propositions/gen.py [a b c]
import pathlib
import re
import subprocess
import sys

from PIL import Image

ICI = pathlib.Path(__file__).parent
RACINE = ICI.parent.parent
CHROME = 'C:/Program Files/Google/Chrome/Application/chrome.exe'


def icones():
    """Les chemins d'ICON_PATHS, en <symbol> avec la lueur de l'appli (deux traits pâles sous le trait net)."""
    src = (RACINE / 'app/src/ui/kit/Icon.tsx').read_text(encoding='utf-8')
    corps = src.split('export const ICON_PATHS = {')[1].split('} as const;')[0]

    def cercle(cx, cy, r):
        cx, cy, r = float(cx), float(cy), float(r)
        return f'M{cx - r:g} {cy:g}a{r:g} {r:g} 0 1 0 {2 * r:g} 0a{r:g} {r:g} 0 1 0 {-2 * r:g} 0'

    chemins = {}
    for m in re.finditer(r"^\s*(\w+):\s*(['`])(.*?)\2,\s*$", corps, re.M):
        nom, d = m.group(1), m.group(3)
        d = re.sub(r'\$\{O\(([\d.]+), ([\d.]+), ([\d.]+)\)\}', lambda c: cercle(*c.groups()), d)
        chemins[nom] = d
    chemins['plus'] = 'M12 5v14M5 12h14'
    out = ['<svg width="0" height="0" style="position:absolute" aria-hidden="true" focusable="false">']
    for nom, d in chemins.items():
        out.append(
            f'<symbol id="i-{nom}" viewBox="-1 -1 26 26"><g fill="none" stroke="currentColor" '
            f'stroke-linecap="round" stroke-linejoin="round">'
            f'<path d="{d}" stroke-width="3.4" stroke-opacity=".16"/>'
            f'<path d="{d}" stroke-width="2.3" stroke-opacity=".28"/>'
            f'<path d="{d}" stroke-width="1.3"/></g></symbol>')
    out.append('</svg>')
    return '\n'.join(out)


def injecter(page, sprite):
    html = page.read_text(encoding='utf-8')
    neuf = re.sub(r'<!-- icons -->.*?<!-- /icons -->', f'<!-- icons -->\n{sprite}\n<!-- /icons -->', html, flags=re.S)
    page.write_text(neuf, encoding='utf-8')


def chrome(args):
    subprocess.run([CHROME, '--headless=new', '--disable-gpu', '--hide-scrollbars', '--no-first-run',
                    '--virtual-time-budget=6000', *args], check=True, capture_output=True, timeout=180)


def copie(page, nom, mobile=False, soon=False, mesure=False):
    """Une copie temporaire de la page, à côté d'elle (les chemins relatifs restent bons).
    Chrome sans fenêtre ne descend pas sous ~500 px de large sous Windows : pour le mobile, on fixe la largeur
    de la page à 390 px (les maquettes n'emploient ni vw ni vh, et la bascule ordinateur est à 900 px)."""
    html = page.read_text(encoding='utf-8')
    if mobile:
        html = html.replace('</head>', '<style>html{width:390px;overflow-x:hidden}</style></head>', 1)
    if soon:
        html = html.replace('<html lang="en">', '<html lang="en" class="soon">', 1)
    if mesure:
        html = html.replace('</body>', '<script>addEventListener("load",()=>{document.title='
                                       '"H"+document.documentElement.scrollHeight})</script></body>')
    tmp = page.with_name(nom)
    tmp.write_text(html, encoding='utf-8')
    return tmp


def hauteur(page, largeur):
    """La hauteur de la page à cette largeur : une copie avec un script qui l'écrit dans le titre."""
    tmp = copie(page, '_mesure.html', mobile=largeur < 900, mesure=True)
    try:
        r = subprocess.run([CHROME, '--headless=new', '--disable-gpu', '--hide-scrollbars', '--no-first-run',
                            '--virtual-time-budget=6000', f'--window-size={max(largeur, 600)},900', '--dump-dom',
                            tmp.as_uri()], check=True, capture_output=True, timeout=180, text=True,
                           encoding='utf-8')
    finally:
        tmp.unlink()
    return int(re.search(r'<title>H(\d+)</title>', r.stdout).group(1))


def ecran(page, sortie, largeur, h, dpr, soon=False):
    """Une capture : pour le mobile, fenêtre de 600 px puis on garde les 390 px de gauche."""
    mobile = largeur < 900
    tmp = copie(page, '_rendu.html', mobile=mobile, soon=soon)
    try:
        chrome([f'--force-device-scale-factor={dpr}', f'--window-size={max(largeur, 600)},{h}',
                f'--screenshot={sortie}', tmp.as_uri()])
    finally:
        tmp.unlink()
    if mobile:
        im = Image.open(sortie)
        im.crop((0, 0, largeur * dpr, h * dpr)).save(sortie)


def rendre(d):
    page = ICI / d / 'index.html'
    h = hauteur(page, 390)
    print(d, 'mobile', h, 'px')
    ecran(page, ICI / d / 'mobile.png', 390, h, 2)
    ecran(page, ICI / d / 'desktop.png', 1440, 1800, 1)
    hd = hauteur(page, 1440)
    print(d, 'desktop', hd, 'px')
    ecran(page, ICI / d / 'desktop-full.png', 1440, hd, 1)
    # L'état « bientôt » : la même page, classe soon sur <html>.
    ecran(page, ICI / d / 'soon.png', 390, 844, 2, soon=True)
    ecran(page, ICI / d / 'soon-desktop.png', 1440, 900, 1, soon=True)
    for f in ['mobile.png', 'desktop.png', 'desktop-full.png', 'soon.png', 'soon-desktop.png']:
        im = Image.open(ICI / d / f)
        print('  ', f, im.size)


if __name__ == '__main__':
    quoi = sys.argv[1:] or ['a', 'b', 'c']
    sprite = icones()
    for d in quoi:
        injecter(ICI / d / 'index.html', sprite)
        rendre(d)
