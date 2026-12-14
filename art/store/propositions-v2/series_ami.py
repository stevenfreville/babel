# La série B (« les règles du jeu ») choisie par Steven le 13 déc. 2026, réécrite « plus tutoyée, comme un
# ami » en trois dosages : complice, pote, doux. Mêmes images que B, même mise en page que le store en ligne.
# Usage : python art/store/propositions-v2/series_ami.py   -> series/ami-<x>/, compare-ami/ (la page)
import html
import pathlib

from PIL import Image

from series import FEATURE, GABARITS, ICI, NOMS, SHOT, banniere, depuis_gabarit, planche, rendre, rendu

IMAGES = ['tour22', 'focus', 'presage', 'chantier', 'frappe', 'carte', 'nuit', 'verrou']
BANNIERE = 'Le focus bâtit / ta cité. Le scroll / la détruit.'

TONS = {
    'complice': ('Complice', 'Un clin d’œil, sans forcer.', [
        'Le focus bâtit ta cité. / Le scroll la détruit.',
        'Tes applis font une pause. / Ta tour, non.',
        'Tu frôles ta limite ? / La calamité se réveille.',
        'Plus ta tour monte, / plus ta cité s’embellit.',
        'Tu dépasses ta limite ? / Ça va chauffer.',
        'Ce que le scroll casse, / ton focus le répare.',
        'Appli fermée, / ta cité bosse pour toi.',
        'Tu prends ton téléphone ? / Ta cité t’attend.',
    ]),
    'pote': ('Pote', 'Familier, comme entre amis.', [
        'Le focus bâtit ta cité. / Le scroll la détruit.',
        'Tes applis font la sieste. / Ta tour, elle, bosse.',
        'Tu scrolles un peu trop ? / Le ciel se couvre.',
        'Plus ta tour grimpe, / plus ta cité en jette.',
        'Limite dépassée ? / Ça va chauffer.',
        'Tu as craqué hier soir ? / Pas grave, tu répares.',
        'Même quand tu dors, / ta cité bosse.',
        'Tu attrapes ton tel ? / Ta cité est là.',
    ]),
    'doux': ('Doux', 'Bienveillant, rassurant.', [
        'Le focus bâtit ta cité. / Le scroll la détruit.',
        'Tes applis attendent, / ta tour avance.',
        'Ta limite approche ? / La calamité aussi.',
        'Étage après étage, / ta cité s’embellit.',
        'Au-delà de ta limite, / la calamité frappe.',
        'Une soirée de trop ? / Tu répares, c’est tout.',
        'Appli fermée, / ta cité travaille pour toi.',
        'Avant tes applis, / un coup d’œil à ta cité.',
    ]),
}


def jpg(src, dest, w):
    im = Image.open(src).convert('RGB')
    im.resize((w, round(im.height * w / im.width)), Image.LANCZOS).save(dest, quality=84, optimize=True,
                                                                         progressive=True)


def main():
    out = ICI / 'compare-ami'
    (out / 'img').mkdir(parents=True, exist_ok=True)
    e = html.escape
    blocs = ''
    for t, (nom, sous, lignes) in TONS.items():
        dos = ICI / 'series' / f'ami-{t}'
        dos.mkdir(parents=True, exist_ok=True)
        pngs = []
        for k, (cle, txt) in enumerate(zip(IMAGES, lignes), 1):
            page = depuis_gabarit(cle, txt) if cle in GABARITS else rendu(cle, txt)
            hp = dos / f'shot-{k}.html'
            hp.write_text(page, encoding='utf-8')
            rendre(hp, dos / f'shot-{k}.png', SHOT)
            pngs.append(dos / f'shot-{k}.png')
            jpg(dos / f'shot-{k}.png', out / 'img' / f'{t}-{k}.jpg', 540)
        planche(pngs, ICI / 'verif' / f'ami-{t}.jpg')
        figs = ''.join(f'<figure><img src="img/{t}-{k}.jpg" alt="{e(l.replace(" / ", " "))}" loading="lazy">'
                       f'<figcaption>{k}. {e(NOMS[c])}</figcaption></figure>'
                       for k, (c, l) in enumerate(zip(IMAGES, lignes), 1))
        blocs += (f'<section id="ton-{t}"><header><h2>{e(nom)}</h2><p>{e(sous)}</p></header>'
                  f'<div class="strip">{figs}</div></section>')
        print(t, 'ok')
    hp = ICI / 'series' / 'ami-banniere.html'
    hp.write_text(banniere(BANNIERE), encoding='utf-8')
    rendre(hp, ICI / 'series' / 'ami-banniere.png', FEATURE)
    jpg(ICI / 'series' / 'ami-banniere.png', out / 'img' / 'banniere.jpg', 1024)

    page = f'''<!DOCTYPE html><html lang="fr"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>Calamity : légendes du store, B en ton d’ami</title>
<meta name="claude:search" content="Une série de légendes en français pour les huit captures d’une fiche d’application mobile, réécrite sur un ton d’ami en trois dosages (complice, pote, doux), posée sur les vraies captures. On compare le ton d’une ligne à l’autre. Ressemble à une planche de propositions de copywriting.">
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
.strip{{display:grid;grid-template-columns:repeat(8,minmax(0,1fr));gap:8px}}
figure{{margin:0}}figure img{{width:100%;display:block;border-radius:10px}}
figcaption{{font-size:13px;color:var(--dim);margin-top:5px}}
.ban{{padding-top:32px}}.ban img{{width:100%;max-width:620px;display:block;border-radius:10px}}.ban p{{font-size:14px;margin:8px 0 0;color:var(--dim)}}
@media(max-width:1000px){{.strip{{grid-template-columns:repeat(4,minmax(0,1fr))}}}}
@media(max-width:520px){{.strip{{grid-template-columns:repeat(2,minmax(0,1fr))}}}}
</style></head><body><main>
<h1>La série B, sur un ton d’ami</h1>
<p class="intro">Les mêmes règles du jeu, dites à toi comme le ferait un ami. Trois dosages : <b>complice</b>, <b>pote</b>, <b>doux</b>. La première capture garde ta phrase validée.</p>
<p class="note">Mêmes images et même mise en page que le store en ligne. Chaque phrase est vérifiée dans les règles du jeu.</p>
<nav><a href="#ton-complice">Complice</a><a href="#ton-pote">Pote</a><a href="#ton-doux">Doux</a></nav>
{blocs}
<div class="ban"><img src="img/banniere.jpg" alt="Bannière"><p>La bannière, commune aux trois : Le focus bâtit ta cité. Le scroll la détruit.</p></div>
</main></body></html>'''
    (out / 'index.html').write_text(page, encoding='utf-8')


if __name__ == '__main__':
    main()
