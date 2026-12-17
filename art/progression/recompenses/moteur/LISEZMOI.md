# Les maquettes des étapes, rendues par le jeu

Les images de `out/v2` viennent d'une copie de `game/` (tools/rendus), pas du jeu lui-même : rien n'est branché.

- `etapes.gd` : le décor des 12 étapes (herbe, canal, champs, arbres, fontaines, jardins suspendus) ; se pose dans `scripts/kingdom/`.
- `patch12.py` : les retouches de la copie (sol, eau, ciel, rempart, place, tour). Il part de copies `.orig` des fichiers du jeu.
- `cites12.py`, `finals.py`, `pres.py` : les cités simulées et les vues (accueil, plan du dessus, gros plans).
- `mesure.py` : ce que chaque étape change à l'écran d'accueil, la même cité à chaque fois.
- `seuils.test.ts` : les conditions d'étage jouées un an par le robot sur les vraies règles de l'appli.
