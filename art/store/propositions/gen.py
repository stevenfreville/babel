# Visuels du store (T3), trois directions : la bannière 1024 x 500 et deux captures 1080 x 1920 chacune.
# Écrit les gabarits HTML dans a/, b/, c/, les rend en PNG avec Chrome sans fenêtre, puis vérifie
# (taille exacte, 24 bits sans transparence, vignettes à 25 % dans verif/).
# Usage : python art/store/propositions/gen.py
#         python art/store/propositions/gen.py images   recopie d'abord les rendus Godot dans img/
import pathlib
import subprocess
import sys

from PIL import Image

ICI = pathlib.Path(__file__).parent
CHROME = 'C:/Program Files/Google/Chrome/Application/chrome.exe'

# Les rendus Godot (dossier temporaire) : une copie de game/ sans android/ ni build/, avec le mode « --ksim »
# (tools/cite-sim/patch_ksim.py) et `window/size/borderless=true` dans son project.godot, sinon Windows
# rabote la fenêtre à la hauteur de l'écran (1421 px au lieu de 1920). Puis, par exemple :
#   Godot_console.exe --path <copie> --resolution 1080x1920 --position 0,0 res://kingdom.tscn --
#     --sample=<cité simulée>.json --kcrew=<dossier> --aa=fxaa      (ou --ksim=, --kstrikes=, --kshots=)
# Cités de démonstration simulées (tools/cite-sim), jamais celle de Steven. Bannière A : --resolution 2048x1000.
RENDUS = pathlib.Path('C:/Users/Steven-PC/AppData/Local/Temp/claude/s/814774549718/scratchpad/renders')

FEATURE = (1024, 500)
SHOT = (1080, 1920)

CAPTIONS = {
    1: ('Focus builds<br>your city.', 'A build moves forward<br>while your apps are blocked.', 'focus-day.jpg', 'jour'),
    2: ('Scrolling brings<br>a calamity.', 'Go past your limit and<br>a calamity comes your way.', 'calamity-night.jpg', 'nuit'),
}
TAGLINE = 'The city builder<br>you play by putting<br>your phone down.'

FONTS = ''.join(
    f'@font-face{{font-family:Jost;font-weight:{w};src:url(../fonts/Jost_{f}.ttf) format("truetype")}}'
    for w, f in [(300, '300Light'), (400, '400Regular'), (500, '500Medium'), (600, '600SemiBold')])

# La tour de l'icône (art/ui/icone-logo/gen.py, p1_tour, sol 860) : gradins, arcades, sol.
TOUR_TRAITS = ('M306,860 L316,725 L708,725 L718,860 M352,725 L361,605 L663,605 L672,725 M394,605 L401,500 '
               'L623,500 L630,605 M432,500 L437,412 L587,412 L592,500 M478,412 L478,352 L546,352 L546,412 '
               'M232,860 L792,860')
TOUR_ARCHES = ('M348.25,860 L348.25,810.9 A13,13 0 0 1 374.25,810.9 L374.25,860 M448.75,860 L448.75,810.9 '
               'A13,13 0 0 1 474.75,810.9 L474.75,860 M549.25,860 L549.25,810.9 A13,13 0 0 1 575.25,810.9 '
               'L575.25,860 M649.75,860 L649.75,810.9 A13,13 0 0 1 675.75,810.9 L675.75,860 M395.33,725 '
               'L395.33,682.8 A13,13 0 0 1 421.33,682.8 L421.33,725 M499,725 L499,682.8 A13,13 0 0 1 525,682.8 '
               'L525,725 M602.67,725 L602.67,682.8 A13,13 0 0 1 628.67,682.8 L628.67,725 M422.67,605 '
               'L422.67,569.7 A13,13 0 0 1 448.67,569.7 L448.67,605 M499,605 L499,569.7 A13,13 0 0 1 525,569.7 '
               'L525,605 M575.33,605 L575.33,569.7 A13,13 0 0 1 601.33,569.7 L601.33,605 M460.25,500 '
               'L460.25,472.52 A13,13 0 0 1 486.25,472.52 L486.25,500 M537.75,500 L537.75,472.52 A13,13 0 0 1 '
               '563.75,472.52 L563.75,500')


