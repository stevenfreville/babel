# La page qui montre les trois séries de légendes (series.py d'abord) : compare-series/index.html + img/.
import html
import pathlib

from PIL import Image

from series import SERIES, NOMS

ICI = pathlib.Path(__file__).parent
OUT = ICI / 'compare-series'
IMG = OUT / 'img'
IMG.mkdir(parents=True, exist_ok=True)
e = html.escape


def jpg(src, nom, w):
    im = Image.open(src).convert('RGB')
    im = im.resize((w, round(im.height * w / im.width)), Image.LANCZOS)
    im.save(IMG / nom, quality=84, optimize=True, progressive=True)
    return f'img/{nom}'


PUBLIC = {
    'a': 'Pour qui a déjà tout essayé et à qui il manque une raison au moment où la main attrape le téléphone.',
    'b': 'Pour qui veut un vrai enjeu et des règles claires, qu’il se fixe lui-même.',
    'c': 'Pour le méfiant, lassé des promesses : le prix exact d’un écart, et un but lointain.',
}
blocs = ''
for s, (angle, ban, shots) in SERIES.items():
    figs = ''.join(
        f'<figure><img src="{jpg(ICI / "series" / s / f"shot-{k}.png", f"{s}-{k}.jpg", 540)}" '
        f'alt="{e(t.replace(" / ", " "))}" loading="lazy"><figcaption>{k}. {e(NOMS[c])}</figcaption></figure>'
        for k, (c, t) in enumerate(shots, 1))
    b = jpg(ICI / 'series' / s / 'feature.png', f'{s}-banniere.jpg', 1024)
    blocs += f'''<section id="serie-{s}"><header><span class="lettre">{s.upper()}</span><div><h2>{e(angle)}</h2>
<p>{e(PUBLIC[s])}</p></div></header><div class="strip">{figs}</div>
<div class="ban"><img src="{b}" alt="Bannière {s.upper()}" loading="lazy"><p>Bannière : {e(ban.replace(" / ", " "))}</p></div></section>'''

page = f'''<!DOCTYPE html><html lang="fr"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>Calamity : légendes du store, trois séries</title>
<meta name="claude:search" content="Trois séries de légendes en français posées sur les huit captures d’une fiche d’application mobile, avec leur bannière. On compare les mots d’une série à l’autre, la mise en page restant la même. Ressemble à une planche de propositions de copywriting pour un magasin d’applications.">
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
section{{padding:40px 0;border-bottom:1px solid var(--line)}}
header{{display:flex;gap:18px;align-items:center;margin-bottom:18px}}
header p{{margin:2px 0 0;color:var(--dim)}}
h2{{font-weight:300;font-size:32px;line-height:1.1;margin:0}}
.lettre{{width:52px;height:52px;border-radius:50%;border:1.5px solid var(--or);color:var(--or);display:grid;place-items:center;font-size:26px;font-weight:300;flex:none}}
.strip{{display:grid;grid-template-columns:repeat(8,minmax(0,1fr));gap:8px;margin-bottom:18px}}
figure{{margin:0}}figure img{{width:100%;display:block;border-radius:10px}}
figcaption{{font-size:13px;color:var(--dim);margin-top:5px}}
.ban img{{width:100%;max-width:620px;display:block;border-radius:10px}}.ban p{{font-size:14px;margin:8px 0 0}}
@media(max-width:1000px){{.strip{{grid-template-columns:repeat(4,minmax(0,1fr))}}}}
@media(max-width:520px){{.strip{{grid-template-columns:repeat(2,minmax(0,1fr))}}}}
</style></head><body><main>
<h1>Trois séries de légendes, sur les vraies captures</h1>
<p class="intro">Même mise en page que le store en ligne : seuls les mots changent. <b>A</b> mise sur le paradoxe (un jeu qui se joue téléphone posé), <b>B</b> sur les règles du jeu en miroir, <b>C</b> sur les chiffres réels.</p>
<p class="note">Écrites en français avec le prompt de copywriting, faits revérifiés dans les règles du jeu. Maquettes : l’image de l’étage 100 (C, 7) est un rendu agrandi, et les écrans de focus et de carte du matin ont été pris le matin.</p>
<nav><a href="#serie-a">A · le paradoxe</a><a href="#serie-b">B · les règles</a><a href="#serie-c">C · les chiffres</a></nav>
{blocs}
</main></body></html>'''
(OUT / 'index.html').write_text(page, encoding='utf-8')
print('ok', len(list(IMG.iterdir())), 'images')
