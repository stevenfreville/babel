# Visuels du store, v2 (14 déc. 2026) : les nouveaux modèles 3D (Babylone émaillée, plan en éventail) et
# l'angle « bloque tes applis / le scroll provoque la calamité ». La bannière 1024 x 500 et huit captures
# 1080 x 1920, en français (fr/) et en anglais (en/). Rien n'est sur la fiche Play tant que Steven ne l'a pas dit :
# ce qui est en ligne reste dans ../final/.
#
# Usage : python art/store/v2/gen.py            les deux langues
#         python art/store/v2/gen.py fr         une seule
#         python art/store/v2/gen.py sources    recopie d'abord les écrans de l'émulateur dans src/<langue>/
#         python art/store/v2/gen.py essais     les légendes à l'essai (ESSAIS), posées sur leur image dans essais/
#         python art/store/v2/gen.py series     les séries à l'essai (SERIES), huit images chacune dans series/<clé>/
#
# Les sources :
#   src/cite-matin.jpg, pluie-de-feu.jpg, sommet.jpg, large-matin.jpg   rendus du jeu, tools/rendus/store.py
#   src/<langue>/blocage.jpg, tour.jpg, presage.jpg, matin.jpg          écrans de l'appli, tools/rendus/ecrans.py
#   src/<langue>/verrou.png, src/widget.png                             écran verrouillé et widget (émulateur)
# Rien n'est retouché dans les écrans : on choisit une fenêtre de 1920 lignes dans la capture 1080 x 2400,
# et le voile de la légende couvre le haut. Même mise en page que ../final/gen.py (direction « Plein cadre »).
import os
import pathlib
import subprocess
import sys

from PIL import Image, ImageFont

ICI = pathlib.Path(__file__).parent
FONTS = ICI.parent / 'final' / 'fonts'
CHROME = 'C:/Program Files/Google/Chrome/Application/chrome.exe'
EMU = pathlib.Path(os.environ.get('EMU_OUT', 'C:/Users/Steven-PC/AppData/Local/Temp/claude/s/208393172344/scratchpad/emu'))

FEATURE = (1024, 500)
SHOT = (1080, 1920)
TAILLE = 104          # la taille des légendes, réduite pour toute la série si une ligne dépasse LARGEUR
LARGEUR = 960
JOST = ImageFont.truetype(str(FONTS / 'Jost_300Light.ttf'), 100)

# Voiles : crème le jour, bleu nuit la nuit (ceux de l'appli), gris mauve sous la masse du présage.
VOILE = {
    'jour': ('250,242,228', '#2E2216'),
    'nuit': ('10,13,32', '#F4EDE2'),
    'orage': ('96,86,84', '#F4EDE2'),
}

# n, fichier, source, mode, réglage, voile
#   win : la source vue par une fenêtre qui commence à la ligne `réglage`
#   duo : l'écran verrouillé et le widget, côte à côte
SHOTS = [
    (1, 'phone-01-bloque', 'cite-matin.jpg', 'win', 0, 'jour'),
    (2, 'phone-02-blocage', 'blocage.jpg', 'win', 160, 'jour'),
    (3, 'phone-03-tour', 'sommet.jpg', 'win', 0, 'jour'),
    (4, 'phone-04-embellir', 'tour.jpg', 'win', 430, 'jour'),
    (5, 'phone-05-presage', 'presage.jpg', 'win', 430, 'orage'),
    (6, 'phone-06-calamite', 'pluie-de-feu.jpg', 'win', 0, 'nuit'),
    (7, 'phone-07-relever', 'matin.jpg', 'win', 430, 'jour'),
    (8, 'phone-08-verrou', None, 'duo', 0, 'jour'),
]
# Les légendes : « la chaîne, déliée », choisie par Steven le 14 déc. Les huit captures se lisent de gauche à droite
# comme un seul texte : chaque phrase repart de la précédente (cité, brique, tour, cité, scroll, calamité, cité), avec
# un pronom ou un mot de liaison plutôt qu'une répétition. La 1 et la 6 sont ses phrases, celles du site et du premier
# écran de l'appli. Les images suivent l'histoire. L'anglais est écrit à part, pas traduit.
TITRES = {
    'fr': ['Bloque tes applis / pour bâtir ta cité.', 'Elle se bâtit / brique après brique.',
           'Chaque brique / élève ta tour.', 'Plus ta tour monte, / plus ta cité s’embellit.',
           'Mais elle craint / le scroll.', 'Le scroll provoque / la calamité.',
           'Quand elle a frappé, / bloque et rebâtis.', 'Et garde ta cité / en fond d’écran.'],
    'en': ['Block your apps / to build your city.', 'It goes up / brick by brick.',
           'Every brick / raises your tower.', 'The taller your tower, / the grander your city.',
           'But it fears / scrolling.', 'Scrolling summons / the calamity.',
           'After it strikes, / block and rebuild.', 'And keep your city / as your wallpaper.'],
}
BANNIERE = {
    'fr': ['Bloque tes applis<br>pour bâtir ta cité.', 'Le scroll provoque<br>la calamité.'],
    'en': ['Block your apps<br>to build your city.', 'Scrolling summons<br>the calamity.'],
}
CONFIANCE = {
    'fr': 'Sans compte · Sans pub · Ton temps d’écran reste sur ton téléphone',
    'en': 'No account · No ads · Your screen time stays on your phone',
}
# Les légendes à l'essai (français), la première est mon choix : {n: [trois phrases]}. `gen.py essais` les pose
# sur leur image, et la page de relecture les montre. Vide : la série est choisie (Steven, 14 déc. : 1, 2, 4 et 5
# sont ses phrases, il a validé la 3 et pris la 6, la 7 et la 8 parmi trois propositions chacune).
ESSAIS = {}
# Les séries à l'essai (français) : {clé: (nom, le fil, [(image, légende)])}, l'image est le numéro de SHOTS (une
# série peut changer l'ordre). `gen.py series` les pose sur les images, la page de relecture les montre. Vide : la
# série est choisie. L'histoire des essais du 14 déc. est dans docs/marketing/captures-v2.md, § 12 et 13.
SERIES = {}
# Les écrans de l'appli, propres à chaque langue ; les rendus du jeu et le widget sont communs.
ECRANS = {'blocage.jpg', 'tour.jpg', 'presage.jpg', 'matin.jpg', 'verrou.png'}
LANG = 'fr'


