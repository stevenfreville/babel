"""La page des évolutions : python page_evolutions.py <dossier> -> <dossier>/index.html (les images sont dans img/)."""
import sys

out = sys.argv[1]
ATELIERS = [
    ("sawmill", "La scierie", [
        ("Un mur d'argile et un auvent sur deux poteaux. C'est le modèle du jeu, inchangé."),
        ("Le mur monte, deux ailes le rejoignent, six rangs de brique au pied. L'auvent devient un vrai toit de planches."),
        ("Une halle en pierre ivoire à trois arches, des créneaux sur ses quatre murs, un auvent de bois au-dessus des arches."),
    ]),
    ("brickworks", "La briqueterie", [
        ("Un four en ruche dans un enclos d'argile. C'est le modèle du jeu, inchangé."),
        ("Le four monte sur sept rangs de brique et prend une cheminée. L'enclos passe à la brique, coiffée d'argile."),
        ("Un four à deux étages sur un pied d'ivoire, un enclos crénelé, deux piliers à sa porte."),
    ]),
    ("quarry", "La carrière", [
        ("La fosse nue dans le sable et sa grue. C'est le modèle du jeu, inchangé."),
        ("Une margelle de brique borde la fosse sur trois côtés. Le quatrième reste ouvert pour la grue."),
        ("La margelle passe à la pierre ivoire, avec ses créneaux et ses piliers d'angle."),
    ]),
]
NIVEAUX = [("Niveau 1", "argile"), ("Niveau 2", "brique"), ("Niveau 3 et plus", "pierre ivoire")]

h = ['''<!DOCTYPE html>
<html lang="fr">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Les ateliers évoluent</title>
<meta name="claude:search" content="Planche de validation pour un jeu de construction de cité : chaque atelier change de modèle 3D quand son niveau monte, comme la maison devient maison de brique. La scierie, la briqueterie et la carrière aux niveaux 1, 2 et 3, en argile, en brique puis en pierre ivoire, côte à côte sur la même rue, en gros plan et de loin dans une cité. Avec ce qui ne change pas, les limites et ce qu'il reste à faire. Fond de nuit et filet doré.">
<link rel="preconnect" href="https://fonts.googleapis.com">
<link href="https://fonts.googleapis.com/css2?family=Jost:wght@400;500;600&display=swap" rel="stylesheet">
<style>
:root {
  /* Une colonne sur fond de nuit. Chaque atelier : la rue où ses trois niveaux se suivent, puis un gros plan par niveau. */
  --night: #16131c;
  --panel: #211d2a;
  --ink: #f1eadc;
  --muted: #a99f93;
  --gold: #d9b56c;
  --line: rgba(217, 181, 108, 0.28);
  --clay: #c58a57;
  --brick: #b5734f;
  --ivory: #e2cfa6;
  --display: "Jost", "Futura", "Century Gothic", sans-serif;
  --body: "Jost", "Segoe UI", system-ui, sans-serif;
  color-scheme: dark;
}
* { box-sizing: border-box; }
html { background: var(--night); }
body { margin: 0; background: var(--night); color: var(--ink); font-family: var(--body); font-size: 17px; line-height: 1.5; }
main { max-width: 1180px; margin: 0 auto; padding: 40px 20px 72px; display: flex; flex-direction: column; gap: 60px; }
header { display: flex; flex-direction: column; gap: 14px; }
.where { color: var(--gold); font-size: 14px; letter-spacing: 0.08em; text-transform: uppercase; margin: 0; }
h1 { font-family: var(--display); font-weight: 500; font-size: clamp(32px, 4.6vw, 48px); line-height: 1.1; margin: 0; text-wrap: balance; }
h2 { font-family: var(--display); font-weight: 500; font-size: 30px; line-height: 1.15; margin: 0; text-wrap: balance; }
h3 { font-family: var(--display); font-weight: 500; font-size: 18px; margin: 0; color: var(--muted); }
p { margin: 0; max-width: 68ch; }
.lede { color: var(--muted); font-size: 19px; }
.rule { display: flex; flex-wrap: wrap; gap: 10px 26px; margin: 6px 0 0; padding: 0; list-style: none; font-size: 16px; }
.rule li { display: flex; align-items: center; gap: 10px; }
.dot { width: 14px; height: 14px; border-radius: 50%; flex: none; }
section { display: flex; flex-direction: column; gap: 20px; }
.head { border-top: 1px solid var(--line); padding-top: 22px; display: flex; flex-direction: column; gap: 8px; }
figure { margin: 0; display: flex; flex-direction: column; gap: 8px; min-width: 0; }
img { display: block; width: 100%; height: auto; border-radius: 10px; background: var(--panel); }
figcaption { font-size: 15px; line-height: 1.4; color: var(--muted); }
.grid { display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); gap: 14px; }
.lvl { display: flex; align-items: center; gap: 9px; color: var(--ink); font-weight: 500; font-size: 16px; }
.lvl small { color: var(--muted); font-weight: 400; font-size: 15px; }
.card { background: var(--panel); border-radius: 12px; padding: 20px 22px; display: flex; flex-direction: column; gap: 12px; }
.both { display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 16px; }
ul.list { margin: 0; padding: 0; list-style: none; display: flex; flex-direction: column; gap: 9px; }
ul.list li { padding-left: 22px; position: relative; }
ul.list li::before { content: ""; position: absolute; left: 2px; top: 0.62em; width: 7px; height: 7px; border-radius: 50%; background: var(--gold); }
.ask { border: 1px solid var(--gold); border-radius: 12px; padding: 22px 24px; display: flex; flex-direction: column; gap: 10px; }
.ask h2 { font-size: 24px; }
.note { color: var(--muted); font-size: 15px; }
@media (max-width: 760px) {
  .grid { grid-template-columns: 1fr; max-width: 460px; }
  .both { grid-template-columns: 1fr; }
}
</style>
</head>
<body>
<main>
<header>
  <p class="where">Rendus du jeu sur PC, cité en éventail, de jour</p>
  <h1>Les ateliers évoluent</h1>
  <p class="lede">Un atelier amélioré change de modèle, comme la maison devient maison de brique. La place au sol reste la même, la matière s'ennoblit en partant du sol et la silhouette grandit.</p>
  <ul class="rule">
    <li><span class="dot" style="background: var(--clay)"></span>Niveau 1 : argile</li>
    <li><span class="dot" style="background: var(--brick)"></span>Niveau 2 : brique</li>
    <li><span class="dot" style="background: var(--ivory)"></span>Niveau 3 et plus : pierre ivoire</li>
  </ul>
</header>
''']

