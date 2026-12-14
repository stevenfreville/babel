# Captures du store, propositions v2 (13 déc. 2026) : trois directions pour remplacer les huit captures et
# la bannière en ligne (art/store/final/). Même marque (Jost léger, voile crème ou nuit, or de l'appli),
# trois récits et trois mises en page. Analyse et légendes anglaises : docs/marketing/captures-v2.md.
#   A « Ta tour, tes soirées »   plein cadre crème, même caméra, la tour grandit, compteur d'étage en or
#   B « Ta soirée te revient »   une soirée heure par heure, l'appli dans un téléphone, l'heure en or
#   C « Ce que tu protèges »     nuit, panoramique sur les deux premières, légende en bas comme un film
# Maquettes : images reprises des rendus du site (site/public/img) et des sources du store
# (art/store/final/src), certaines agrandies (le panoramique de C surtout). À refaire en grand si choisi.
# Usage : python art/store/propositions-v2/gen.py
import pathlib
import subprocess

from PIL import Image, ImageDraw, ImageFont

ICI = pathlib.Path(__file__).parent
RACINE = ICI.parents[2]
CHROME = 'C:/Program Files/Google/Chrome/Application/chrome.exe'
FONTS = RACINE / 'art/store/final/fonts'
SITE = RACINE / 'site/public/img'
SRC = RACINE / 'art/store/final/src'
KIT = RACINE / 'art/press/kit/artwork'

SHOT = (1080, 1920)
FEATURE = (1024, 500)

CREME, ENCRE = '#FAF2E4', '#2E2216'
NUIT, CLAIR = '#0E1229', '#F4EDE2'
OR_JOUR, OR_NUIT = '#A8681E', '#F2C46B'


def uri(p):
    return pathlib.Path(p).resolve().as_uri()


BASE = f"""@font-face{{font-family:Jost;font-weight:300;src:url({uri(FONTS / 'Jost_300Light.ttf')})}}
@font-face{{font-family:Jost;font-weight:400;src:url({uri(FONTS / 'Jost_400Regular.ttf')})}}
*{{box-sizing:border-box}}html,body{{margin:0;overflow:hidden}}
body{{font-family:Jost,sans-serif;-webkit-font-smoothing:antialiased;position:relative}}
h1{{margin:0;font-weight:300;letter-spacing:-.005em;white-space:nowrap}}
.abs{{position:absolute}}"""


def page(w, h, css, corps):
    return (f'<!DOCTYPE html><html lang="fr"><head><meta charset="utf-8"><style>{BASE}'
            f'html,body{{width:{w}px;height:{h}px}}{css}</style></head><body>{corps}</body></html>')


# ---------- A : la tour qui grandit, plein cadre ----------
def a_shot(img, titre, etage, nuit=False, top=-260, pied=''):
    fond, encre, or_ = (NUIT, CLAIR, OR_NUIT) if nuit else (CREME, ENCRE, OR_JOUR)
    rgb = '14,18,41' if nuit else '250,242,228'
    compteur = (f'<div class="abs cpt"><div class="mot">ÉTAGE</div><div class="nb">{etage}</div></div>'
                if etage else '')
    css = f"""body{{background:{fond}}}
.scene{{left:0;top:{top}px;width:1080px}}
.voile{{left:0;right:0;top:0;height:900px;background:linear-gradient(to bottom,rgba({rgb},1) 0,
 rgba({rgb},.94) 300px,rgba({rgb},.7) 470px,rgba({rgb},.25) 650px,rgba({rgb},0) 860px)}}
h1{{left:0;right:0;top:130px;text-align:center;color:{encre};font-size:108px;line-height:1.08}}
.cpt{{left:0;right:0;top:440px;text-align:center;color:{or_}}}
.mot{{font-weight:400;font-size:30px;letter-spacing:.42em;padding-left:.42em}}
.nb{{font-weight:300;font-size:150px;line-height:1;margin-top:4px}}
.filet{{left:470px;width:140px;top:410px;height:2px;background:{or_};opacity:.8}}
.pied{{left:0;right:0;bottom:70px;text-align:center;color:{encre};font-size:38px;font-weight:400;
 letter-spacing:.04em;opacity:.85}}"""
    pied_html = f'<div class="abs pied">{pied}</div>' if pied else ''
    filet = '<div class="abs filet"></div>' if etage else ''
    return page(*SHOT, css, f'<img class="abs scene" src="{uri(img)}"><div class="abs voile"></div>'
                f'<h1 class="abs">{titre}</h1>{filet}{compteur}{pied_html}')