def tour_svg(couleur, trait=30, lueur=True, cls='tour'):
    """La tour de l'icône en trait, cadrée serré (viewBox autour du dessin)."""
    glow = ('<filter id="g" x="-40%" y="-40%" width="180%" height="180%"><feGaussianBlur stdDeviation="16" result="b"/>'
            '<feColorMatrix in="b" type="matrix" values="1 0 0 0 0 0 1 0 0 0 0 0 1 0 0 0 0 0 .85 0" result="b2"/>'
            '<feMerge><feMergeNode in="b2"/><feMergeNode in="SourceGraphic"/></feMerge></filter>') if lueur else ''
    f = ' filter="url(#g)"' if lueur else ''
    return (f'<svg class="{cls}" viewBox="190 310 644 590" xmlns="http://www.w3.org/2000/svg"><defs>{glow}</defs>'
            f'<g fill="none" stroke="{couleur}" stroke-linecap="round" stroke-linejoin="round"{f}>'
            f'<path d="{TOUR_TRAITS}" stroke-width="{trait}"/>'
            f'<path d="{TOUR_ARCHES}" stroke-width="{trait * 0.62:.0f}" opacity=".85"/></g></svg>')


def page(w, h, css, body):
    return (f'<!DOCTYPE html><html lang="en"><head><meta charset="utf-8"><style>{FONTS}'
            f'*{{box-sizing:border-box}}html,body{{margin:0;width:{w}px;height:{h}px;overflow:hidden}}'
            f'body{{font-family:Jost,sans-serif;-webkit-font-smoothing:antialiased;position:relative}}'
            f'{css}</style></head><body>{body}</body></html>')


# ---------------------------------------------------------------------------------------------
# A. Plein cadre : la cité remplit tout, la légende posée sur le voile de l'appli (crème le jour,
#    bleu nuit la nuit), Jost léger, centrée. Pas de cadre de téléphone.
# ---------------------------------------------------------------------------------------------

A_VOILE = {
    'jour': ('250,242,228', '#2E2216'),
    'nuit': ('10,13,32', '#F4EDE2'),
}


def a_shot(n):
    titre, _, img, moment = CAPTIONS[n]
    rgb, encre = A_VOILE[moment]
    css = (f'.scene{{position:absolute;inset:0;width:100%;height:100%;object-fit:cover}}'
           f'.voile{{position:absolute;left:0;right:0;top:0;height:900px;'
           f'background:linear-gradient(to bottom,rgba({rgb},.93) 0,rgba({rgb},.84) 380px,rgba({rgb},.42) 600px,rgba({rgb},0) 860px)}}'
           f'h1{{position:absolute;left:0;right:0;top:150px;margin:0;text-align:center;color:{encre};'
           f'font-weight:300;font-size:116px;line-height:1.06;letter-spacing:-.005em}}')
    return page(*SHOT, css, f'<img class="scene" src="../img/{img}"><div class="voile"></div><h1>{titre}</h1>')


def a_feature():
    css = ('.scene{position:absolute;inset:0;width:100%;height:100%;object-fit:cover}'
           '.voile{position:absolute;inset:0;background:linear-gradient(to right,rgba(250,242,228,.93) 0,'
           'rgba(250,242,228,.82) 330px,rgba(250,242,228,.4) 470px,rgba(250,242,228,0) 600px)}'
           '.txt{position:absolute;left:64px;top:0;bottom:0;width:370px;display:flex;flex-direction:column;justify-content:center}'
           '.nom{font-weight:400;font-size:24px;letter-spacing:.42em;color:#5E4E3B;margin:0 0 20px}'
           'p{margin:0;white-space:nowrap;font-weight:300;font-size:46px;line-height:1.16;color:#2E2216}')
    body = (f'<img class="scene" src="../img/wide-day.jpg"><div class="voile"></div>'
            f'<div class="txt"><div class="nom">CALAMITY</div><p>{TAGLINE}</p></div>')
    return page(*FEATURE, css, body)


