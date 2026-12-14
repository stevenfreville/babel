"""La page de comparaison : python page.py <dossier> -> <dossier>/index.html (les images sont dans img/)."""
import sys

out = sys.argv[1]
TYPES = [("brickworks", "Briqueterie"), ("sawmill", "Scierie"), ("quarry", "Carrière")]
LEVELS = [1, 2, 3, 5, 8]
PISTES = [
    ("A", "La cour se remplit",
     "Plus le niveau monte, plus la cour est pleine : une pile de briques de plus, des planches, des blocs de marbre. L'atelier lui-même ne bouge pas.",
     {1: "", 2: "", 3: "", 5: "", 8: ""},
     ["Aucun atelier à refaire, seulement des cours.",
      "La même logique pour les trois ateliers.",
      "Tient jusqu'au niveau 8 environ, la cour est alors pleine."],
     ["De loin, les niveaux 1, 2 et 3 se ressemblent.",
      "Une cour pleine dit « il y a du stock à ramasser » plus que « atelier amélioré ». Or les ateliers stockent déjà : on mélangerait deux messages."],
     "Les briqueteries de la même cité, vues de loin : on ne remarque que la cour la plus pleine, en bas à gauche."),
    ("B", "Des machines en plus",
     "L'atelier s'agrandit sur son lot : un deuxième four puis un troisième, une deuxième lame puis une troisième, une deuxième grue. Trois tailles : niveau 1, niveaux 2 à 4, niveau 5 et plus.",
     {1: "1 machine", 2: "2 machines", 3: "2 machines", 5: "3 machines", 8: "3 machines"},
     ["Se lit d'un coup d'œil, même de loin.",
      "C'est la règle rendue visible : un niveau vaut un atelier de plus, sans prendre de place.",
      "Plus de vie : un scieur par lame, un four de plus qui fume."],
     ["Trois tailles seulement : 2 et 3 ont la même tête, 5 et 8 aussi. Le chiffre exact reste dans la fiche.",
      "La carrière s'arrête à deux grues et c'est la moins réussie. À trois, les flèches se croisent, je l'ai essayé.",
      "Le plus de travail : quatre modèles neufs, plus leurs ruines et leurs chantiers. La cour disparaît."],
     "Les briqueteries de la même cité, vues de loin : on compte les fours sans zoomer."),
    ("C", "La bannière",
     "Un mât planté au coin de l'atelier, une bande d'étoffe par niveau, la cinquième dorée. Rien au niveau 1 : seuls les ateliers améliorés en portent une.",
     {1: "pas de mât", 2: "2 bandes", 3: "3 bandes", 5: "5 bandes", 8: "8 bandes"},
     ["Le compte est exact, à tous les niveaux.",
      "Une seule pièce pour les trois ateliers, aucun modèle à refaire.",
      "De loin, on repère tout de suite les ateliers améliorés."],
     ["C'est un signe posé à côté : l'atelier lui-même ne change pas.",
      "De loin on voit la longueur de la bannière, pas le nombre de bandes.",
      "Encore des étoffes, après les fanions du rempart et les bannières de la tour."],
     "Les briqueteries de la même cité, vues de loin : on repère les mâts, la bannière la plus longue est en bas à gauche."),
]


def fig(src, label, sub, alt):
    s = f'<span class="sub">{sub}</span>' if sub else ""
    return f'<figure class="shot"><img src="img/{src}" alt="{alt}" loading="lazy" width="560" height="560"><figcaption><span class="lvl">{label}</span>{s}</figcaption></figure>'