# ---------- B : une soirée, heure par heure, dans un téléphone ----------
def b_shot(img, heure, titre, nuit=False, pied='', img_top=0, tel_h=1500):
    fond, encre, or_ = (NUIT, CLAIR, OR_NUIT) if nuit else (CREME, ENCRE, OR_JOUR)
    cadre = '#05060D' if nuit else '#2E2216'
    css = f"""body{{background:{fond}}}
.heure{{left:0;right:0;top:118px;text-align:center;color:{or_};font-size:64px;font-weight:300;
 letter-spacing:.06em}}
.filet{{left:490px;width:100px;top:212px;height:2px;background:{or_};opacity:.8}}
h1{{left:0;right:0;top:252px;text-align:center;color:{encre};font-size:92px;line-height:1.1}}
.tel{{left:150px;top:560px;width:780px;height:{tel_h}px;border-radius:84px;background:{cadre};padding:16px;
 box-shadow:0 30px 80px rgba(46,34,22,{'.55' if nuit else '.28'})}}
.ecran{{width:100%;height:100%;border-radius:70px;overflow:hidden;position:relative}}
.ecran img{{width:100%;display:block;margin-top:{img_top}px}}
.pied{{left:0;right:0;bottom:62px;text-align:center;color:{encre};font-size:36px;font-weight:400;
 letter-spacing:.04em}}"""
    pied_html = f'<div class="abs pied">{pied}</div>' if pied else ''
    return page(*SHOT, css, f'<div class="abs heure">{heure}</div><div class="abs filet"></div>'
                f'<h1 class="abs">{titre}</h1><div class="abs tel"><div class="ecran">'
                f'<img src="{uri(img)}"></div></div>{pied_html}')


# ---------- C : la nuit, comme un film, panoramique sur 1 et 2 ----------
def c_shot(img, titre, pano=None, top=0, pied='', bas=True):
    # pano = (largeur rendue, décalage x) : la même image large coupée en deux.
    if pano:
        larg, dx = pano
        scene = f'<img class="abs" src="{uri(img)}" style="left:{-dx}px;top:0;height:1920px;width:{larg}px">'
    else:
        scene = f'<img class="abs" src="{uri(img)}" style="left:0;top:{top}px;width:1080px">'
    css = f"""body{{background:{NUIT}}}
.voile{{left:0;right:0;bottom:0;height:760px;background:linear-gradient(to top,rgba(14,18,41,1) 0,
 rgba(14,18,41,.92) 300px,rgba(14,18,41,.55) 520px,rgba(14,18,41,0) 760px)}}
.barre{{left:0;right:0;top:0;height:70px;background:linear-gradient(to bottom,rgba(14,18,41,.7),rgba(14,18,41,0))}}
h1{{left:0;right:0;bottom:{'230' if pied else '170'}px;text-align:center;color:{CLAIR};font-size:100px;line-height:1.1}}
.filet{{left:480px;width:120px;bottom:{'190' if pied else '130'}px;height:2px;background:{OR_NUIT};opacity:.85}}
.pied{{left:0;right:0;bottom:96px;text-align:center;color:{OR_NUIT};font-size:36px;font-weight:400;
 letter-spacing:.06em}}"""
    pied_html = f'<div class="abs pied">{pied}</div>' if pied else ''
    filet = '<div class="abs filet"></div>' if bas else ''
    return page(*SHOT, css, f'{scene}<div class="abs barre"></div><div class="abs voile"></div>'
                f'<h1 class="abs">{titre}</h1>{filet}{pied_html}')