def sortie():
    return ICI / LANG


def html_dir():
    return ICI / 'html' / LANG


def src(nom):
    """Le chemin d'une source vu depuis le gabarit HTML."""
    base = ICI / 'src' / LANG if nom in ECRANS else ICI / 'src'
    return pathlib.Path(os.path.relpath(base / nom, html_dir())).as_posix()


def lignes(txt):
    return [s.strip() for s in txt.split('/')]


def taille(essai=None):
    """Une seule taille pour toute la série (comme le store les montre côte à côte), dans les deux langues.
    `essai` : la taille qu'aurait la série avec cette légende en plus."""
    series = list(TITRES.values()) + ([[essai]] if essai else [])
    w = max(JOST.getlength(l) for serie in series for t in serie for l in lignes(t)) * TAILLE / 100
    return TAILLE if w <= LARGEUR else int(TAILLE * LARGEUR / w)


def taille_de(textes):
    """La taille d'une série à l'essai, d'après ses seules légendes."""
    w = max(JOST.getlength(l) for t in textes for l in lignes(t)) * TAILLE / 100
    return TAILLE if w <= LARGEUR else int(TAILLE * LARGEUR / w)


def fonts():
    rel = pathlib.Path(os.path.relpath(FONTS, html_dir())).as_posix()
    return ''.join(
        f'@font-face{{font-family:Jost;font-weight:{w};src:url({rel}/Jost_{f}.ttf) format("truetype")}}'
        for w, f in [(300, '300Light'), (400, '400Regular')])


def page(w, h, css, body):
    return (f'<!DOCTYPE html><html lang="{LANG}"><head><meta charset="utf-8"><style>{fonts()}'
            f'*{{box-sizing:border-box}}html,body{{margin:0;width:{w}px;height:{h}px;overflow:hidden}}'
            f'body{{font-family:Jost,sans-serif;-webkit-font-smoothing:antialiased;position:relative}}'
            f'{css}</style></head><body>{body}</body></html>')


# La forme du voile sous la légende. « plein » : opaque jusque sous la légende, pour les écrans qui ont du
# texte à cet endroit (il transparaîtrait derrière les mots). « court » : il s'efface plus tôt, pour laisser
# voir la masse sombre du présage.
FORMES = {
    'normal': '1 0,.95 280px,.8 400px,.36 560px,0 760px',
    'plein': '1 0,1 350px,.8 430px,.36 570px,0 760px',
    'court': '1 0,.9 150px,.62 330px,.3 460px,0 620px',
}
FORME = {2: 'plein', 4: 'plein', 5: 'court'}


def voile_css(rgb, forme='normal'):
    pas = ','.join(f'rgba({rgb},{a}) {y}' for a, y in (p.split(' ') for p in FORMES[forme].split(',')))
    return f'.voile{{position:absolute;left:0;right:0;top:0;height:880px;background:linear-gradient(to bottom,{pas})}}'


