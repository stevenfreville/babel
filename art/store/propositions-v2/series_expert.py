# La route recommandée par l'expert marketing (docs/marketing/avis-expert-store.md, 13 déc. 2026) :
# « Ta cité contre le scroll », posée sur les captures avec les images qui existent. Quatre images sont
# provisoires (1, 2, 4, 6 : à produire ou à reprendre). Une seule taille de légende.
# Usage : python art/store/propositions-v2/series_expert.py   -> series/expert/, compare-expert/
import html
import re

from PIL import Image

import series
from series import FEATURE, FINAL, GABARITS, ICI, SHOT, SITE, absolu, depuis_gabarit, planche, rendre, rendu, taille

series.RENDUS['frappe22'] = (SITE / 'scroll-1080.webp', -200, '10,13,32')

CONFIANCE = 'Sans compte · Sans pub · Ton temps d’écran reste sur ton téléphone'
# clé d'image, légende, rôle, ce qui manque encore à l'image (vide si elle est bonne)
ROUTE = [
    ('tour22', 'Tu bâtis une cité. / Le scroll la détruit.', 'Accrocher',
     'À produire : la calamité, petite, à l’horizon.'),
    ('focus', 'Tes applis bloquées, / les briques s’empilent.', 'Bloquer, c’est jouer',
     'À reprendre le soir (la pastille dit « 7 h 59 »).'),
    ('frappe22', 'Ce soir, c’est ta cité / contre le scroll.', 'L’enjeu', ''),
    ('nuit', 'Élève ta tour / jusqu’au ciel.', 'L’ambition',
     'À produire : une tour de 40 étages dans les nuages.'),
    ('tour100', 'Au 100e étage, / ta cité se pare d’or.', 'Un but lointain', 'Rendu agrandi, à refaire en grand.'),
    ('presage', 'Une calamité approche ? / Bloque tes applis 1 h.', 'La parade',
     'À produire : l’écran avec le bouton « Bloquer 1 h ».'),
    ('carte', 'Hier, le scroll a gagné. / Ce soir, la revanche.', 'La revanche', ''),
    ('verrou', 'Sur l’écran verrouillé, / ta cité t’attend.', 'Rassurer', ''),
]
BANNIERE = ['Tu bâtis une cité.', 'Le scroll la détruit.']
TAILLE = min(taille(t) for _, t, _, _ in ROUTE)


def jpg(src, dest, w):
    im = Image.open(src).convert('RGB')
    im.resize((w, round(im.height * w / im.width)), Image.LANCZOS).save(dest, quality=84, optimize=True,
                                                                         progressive=True)


def capture(cle, txt):
    page = depuis_gabarit(cle, txt) if cle in GABARITS else rendu(cle, txt)
    page = re.sub(r'font-size:\d+px;line-height:1.07', f'font-size:{TAILLE}px;line-height:1.07', page)
    if cle == 'verrou':
        page = page.replace('</body>', '<div style="position:absolute;left:0;right:0;bottom:92px;text-align:center;'
                            f'font-size:30px;font-weight:400;color:#2E2216;letter-spacing:.02em">{CONFIANCE}</div></body>')
    return page


def banniere():
    page = (FINAL / 'html/fr/feature-graphic.html').read_text(encoding='utf-8')
    page = re.sub(r'<p>.*?</p>', '<p>' + '<br>'.join(BANNIERE) + '</p>', page)
    page = page.replace('src="../../src/wide-day.jpg"', f'src="{(SITE / "floor-22-wide-1920.webp").resolve().as_uri()}"')
    page = page.replace('object-fit:cover', 'object-fit:cover;object-position:50% 0')
    page = page.replace('width:370px', 'width:480px').replace('font-size:46px;line-height:1.16', 'font-size:50px;line-height:1.18')
    page = page.replace('rgba(250,242,228,.93) 0,rgba(250,242,228,.82) 330px,rgba(250,242,228,.4) 470px,rgba(250,242,228,0) 600px',
                        'rgba(250,242,228,.95) 0,rgba(250,242,228,.88) 400px,rgba(250,242,228,.45) 520px,rgba(250,242,228,0) 640px')
    return absolu(page)