# ---------- bannières ----------
def a_feature():
    panneaux = ''.join(
        f'<div class="abs pan" style="left:{404 + k * 206}px"><img src="{uri(SITE / f"floor-{n:02d}-828.webp")}">'
        f'</div><div class="abs lab" style="left:{404 + k * 206}px">{n}</div>' for k, n in enumerate((3, 11, 22)))
    css = f"""body{{background:{CREME}}}
.pan{{top:0;width:200px;height:420px;overflow:hidden}}
.pan img{{width:330px;margin-left:-65px;margin-top:-235px}}
.lab{{top:430px;width:200px;text-align:center;color:{OR_JOUR};font-size:40px;font-weight:300}}
.mot{{left:56px;top:120px;color:{OR_JOUR};font-size:16px;letter-spacing:.42em;font-weight:400}}
h1{{left:54px;top:160px;color:{ENCRE};font-size:52px;line-height:1.12}}"""
    return page(*FEATURE, css, f'{panneaux}<div class="abs mot">CALAMITY</div>'
                f'<h1 class="abs">Pose ton<br>téléphone.<br>Ta tour monte.</h1>')


def b_feature():
    css = f"""body{{background:{NUIT}}}
.scene{{left:200px;top:-70px;width:1040px}}
.voile{{left:0;top:0;bottom:0;width:640px;background:linear-gradient(to right,rgba(14,18,41,1) 0,
 rgba(14,18,41,.9) 300px,rgba(14,18,41,0) 640px)}}
.mot{{left:56px;top:150px;color:{OR_NUIT};font-size:16px;letter-spacing:.42em;font-weight:400}}
h1{{left:54px;top:190px;color:{CLAIR};font-size:58px;line-height:1.1}}"""
    return page(*FEATURE, css, f'<img class="abs scene" src="{uri(SITE / "night-wide-1920.webp")}">'
                f'<div class="abs voile"></div><div class="abs mot">CALAMITY</div>'
                f'<h1 class="abs">Ta soirée<br>te revient.</h1>')


def c_feature():
    css = f"""body{{background:{NUIT}}}
.scene{{left:-60px;top:-30px;width:1100px}}
.voile{{left:0;right:0;bottom:0;height:260px;background:linear-gradient(to top,rgba(14,18,41,.95) 0,
 rgba(14,18,41,.7) 110px,rgba(14,18,41,0) 260px)}}
h1{{left:0;right:0;bottom:46px;text-align:center;color:{CLAIR};font-size:46px;line-height:1.15}}"""
    return page(*FEATURE, css, f'<img class="abs scene" src="{uri(SITE / "scroll-wide-1920.webp")}">'
                f'<div class="abs voile"></div>'
                f'<h1 class="abs">Le focus bâtit ta cité. Le scroll la détruit.</h1>')


CONFIANCE = 'Sans compte · Sans pub · Tes données restent chez toi'
PANO = SITE / 'scroll-wide-1920.webp'
PANO_L = 3413                      # 1920 x 1080 mis à 1920 de haut
PANO_X = PANO_L - 2 * 1080       # le bord droit : la tour tient dans la 1

