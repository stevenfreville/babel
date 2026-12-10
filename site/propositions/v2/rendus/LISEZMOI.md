# Refaire les images des propositions v2

Les images sont de vrais rendus du jeu, faits dans une copie de `game/` (le jeu lui-même n'est pas modifié).

1. Copier `game/` ailleurs et lui appliquer `vues.patch` : il ajoute l'option `--kvues=<json>` (caméra libre, plusieurs vues d'un coup).
2. `python cites.py <dossier>` écrit les cités à chaque palier (3, 12, 32, 62 et 100 étages).
3. Dans `lib.py`, mettre les chemins de la copie et du dossier de travail, puis lancer `f4.py tout`, `f4.py autres`, `f5.py` (les scènes actuelles) et `f1.py c`, `f1.py b`, `f2.py`, `f3.py` (avant/après, paliers, frappe large, bâtiments).
4. Encoder en WebP dans `../img/` (`img.py` pour l'exemple des tailles et qualités).

`vue.mjs` fait des captures des pages : `node vue.mjs ../a/index.html sortie/a 1440 900 0`.