DIAG = [
    ('La fiche vend une jolie tour et une règle en jargon.', '« Scroll » n’est dans aucune des huit légendes en ligne.'),
    ('Elle devrait vendre une raison de bloquer ses applis ce soir.', 'Une cité à soi, que le scroll peut détruire.'),
    ('La cité fait pauvre.', 'Les captures 1, 3 et 4 montrent la même tour, entourée de quelques cabanes.'),
    ('La meilleure image porte la légende la plus obscure.', 'La pluie de feu dit « ta limite » et « elle » : un inconnu ne comprend pas.'),
    ('« Focus » ne parle pas à celui qui scrolle le soir.', 'Il évoque la concentration et le minuteur de travail.'),
    ('La calamité arrivait trop tard.', 'En 6 dans la dernière série : pour le nouvel angle, elle doit être dans les trois premières.'),
    ('« Tes données restent chez toi » était trop large.', 'Des statistiques anonymes partent par défaut : écrire « Ton temps d’écran reste sur ton téléphone ».'),
]
POSITION = [
    ('La promesse', 'Une raison de bloquer tes applis : une cité qui se bâtit quand elles sont bloquées, et que le scroll peut détruire.'),
    ('L’ennemi', 'Le scroll, jamais la personne. Son visage : la calamité qui marche vers la cité.'),
    ('L’arme', 'Bloquer tes applis 25 min, 1 h ou 2 h, et « Bloquer 1 h » quand la calamité approche.'),
    ('La récompense', 'Des briques, des étages, une cité qui s’embellit. Du temps sans scroll qui se voit enfin.'),
    ('L’enjeu', 'Chaque soir, ce que tu as bâti peut tomber : des ruines, des habitants partis, un étage en moins.'),
]
AUTRES = [
    ('Une soirée, heure par heure', 'Une vraie soirée, l’appli dans un téléphone, l’heure en or. Elle dit le mieux « on connaît tes soirées », mais c’est la moins spectaculaire.',
     ['21 h : Tes applis se bloquent, ton chantier démarre.', '21 h 25 : Applis bloquées 25 min : une maison de plus.',
      '22 h 40 : Trop de scroll, et le ciel se charge.', '22 h 41 : Bloquer tes applis 1 h éloigne la calamité.',
      '23 h 30 : Scierie, briqueterie : ça tourne même la nuit.', '7 h 47 : Au réveil, ta cité est toujours debout.',
      'Un soir de trop : Ta cité a pris cher. Ce soir, tu la relèves.', 'Du village à l’empire, un soir après l’autre.'],
     'Tes soirées bâtissent une cité. Ou la détruisent.'),
    ('La tour', 'Même caméra d’une capture à l’autre, compteur d’étage en or. La fierté d’abord, le scroll comme ce qui reprend des étages.',
     ['Étage 3 : Bloque tes applis : ta tour sort du sable.', 'Étage 11 : Chaque étage se gagne applis bloquées.',
      'Étage 22 sous le feu : Si le scroll gagne, ta tour perd un étage.', 'Étage 100 : Plus ta tour monte, plus ta cité s’embellit.',
      'Dans les nuages : Ta tour n’a pas de dernier étage.', 'Blocage : Pendant ton chantier, tes applis attendent.',
      'Le lendemain : Un étage de perdu. Pas un de plus ce soir.', 'Ta tour se voit dès l’écran verrouillé.'],
     'Élève ta tour. Le scroll la guette.'),
]