def titre_css(encre, px=None):
    return (f'h1{{position:absolute;left:0;right:0;top:140px;margin:0;text-align:center;color:{encre};'
            f'font-weight:300;font-size:{px or taille()}px;line-height:1.1;letter-spacing:-.005em;white-space:nowrap}}')


def shot(n, texte=None, px=None):
    _, _, source, mode, reglage, moment = SHOTS[n - 1]
    titre = '<br>'.join(lignes(texte or TITRES[LANG][n - 1]))
    rgb, encre = VOILE[moment]
    css = voile_css(rgb, FORME.get(n, 'normal')) + titre_css(encre, px or taille(texte))
    if mode == 'win':
        css += f'.scene{{position:absolute;left:0;top:{-reglage}px;width:1080px}}'
        body = f'<img class="scene" src="{src(source)}"><div class="voile"></div><h1>{titre}</h1>'
    else:
        css += duo_css()
        body = duo_body(titre)
    return page(*SHOT, css, body)


# La dernière : l'écran verrouillé (la cité en fond d'écran) et le widget d'accueil, sur un fond de sable. Deux
# images sorties de l'appli : la capture de l'écran verrouillé, et le widget dessiné par l'appli elle-même
# (Outils de test > Appli > 2×2). Dessous, la ligne qui rassure.
def duo_css():
    return ('body{background:linear-gradient(to bottom,rgb(250,242,228) 0,rgb(250,242,228) 420px,'
            'rgb(240,224,196) 1150px,rgb(226,196,150) 1920px)}'
            '.ecran{position:absolute;left:70px;top:470px;width:560px;border-radius:46px;display:block;'
            'box-shadow:0 20px 56px rgba(60,40,20,.26)}'
            '.widget{position:absolute;left:600px;top:1130px;width:400px;border-radius:52px;display:block;'
            'box-shadow:0 20px 56px rgba(60,40,20,.32)}'
            '.confiance{position:absolute;left:0;right:0;bottom:96px;text-align:center;font-size:30px;'
            'font-weight:400;color:#2E2216;letter-spacing:.02em}')


def duo_body(titre):
    return (f'<h1>{titre}</h1><img class="ecran" src="{src("verrou.png")}">'
            f'<img class="widget" src="{src("widget.png")}"><div class="confiance">{CONFIANCE[LANG]}</div>')


def feature():
    a, b = BANNIERE[LANG]
    css = ('.scene{position:absolute;inset:0;width:100%;height:100%;object-fit:cover}'
           '.voile{position:absolute;inset:0;background:linear-gradient(to right,rgba(250,242,228,.95) 0,'
           'rgba(250,242,228,.88) 360px,rgba(250,242,228,.45) 480px,rgba(250,242,228,0) 610px)}'
           '.txt{position:absolute;left:60px;top:0;bottom:0;width:420px;display:flex;flex-direction:column;justify-content:center}'
           '.nom{font-weight:400;font-size:22px;letter-spacing:.42em;color:#5E4E3B;margin:0 0 18px}'
           'p{margin:0;white-space:nowrap;font-weight:300;font-size:43px;line-height:1.14;color:#2E2216}'
           'p+p{margin-top:16px}')
    body = (f'<img class="scene" src="{src("large-matin.jpg")}"><div class="voile"></div>'
            f'<div class="txt"><div class="nom">CALAMITY</div><p>{a}</p><p>{b}</p></div>')
    return page(*FEATURE, css, body)


def sources():
    """Les écrans pris sur l'émulateur (tools/rendus/ecrans.py), recopiés dans src/<langue>/."""
    out = ICI / 'src' / LANG
    out.mkdir(parents=True, exist_ok=True)
    for nom in ('blocage', 'tour', 'presage', 'matin'):
        f = EMU / f'{LANG}-{nom}.png'
        if not f.exists():
            print('manque', f.name)
            continue
        im = Image.open(f).convert('RGB')
        assert im.size == (1080, 2400), (f.name, im.size)
        im.save(out / f'{nom}.jpg', quality=94)
    # L'écran verrouillé sans sa barre d'état (le nom de l'opérateur) ni la barre du bas.
    f = EMU / f'{LANG}-lock.png'
    if f.exists():
        Image.open(f).convert('RGB').crop((0, 80, 1080, 2340)).save(out / 'verrou.png')
    else:
        print('manque', f.name)
    w = EMU / 'widget-2x2.png'
    if w.exists():
        Image.open(w).convert('RGB').save(ICI / 'src' / 'widget.png')
    print('sources', LANG, sorted(p.name for p in out.iterdir()))