# ---------------------------------------------------------------------------------------------
# B. Néon de nuit : le bleu nuit de l'icône, la tour et le téléphone dessinés en trait d'or qui
#    luit, la légende en crème avec le sujet de la règle en or.
# ---------------------------------------------------------------------------------------------

B_FOND = ('background:radial-gradient(120% 75% at 50% 72%,#26305C 0%,#1A2145 48%,#11152C 100%)')
B_ETOILES = [(96, 118, 3, .55), (212, 62, 2, .4), (930, 96, 3, .5), (1010, 250, 2, .45), (60, 330, 2, .35),
             (990, 420, 2, .35)]


def b_shot(n):
    titre, _, img, _ = CAPTIONS[n]
    sujet, reste = titre.split(' ', 1)
    etoiles = ''.join(f'<i style="left:{x}px;top:{y}px;width:{r * 2}px;height:{r * 2}px;opacity:{o}"></i>'
                      for x, y, r, o in B_ETOILES)
    pw = 640
    ph = round(pw * 20 / 9)
    css = (f'body{{{B_FOND}}}'
           f'i{{position:absolute;border-radius:50%;background:#F7E3BF}}'
           f'h1{{position:absolute;left:0;right:0;top:132px;margin:0;text-align:center;color:#F4EDE2;'
           f'font-weight:300;font-size:100px;line-height:1.08}}'
           f'h1 b{{font-weight:400;color:#F2C27E}}'
           f'.tel{{position:absolute;left:{(1080 - pw) // 2}px;top:{1920 - ph - 64}px;width:{pw}px;height:{ph}px;'
           f'border:3px solid #F2C27E;border-radius:78px;padding:14px;background:#0B0E1F;'
           f'box-shadow:0 0 34px rgba(242,194,126,.32),inset 0 0 0 1px rgba(242,194,126,.15)}}'
           f'.tel img{{width:100%;height:100%;object-fit:cover;border-radius:64px;display:block}}')
    body = f'{etoiles}<h1><b>{sujet}</b> {reste}</h1><div class="tel"><img src="../img/{img}"></div>'
    return page(*SHOT, css, body)


def b_feature():
    etoiles = ''.join(f'<i style="left:{x}px;top:{y}px;width:{r * 2}px;height:{r * 2}px;opacity:{o}"></i>'
                      for x, y, r, o in [(470, 70, 2, .5), (612, 120, 2, .35), (980, 210, 2, .45), (700, 430, 2, .3),
                                         (40, 60, 2, .35), (560, 400, 2, .3), (668, 46, 3, .55)])
    css = (f'body{{{B_FOND}}}'
           f'i{{position:absolute;border-radius:50%;background:#F7E3BF}}'
           f'.tour{{position:absolute;left:688px;top:88px;width:300px;height:auto}}'
           f'.lune{{position:absolute;left:900px;top:52px;width:64px;height:64px}}'
           f'.txt{{position:absolute;left:64px;top:0;bottom:0;width:400px;display:flex;flex-direction:column;justify-content:center}}'
           f'.nom{{font-weight:400;font-size:24px;letter-spacing:.42em;color:#F2C27E;margin:0 0 20px}}'
           f'p{{margin:0;white-space:nowrap;font-weight:300;font-size:46px;line-height:1.16;color:#F4EDE2}}')
    lune = ('<svg class="lune" viewBox="0 0 64 64"><defs><mask id="m"><rect width="64" height="64" fill="#fff"/>'
            '<circle cx="42" cy="22" r="24" fill="#000"/></mask><filter id="gl" x="-50%" y="-50%" width="200%" height="200%">'
            '<feGaussianBlur stdDeviation="3" result="b"/><feMerge><feMergeNode in="b"/><feMergeNode in="SourceGraphic"/></feMerge></filter></defs>'
            '<circle cx="30" cy="34" r="26" fill="#F2C27E" mask="url(#m)" filter="url(#gl)"/></svg>')
    body = (f'{etoiles}{lune}{tour_svg("#F2C27E", trait=30)}'
            f'<div class="txt"><div class="nom">CALAMITY</div><p>{TAGLINE}</p></div>')
    return page(*FEATURE, css, body)


