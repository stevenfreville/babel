# La page de comparaison des captures v2 (compare/index.html + compare/img/), publiée en artefact.
# Usage : python art/store/propositions-v2/compare.py   (après gen.py)
import html
import pathlib

from PIL import Image

ICI = pathlib.Path(__file__).parent
RACINE = ICI.parents[2]
OUT = ICI / 'compare'
IMG = OUT / 'img'
IMG.mkdir(parents=True, exist_ok=True)


def jpg(src, nom, w):
    im = Image.open(src).convert('RGB')
    im = im.resize((w, round(im.height * w / im.width)), Image.LANCZOS)
    im.save(IMG / nom, quality=84, optimize=True, progressive=True)
    return f'img/{nom}'


ACTUEL = sorted((RACINE / 'art/store/final/fr').glob('phone-0*.png'))
ACTUEL_TXT = ['Pose ton téléphone. Bâtis.', 'Le focus bâtit ta cité.', 'Une calamité approche.',
              'Passé ta limite, elle frappe.', 'Tu répares, et tu repars.', 'Choisis quoi bâtir, et où.',
              'Du village à l’empire.', 'Ta cité, sans ouvrir l’appli.']

DIRS = [
    ('a', 'A', 'Ta tour, tes soirées', 'La fierté',
     'Plein cadre crème, toujours la même caméra : en faisant défiler les captures, on voit la tour grandir. '
     'Un compteur d’étage en or. La calamité arrive en 4, comme ce qu’on protège.',
     [('Pose ton téléphone.', 'Put your phone down.'), ('Ta tour monte.', 'Your tower goes up.'),
      ('Chaque étage, du temps repris.', 'Every floor is time you took back.'),
      ('Garde-la debout.', 'Keep it standing.'), ('Elle n’a pas de sommet.', 'It has no top.')],
     ('Pose ton téléphone. Ta tour monte.', 'Put your phone down. Your tower goes up.'),
     'Ceux qui veulent une récompense (Thomas).',
     'La récompense d’abord. Le carrousel lui-même raconte le progrès.',
     'Aucune image ne montre l’appli, et la 1 (la plus petite cité) impressionne moins que la tour actuelle.'),
    ('b', 'B', 'Ta soirée te revient', 'Le temps rendu',
     'Une soirée heure par heure : l’heure en or au-dessus de la phrase, l’appli dans un téléphone, '
     'crème le jour, nuit à 23 h 30.',
     [('21 h · Tu poses ton téléphone.', '9 PM. You put your phone down.'),
      ('21 h 40 · Tes applis attendent. Ta tour monte.', 'Your apps wait. Your tower climbs.'),
      ('23 h 30 · Tu dors. Ta cité produit.', 'You sleep. Your city earns.'),
      ('7 h 47 · Au réveil, ta cité avant ton fil.', 'Wake up to your city, not your feed.'),
      ('Un soir de trop · Ça arrive. Tu répares.', 'It happens. You repair.')],
     ('Ta soirée te revient.', 'Get your evenings back.'),
     'Ceux qui scrollent le soir et au lit (Léa, Sophie).',
     'Des moments que tout le monde reconnaît, la vraie appli, le réveil comme bénéfice.',
     'La cité est plus petite dans le cadre, le jeu ressort moins. Les captures 1 et 5 sont du matin '
     '(« jusqu’à 7 h 59 ») : à reprendre le soir sur l’émulateur.'),
    ('c', 'C', 'Ce que tu protèges', 'L’enjeu, sans honte',
     'La nuit, comme un film : un panoramique sur les deux premières captures, la phrase continue de l’une '
     'à l’autre, la légende en bas comme un sous-titre. On ouvre sur l’enjeu, on finit sur le pardon.',
     [('Passé ta limite,', 'Past your limit,'), ('elle frappe.', 'it strikes.'),
      ('Pose ton téléphone, elle s’arrête.', 'Put your phone down. It stops.'),
      ('Une mauvaise soirée ? Demain, tu répares.', 'Bad night? Repair it tomorrow.'),
      ('Elle vaut bien une soirée.', 'It’s worth an evening.')],
     ('Le focus bâtit ta cité. Le scroll la détruit.', 'Focus builds your city. Scrolling destroys it.'),
     'Ceux qui veulent un vrai enjeu, et l’œil qui passe vite.',
     'La plus spectaculaire. Elle répond tout de suite à « et si je rate ? ».',
     'La peur d’abord, et la 1 seule ne dit qu’une demi-phrase. Panoramique agrandi : à refaire en grand.'),
]