def rendre(html, png, taille_px):
    subprocess.run([CHROME, '--headless=new', '--disable-gpu', '--hide-scrollbars', '--force-device-scale-factor=1',
                    '--allow-file-access-from-files', '--virtual-time-budget=4000',
                    f'--window-size={taille_px[0]},{taille_px[1]}', f'--screenshot={png}', html.resolve().as_uri()],
                   check=True, capture_output=True)
    im = Image.open(png)
    if im.size != taille_px:
        raise SystemExit(f'{png} : {im.size} au lieu de {taille_px}')
    im.convert('RGB').save(png)   # 24 bits, sans canal alpha (exigence de Google Play)


def verifier(noms):
    verif = ICI / 'verif'
    verif.mkdir(exist_ok=True)
    shots = []
    for nom, t in noms:
        im = Image.open(sortie() / f'{nom}.png')
        assert im.size == t and im.mode == 'RGB', (nom, im.size, im.mode)
        if t == SHOT:
            shots.append(im.resize((405, 720), Image.LANCZOS))
    planche = Image.new('RGB', (len(shots) * 415 - 10, 720), (255, 255, 255))
    for i, v in enumerate(shots):
        planche.paste(v, (i * 415, 0))
    planche.save(verif / f'planche-{LANG}.jpg', quality=88)
    Image.open(sortie() / 'feature-graphic-1024x500.png').save(verif / f'banniere-{LANG}.jpg', quality=90)
    print(f'{LANG} : tailles et formats bons, légendes à {taille()} px ; planche dans verif/')


def faire():
    html = html_dir()
    html.mkdir(parents=True, exist_ok=True)
    sortie().mkdir(exist_ok=True)
    noms = [('feature-graphic-1024x500', FEATURE)]
    f = html / 'feature-graphic.html'
    f.write_text(feature(), encoding='utf-8')
    rendre(f, sortie() / 'feature-graphic-1024x500.png', FEATURE)
    for n, nom, *_ in SHOTS:
        f = html / f'{nom}.html'
        f.write_text(shot(n), encoding='utf-8')
        rendre(f, sortie() / f'{nom}.png', SHOT)
        noms.append((nom, SHOT))
    verifier(noms)


def essais():
    """Chaque légende à l'essai sur sa capture : essais/<n>-<k>.png, pour la page de relecture."""
    out = ICI / 'essais'
    out.mkdir(exist_ok=True)
    html_dir().mkdir(parents=True, exist_ok=True)
    for n, textes in ESSAIS.items():
        for k, texte in enumerate(textes, 1):
            f = html_dir() / f'essai-{n}-{k}.html'
            f.write_text(shot(n, texte), encoding='utf-8')
            rendre(f, out / f'{n}-{k}.png', SHOT)
            if taille(texte) != taille():
                print(f'  {n}.{k} : la série passerait de {taille()} à {taille(texte)} px')
    print('essais :', sum(len(t) for t in ESSAIS.values()), 'images, série à', taille(), 'px')


def series():
    """Les séries à l'essai : series/<clé>/1.png à 8.png, dans l'ordre de la série, et une planche par série."""
    html_dir().mkdir(parents=True, exist_ok=True)
    for cle, (nom, _, suite) in SERIES.items():
        out = ICI / 'series' / cle
        out.mkdir(parents=True, exist_ok=True)
        px = taille_de([t for _, t in suite])
        vues = []
        for k, (n, texte) in enumerate(suite, 1):
            f = html_dir() / f'serie-{cle}-{k}.html'
            f.write_text(shot(n, texte, px), encoding='utf-8')
            rendre(f, out / f'{k}.png', SHOT)
            vues.append(Image.open(out / f'{k}.png').resize((405, 720), Image.LANCZOS))
        planche = Image.new('RGB', (len(vues) * 415 - 10, 720), (255, 255, 255))
        for i, v in enumerate(vues):
            planche.paste(v, (i * 415, 0))
        planche.save(ICI / 'verif' / f'serie-{cle}.jpg', quality=88)
        print(f'série {nom} : {len(suite)} images, légendes à {px} px')


def main():
    global LANG
    args = sys.argv[1:]
    if 'series' in args:
        LANG = 'fr'
        return series()
    if 'essais' in args:
        LANG = 'fr'
        return essais()
    langues = [a for a in args if a in TITRES] or list(TITRES)
    for LANG in langues:
        if 'sources' in args:
            sources()
        faire()


if __name__ == '__main__':
    main()
