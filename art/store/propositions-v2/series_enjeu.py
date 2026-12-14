# L'arc de la menace (captures 6, 7, 8) réécrit avec docs/marketing/prompt-enjeu-fr.md (13 déc. 2026) : trois
# angles qui donnent un enjeu. Les captures 1 à 5 de « Ton chantier » ne bougent pas. Une seule taille de
# légende pour tout, pour comparer à armes égales.
# Usage : python art/store/propositions-v2/series_enjeu.py   -> series/enjeu-<x>/, compare-enjeu/
import html
import re

from PIL import Image

from series import GABARITS, ICI, NOMS, SHOT, depuis_gabarit, planche, rendre, rendu, taille
from series_chantier import SERIE

DEBUT = SERIE[:5]
ANGLES = {
    'duel': ('Le duel', 'Ta cité joue contre ton téléphone, et tu veux ta revanche. (choix de l’agent)', [
        ('presage', 'Ce soir, c’est ta cité / contre ton téléphone.'),
        ('frappe', 'Si le scroll gagne, / ta tour perd un étage.'),
        ('carte', 'Hier, le scroll a gagné. / Ce soir, la revanche.'),
    ]),
    'perte': ('Ce que ça coûte', 'Une soirée défait ce que tu as mis des heures à bâtir.', [
        ('presage', 'Trop de scroll, / et le ciel se charge.'),
        ('frappe', 'Un soir de scroll ruine / des heures de chantier.'),
        ('carte', 'Un étage de perdu. / Pas un de plus ce soir.'),
    ]),
    'tenir': ('Tenir bon', 'Chaque minute de scroll rapproche la menace, et toi seul peux l’arrêter.', [
        ('presage', 'Chaque minute de scroll / rapproche la calamité.'),
        ('frappe', 'Tant que tu scrolles, / ta cité brûle.'),
        ('carte', 'Ce soir, la calamité / ne passera pas.'),
    ]),
}
TAILLE = min(taille(t) for _, t in DEBUT + [x for a in ANGLES.values() for x in a[2]])


def jpg(src, dest, w):
    im = Image.open(src).convert('RGB')
    im.resize((w, round(im.height * w / im.width)), Image.LANCZOS).save(dest, quality=84, optimize=True,
                                                                         progressive=True)


def faire(cle, txt, dos, nom, out):
    page = depuis_gabarit(cle, txt) if cle in GABARITS else rendu(cle, txt)
    page = re.sub(r'font-size:\d+px;line-height:1.07', f'font-size:{TAILLE}px;line-height:1.07', page)
    hp = dos / f'{nom}.html'
    hp.write_text(page, encoding='utf-8')
    rendre(hp, dos / f'{nom}.png', SHOT)
    jpg(dos / f'{nom}.png', out / 'img' / f'{nom}.jpg', 540)
    return dos / f'{nom}.png'


def main():
    out = ICI / 'compare-enjeu'
    (out / 'img').mkdir(parents=True, exist_ok=True)
    e = html.escape
    dos = ICI / 'series' / 'enjeu'
    dos.mkdir(parents=True, exist_ok=True)
    debut = [faire(c, t, dos, f'debut-{k}', out) for k, (c, t) in enumerate(DEBUT, 1)]
    blocs = ''
    for a, (nom, emo, fin) in ANGLES.items():
        pngs = debut + [faire(c, t, dos, f'{a}-{k}', out) for k, (c, t) in enumerate(fin, 6)]
        planche(pngs, ICI / 'verif' / f'enjeu-{a}.jpg')
        noms = [f'debut-{k}' for k in range(1, 6)] + [f'{a}-{k}' for k in range(6, 9)]
        legs = DEBUT + fin
        figs = ''.join(
            f'<figure{" class=neuf" if k > 5 else ""}><img src="img/{n}.jpg" alt="{e(t.replace(" / ", " "))}" loading="lazy">'
            f'<figcaption>{k}. {e(NOMS[c])}</figcaption></figure>'
            for k, (n, (c, t)) in enumerate(zip(noms, legs), 1))
        blocs += (f'<section id="angle-{a}"><header><h2>{e(nom)}</h2><p>{e(emo)}</p></header>'
                  f'<div class="strip">{figs}</div></section>')
        print(a, 'ok')
    page = f'''<!DOCTYPE html><html lang="fr"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>Calamity : légendes du store, l’enjeu</title>
<meta name="claude:search" content="Trois façons d’écrire la fin d’un carrousel de captures pour une application de jeu de cité : le présage, la frappe et le lendemain, avec un vrai enjeu pour le joueur. Posées sur les vraies captures. Ressemble à une planche de propositions de copywriting.">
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
.intro{{max-width:72ch;margin:0 0 8px;font-size:18px}}
.note{{color:var(--dim);font-size:14px;max-width:80ch;margin:0}}
nav{{display:flex;gap:20px;border-top:1px solid var(--line);border-bottom:1px solid var(--line);padding:12px 0;margin:24px 0 0}}
nav a{{color:var(--or);text-decoration:none}}
section{{padding:36px 0;border-bottom:1px solid var(--line)}}
header{{display:flex;gap:14px;align-items:baseline;margin-bottom:16px;flex-wrap:wrap}}
header p{{margin:0;color:var(--dim)}}
h2{{font-weight:300;font-size:32px;line-height:1.1;margin:0;color:var(--or)}}
.strip{{display:grid;grid-template-columns:repeat(8,minmax(0,1fr));gap:8px}}
figure{{margin:0}}figure img{{width:100%;display:block;border-radius:10px;border:2px solid transparent}}
figure.neuf img{{border-color:var(--or)}}
figcaption{{font-size:13px;color:var(--dim);margin-top:5px}}
@media(max-width:1000px){{.strip{{grid-template-columns:repeat(4,minmax(0,1fr))}}}}
@media(max-width:520px){{.strip{{grid-template-columns:repeat(2,minmax(0,1fr))}}}}
</style></head><body><main>
<h1>La fin du carrousel, avec un vrai enjeu</h1>
<p class="intro">Les captures 1 à 5 de « Ton chantier » ne bougent pas. Les trois dernières (le présage, la frappe, le lendemain) sont réécrites selon trois angles : ce que tu risques de perdre ce soir, et le défi de garder ta cité debout. Les nouvelles sont cerclées d’or.</p>
<p class="note">Écrites par un agent dans un rôle de marketeur, avec le prompt « l’enjeu ». Chaque phrase est vérifiée dans les règles : dès la troisième frappe, la foudre emporte le dernier étage de la tour ; chaque minute sur les applis rapproche la calamité.</p>
<nav><a href="#angle-duel">Le duel</a><a href="#angle-perte">Ce que ça coûte</a><a href="#angle-tenir">Tenir bon</a></nav>
{blocs}
</main></body></html>'''
    (out / 'index.html').write_text(page, encoding='utf-8')
    print('taille', TAILLE)


if __name__ == '__main__':
    main()
