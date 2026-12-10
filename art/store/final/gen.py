# Visuels du store, version finale (T3, direction A « Plein cadre ») : la bannière 1024 x 500 et les
# huit captures 1080 x 1920, légendes de docs/marketing/play-store-listing.md (section 4), mot pour mot.
# Écrit les gabarits HTML dans html/, les rend en PNG avec Chrome sans fenêtre, puis vérifie
# (taille exacte, 24 bits sans transparence, vignettes à 25 % dans verif/).
# Usage : python art/store/final/gen.py
#         python art/store/final/gen.py sources   recopie d'abord les captures et rendus choisis dans src/
#         python art/store/final/gen.py fr        la version française, dans fr/ (gabarits dans html/fr/,
#                                                  vignettes dans verif/fr/) ; `fr sources` recopie d'abord
#                                                  les écrans de l'appli en français dans src/fr/
# En français, les rendus Godot (1, 3, 4, la bannière) sont les mêmes ; les écrans de l'appli viennent de
# src/fr/, pris sur l'émulateur avec l'appli et le téléphone en français.
#
# Les sources : écrans de l'appli en anglais sur l'émulateur (AVD Medium_Phone_API_36.1, cité de
# démonstration montée avec les outils de test, jamais celle de Steven) et rendus Godot de cités
# simulées (tools/cite-sim), voir README.md. Rien n'est retouché dans les écrans : on choisit une
# fenêtre de 1920 lignes dans la capture 1080 x 2400, et le voile de la légende couvre le haut.
# Les rendus 1, 3 et 4 (lea-proche-j030) : dans la copie de game/, `rn_home(0.36, 0.05)` au début de
# _sim_shots, _phase_shots et _strike_shots, pour poser la cité sous la légende ; --ksim, --kphases,
# --kstrikes --kkind=fire (instant 4.4 ajouté à la liste du feu). Les sources recopiées sont dans src/.
import os
import pathlib
import subprocess
import sys

from PIL import Image, ImageDraw

ICI = pathlib.Path(__file__).parent
CHROME = 'C:/Program Files/Google/Chrome/Application/chrome.exe'
TMP = pathlib.Path('C:/Users/Steven-PC/AppData/Local/Temp/claude/s/814774549718/scratchpad')
EMU = TMP / 'emu'          # captures de l'émulateur (adb exec-out screencap -p)
EMU_FR = TMP / 'emu-fr'    # les mêmes écrans, appli et téléphone en français
RENDUS = TMP / 'renders'   # rendus Godot (copie de game/, voir art/store/propositions/gen.py)

FEATURE = (1024, 500)
SHOT = (1080, 1920)

# Voiles : crème le jour, bleu nuit la nuit (ceux de l'appli), comme dans la proposition A.
VOILE = {
    'jour': ('250,242,228', '#2E2216'),
    'nuit': ('10,13,32', '#F4EDE2'),
    'orage': ('79,70,71', '#F4EDE2'),   # le gris mauve de la masse sombre du présage, mesuré sur le rendu
}

# n, fichier, source, mode, réglage, voile
#   win  : la capture vue par une fenêtre qui commence à la ligne `réglage`
#   band : la capture posée sous un bandeau plein de `réglage` px (son haut, barre d'état ôtée, juste dessous)
SHOTS = [
    (1, 'phone-01-build', 'city-morning.jpg', 'win', 0, 'jour'),
    (2, 'phone-02-focus', 'focus.jpg', 'band', 430, 'jour'),
    (3, 'phone-03-calamity-coming', 'omen.jpg', 'win', 0, 'orage'),
    (4, 'phone-04-strike', 'strike.jpg', 'win', 0, 'nuit'),
    (5, 'phone-05-repair', 'morning-card.jpg', 'win', 430, 'jour'),
    (6, 'phone-06-place', 'place.jpg', 'win', 430, 'nuit'),
    (7, 'phone-07-tiers', 'tiers.jpg', 'win', 430, 'jour'),
    (8, 'phone-08-lock-widget', None, 'duo', 0, 'jour'),
]
# Les légendes, coupées à la main, dans l'ordre des captures. En français : cinq mots au plus, « tu »
# comme l'appli, ses mots quand elle en a (« Le focus bâtit ta cité. », « Une calamité approche »).
TITRES = {
    'en': ['Put your phone<br>down. Build.', 'Focus builds.<br>Your apps wait.', 'A calamity<br>is coming.',
           'Past your limit,<br>it strikes.', 'Repair with focus.<br>Go again.', 'Pick what<br>goes where.',
           'From village<br>to empire.', 'Check it without<br>opening it.'],
    'fr': ['Pose ton téléphone.<br>Bâtis.', 'Le focus bâtit<br>ta cité.', 'Une calamité<br>approche.',
           'Passé ta limite,<br>elle frappe.', 'Tu répares,<br>et tu repars.', 'Choisis quoi<br>bâtir, et où.',
           'Du village<br>à l’empire.', 'Ta cité, sans<br>ouvrir l’appli.'],
}
TAGLINE = {
    'en': 'The city builder<br>you play by putting<br>your phone down.',
    'fr': 'Le jeu de cité qui<br>se joue en posant<br>ton téléphone.',
}
# Les écrans de l'appli, propres à chaque langue (src/fr/ en français) ; les rendus Godot sont communs.
ECRANS = {'focus.jpg', 'morning-card.jpg', 'place.jpg', 'tiers.jpg', 'lock-screen.png', 'widget.png'}
LANG = 'en'


