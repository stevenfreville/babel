# « Ton chantier », choisi par Steven le 13 déc. 2026. Gardés : 1, 2, 3, 4, 6. Réécrits : 5 (embellir, donner
# envie de découvrir), 7 (explicite pour qui ne connaît pas l'appli), 8 (tension, défi de garder sa cité en vie).
# La série avec mes choix, puis les autres options de 5, 7 et 8, chacune rendue. L'image de la 5 est provisoire
# (Steven la refera). Usage : python art/store/propositions-v2/series_chantier.py -> compare-chantier/
import html
import pathlib

from PIL import Image

import re

from series import taille, FEATURE, FINAL, GABARITS, ICI, NOMS, SHOT, absolu, depuis_gabarit, planche, rendre, rendu

SERIE = [
    ('tour22', 'Le focus bâtit ta cité. / Le scroll la détruit.'),
    ('focus', 'Pendant ton focus, / les briques s’empilent.'),
    ('chantier', 'Élève ta tour / jusqu’au ciel.'),
    ('nuit', 'Scierie, briqueterie : / ça tourne même la nuit.'),
    ('tour100', 'Plus haut, ta cité / révèle ses merveilles.'),
    ('presage', 'Trop de scroll, / et le ciel se charge.'),
    ('frappe', 'Tu scrolles encore ? / Il pleut du feu.'),
    ('carte', 'Chaque soir, un défi : / garder ta cité en vie.'),
]
AUTRES = {
    5: [('tour100', 'Chaque étage te rapproche / d’une nouvelle merveille.'),
        ('tour100', 'Plus ta tour monte, / plus ta cité a fière allure.'),
        ('tour100', 'Ta tour grandit, / ta cité se fait belle.')],
    7: [('frappe', 'Temps d’écran dépassé ? / Il pleut du feu.'),
        ('frappe', 'Ton temps d’écran explose ? / Il pleut du feu.'),
],
    8: [('carte', 'Ta cité survivra-t-elle / à tes soirées ?'),
        ('carte', 'Relève ta cité. / Et cette fois, tiens bon.')],
}
NOUVELLES = {5, 7, 8}
UNE_TAILLE = min(taille(t) for _, t in SERIE)   # la même taille partout, comme dans le store en ligne
# La bannière : une phrase par ligne (demande de Steven), donc deux lignes, zone de texte élargie et voile prolongé.
BANNIERE = ['Le focus bâtit ta cité.', 'Le scroll la détruit.']


def banniere():
    page = (FINAL / 'html/fr/feature-graphic.html').read_text(encoding='utf-8')
    page = re.sub(r'<p>.*?</p>', '<p>' + '<br>'.join(BANNIERE) + '</p>', page)
    page = page.replace('width:370px', 'width:480px').replace('font-size:46px;line-height:1.16', 'font-size:50px;line-height:1.18')
    page = page.replace('rgba(250,242,228,.93) 0,rgba(250,242,228,.82) 330px,rgba(250,242,228,.4) 470px,rgba(250,242,228,0) 600px',
                        'rgba(250,242,228,.94) 0,rgba(250,242,228,.86) 420px,rgba(250,242,228,.45) 540px,rgba(250,242,228,0) 660px')
    return absolu(page)


def jpg(src, dest, w):
    im = Image.open(src).convert('RGB')
    im.resize((w, round(im.height * w / im.width)), Image.LANCZOS).save(dest, quality=84, optimize=True,
                                                                         progressive=True)


def faire(cle, txt, dos, nom, out):
    page = depuis_gabarit(cle, txt) if cle in GABARITS else rendu(cle, txt)
    page = re.sub(r'font-size:\d+px;line-height:1.07', f'font-size:{UNE_TAILLE}px;line-height:1.07', page)
    hp = dos / f'{nom}.html'
    hp.write_text(page, encoding='utf-8')
    rendre(hp, dos / f'{nom}.png', SHOT)
    jpg(dos / f'{nom}.png', out / 'img' / f'{nom}.jpg', 540)
    return dos / f'{nom}.png'