DIRECTIONS = {
    'a': [
        a_shot(SITE / 'floor-03-828.webp', 'Pose ton téléphone.', 3),
        a_shot(SITE / 'floor-11-828.webp', 'Ta tour monte.', 11),
        a_shot(SITE / 'floor-22-828.webp', 'Chaque étage,<br>du temps repris.', 22),
        a_shot(SITE / 'scroll-1080.webp', 'Garde-la debout.', None, nuit=True, top=-200),
        a_shot(SITE / 'night-1080.webp', 'Elle n’a pas<br>de sommet.', None, nuit=True, top=-220, pied=CONFIANCE),
    ],
    'b': [
        b_shot(SRC / 'fr/focus.jpg', '21 h', 'Tu poses<br>ton téléphone.', img_top=-64),
        b_shot(KIT / 'calamity-tower-focus.jpg', '21 h 40', 'Tes applis attendent.<br>Ta tour monte.'),
        b_shot(SITE / 'night-1080.webp', '23 h 30', 'Tu dors.<br>Ta cité produit.', nuit=True),
        b_shot(SRC / 'fr/lock-screen.png', '7 h 47', 'Au réveil, ta cité<br>avant ton fil.'),
        b_shot(SRC / 'fr/morning-card.jpg', 'Un soir de trop', 'Ça arrive.<br>Tu répares.', pied=CONFIANCE,
               img_top=-374, tel_h=1230),
    ],
    'c': [
        c_shot(PANO, 'Passé ta limite,', pano=(PANO_L, PANO_X)),
        c_shot(PANO, 'elle frappe.', pano=(PANO_L, PANO_X + 1080)),
        c_shot(SRC / 'omen.jpg', 'Pose ton téléphone,<br>elle s’arrête.'),
        c_shot(SITE / 'night-1080.webp', 'Une mauvaise soirée ?<br>Demain, tu répares.', top=-200),
        c_shot(SITE / 'floor-22-828.webp', 'Elle vaut bien<br>une soirée.', top=-300, pied=CONFIANCE),
    ],
}
FEATURES = {'a': a_feature(), 'b': b_feature(), 'c': c_feature()}


def rendre(html_path, png, taille):
    subprocess.run([CHROME, '--headless=new', '--disable-gpu', '--hide-scrollbars', '--force-device-scale-factor=1',
                    '--allow-file-access-from-files', '--virtual-time-budget=4000',
                    f'--window-size={taille[0]},{taille[1]}', f'--screenshot={png}', html_path.resolve().as_uri()],
                   check=True, capture_output=True)
    im = Image.open(png)
    if im.size != taille:
        raise SystemExit(f'{png} : {im.size} au lieu de {taille}')
    im.convert('RGB').save(png)


def planche(fichiers, sortie, h=480, marge=12, fond=(255, 255, 255)):
    ims = [Image.open(f).convert('RGB') for f in fichiers]
    ims = [i.resize((round(i.width * h / i.height), h), Image.LANCZOS) for i in ims]
    w = sum(i.width for i in ims) + marge * (len(ims) - 1)
    out = Image.new('RGB', (w, h), fond)
    x = 0
    for i in ims:
        out.paste(i, (x, 0))
        x += i.width + marge
    out.save(sortie, quality=88)
    return out


def main():
    verif = ICI / 'verif'
    verif.mkdir(exist_ok=True)
    for d, shots in DIRECTIONS.items():
        dos = ICI / d
        dos.mkdir(exist_ok=True)
        pngs = []
        for k, html in enumerate(shots, 1):
            h = dos / f'shot-{k}.html'
            h.write_text(html, encoding='utf-8')
            png = dos / f'shot-{k}.png'
            rendre(h, png, SHOT)
            pngs.append(png)
        h = dos / 'feature.html'
        h.write_text(FEATURES[d], encoding='utf-8')
        rendre(h, dos / 'feature.png', FEATURE)
        planche(pngs, verif / f'{d}-planche.jpg')
        print(d, 'ok')
    actuel = sorted((RACINE / 'art/store/final/fr').glob('phone-0[1-5]*.png'))
    planche(actuel, verif / 'actuel-planche.jpg')
    planche([ICI / d / 'feature.png' for d in 'abc'] + [RACINE / 'art/store/final/fr/feature-graphic-1024x500.png'],
            verif / 'bannieres.jpg', h=250)


if __name__ == '__main__':
    main()