def sortie():
    """Le dossier des PNG finaux : final/ en anglais, final/fr/ en français."""
    return ICI if LANG == 'en' else ICI / LANG


def html_dir():
    return ICI / 'html' if LANG == 'en' else ICI / 'html' / LANG


def src(nom):
    """Le chemin d'une source vu depuis le gabarit HTML (les écrans de l'appli dans src/fr/ en français)."""
    base = ICI / 'src' / LANG if LANG != 'en' and nom in ECRANS else ICI / 'src'
    return pathlib.Path(os.path.relpath(base / nom, html_dir())).as_posix()

def fonts():
    rel = pathlib.Path(os.path.relpath(ICI / 'fonts', html_dir())).as_posix()
    return ''.join(
        f'@font-face{{font-family:Jost;font-weight:{w};src:url({rel}/Jost_{f}.ttf) format("truetype")}}'
        for w, f in [(300, '300Light'), (400, '400Regular')])


def page(w, h, css, body):
    return (f'<!DOCTYPE html><html lang="{LANG}"><head><meta charset="utf-8"><style>{fonts()}'
            f'*{{box-sizing:border-box}}html,body{{margin:0;width:{w}px;height:{h}px;overflow:hidden}}'
            f'body{{font-family:Jost,sans-serif;-webkit-font-smoothing:antialiased;position:relative}}'
            f'{css}</style></head><body>{body}</body></html>')


def voile_css(rgb):
    return (f'.voile{{position:absolute;left:0;right:0;top:0;height:880px;'
            f'background:linear-gradient(to bottom,rgba({rgb},1) 0,rgba({rgb},.95) 280px,rgba({rgb},.8) 400px,'
            f'rgba({rgb},.36) 560px,rgba({rgb},0) 760px)}}')


def titre_css(encre):
    return (f'h1{{position:absolute;left:0;right:0;top:140px;margin:0;text-align:center;color:{encre};'
            f'font-weight:300;font-size:112px;line-height:1.07;letter-spacing:-.005em;white-space:nowrap}}')


def shot(n):
    _, _, source, mode, reglage, moment = SHOTS[n - 1]
    titre = TITRES[LANG][n - 1]
    rgb, encre = VOILE[moment]
    css = voile_css(rgb) + titre_css(encre)
    if mode == 'win':
        css += f'.scene{{position:absolute;left:0;top:{-reglage}px;width:1080px}}'
        body = f'<img class="scene" src="{src(source)}"><div class="voile"></div><h1>{titre}</h1>'
    elif mode == 'band':
        # Le bandeau plein, puis la capture (sans sa barre d'état, 80 lignes) qui s'y fond sur 90 px.
        css += (f'body{{background:rgb({rgb})}}'
                f'.scene{{position:absolute;left:0;top:{reglage - 80}px;width:1080px;clip-path:inset(80px 0 0 0)}}'
                f'.fondu{{position:absolute;left:0;right:0;top:{reglage}px;height:90px;'
                f'background:linear-gradient(to bottom,rgba({rgb},1),rgba({rgb},0))}}')
        body = f'<img class="scene" src="{src(source)}"><div class="fondu"></div><h1>{titre}</h1>'
    else:
        body = duo_body(titre)
        css += duo_css(rgb)
    return page(*SHOT, css, body)


# La n° 8 : l'écran verrouillé (fond d'écran de la cité) et le widget d'accueil, côte à côte, sur la
# cité floutée. Deux vraies captures, détourées à leurs bords (coins arrondis de l'écran et du widget).
def duo_css(rgb):
    return ('body{background:linear-gradient(to bottom,rgb(250,242,228) 0,rgb(250,242,228) 420px,'
            'rgb(240,224,196) 1150px,rgb(226,196,150) 1920px)}'
            '.ecran{position:absolute;left:70px;top:520px;width:560px;border-radius:46px;display:block;'
            'box-shadow:0 20px 56px rgba(60,40,20,.26)}'
            '.widget{position:absolute;left:470px;top:1290px;width:560px;border-radius:34px;display:block;'
            'box-shadow:0 20px 56px rgba(60,40,20,.32)}')


def duo_body(titre):
    return (f'<h1>{titre}</h1><img class="ecran" src="{src("lock-screen.png")}">'
            f'<img class="widget" src="{src("widget.png")}">')