teintes = ["var(--clay)", "var(--brick)", "var(--ivory)"]
for t, nom, textes in ATELIERS:
    h.append(f'<section id="{t}">\n<div class="head"><h2>{nom}</h2></div>')
    h.append(f'<figure><img src="img/{t}-rang.jpg" alt="{nom} aux niveaux 1, 2 et 3, côte à côte sur la même rue" width="1190" height="680">'
             f'<figcaption>Sur la même rue, de gauche à droite : niveau 1, niveau 2, niveau 3.</figcaption></figure>')
    h.append('<div class="grid">')
    for k, ((niv, mat), txt) in enumerate(zip(NIVEAUX, textes)):
        h.append(f'<figure><img src="img/{t}-{k + 1}.jpg" alt="{nom}, {niv.lower()}, en {mat}" loading="lazy" width="560" height="560">'
                 f'<figcaption><span class="lvl"><span class="dot" style="background: {teintes[k]}"></span>{niv} <small>{mat}</small></span>{txt}</figcaption></figure>')
    h.append('</div>\n</section>\n')

h.append('''<section id="loin">
<div class="head"><h2>Dans une cité, de loin</h2><p>Cinq ateliers du même type, aux niveaux 1, 2, 3, 5 et 8. Les trois derniers portent le même modèle de pierre : le chiffre exact reste dans la fiche de l'atelier.</p></div>
<div class="grid">
<figure><img src="img/sawmill-loin.jpg" alt="Cinq scieries dans une cité, vues de loin" loading="lazy" width="900" height="506"><figcaption>Scieries</figcaption></figure>
<figure><img src="img/brickworks-loin.jpg" alt="Cinq briqueteries dans une cité, vues de loin" loading="lazy" width="900" height="506"><figcaption>Briqueteries</figcaption></figure>
<figure><img src="img/quarry-loin.jpg" alt="Cinq carrières dans une cité, vues de loin" loading="lazy" width="900" height="506"><figcaption>Carrières</figcaption></figure>
</div>
</section>

<section id="notes">
<div class="head"><h2>À savoir</h2></div>
<div class="both">
<div class="card"><h3>Ce qui ne bouge pas</h3><ul class="list">
<li>La cour et son stock, la lame et son scieur, la grue qui tourne, la fumée du four.</li>
<li>La place au sol : un atelier amélioré ne déborde pas de son lot.</li>
<li>Les règles de la famille : ni porte bleue, ni émail, des créneaux sur les murs.</li>
</ul></div>
<div class="card"><h3>Les limites</h3><ul class="list">
<li>La carrière est celle qui grandit le moins. C'est un trou : elle change de matière, pas de hauteur.</li>
<li>Au-delà du niveau 3, plus rien ne change à l'œil.</li>
<li>Ces modèles pèsent de 2 000 à 4 250 triangles, contre 1 850 à 1 950 pour ceux d'aujourd'hui.</li>
</ul></div>
</div>
<div class="ask">
  <h2>Si ça te plaît, ce qu'il reste à faire</h2>
  <ul class="list">
  <li>Les brancher dans le vrai jeu : l'appli doit envoyer le niveau à la cité.</li>
  <li>Leurs états abîmés et leurs ruines, six modèles de plus à casser.</li>
  <li>Le passage d'un niveau à l'autre : aujourd'hui le modèle changerait d'un coup, sans chantier.</li>
  <li>Une mesure sur le Pixel.</li>
  </ul>
</div>
<p class="note">Essais faits dans une copie du jeu : rien n'a changé dans l'appli ni dans le jeu.</p>
</section>
</main>
</body>
</html>
''')
open(out + "/index.html", "w", encoding="utf-8").write("\n".join(h))
print("ok")