BESOINS = [
    ('Une raison qui tient quand la main prend le téléphone',
     'Il sait déjà qu’il scrolle trop. Il lui faut quelque chose de concret à perdre ou à gagner, là, tout de suite : sa cité.'),
    ('Voir qu’il avance',
     'Moins scroller ne laisse aucune trace. La tour rend ce temps visible, étage par étage. On tient plus à ce qu’on a bâti soi-même.'),
    ('Garder la main', 'Ses applis, sa limite, quand il bloque. Personne ne lui impose rien.'),
    ('Pouvoir rater sans tout lâcher',
     'Après un écart, on abandonne tout (« foutu pour foutu »). Une soirée qui se répare et une Menace à zéro à minuit cassent ce réflexe.'),
    ('Être traité en adulte', 'Ni sermon, ni prix surprise : les deux rejets les plus nets du marché.'),
]
ATTRAITS = [('Fierté', 'une chose bâtie de ses mains, qui se voit et se montre'),
            ('Temps rendu', 'la soirée, le sommeil, le matin sans fil d’actualité'),
            ('Soulagement', 'pas de jugement, un écart n’est pas la fin'),
            ('Contrôle', 'ses règles, et la preuve qu’il les tient'),
            ('Un beau moment calme', 'la cité au réveil, sur l’écran verrouillé, au lieu du fil')]
FREINS = [
    ('La 1, la 3 et la 4 se ressemblent.', 'Même tour, même angle : en vignette on croit voir trois fois la même image, '
     'alors que la plupart ne regardent que les deux ou trois premières.'),
    ('Les légendes décrivent le jeu, pas ce qu’on y gagne.', '« Choisis quoi bâtir », « Du village à l’empire » : des fonctions. '
     'Rien sur la soirée, le sommeil, la fierté.'),
    ('La menace passe avant l’envie.', 'Deux des quatre premières sont la calamité : ça accroche, mais ça fait peur à qui craint l’échec.'),
    ('La 5, la 6 et la 7 sont illisibles en vignette.', 'Du texte d’interface minuscule, qui ressemble à n’importe quelle appli.'),
    ('La 8 vend une fonction.', 'Or la cité sur l’écran verrouillé est la première chose vue quand la main prend le téléphone : '
     'le moment de la tentation.'),
    ('Aucune promesse de confiance.', 'Sans compte, sans pub, données sur le téléphone : ce qui distingue Calamity, absent des images.'),
    ('Trois accroches différentes.', 'Bannière, capture 1 et site disent chacun autre chose.'),
]

e = html.escape
actuel_html = ''.join(
    f'<figure><img src="{jpg(p, f"actuel-{k}.jpg", 360)}" alt="{e(t)}" loading="lazy"><figcaption>{k}. {e(t)}</figcaption></figure>'
    for k, (p, t) in enumerate(zip(ACTUEL, ACTUEL_TXT), 1))
actuel_ban = jpg(RACINE / 'art/store/final/fr/feature-graphic-1024x500.png', 'actuel-banniere.jpg', 1024)

dirs_html = ''
for d, L, nom, angle, forme, caps, ban, qui, bien, limite in DIRS:
    shots = ''.join(
        f'<figure><img src="{jpg(ICI / d / f"shot-{k}.png", f"{d}-{k}.jpg", 540)}" alt="{e(fr)}" loading="lazy">'
        f'<figcaption>{e(fr)}<span>{e(en)}</span></figcaption></figure>'
        for k, (fr, en) in enumerate(caps, 1))
    b = jpg(ICI / d / 'feature.png', f'{d}-banniere.jpg', 1024)
    dirs_html += f'''<section class="dir" id="dir-{d}">
<header><span class="lettre">{L}</span><div><h2>{e(nom)}</h2><p class="angle">{e(angle)}</p></div></header>
<p class="forme">{e(forme)}</p>
<div class="strip">{shots}</div>
<div class="ban"><img src="{b}" alt="Bannière {L}" loading="lazy"><p>Bannière · {e(ban[0])}<span>{e(ban[1])}</span></p></div>
<dl><div><dt>Pour qui</dt><dd>{e(qui)}</dd></div><div><dt>Ce qu’elle fait bien</dt><dd>{e(bien)}</dd></div>
<div><dt>Sa limite</dt><dd>{e(limite)}</dd></div></dl>
</section>'''

