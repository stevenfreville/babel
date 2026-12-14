# Les trois séries de légendes réécrites avec docs/marketing/prompt-copywriting-fr.md (13 déc. 2026), posées
# sur la mise en page du store en ligne (« Plein cadre », art/store/final) pour juger les mots, pas le décor.
# Les écrans de l'appli reprennent les gabarits en ligne (html/fr/) avec la nouvelle légende ; les rendus
# absents du store (tour au 11e et au 22e, chantier, cité de nuit) prennent le même voile et la même légende.
# Usage : python art/store/propositions-v2/series.py   -> series/<a|b|c>/, verif/series-<x>.jpg, compare-series/
import html as H
import pathlib
import re
import subprocess

from PIL import Image, ImageFont

ICI = pathlib.Path(__file__).parent
RACINE = ICI.parents[2]
FINAL = RACINE / 'art/store/final'
SITE = RACINE / 'site/public/img'
KIT = RACINE / 'art/press/kit/artwork'
CHROME = 'C:/Program Files/Google/Chrome/Application/chrome.exe'
JOST = ImageFont.truetype(str(FINAL / 'fonts/Jost_300Light.ttf'), 100)

SHOT = (1080, 1920)
FEATURE = (1024, 500)
LARGEUR_MAX = 960      # la légende la plus large tient dans 960 px sur 1080
TAILLE = 112           # la taille des légendes en ligne

# Les écrans du store en ligne, réutilisés tels quels sauf la légende.
GABARITS = {
    'focus': 'phone-02-focus', 'presage': 'phone-03-calamity-coming', 'frappe': 'phone-04-strike',
    'carte': 'phone-05-repair', 'paliers': 'phone-07-tiers', 'verrou': 'phone-08-lock-widget',
}
# Les autres : (image, décalage vertical, voile[, largeur, décalage gauche])
RENDUS = {
    'tour100': (SITE / 'tier-100-880.webp', 250, '250,242,228', 1670, -295),   # carré agrandi : maquette
    'tour03': (SITE / 'floor-03-828.webp', -260, '250,242,228'),
    'tour22': (SITE / 'floor-22-828.webp', -260, '250,242,228'),
    'tour11': (SITE / 'floor-11-828.webp', -260, '250,242,228'),
    'chantier': (KIT / 'calamity-tower-focus.jpg', 0, '250,242,228'),
    'nuit': (SITE / 'night-1080.webp', -200, '10,13,32'),
}
NOMS = {'tour03': 'village, tour au 3e étage', 'tour100': 'étage 100, coupoles dorées', 'tour22': 'tour au 22e étage', 'tour11': 'tour au 11e étage', 'chantier': 'chantier, ouvriers',
        'nuit': 'cité la nuit', 'focus': 'écran de focus', 'presage': 'présage', 'frappe': 'pluie de feu',
        'carte': 'carte du matin', 'paliers': 'paliers', 'verrou': 'écran verrouillé'}

SERIES = {
    'a': ('Le paradoxe', 'La cité grandit / quand on lâche / son téléphone.', [
        ('tour22', 'Ce jeu se joue / téléphone posé.'),
        ('focus', 'Les applis dorment, / la tour monte.'),
        ('frappe', 'Si le scroll déborde, / le ciel prend feu.'),
        ('chantier', 'Le chantier avance / pendant le focus.'),
        ('nuit', 'Même appli fermée, / les ateliers tournent.'),
        ('presage', 'Poser le téléphone / arrête la calamité.'),
        ('carte', 'Une soirée de scroll / se répare.'),
        ('verrou', 'Écran verrouillé, / la cité veille.'),
    ]),
    'b': ('Les règles du jeu', 'Le focus bâtit. / Le scroll détruit.', [
        ('tour22', 'Le focus bâtit ta cité. / Le scroll la détruit.'),
        ('focus', 'Les applis ferment, / le chantier ouvre.'),
        ('presage', 'Le scroll réveille / la calamité.'),
        ('chantier', 'Plus la tour monte, / plus la cité embellit.'),
        ('frappe', 'Passé la limite, / la calamité frappe.'),
        ('carte', 'Ce que le scroll abat, / le focus le relève.'),
        ('nuit', 'Bois, brique, marbre : / le temps les donne.'),
        ('verrou', 'Avant les applis, / il y a la cité.'),
    ]),
    'c': ('Les chiffres réels', '25 minutes / de focus, et / la cité grandit.', [
        ('chantier', '25 minutes de focus : / le chantier avance.'),
        ('tour11', 'Au 10e étage, / les rues se pavent.'),
        ('presage', 'Menace 75 sur 100 : / une calamité se lève.'),
        ('frappe', '10 minutes de trop : / la calamité frappe.'),
        ('carte', 'Réparer ne coûte / que du focus.'),
        ('nuit', 'La Menace repart / de zéro à minuit.'),
        ('tour100', 'À l’étage 100, / la cité se pare d’or.'),
        ('paliers', 'L’empire se gagne / à 500 habitants.'),
    ]),
}