# ---------------------------------------------------------------------------------------------
# C. Sable et arche : papier de sable mat, l'image dans une arche (les arcades de Babel), une
#    grande légende à l'encre brune alignée à gauche, une phrase dessous, un numéro ocre.
# ---------------------------------------------------------------------------------------------

C_FOND = '#EEE3D1'
C_GRAIN = ('<svg class="grain" xmlns="http://www.w3.org/2000/svg"><filter id="n"><feTurbulence type="fractalNoise" '
           'baseFrequency=".9" numOctaves="2" stitchTiles="stitch"/><feColorMatrix values="0 0 0 0 .35 0 0 0 0 .25 '
           '0 0 0 0 .15 0 0 0 .55 0"/></filter><rect width="100%" height="100%" filter="url(#n)"/></svg>')


def c_shot(n):
    titre, phrase, img, _ = CAPTIONS[n]
    aw, top, bas = 880, 636, 1836
    css = (f'body{{background:{C_FOND}}}'
           f'.grain{{position:absolute;inset:0;width:100%;height:100%;opacity:.16;mix-blend-mode:multiply}}'
           f'.num{{position:absolute;left:96px;top:128px;font-weight:500;font-size:30px;letter-spacing:.24em;color:#A8691E}}'
           f'h1{{position:absolute;left:92px;right:80px;top:186px;margin:0;color:#2E2216;font-weight:500;'
           f'font-size:104px;line-height:1.0;letter-spacing:-.012em}}'
           f'p{{position:absolute;left:96px;right:150px;top:430px;margin:0;color:#5E4E3B;font-weight:400;font-size:38px;line-height:1.32}}'
           f'.ombre{{position:absolute;left:{(1080 - aw) // 2 + 40}px;width:{aw - 80}px;top:{bas - 30}px;height:60px;'
           f'border-radius:50%;background:rgba(110,74,40,.28);filter:blur(26px)}}'
           f'.arche{{position:absolute;left:{(1080 - aw) // 2}px;top:{top}px;width:{aw}px;height:{bas - top}px;'
           f'border-radius:{aw // 2}px {aw // 2}px 34px 34px;overflow:hidden;background:#d9c7ad;border:3px solid rgba(168,105,30,.55)}}'
           f'.arche img{{width:100%;height:100%;object-fit:cover;object-position:50% 62%;display:block}}')
    body = (f'{C_GRAIN}<div class="num">0{n}</div><h1>{titre}</h1><p>{phrase}</p>'
            f'<div class="ombre"></div><div class="arche"><img src="../img/{img}"></div>')
    return page(*SHOT, css, body)


def c_feature():
    css = (f'body{{background:{C_FOND}}}'
           f'.grain{{position:absolute;inset:0;width:100%;height:100%;opacity:.16;mix-blend-mode:multiply}}'
           f'.txt{{position:absolute;left:64px;top:0;bottom:0;width:430px;display:flex;flex-direction:column;justify-content:center}}'
           f'.marque{{display:flex;align-items:center;gap:14px;margin:0 0 22px}}'
           f'.marque .tour{{width:38px;height:auto}}'
           f'.nom{{font-weight:500;font-size:22px;letter-spacing:.34em;color:#2E2216}}'
           f'p{{margin:0;white-space:nowrap;font-weight:500;font-size:46px;line-height:1.12;letter-spacing:-.01em;color:#2E2216}}'
           f'.ombre{{position:absolute;left:664px;width:270px;top:446px;height:36px;border-radius:50%;'
           f'background:rgba(110,74,40,.3);filter:blur(16px)}}'
           f'.arche{{position:absolute;left:640px;top:44px;width:318px;height:418px;border-radius:159px 159px 18px 18px;'
           f'overflow:hidden;background:#d9c7ad;border:2px solid rgba(168,105,30,.55)}}'
           f'.arche img{{width:100%;height:100%;object-fit:cover;object-position:50% 46%;display:block}}')
    body = (f'{C_GRAIN}<div class="txt"><div class="marque">{tour_svg("#2E2216", trait=44, lueur=False)}'
            f'<span class="nom">CALAMITY</span></div><p>{TAGLINE}</p></div>'
            f'<div class="ombre"></div><div class="arche"><img src="../img/city-day.jpg"></div>')
    return page(*FEATURE, css, body)


