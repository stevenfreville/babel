# La série B en ton d'ami, rendue plus imagée à la demande de Steven (13 déc. 2026) : « tu construis une
# ville, un empire, ta population va travailler quand tu ne touches pas ton téléphone ». Trois images
# directrices : ton peuple, ton empire, ton chantier. Même mise en page que le store en ligne.
# Usage : python art/store/propositions-v2/series_imagee.py   -> series/img-<x>/, compare-imagee/ (la page)
import html
import pathlib

from PIL import Image

from series import FEATURE, GABARITS, ICI, NOMS, SHOT, banniere, depuis_gabarit, planche, rendre, rendu

SERIES = {
    'peuple': ('Ton peuple', 'Tes habitants se mettent au travail quand tu lâches ton téléphone.',
               'Téléphone posé, / ton peuple bâtit.', [
        ('tour22', 'Téléphone posé, / ton peuple bâtit.'),
        ('chantier', 'Pendant ton focus, / tes maçons s’activent.'),
        ('focus', 'Tes applis se taisent, / ton chantier résonne.'),
        ('tour11', 'Chaque maison bâtie / accueille une famille.'),
        ('nuit', 'Même quand tu dors, / tes ateliers tournent.'),
        ('presage', 'Trop de scroll ? / L’orage gronde.'),
        ('frappe', 'Passé ta limite, / il pleut du feu.'),
        ('carte', 'Un focus, et ton peuple / rebâtit tout.'),
    ]),
    'empire': ('Ton empire', 'Du petit village à l’empire, une ville qui grandit sous tes yeux.',
               'Ton empire / se bâtit / téléphone posé.', [
        ('tour22', 'Bâtis ton empire / téléphone posé.'),
        ('tour03', 'Au début, / un petit village.'),
        ('tour11', 'Puis un bourg, / puis une ville.'),
        ('tour100', 'Puis un empire / aux coupoles d’or.'),
        ('chantier', 'Brique après brique, / ta tour touche le ciel.'),
        ('presage', 'Trop de scroll ? / Le ciel s’assombrit.'),
        ('frappe', 'Passé ta limite, / ton empire tremble.'),
        ('carte', 'Les empires tombent. / Le tien se relève.'),
    ]),
    'chantier': ('Ton chantier', 'Les briques, le marbre, les ateliers : on sent la ville se construire.',
                 'Le focus bâtit / ta cité. Le scroll / la détruit.', [
        ('tour22', 'Le focus bâtit ta cité. / Le scroll la détruit.'),
        ('focus', 'Pendant ton focus, / les briques s’empilent.'),
        ('chantier', 'Étage après étage, / ta tour monte au ciel.'),
        ('nuit', 'Scierie, briqueterie : / ça tourne même la nuit.'),
        ('tour100', 'Rues pavées, fontaine, / coupoles dorées.'),
        ('presage', 'Trop de scroll, / et le ciel se charge.'),
        ('frappe', 'Passé ta limite, / il pleut du feu.'),
        ('carte', 'Pas grave : un focus, / et on rebâtit.'),
    ]),
}


def jpg(src, dest, w):
    im = Image.open(src).convert('RGB')
    im.resize((w, round(im.height * w / im.width)), Image.LANCZOS).save(dest, quality=84, optimize=True,
                                                                         progressive=True)