def main():
    out = ICI / 'compare-expert'
    (out / 'img').mkdir(parents=True, exist_ok=True)
    dos = ICI / 'series' / 'expert'
    dos.mkdir(parents=True, exist_ok=True)
    e = html.escape
    pngs = []
    for k, (cle, txt, _, _) in enumerate(ROUTE, 1):
        hp = dos / f'shot-{k}.html'
        hp.write_text(capture(cle, txt), encoding='utf-8')
        rendre(hp, dos / f'shot-{k}.png', SHOT)
        jpg(dos / f'shot-{k}.png', out / 'img' / f'shot-{k}.jpg', 540)
        pngs.append(dos / f'shot-{k}.png')
    planche(pngs, ICI / 'verif' / 'expert.jpg')
    hp = dos / 'feature.html'
    hp.write_text(banniere(), encoding='utf-8')
    rendre(hp, dos / 'feature.png', FEATURE)
    jpg(dos / 'feature.png', out / 'img' / 'banniere.jpg', 1024)

    figs = ''.join(
        f'<figure><img src="img/shot-{k}.jpg" alt="{e(t.replace(" / ", " "))}" loading="lazy">'
        f'<figcaption><b>{k}. {e(role)}</b>{f"<span>{e(manque)}</span>" if manque else ""}</figcaption></figure>'
        for k, (_, t, role, manque) in enumerate(ROUTE, 1))
    diag = ''.join(f'<li><b>{e(a)}</b> {e(b)}</li>' for a, b in DIAG)
    pos = ''.join(f'<div><dt>{e(a)}</dt><dd>{e(b)}</dd></div>' for a, b in POSITION)
    autres = ''.join(
        f'<div class="route"><h3>{e(n)}</h3><p>{e(idee)}</p><ol>{"".join(f"<li>{e(x)}</li>" for x in legs)}</ol>'
        f'<p class="b">Bannière : {e(ban)}</p></div>' for n, idee, legs, ban in AUTRES)

    page = f'''<!DOCTYPE html><html lang="fr"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>Calamity : l’avis de l’expert marketing</title>
<meta name="claude:search" content="Avis d’un expert marketing sur la fiche d’une application de jeu de cité liée au temps d’écran : diagnostic, positionnement contre le scroll, et une narration recommandée en huit captures posée sur les vraies images, avec la bannière et deux autres routes. Ressemble à une recommandation d’agence pour un magasin d’applications.">
<link rel="preconnect" href="https://fonts.googleapis.com"><link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=Jost:wght@300;400;500&display=swap" rel="stylesheet">
<style>
:root{{color-scheme:light dark;--bg:light-dark(#FAF2E4,#0E1229);--bg2:light-dark(#F2E6D0,#161B38);--ink:light-dark(#2E2216,#F4EDE2);
--dim:light-dark(#6B5A45,#B9AE9C);--or:light-dark(#A8681E,#F2C46B);--line:light-dark(#E2D3B8,#2A3156)}}
:root[data-theme=light]{{color-scheme:light}}:root[data-theme=dark]{{color-scheme:dark}}
*{{box-sizing:border-box;min-width:0}}
body{{margin:0;background:var(--bg);color:var(--ink);font:16px/1.55 Jost,system-ui,sans-serif;overflow-x:clip}}
main{{max-width:1240px;margin:0 auto;padding:40px 20px 80px}}
h1{{font-weight:300;font-size:clamp(32px,5vw,50px);line-height:1.05;margin:0 0 14px}}
h2{{font-weight:300;font-size:32px;line-height:1.1;margin:0 0 18px}}
h3{{font-weight:400;font-size:20px;margin:0 0 6px;color:var(--or)}}
.intro{{max-width:74ch;margin:0 0 8px;font-size:19px}}.intro b{{color:var(--or);font-weight:500}}
.note{{color:var(--dim);font-size:14px;max-width:80ch;margin:0}}
section{{padding:40px 0;border-bottom:1px solid var(--line)}}
.strip{{display:grid;grid-template-columns:repeat(8,minmax(0,1fr));gap:8px;margin-bottom:22px}}
figure{{margin:0}}figure img{{width:100%;display:block;border-radius:10px}}
figcaption{{font-size:13px;margin-top:6px;line-height:1.35}}figcaption b{{font-weight:500;display:block}}
figcaption span{{color:var(--dim);display:block}}
.ban img{{width:100%;max-width:620px;display:block;border-radius:10px}}
.cols{{display:grid;grid-template-columns:minmax(0,1fr) minmax(0,1fr);gap:40px}}
ul{{margin:0;padding-left:18px}}li{{margin:8px 0}}li b{{font-weight:500}}
dl{{margin:0}}dl div{{padding:10px 0;border-top:1px solid var(--line)}}dt{{color:var(--or);font-size:14px}}dd{{margin:2px 0 0}}
.focus{{background:var(--bg2);border-radius:18px;padding:20px 24px;margin-top:24px;max-width:80ch}}
.focus p{{margin:6px 0}}
.route{{padding:4px 0}}.route p{{margin:0 0 8px;color:var(--dim)}}.route .b{{color:var(--ink);margin-top:8px}}
ol{{margin:0;padding-left:22px}}
@media(max-width:1000px){{.strip{{grid-template-columns:repeat(4,minmax(0,1fr))}}.cols{{grid-template-columns:minmax(0,1fr)}}}}
@media(max-width:520px){{.strip{{grid-template-columns:repeat(2,minmax(0,1fr))}}}}
</style></head><body><main>
<h1>Ta cité contre le scroll</h1>
<p class="intro">L’avis de l’expert marketing : la fiche vend aujourd’hui une jolie tour et le mot « focus ». Elle devrait vendre <b>une raison de bloquer tes applis ce soir</b> : une cité à toi, que le scroll peut détruire.</p>
<p class="note">Sa route recommandée, posée sur les captures avec les images qui existent. Sous chaque capture, son rôle dans l’histoire et ce qui manque encore à l’image.</p>
<section><div class="strip">{figs}</div>
<div class="ban"><img src="img/banniere.jpg" alt="Bannière"><p class="note" style="margin-top:8px">La bannière, une phrase par ligne. La même accroche que la capture 1.</p></div></section>
<section><div class="cols"><div><h2>Son diagnostic</h2><ul>{diag}</ul></div>
<div><h2>Le positionnement</h2><dl>{pos}</dl></div></div>
<div class="focus"><h3>Sur le mot « focus »</h3>
<p>À sortir du marketing tout de suite : il décrit mal le geste, on ne se concentre pas, on bloque ses applis.</p>
<p>À sortir de l’appli aussi, sinon la fiche promet « bloque tes applis » et le premier écran répond « Le focus bâtit ta cité ». Deux mots déjà dans l’appli le remplacent : « bloquer » sur les boutons et « chantier » pour la séance.</p>
<p>En deux temps : d’abord la dizaine de textes les plus visibles, le reste ensuite.</p></div></section>
<section><h2>Deux autres routes</h2><div class="cols">{autres}</div></section>
<section style="border:0"><h2>Ses trois priorités</h2><ol>
<li>Trancher « focus » et changer la dizaine de textes visibles de l’appli, premier écran compris, avant de refaire les captures 2 et 6 qui montrent ces écrans.</li>
<li>Produire les trois images qui manquent : la cité dorée avec la calamité à l’horizon, l’écran « Une calamité approche » avec « Bloquer 1 h », la tour dans les nuages.</li>
<li>Monter les trois premières captures et la bannière, les juger en vignettes, puis mettre la même accroche partout : bannière, capture 1, premier écran de l’appli.</li>
</ol></section>
</main></body></html>'''
    (out / 'index.html').write_text(page, encoding='utf-8')
    print('ok, taille', TAILLE)


if __name__ == '__main__':
    main()
