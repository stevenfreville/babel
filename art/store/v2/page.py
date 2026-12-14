# La page de relecture des nouveaux visuels (store en français et en anglais, bannière, site) :
# python art/store/v2/page.py  ->  art/store/v2/revue/index.html et revue/img/
# Les vues du site viennent de captures de la version locale (dossier SITE_CAP, faites avec vue.mjs).
import html
import os
import pathlib

from PIL import Image

import gen

ICI = pathlib.Path(__file__).parent
OUT = ICI / 'revue'
SITE = ICI.parents[2] / 'site'
SITE_CAP = pathlib.Path(os.environ.get('SITE_CAP', 'C:/Users/Steven-PC/AppData/Local/Temp/claude/s/208393172344/scratchpad/site-cap'))

# Les légendes pas encore choisies par Steven : la mienne d'abord, puis deux autres déjà écrites (docs/marketing/captures-v2.md).
OPTIONS = {
    3: ['Tes applis bloquées, / les briques s’empilent.', 'Pendant le blocage, / ta tour monte.', 'Tu bloques, / ils bâtissent.'],
    5: ['Plus haut, ta cité / révèle ses merveilles.', 'Chaque étage te rapproche / d’une nouvelle merveille.',
        'Plus ta tour monte, / plus ta cité a fière allure.'],
    6: ['Une calamité approche ? / Bloque tes applis 1 h.', 'Trop de scroll, / et le ciel se charge.',
        'Chaque minute de scroll / rapproche la calamité.'],
    7: ['Hier, le scroll a gagné. / Ce soir, la revanche.', 'Un étage de perdu. / Pas un de plus ce soir.',
        'Relève ta cité. / Et cette fois, tiens bon.'],
    8: ['Sur l’écran verrouillé, / ta cité t’attend.', 'Ta cité, sans / ouvrir l’appli.',
        'Chaque soir, un défi : / garder ta cité en vie.'],
}
ORIGINE = {1: 'ta phrase', 2: 'ta phrase', 4: 'ta phrase'}
IMAGE = ['la cité au matin', 'la pluie de feu', 'l’écran du blocage', 'le sommet en chantier', 'la fiche de la tour',
         'l’écran « Une calamité approche »', 'la carte du lendemain', 'l’écran verrouillé et le widget']


def jpg(src, nom, w):
    im = Image.open(src).convert('RGB')
    if im.width > w:
        im = im.resize((w, round(im.height * w / im.width)), Image.LANCZOS)
    im.save(OUT / 'img' / nom, quality=84, optimize=True, progressive=True)
    return f'img/{nom}', im.size


def plat(txt):
    return html.escape(txt.replace(' / ', ' '))


def serie(lang):
    figs = ''
    for n, nom, *_ in gen.SHOTS:
        src, (w, h) = jpg(ICI / lang / f'{nom}.png', f'{lang}-{n}.jpg', 540)
        titre = plat(gen.TITRES[lang][n - 1])
        figs += (f'<figure><img src="{src}" width="{w}" height="{h}" alt="{titre}" loading="lazy">'
                 f'<figcaption>{n}</figcaption></figure>')
    return f'<div class="strip">{figs}</div>'


def banniere(lang):
    src, (w, h) = jpg(ICI / lang / 'feature-graphic-1024x500.png', f'banniere-{lang}.jpg', 1024)
    return f'<img class="ban" src="{src}" width="{w}" height="{h}" alt="Bannière du store" loading="lazy">'


def legendes():
    rows = ''
    for n in range(1, 9):
        fr = plat(gen.TITRES['fr'][n - 1])
        if n in ORIGINE:
            note = f'<span class="toi">{ORIGINE[n]}</span>'
            autres = ''
        else:
            note = '<span class="moi">mon choix</span>'
            autres = ''.join(f'<li>{plat(t)}</li>' for t in OPTIONS[n][1:])
            autres = f'<ul>{autres}</ul>'
        rows += (f'<div class="leg"><div class="num">{n}</div><div><p class="fr">{fr} {note}</p>'
                 f'<p class="en">{plat(gen.TITRES["en"][n - 1])}</p>{autres}'
                 f'<p class="quoi">Image : {IMAGE[n - 1]}</p></div></div>')
    return rows