besoins_html = ''.join(f'<li><b>{e(t)}</b><span>{e(x)}</span></li>' for t, x in BESOINS)
attraits_html = ''.join(f'<li><b>{e(t)}</b> : {e(x)}</li>' for t, x in ATTRAITS)
freins_html = ''.join(f'<li><b>{e(t)}</b> {e(x)}</li>' for t, x in FREINS)

page = f'''<!DOCTYPE html><html lang="fr"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>Calamity : captures du store, v2</title>
<meta name="claude:search" content="Comparaison de captures d’écran pour une fiche d’application mobile : les huit captures actuelles, une analyse côté utilisateur, puis trois directions de captures et de bannières côte à côte, avec légendes en français et en anglais. Ressemble à une planche de propositions d’agence pour un lancement sur un magasin d’applications.">
<link rel="preconnect" href="https://fonts.googleapis.com"><link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=Jost:wght@300;400;500&display=swap" rel="stylesheet">
<style>
:root{{color-scheme:light dark;--bg:light-dark(#FAF2E4,#0E1229);--bg2:light-dark(#F2E6D0,#161B38);--ink:light-dark(#2E2216,#F4EDE2);
--dim:light-dark(#6B5A45,#B9AE9C);--or:light-dark(#A8681E,#F2C46B);--line:light-dark(#E2D3B8,#2A3156)}}
:root[data-theme=light]{{color-scheme:light}}:root[data-theme=dark]{{color-scheme:dark}}
*{{box-sizing:border-box;min-width:0}}
body{{margin:0;background:var(--bg);color:var(--ink);font:16px/1.55 Jost,system-ui,sans-serif;overflow-x:clip}}
main{{max-width:1240px;margin:0 auto;padding:0 20px 80px}}
.hero{{display:grid;grid-template-columns:minmax(0,1.1fr) minmax(0,1fr);gap:40px;align-items:center;padding:48px 0 40px}}
h1{{font-weight:300;font-size:clamp(34px,5vw,52px);line-height:1.05;margin:0 0 18px}}
.verdict{{font-size:19px;line-height:1.5;margin:0 0 10px}}.verdict b{{color:var(--or);font-weight:500}}
.note{{color:var(--dim);font-size:14px;margin:0}}
.trio{{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:10px}}
.trio a{{text-decoration:none;color:inherit}}.trio img{{width:100%;border-radius:12px;display:block}}
.trio span{{display:block;text-align:center;font-size:14px;color:var(--dim);margin-top:6px}}
nav{{display:flex;gap:18px;flex-wrap:wrap;border-top:1px solid var(--line);border-bottom:1px solid var(--line);padding:12px 0;margin-bottom:8px;font-size:15px}}
nav a{{color:var(--or);text-decoration:none}}
h2{{font-weight:300;font-size:34px;line-height:1.1;margin:0}}
.bloc{{padding:44px 0;border-bottom:1px solid var(--line)}}
.bloc>h2{{margin-bottom:20px}}
.cols{{display:grid;grid-template-columns:minmax(0,1.3fr) minmax(0,1fr);gap:40px}}
ol.besoins{{list-style:none;counter-reset:n;padding:0;margin:0}}
ol.besoins li{{counter-increment:n;display:grid;grid-template-columns:44px minmax(0,1fr);padding:12px 0;border-top:1px solid var(--line)}}
ol.besoins li::before{{content:counter(n);grid-row:span 2;color:var(--or);font-size:28px;font-weight:300;line-height:1}}
ol.besoins b{{font-weight:500}}ol.besoins span{{color:var(--dim)}}
.attraits{{background:var(--bg2);border-radius:18px;padding:22px 24px;align-self:start}}
.attraits h3,.freins h3{{font-weight:400;font-size:20px;margin:0 0 10px}}
.attraits ul,.freins ul{{margin:0;padding-left:18px}}.attraits li,.freins li{{margin:8px 0}}
.attraits b,.freins b{{font-weight:500}}
.actuel{{display:grid;grid-template-columns:repeat(8,minmax(0,1fr));gap:8px;margin:0 0 18px}}
figure{{margin:0}}figure img{{width:100%;display:block;border-radius:10px}}
figcaption{{font-size:13px;line-height:1.35;margin-top:6px}}figcaption span{{display:block;color:var(--dim)}}
.ban img{{width:100%;max-width:620px;display:block;border-radius:10px}}
.ban p{{font-size:14px;margin:8px 0 0}}.ban span{{display:block;color:var(--dim)}}
.row2{{display:grid;grid-template-columns:minmax(0,620px) minmax(0,1fr);gap:32px;align-items:start}}
.dir{{padding:48px 0;border-bottom:1px solid var(--line)}}
.dir header{{display:flex;gap:18px;align-items:center;margin-bottom:10px}}
.lettre{{width:56px;height:56px;border-radius:50%;border:1.5px solid var(--or);color:var(--or);display:grid;place-items:center;font-size:28px;font-weight:300;flex:none}}
.angle{{margin:2px 0 0;color:var(--or)}}
.forme{{max-width:70ch;color:var(--dim);margin:0 0 20px}}
.strip{{display:grid;grid-template-columns:repeat(5,minmax(0,1fr));gap:10px;margin-bottom:20px}}
.dir .ban{{margin-bottom:20px}}
dl{{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:24px;margin:0}}
dt{{color:var(--or);font-size:14px}}dd{{margin:4px 0 0}}
.choix{{padding:48px 0}}.choix p{{max-width:72ch;font-size:18px}}.choix b{{color:var(--or);font-weight:500}}
@media(max-width:900px){{.hero,.cols,.row2{{grid-template-columns:minmax(0,1fr)}}.actuel{{grid-template-columns:repeat(4,minmax(0,1fr))}}
.strip{{grid-template-columns:repeat(3,minmax(0,1fr))}}dl{{grid-template-columns:minmax(0,1fr)}}}}
@media(max-width:520px){{.strip{{grid-template-columns:repeat(2,minmax(0,1fr))}}}}
</style></head><body><main>
<div class="hero"><div>
<h1>Captures du store : montrer ce qu’on gagne, pas seulement comment ça marche</h1>
<p class="verdict">Les captures actuelles expliquent le jeu. Elles disent peu ce que la personne y gagne : sa soirée, sa fierté, le droit de rater. <b>Mon choix : A</b>, la tour qui grandit d’une capture à l’autre, avec deux écrans de B en 6 et 7.</p>
<p class="note">Maquettes en français, légendes anglaises sous chaque image. Même style que l’appli : Jost léger, crème ou nuit, or.</p>
</div><div class="trio">
<a href="#dir-a"><img src="img/a-3.jpg" alt="A"><span>A · la fierté</span></a>
<a href="#dir-b"><img src="img/b-4.jpg" alt="B"><span>B · le temps rendu</span></a>
<a href="#dir-c"><img src="img/c-1.jpg" alt="C"><span>C · l’enjeu</span></a>
</div></div>
<nav><a href="#besoins">L’utilisateur</a><a href="#actuel">Les captures actuelles</a><a href="#dir-a">A</a><a href="#dir-b">B</a><a href="#dir-c">C</a><a href="#choix">Mon choix</a></nav>

<section class="bloc" id="besoins"><h2>Ce dont l’utilisateur a besoin</h2>
<div class="cols"><ol class="besoins">{besoins_html}</ol>
<div class="attraits"><h3>Ce qu’il peut en tirer</h3><ul>{attraits_html}</ul></div></div></section>

<section class="bloc" id="actuel"><h2>Les captures en ligne</h2>
<div class="actuel" style="margin-top:20px">{actuel_html}</div>
<div class="row2"><div class="ban"><img src="{actuel_ban}" alt="Bannière actuelle"><p>Bannière actuelle · Le jeu de cité qui se joue en posant ton téléphone.</p></div>
<div class="freins"><h3>Ce qui freine</h3><ul>{freins_html}</ul></div></div></section>

{dirs_html}

<section class="choix" id="choix"><h2>Mon choix</h2>
<p><b>A</b>, avec le focus de 21 h et l’écran verrouillé de 7 h 47 de B en 6 et 7, et la phrase de C après la frappe (« Une mauvaise soirée ? Demain, tu répares. »). A mène par la récompense, ce que la plupart cherchent, et c’est la seule où le carrousel raconte le progrès à lui seul. B parle mieux du soir mais montre moins le jeu ; C accroche le plus mais ouvre sur la peur.</p>
<p>Puis une seule accroche partout : la bannière, la capture 1 et le site.</p>
<p class="note">Sur la dernière capture : « Sans compte · Sans pub · Tes données restent chez toi ». Pas de « gratuit », de « n° 1 » ni de « meilleur » dans les images, Google demande de les éviter. Chaque phrase a été vérifiée dans les règles de l’appli.</p>
</section>
</main></body></html>'''
(OUT / 'index.html').write_text(page, encoding='utf-8')
print('ok', sum(f.stat().st_size for f in IMG.iterdir()) // 1024, 'Ko d’images')