# ---------------------------------------------------------------------------------------------

def images():
    """Recopie les rendus Godot choisis dans img/, recadrés à la taille utile, en JPEG."""
    out = ICI / 'img'
    out.mkdir(exist_ok=True)

    def jpg(src, dst, crop=None, size=None):
        im = Image.open(RENDUS / src).convert('RGB')
        if crop:
            im = im.crop(crop)
        if size:
            im = im.resize(size, Image.LANCZOS)
        im.save(out / dst, quality=93)
        print(dst, im.size)

    jpg('crew-l030/etage-jour-0.png', 'focus-day.jpg', (12, 40, 1068, 1920), SHOT)   # sans les oiseaux coupés du bord haut
    jpg('strikes-h030/nuit-fire-4.0.png', 'calamity-night.jpg')
    jpg('sim-l030/jour.png', 'city-day.jpg')
    jpg(*WIDE)


# La bannière de A : le rendu large, la tour au tiers droit (rognée dans un rendu 2048 x 1000).
WIDE = ('wide-p030/jour.png', 'wide-day.jpg', (0, 150, 1422, 844), (2048, 1000))


def rendre(html, sortie, taille):
    html.parent.mkdir(exist_ok=True)
    subprocess.run([CHROME, '--headless=new', '--disable-gpu', '--hide-scrollbars', '--force-device-scale-factor=1',
                    '--allow-file-access-from-files', '--virtual-time-budget=4000',
                    f'--window-size={taille[0]},{taille[1]}', f'--screenshot={sortie}', html.resolve().as_uri()],
                   check=True, capture_output=True)
    im = Image.open(sortie)
    if im.size != taille:
        raise SystemExit(f'{sortie} : {im.size} au lieu de {taille}')
    im.convert('RGB').save(sortie)   # 24 bits, sans canal alpha (exigence de Google Play)


def verifier():
    verif = ICI / 'verif'
    verif.mkdir(exist_ok=True)
    for d in 'abc':
        for nom, taille in [('feature', FEATURE), ('shot-1', SHOT), ('shot-2', SHOT)]:
            f = ICI / d / f'{nom}.png'
            im = Image.open(f)
            assert im.size == taille and im.mode == 'RGB', (f, im.size, im.mode)
            im.resize((taille[0] // 4, taille[1] // 4), Image.LANCZOS).save(verif / f'{d}-{nom}-25.png')
    print('tailles et formats bons ; vignettes à 25 % dans verif/')


def main():
    if sys.argv[1:] == ['images']:
        images()
    gabarits = {
        'a': (a_feature, a_shot), 'b': (b_feature, b_shot), 'c': (c_feature, c_shot),
    }
    for d, (feature, shot) in gabarits.items():
        (ICI / d).mkdir(exist_ok=True)
        f = ICI / d / 'feature.html'
        f.write_text(feature(), encoding='utf-8')
        rendre(f, ICI / d / 'feature.png', FEATURE)
        for n in (1, 2):
            f = ICI / d / f'shot-{n}.html'
            f.write_text(shot(n), encoding='utf-8')
            rendre(f, ICI / d / f'shot-{n}.png', SHOT)
        print(d, 'rendu')
    verifier()


if __name__ == '__main__':
    main()