def feature():
    css = ('.scene{position:absolute;inset:0;width:100%;height:100%;object-fit:cover}'
           '.voile{position:absolute;inset:0;background:linear-gradient(to right,rgba(250,242,228,.93) 0,'
           'rgba(250,242,228,.82) 330px,rgba(250,242,228,.4) 470px,rgba(250,242,228,0) 600px)}'
           '.txt{position:absolute;left:64px;top:0;bottom:0;width:370px;display:flex;flex-direction:column;justify-content:center}'
           '.nom{font-weight:400;font-size:24px;letter-spacing:.42em;color:#5E4E3B;margin:0 0 20px}'
           'p{margin:0;white-space:nowrap;font-weight:300;font-size:46px;line-height:1.16;color:#2E2216}')
    body = (f'<img class="scene" src="{src("wide-day.jpg")}"><div class="voile"></div>'
            f'<div class="txt"><div class="nom">CALAMITY</div><p>{TAGLINE[LANG]}</p></div>')
    return page(*FEATURE, css, body)


def sources():
    """Recopie les sources choisies dans src/ (JPEG pour les scènes, PNG détourés pour la n° 8)."""
    if LANG != 'en':
        return sources_ecrans(EMU_FR, ICI / 'src' / LANG)
    out = ICI / 'src'
    out.mkdir(exist_ok=True)

    def jpg(path, dst, crop=None, size=None):
        im = Image.open(path).convert('RGB')
        if crop:
            im = im.crop(crop)
        if size:
            im = im.resize(size, Image.LANCZOS)
        im.save(out / dst, quality=94)
        print(dst, im.size)

    jpg(RENDUS / 'hero-l030/jour.png', 'city-morning.jpg')
    jpg(RENDUS / 'phases-l030-band/jour-3-presage.png', 'omen.jpg')   # --kphases, cadré comme city-morning
    jpg(RENDUS / 'fire-l030-band/nuit-fire-4.4.png', 'strike.jpg')   # --kstrikes --kkind=fire, même cité
    jpg(RENDUS / 'wide-p030/jour.png', 'wide-day.jpg', (0, 150, 1422, 844), (2048, 1000))
    sources_ecrans(EMU, out)


def sources_ecrans(emu, out):
    """Les écrans de l'appli pris sur l'émulateur, recopiés dans `out`."""
    out.mkdir(parents=True, exist_ok=True)

    def jpg(path, dst):
        im = Image.open(path).convert('RGB')
        im.save(out / dst, quality=94)
        print(dst, im.size)

    jpg(emu / 'focus1.png', 'focus.jpg')
    jpg(emu / 'morn-6.png', 'morning-card.jpg')
    jpg(emu / 'ng2.png', 'place.jpg')
    jpg(emu / 'tiers1.png', 'tiers.jpg')

    # n° 8 : l'écran verrouillé sans sa barre d'état (le nom de l'opérateur), coins arrondis ;
    # le widget découpé à ses bords dans l'écran d'accueil (sans les icônes des autres applis).
    lock = Image.open(emu / 'lock8.png').convert('RGB')
    lock_c = lock.crop((0, 80, 1080, 2340))
    lock_c.save(out / 'lock-screen.png')
    w = Image.open(emu / 'widget-home0.png').convert('RGB').crop((50, 385, 1031, 936))
    mask = Image.new('L', w.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, w.size[0] - 1, w.size[1] - 1), radius=60, fill=255)
    wa = w.convert('RGBA')
    wa.putalpha(mask)
    wa.save(out / 'widget.png')
    print('lock-screen.png', lock_c.size, 'widget.png', w.size)


def rendre(html, sortie, taille):
    subprocess.run([CHROME, '--headless=new', '--disable-gpu', '--hide-scrollbars', '--force-device-scale-factor=1',
                    '--allow-file-access-from-files', '--virtual-time-budget=4000',
                    f'--window-size={taille[0]},{taille[1]}', f'--screenshot={sortie}', html.resolve().as_uri()],
                   check=True, capture_output=True)
    im = Image.open(sortie)
    if im.size != taille:
        raise SystemExit(f'{sortie} : {im.size} au lieu de {taille}')
    im.convert('RGB').save(sortie)   # 24 bits, sans canal alpha (exigence de Google Play)


def verifier(noms):
    verif = ICI / 'verif' if LANG == 'en' else ICI / 'verif' / LANG
    verif.mkdir(parents=True, exist_ok=True)
    vignettes = []
    for nom, taille in noms:
        im = Image.open(sortie() / f'{nom}.png')
        assert im.size == taille and im.mode == 'RGB', (nom, im.size, im.mode)
        v = im.resize((taille[0] // 4, taille[1] // 4), Image.LANCZOS)
        v.save(verif / f'{nom}-25.png')
        vignettes.append(v)
    # Planche des huit captures à 25 %, pour juger l'ensemble d'un coup d'œil.
    shots = [v for v, (_, t) in zip(vignettes, noms) if t == SHOT]
    planche = Image.new('RGB', (len(shots) * 280 - 10, 480), (255, 255, 255))
    for i, v in enumerate(shots):
        planche.paste(v, (i * 280, 0))
    planche.save(verif / 'planche-25.png')
    print(f'tailles et formats bons ; vignettes à 25 % dans {verif.relative_to(ICI).as_posix()}/')


def main():
    global LANG
    args = sys.argv[1:]
    if args[:1] and args[0] in TITRES:
        LANG = args.pop(0)
    if args == ['sources']:
        sources()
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
        print(nom)
    verifier(noms)


if __name__ == '__main__':
    main()