h = []
h.append('''<!DOCTYPE html>
<html lang="fr">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Niveau d'un atelier sur son modèle</title>
<meta name="claude:search" content="Page de comparaison pour un jeu de construction de cité : trois façons de montrer le niveau d'un atelier sur son modèle 3D, sans chiffre flottant. La cour qui se remplit, des machines en plus, une bannière à bandes. Chaque piste montre la briqueterie, la scierie et la carrière aux niveaux 1, 2, 3, 5 et 8, de près et de loin, avec ses avantages, ses limites et un choix conseillé. Fond de nuit et filet doré.">
<link rel="preconnect" href="https://fonts.googleapis.com">
<link href="https://fonts.googleapis.com/css2?family=Jost:wght@400;500;600&display=swap" rel="stylesheet">
<style>
:root {
  /* Une colonne large sur fond de nuit : chaque piste est un bloc, ses rangées de cinq niveaux, sa vue de loin, puis pour et contre. */
  --night: #16131c;
  --panel: #211d2a;
  --ink: #f1eadc;
  --muted: #a99f93;
  --gold: #d9b56c;
  --line: rgba(217, 181, 108, 0.28);
  --plus: #a9c08a;
  --minus: #d99a7c;
  --display: "Jost", "Futura", "Century Gothic", sans-serif;
  --body: "Jost", "Segoe UI", system-ui, sans-serif;
  color-scheme: dark;
}
* { box-sizing: border-box; }
html { background: var(--night); }
body { margin: 0; background: var(--night); color: var(--ink); font-family: var(--body); font-size: 17px; line-height: 1.5; }
main { max-width: 1180px; margin: 0 auto; padding: 40px 20px 72px; display: flex; flex-direction: column; gap: 56px; }
header { display: flex; flex-direction: column; gap: 12px; }
.where { color: var(--gold); font-size: 14px; letter-spacing: 0.08em; text-transform: uppercase; margin: 0; }
h1 { font-family: var(--display); font-weight: 500; font-size: clamp(30px, 4.4vw, 46px); line-height: 1.1; margin: 0; text-wrap: balance; }
h2 { font-family: var(--display); font-weight: 500; font-size: 30px; line-height: 1.15; margin: 0; text-wrap: balance; }
h3 { font-family: var(--display); font-weight: 500; font-size: 18px; margin: 0; color: var(--muted); }
p { margin: 0; max-width: 68ch; }
.lede { color: var(--muted); font-size: 19px; }
section { display: flex; flex-direction: column; gap: 22px; }
.head { display: flex; gap: 18px; align-items: baseline; border-top: 1px solid var(--line); padding-top: 22px; }
.letter { font-family: var(--display); font-size: 30px; color: var(--gold); min-width: 1.2em; }
.head div { display: flex; flex-direction: column; gap: 8px; }
.row { display: flex; flex-direction: column; gap: 10px; }
.grid { display: grid; grid-template-columns: repeat(5, minmax(0, 1fr)); gap: 10px; }
.grid.three { grid-template-columns: repeat(3, minmax(0, 1fr)); max-width: 720px; }
figure { margin: 0; }
.shot { display: flex; flex-direction: column; gap: 6px; min-width: 0; }
img { display: block; max-width: 100%; height: auto; border-radius: 10px; background: var(--panel); }
figcaption { display: flex; flex-direction: column; font-size: 14px; line-height: 1.3; color: var(--muted); }
.lvl { color: var(--ink); font-weight: 500; }
.far { display: flex; flex-direction: column; gap: 8px; max-width: 900px; }
.far img { width: 100%; }
.both { display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 16px; }
.card { background: var(--panel); border-radius: 12px; padding: 18px 20px; display: flex; flex-direction: column; gap: 10px; }
ul { list-style: none; margin: 0; padding: 0; display: flex; flex-direction: column; gap: 8px; }
li { padding-left: 26px; position: relative; }
li::before { position: absolute; left: 0; top: 0; font-weight: 600; }
.pour li::before { content: "+"; color: var(--plus); }
.contre li::before { content: "\\2212"; color: var(--minus); }
.table { overflow-x: auto; }
table { border-collapse: collapse; width: 100%; min-width: 720px; font-size: 16px; }
th, td { text-align: left; vertical-align: top; padding: 12px 14px; border-bottom: 1px solid var(--line); }
thead th { font-family: var(--display); font-weight: 500; color: var(--gold); }
tbody th { font-weight: 500; color: var(--muted); width: 17%; }
.pick { border: 1px solid var(--gold); border-radius: 12px; padding: 22px 24px; display: flex; flex-direction: column; gap: 12px; }
.pick h2 { font-size: 24px; }
.note { color: var(--muted); font-size: 15px; }
@media (max-width: 760px) {
  .grid { grid-template-columns: repeat(3, minmax(0, 1fr)); }
  .both { grid-template-columns: 1fr; }
  .head { flex-direction: column; gap: 6px; }
}
@media (max-width: 420px) {
  .grid, .grid.three { grid-template-columns: repeat(2, minmax(0, 1fr)); }
}
</style>
</head>
<body>
<main>
<header>
  <p class="where">Rendus du jeu sur PC, cité en éventail, de jour</p>
  <h1>Le niveau d'un atelier, vu sur son modèle</h1>
  <p class="lede">Trois façons de montrer qu'un atelier a été amélioré, sans chiffre ni jauge au-dessus de lui. Chaque rangée montre le même atelier aux niveaux 1, 2, 3, 5 et 8.</p>
</header>
''')