def lignes(txt):
    return [s.strip() for s in txt.split('/')]


def taille(txt):
    """La taille des légendes en ligne (112), réduite si la plus longue ligne dépasse LARGEUR_MAX."""
    w = max(JOST.getlength(l) for l in lignes(txt)) * TAILLE / 100
    return TAILLE if w <= LARGEUR_MAX else int(TAILLE * LARGEUR_MAX / w)


def h1(txt):
    return '<br>'.join(H.escape(l) for l in lignes(txt))


def absolu(page):
    base = (FINAL / 'html/fr').resolve()
    return re.sub(r'url\((\.\./[^)]+)\)|src="(\.\./[^"]+)"',
                  lambda m: (f'url({(base / m.group(1)).resolve().as_uri()})' if m.group(1)
                             else f'src="{(base / m.group(2)).resolve().as_uri()}"'), page)


def depuis_gabarit(cle, txt):
    page = (FINAL / f'html/fr/{GABARITS[cle]}.html').read_text(encoding='utf-8')
    page = re.sub(r'<h1>.*?</h1>', f'<h1>{h1(txt)}</h1>', page)
    page = page.replace('font-size:112px', f'font-size:{taille(txt)}px')
    return absolu(page)


def rendu(cle, txt):
    img, top, rgb, *autre = RENDUS[cle]
    larg, gauche = autre or (1080, 0)
    nuit = rgb != '250,242,228'
    encre = '#F4EDE2' if nuit else '#2E2216'
    page = (FINAL / 'html/fr/phone-03-calamity-coming.html').read_text(encoding='utf-8')   # même squelette
    page = page.replace('79,70,71', rgb).replace('color:#F4EDE2', f'color:{encre}')
    page = page.replace('.scene{position:absolute;left:0;top:0px;width:1080px}',
                        f'.scene{{position:absolute;left:{gauche}px;top:{top}px;width:{larg}px}}body{{background:rgb({rgb})}}')
    page = page.replace('src="../../src/omen.jpg"', f'src="{img.resolve().as_uri()}"')
    page = re.sub(r'<h1>.*?</h1>', f'<h1>{h1(txt)}</h1>', page)
    page = page.replace('font-size:112px', f'font-size:{taille(txt)}px')
    return absolu(page)


def banniere(txt):
    page = (FINAL / 'html/fr/feature-graphic.html').read_text(encoding='utf-8')
    page = re.sub(r'<p>.*?</p>', f'<p>{h1(txt)}</p>', page)
    return absolu(page)


def rendre(html_path, png, dim):
    subprocess.run([CHROME, '--headless=new', '--disable-gpu', '--hide-scrollbars', '--force-device-scale-factor=1',
                    '--allow-file-access-from-files', '--virtual-time-budget=4000',
                    f'--window-size={dim[0]},{dim[1]}', f'--screenshot={png}', html_path.resolve().as_uri()],
                   check=True, capture_output=True)
    im = Image.open(png)
    if im.size != dim:
        raise SystemExit(f'{png} : {im.size} au lieu de {dim}')
    im.convert('RGB').save(png)


def planche(fichiers, sortie, h=480, marge=12):
    ims = [Image.open(f).convert('RGB') for f in fichiers]
    ims = [i.resize((round(i.width * h / i.height), h), Image.LANCZOS) for i in ims]
    out = Image.new('RGB', (sum(i.width for i in ims) + marge * (len(ims) - 1), h), 'white')
    x = 0
    for i in ims:
        out.paste(i, (x, 0))
        x += i.width + marge
    out.save(sortie, quality=88)


def main():
    (ICI / 'verif').mkdir(exist_ok=True)
    for s, (angle, ban, shots) in SERIES.items():
        dos = ICI / 'series' / s
        dos.mkdir(parents=True, exist_ok=True)
        pngs = []
        for k, (cle, txt) in enumerate(shots, 1):
            page = depuis_gabarit(cle, txt) if cle in GABARITS else rendu(cle, txt)
            hp = dos / f'shot-{k}.html'
            hp.write_text(page, encoding='utf-8')
            rendre(hp, dos / f'shot-{k}.png', SHOT)
            pngs.append(dos / f'shot-{k}.png')
            if taille(txt) < TAILLE:
                print(f'  {s}{k} réduite à {taille(txt)} px : {txt}')
        hp = dos / 'feature.html'
        hp.write_text(banniere(ban), encoding='utf-8')
        rendre(hp, dos / 'feature.png', FEATURE)
        planche(pngs, ICI / 'verif' / f'series-{s}.jpg')
        print(s, 'ok')


if __name__ == '__main__':
    main()