def main():
    out = ICI / 'compare-imagee'
    (out / 'img').mkdir(parents=True, exist_ok=True)
    e = html.escape
    blocs = ''
    for t, (nom, sous, ban, shots) in SERIES.items():
        dos = ICI / 'series' / f'img-{t}'
        dos.mkdir(parents=True, exist_ok=True)
        pngs = []
        for k, (cle, txt) in enumerate(shots, 1):
            page = depuis_gabarit(cle, txt) if cle in GABARITS else rendu(cle, txt)
            hp = dos / f'shot-{k}.html'
            hp.write_text(page, encoding='utf-8')
            rendre(hp, dos / f'shot-{k}.png', SHOT)
            pngs.append(dos / f'shot-{k}.png')
            jpg(dos / f'shot-{k}.png', out / 'img' / f'{t}-{k}.jpg', 540)
        hp = dos / 'feature.html'
        hp.write_text(banniere(ban), encoding='utf-8')
        rendre(hp, dos / 'feature.png', FEATURE)
        jpg(dos / 'feature.png', out / 'img' / f'{t}-banniere.jpg', 1024)
        planche(pngs, ICI / 'verif' / f'img-{t}.jpg')
        figs = ''.join(f'<figure><img src="img/{t}-{k}.jpg" alt="{e(x.replace(" / ", " "))}" loading="lazy">'
                       f'<figcaption>{k}. {e(NOMS[c])}</figcaption></figure>'
                       for k, (c, x) in enumerate(shots, 1))
        blocs += (f'<section id="serie-{t}"><header><h2>{e(nom)}</h2><p>{e(sous)}</p></header>'
                  f'<div class="strip">{figs}</div><div class="ban"><img src="img/{t}-banniere.jpg" '
                  f'alt="Bannière {e(nom)}" loading="lazy"><p>Bannière : {e(ban.replace(" / ", " "))}</p></div></section>')
        print(t, 'ok')

    page = f'''<!DOCTYPE html><html lang="fr"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>Calamity : légendes du store, version imagée</title>
<meta name="claude:search" content="Trois séries de légendes imagées en français pour les huit captures d’une fiche d’application de jeu de cité : le peuple qui travaille, l’empire qui grandit, le chantier qui monte. Posées sur les vraies captures avec leur bannière. Ressemble à une planche de propositions de copywriting.">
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
.intro{{max-width:72ch;margin:0 0 8px;font-size:18px}}.intro b{{color:var(--or);font-weight:500}}
.note{{color:var(--dim);font-size:14px;max-width:80ch;margin:0}}
nav{{display:flex;gap:20px;border-top:1px solid var(--line);border-bottom:1px solid var(--line);padding:12px 0;margin:24px 0 0}}
nav a{{color:var(--or);text-decoration:none}}
section{{padding:36px 0;border-bottom:1px solid var(--line)}}
header{{display:flex;gap:14px;align-items:baseline;margin-bottom:16px;flex-wrap:wrap}}
header p{{margin:0;color:var(--dim)}}
h2{{font-weight:300;font-size:32px;line-height:1.1;margin:0;color:var(--or)}}
.strip{{display:grid;grid-template-columns:repeat(8,minmax(0,1fr));gap:8px;margin-bottom:18px}}
figure{{margin:0}}figure img{{width:100%;display:block;border-radius:10px}}
figcaption{{font-size:13px;color:var(--dim);margin-top:5px}}
.ban img{{width:100%;max-width:620px;display:block;border-radius:10px}}.ban p{{font-size:14px;margin:8px 0 0}}
@media(max-width:1000px){{.strip{{grid-template-columns:repeat(4,minmax(0,1fr))}}}}
@media(max-width:520px){{.strip{{grid-template-columns:repeat(2,minmax(0,1fr))}}}}
</style></head><body><main>
<h1>Ta ville, ton peuple, ton empire</h1>
<p class="intro">La série B, toujours sur un ton d’ami, mais plus imagée : ta ville se construit et ton peuple travaille quand tu lâches ton téléphone. Trois images directrices : <b>ton peuple</b>, <b>ton empire</b>, <b>ton chantier</b>.</p>
<p class="note">Même mise en page que le store en ligne. Chaque phrase est vérifiée dans les règles : les chantiers n’avancent que pendant un focus, les ateliers produisent tout le temps, une maison loge des habitants, les paliers vont du village à l’empire. L’image de l’étage 100 est un rendu agrandi (maquette).</p>
<nav><a href="#serie-peuple">Ton peuple</a><a href="#serie-empire">Ton empire</a><a href="#serie-chantier">Ton chantier</a></nav>
{blocs}
</main></body></html>'''
    (out / 'index.html').write_text(page, encoding='utf-8')


if __name__ == '__main__':
    main()