h.append('<section>\n<div class="head"><span class="letter">0</span><div><h2>Aujourd\'hui</h2><p>Un atelier amélioré garde exactement cette tête, quel que soit son niveau. Le niveau ne se lit que dans sa fiche.</p></div></div>\n<div class="grid three">')
for t, nom in TYPES:
    h.append(fig(f"base-{t}-1.jpg", nom, "tous les niveaux", f"{nom} du jeu actuel"))
h.append('</div>\n</section>\n')

for cle, titre, principe, subs, pour, contre, loin in PISTES:
    h.append(f'<section id="piste-{cle.lower()}">\n<div class="head"><span class="letter">{cle}</span><div><h2>{titre}</h2><p>{principe}</p></div></div>')
    for t, nom in TYPES:
        h.append(f'<div class="row"><h3>{nom}</h3><div class="grid">')
        for l in LEVELS:
            sub = subs[l]
            if cle == "B" and t == "quarry" and l >= 5:
                sub = "2 grues, pas plus"
            elif cle == "B":
                mot = {"brickworks": "four", "sawmill": "lame", "quarry": "grue"}[t]
                n = 1 if l < 2 else 2 if l < 5 else 3
                sub = f"{n} {mot}{'s' if n > 1 else ''}"
            h.append(fig(f"{cle}-{t}-{l}.jpg", f"Niveau {l}", sub, f"{nom} au niveau {l}, piste {cle}"))
        h.append('</div></div>')
    h.append(f'<figure class="far"><img src="img/{cle}-brickworks-loin.jpg" alt="Les briqueteries vues de loin, piste {cle}" loading="lazy" width="900" height="500"><figcaption>{loin}</figcaption></figure>')
    h.append('<div class="both"><div class="card pour"><h3>Pour</h3><ul>' + "".join(f"<li>{x}</li>" for x in pour) + '</ul></div>'
             '<div class="card contre"><h3>Contre</h3><ul>' + "".join(f"<li>{x}</li>" for x in contre) + '</ul></div></div>\n</section>\n')

h.append('''<section>
<div class="head"><span class="letter">=</span><div><h2>En bref</h2></div></div>
<div class="table"><table>
<thead><tr><th></th><th>A. La cour se remplit</th><th>B. Des machines en plus</th><th>C. La bannière</th></tr></thead>
<tbody>
<tr><th>De loin</th><td>Visible à partir du niveau 5</td><td>Visible dès le niveau 2</td><td>On voit qui est amélioré, pas de combien</td></tr>
<tr><th>Niveau exact</th><td>Non, à peu près</td><td>Non, trois tailles</td><td>Oui, on compte les bandes</td></tr>
<tr><th>Plafond</th><td>Vers le niveau 8</td><td>Niveau 5 (carrière : niveau 2)</td><td>10 bandes, puis une seconde bannière</td></tr>
<tr><th>Travail restant</th><td>Une cour par niveau et par atelier</td><td>4 modèles faits pour l'essai, plus ruines, chantiers et carrière à revoir</td><td>Presque rien : une pièce, la même partout</td></tr>
<tr><th>Risque</th><td>Se confond avec le stock à ramasser</td><td>La carrière, moins réussie</td><td>Un signe de plus dans la cité</td></tr>
</tbody>
</table></div>
<div class="pick">
  <h2>Mon choix : B, des machines en plus</h2>
  <p>C'est la seule piste où l'on comprend sans zoomer, et elle montre la règle telle qu'elle est : un atelier de niveau 3 travaille comme trois. La cité y gagne de la vie, pas un panneau.</p>
  <p>Ce qu'on accepte avec : trois tailles au lieu d'un chiffre (le chiffre reste dans la fiche), et une carrière à retravailler. Si tu veux le compte exact sur le modèle, c'est C, et elle coûte presque rien.</p>
</div>
<p class="note">Essais faits dans une copie du jeu : rien n'a changé dans l'appli ni dans le jeu. Rien n'est mesuré sur le Pixel.</p>
</section>
</main>
</body>
</html>
''')
open(out + "/index.html", "w", encoding="utf-8").write("\n".join(h))
print("ok")