def main():
    out = ICI / 'compare-chantier'
    (out / 'img').mkdir(parents=True, exist_ok=True)
    dos = ICI / 'series' / 'chantier-v2'
    dos.mkdir(parents=True, exist_ok=True)
    e = html.escape
    pngs = [faire(c, t, dos, f'shot-{k}', out) for k, (c, t) in enumerate(SERIE, 1)]
    hp = dos / 'feature.html'
    hp.write_text(banniere(), encoding='utf-8')
    rendre(hp, dos / 'feature.png', FEATURE)
    jpg(dos / 'feature.png', out / 'img' / 'banniere.jpg', 1024)
    planche(pngs, ICI / 'verif' / 'chantier-v2.jpg')
    figs = ''.join(
        f'<figure{" class=neuf" if k in NOUVELLES else ""}><img src="img/shot-{k}.jpg" alt="{e(t.replace(" / ", " "))}" loading="lazy">'
        f'<figcaption>{k}. {e(NOMS[c])}{" · nouvelle" if k in NOUVELLES else ""}</figcaption></figure>'
        for k, (c, t) in enumerate(SERIE, 1))
    alts = ''
    for k, opts in AUTRES.items():
        cells = ''.join(
            f'<figure><img src="img/alt-{k}-{i}.jpg" alt="{e(t.replace(" / ", " "))}" loading="lazy">'
            f'<figcaption>{e(t.replace(" / ", " "))}</figcaption></figure>'
            for i, (c, t) in enumerate(opts, 1) if faire(c, t, dos, f'alt-{k}-{i}', out))
        alts += (f'<div class="alt"><h3>Capture {k}</h3><div class="row"><figure class="neuf"><img src="img/shot-{k}.jpg" '
                 f'alt="" loading="lazy"><figcaption>Mon choix</figcaption></figure>{cells}</div></div>')
        print('options', k, 'ok')

    page = f'''<!DOCTYPE html><html lang="fr"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>Calamity : légendes du store, ton chantier</title>
<meta name="claude:search" content="La série de légendes « Ton chantier » pour les huit captures d’une fiche d’application de jeu de cité, avec trois captures réécrites et leurs autres options côte à côte. Ressemble à une planche de copywriting pour un magasin d’applications.">
<link rel="preconnect" href="https://fonts.googleapis.com"><link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=Jost:wght@300;400;500&display=swap" rel="stylesheet">
<style>
:root{{color-scheme:light dark;--bg:light-dark(#FAF2E4,#0E1229);--ink:light-dark(#2E2216,#F4EDE2);--dim:light-dark(#6B5A45,#B9AE9C);
--or:light-dark(#A8681E,#F2C46B);--line:light-dark(#E2D3B8,#2A3156)}}
:root[data-theme=light]{{color-scheme:light}}:root[data-theme=dark]{{color-scheme:dark}}
*{{box-sizing:border-box;min-width:0}}
body{{margin:0;background:var(--bg);color:var(--ink);font:16px/1.55 Jost,system-ui,sans-serif;overflow-x:clip}}
main{{max-width:1240px;margin:0 auto;padding:40px 20px 80px}}
h1{{font-weight:300;font-size:clamp(32px,5vw,48px);line-height:1.05;margin:0 0 14px}}
h2{{font-weight:300;font-size:30px;margin:0 0 16px}}h3{{font-weight:400;font-size:18px;margin:0 0 10px;color:var(--or)}}
.intro{{max-width:72ch;margin:0 0 8px;font-size:18px}}
.note{{color:var(--dim);font-size:14px;max-width:80ch;margin:0}}
section{{padding:32px 0;border-bottom:1px solid var(--line)}}
.strip{{display:grid;grid-template-columns:repeat(8,minmax(0,1fr));gap:8px}}
figure{{margin:0}}figure img{{width:100%;display:block;border-radius:10px;border:2px solid transparent}}
figure.neuf img{{border-color:var(--or)}}
figcaption{{font-size:13px;color:var(--dim);margin-top:5px}}
.alt{{margin-bottom:28px}}.row{{display:grid;grid-template-columns:repeat(3,minmax(0,200px));gap:12px}}
@media(max-width:1000px){{.strip{{grid-template-columns:repeat(4,minmax(0,1fr))}}}}
@media(max-width:520px){{.strip{{grid-template-columns:repeat(2,minmax(0,1fr))}}.row{{grid-template-columns:repeat(3,minmax(0,1fr))}}}}
</style></head><body><main>
<h1>Ton chantier, avec tes retours</h1>
<p class="intro">Gardées telles quelles : 1, 2, 3, 4 et 6. Réécrites : la 5 (embellir, donner envie de découvrir), la 7 (explicite pour quelqu’un qui ne connaît pas l’appli) et la 8 (le défi de garder ta cité en vie). Les nouvelles sont cerclées d’or.</p>
<p class="note">L’image de la 5 est provisoire, on la refait après. Chaque phrase est vérifiée dans les règles : un embellissement arrive tous les quelques étages, de l’étage 3 à l’étage 100.</p>
<section><h2>La série</h2><div class="strip">{figs}</div></section>
<section><h2>La bannière</h2><img src="img/banniere.jpg" alt="Bannière" style="width:100%;max-width:620px;display:block;border-radius:10px"><p class="note" style="margin-top:8px">Une phrase par ligne.</p></section>
<section><h2>Les autres options</h2>{alts}</section>
</main></body></html>'''
    (out / 'index.html').write_text(page, encoding='utf-8')


if __name__ == '__main__':
    main()