def site():
    tel = ''
    for k in range(4):
        src, (w, h) = jpg(SITE_CAP / f'm-0{k}.jpg', f'site-m{k}.jpg', 412)
        tel += f'<figure><img src="{src}" width="{w}" height="{h}" alt="Accueil du site sur téléphone, écran {k + 1}" loading="lazy"></figure>'
    ordi = ''
    for k in range(4):
        src, (w, h) = jpg(SITE_CAP / f'd-0{k}.jpg', f'site-d{k}.jpg', 960)
        ordi += f'<figure><img src="{src}" width="{w}" height="{h}" alt="Accueil du site sur ordinateur, écran {k + 1}" loading="lazy"></figure>'
    og, (w, h) = jpg(SITE / 'src/og/home.jpg', 'partage.jpg', 1200)
    return (f'<h3>Sur téléphone</h3><div class="tel">{tel}</div><h3>Sur ordinateur</h3><div class="ordi">{ordi}</div>'
            f'<h3>L’image de partage (liens sur les réseaux)</h3><img class="ban" src="{og}" width="{w}" height="{h}" alt="Image de partage du site" loading="lazy">')


def main():
    (OUT / 'img').mkdir(parents=True, exist_ok=True)
    page = f'''<!DOCTYPE html><html lang="fr"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>Calamity : les nouveaux visuels</title>
<meta name="claude:search" content="Planche de relecture des visuels d’une application de jeu de cité : huit captures de fiche de magasin d’applications en français et en anglais, la bannière, et les écrans d’un site vitrine sur téléphone et sur ordinateur. On y compare les images et on choisit les légendes. Ressemble à une planche contact de marketing.">
<link rel="preconnect" href="https://fonts.googleapis.com"><link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=Jost:wght@300;400;500&display=swap" rel="stylesheet">
<style>
:root{{color-scheme:light dark;--bg:light-dark(#FAF2E4,#0E1229);--ink:light-dark(#2E2216,#F4EDE2);--dim:light-dark(#6B5A45,#B9AE9C);
--or:light-dark(#A8681E,#F2C46B);--line:light-dark(#E2D3B8,#2A3156);--carte:light-dark(#FFF9EE,#151A38)}}
:root[data-theme=light]{{color-scheme:light}}:root[data-theme=dark]{{color-scheme:dark}}
*{{box-sizing:border-box;min-width:0}}
body{{margin:0;background:var(--bg);color:var(--ink);font:17px/1.55 Jost,system-ui,sans-serif;overflow-x:clip}}
main{{max-width:1280px;margin:0 auto;padding:40px 20px 80px}}
h1{{font-weight:300;font-size:clamp(32px,5vw,50px);line-height:1.05;margin:0 0 14px;text-wrap:balance}}
h2{{font-weight:300;font-size:30px;margin:0 0 6px}}h3{{font-weight:400;font-size:18px;margin:26px 0 10px;color:var(--or)}}
.intro{{max-width:70ch;margin:0 0 8px}}.note{{color:var(--dim);font-size:15px;max-width:76ch;margin:0 0 18px}}
section{{padding:34px 0;border-top:1px solid var(--line)}}
img{{max-width:100%;height:auto;display:block}}figure{{margin:0}}
.strip{{display:grid;grid-template-columns:repeat(8,minmax(0,1fr));gap:8px}}
.strip img,.tel img{{border-radius:10px;width:100%}}
figcaption{{font-size:13px;color:var(--dim);margin-top:5px;text-align:center}}
.ban{{border-radius:10px;width:100%;max-width:720px}}
.duo{{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:14px}}
.tel{{display:grid;grid-template-columns:repeat(4,minmax(0,220px));gap:12px}}
.ordi{{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:12px}}.ordi img{{border-radius:8px;width:100%}}
.leg{{display:grid;grid-template-columns:44px minmax(0,1fr);gap:4px 12px;padding:14px 0;border-top:1px solid var(--line)}}
.leg:first-of-type{{border-top:0}}.num{{font-weight:300;font-size:30px;line-height:1;color:var(--or)}}
.leg p{{margin:0}}.fr{{font-size:19px}}.en{{color:var(--dim)}}.quoi{{color:var(--dim);font-size:14px;margin-top:4px}}
.leg ul{{margin:6px 0 0;padding-left:18px;color:var(--dim);font-size:15px}}
.toi,.moi{{font-size:12px;letter-spacing:.06em;text-transform:uppercase;padding:2px 8px;border-radius:99px;margin-left:6px;white-space:nowrap}}
.toi{{background:var(--or);color:var(--bg)}}.moi{{border:1px solid var(--or);color:var(--or)}}
.dire{{background:var(--carte);border:1px solid var(--line);border-radius:14px;padding:6px 20px}}
.dire li{{margin:10px 0}}strong{{font-weight:500}}
@media(max-width:900px){{.strip{{display:flex;overflow-x:auto;scroll-snap-type:x mandatory;gap:10px;padding-bottom:8px}}
.strip figure{{flex:0 0 62%;max-width:300px;scroll-snap-align:start}}.duo,.ordi{{grid-template-columns:minmax(0,1fr)}}
.tel{{display:flex;overflow-x:auto;scroll-snap-type:x mandatory}}.tel figure{{flex:0 0 60%;max-width:260px;scroll-snap-align:start}}}}
</style></head><body><main>
<h1>Tous les visuels, refaits avec les nouveaux modèles</h1>
<p class="intro">La fiche du store en français et en anglais, la bannière, et les images du site. Tout montre la cité d’aujourd’hui : tour à frises de lions, maisons de la nouvelle famille, plan en éventail.</p>
<p class="note">Rien n’est en ligne. Le site est reconstruit sur l’ordinateur seulement, et la fiche Play n’a pas bougé.</p>

<section><h2>Fiche du store, en français</h2>
<p class="note">Huit captures 1080 × 1920. Les écrans de l’appli sont de vraies captures, prises sur l’émulateur avec les mots « blocage ».</p>
{serie('fr')}</section>

<section><h2>Fiche du store, en anglais</h2>
<p class="note">Les mêmes images, l’appli en anglais. Les légendes sont écrites à part, pas traduites.</p>
{serie('en')}</section>

<section><h2>La bannière</h2>
<p class="note">1024 × 500, tes deux phrases.</p>
<div class="duo">{banniere('fr')}{banniere('en')}</div></section>

<section><h2>Les légendes</h2>
<p class="note">Les 1, 2 et 4 sont tes phrases. Pour les cinq autres, j’ai posé mon choix sur l’image ; les deux autres options sont dessous.</p>
{legendes()}</section>

<section><h2>Le site</h2>
<p class="note">Même page, mêmes phrases. Seules les images changent : le village du début, la tour à huit étages, le sommet, la nuit avec la masse au loin, la pluie de feu.</p>
{site()}</section>

<section><h2>À toi de dire</h2>
<div class="dire"><ul>
<li><strong>Les légendes 3, 5, 6, 7 et 8.</strong> Tu gardes mes choix ou tu en prends d’autres.</li>
<li><strong>Le site.</strong> Je le mets en ligne sur calamityapp.com quand tu dis oui.</li>
<li><strong>La fiche Play.</strong> Les 16 captures et les 2 bannières sont prêtes à déposer dans la Play Console, avec ton accord.</li>
<li><strong>Les ateliers.</strong> Les niveaux 2 et 3 (scierie, briqueterie, carrière) sont dans le jeu depuis cet après-midi. Dans une cité de 30 jours jouée normalement, aucun atelier n’a encore monté de niveau : ils n’apparaissent donc sur aucune image. Si tu veux en montrer un, dis-le.</li>
</ul></div></section>
</main></body></html>'''
    (OUT / 'index.html').write_text(page, encoding='utf-8')
    print('page', OUT / 'index.html', len(page), 'caractères ;', len(list((OUT / 'img').iterdir())), 'images')


if __name__ == '__main__':
    main()
