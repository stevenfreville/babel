# La dernière brique

La fin d'un chantier, choisie par Steven le 10 décembre parmi trois propositions (`art/ui/fin-chantier`) : la
proposition A, avec la palme plantée sur le toit à la fin.

## Ce que voit le joueur

1. Un focus finit un chantier. Les habitants et les revenus comptent tout de suite, mais dans la cité le bâtiment
   reste dans son échafaudage. Appli fermée, la notification dit « Il manque une brique à ta maison ».
2. À son retour, la caméra va sur le chantier. Les maçons regardent une brique qui flotte au-dessus du toit.
   « Pose la dernière brique », et un grand anneau en bas : « Maintiens ».
3. Il tient l'anneau un peu plus d'une seconde. La brique descend, le téléphone vibre de plus en plus. S'il lâche, elle
   remonte, et rien n'est perdu.
4. Elle touche. L'échafaudage tombe, les maçons lèvent les bras, l'un d'eux plante une palme sur le toit, les
   habitants entrent. L'écran dit « La maison est debout », puis ce qu'elle rapporte et les minutes de focus.
5. La caméra recule jusqu'à l'accueil, et le compteur d'habitants monte.

La palme reste sur le toit jusqu'au lendemain. « Passer » est toujours là : la cité est finie, sans la scène.

## Les durées, une fois la brique posée

| Ce qui est fini | Ce qui change | Durée avant le retour à l'accueil |
| --- | --- | --- |
| Bâtiment, amélioration, reconstruction | la scène entière | 4,2 s |
| Étage de la tour | en haut de la tour, une couronne de fontaines d'étincelles et une petite gerbe, pas de palme | 4,6 s |
| Jardin, réparation | un peu de poussière, ni palme ni habitants | 2,1 s |
| Plusieurs chantiers d'un coup | la brique pour le premier, les deux suivants s'ouvrent seuls ; le reste avec le dernier | 2 s chacun |

Le retour à l'accueil prend 2,9 s de plus. L'ordre : les étages de bas en haut, puis les bâtiments les plus longs à
bâtir, puis les petites fins.

**L'étendard du sommet** (14 décembre) : quand aucun étage n'est en chantier, le sommet de la tour porte un étendard
lapis bordé d'or, les couleurs de la ceinture aux lions, à la place de l'échafaudage (`Life.set_summit`). Après la
dernière brique d'un étage, s'il n'y en a pas d'autre en file, il est hissé 1,2 s plus tard, une fois l'échafaudage
tombé. Dès qu'un étage entre en file, l'échafaudage revient et l'étendard s'en va.

## Un seul moment à la fois

La dernière brique, puis la fête du palier, puis la calamité. Tant que l'un d'eux attend, l'accueil ne montre ni
bulle, ni présage, ni demande de note, et ne prend pas de photo pour le widget.

## Où c'est dans le code

- `app/src/kingdom/late.ts` : les règles (ce qui attend, l'ordre, les petites fins), testées dans `__tests__/late.test.ts`.
- `app/src/kingdom/finished.ts` : ce qui attend et les palmes, gardés dans `finished.json`.
- `app/src/city/snapshot.ts` : la cité « en attendant la brique » (`late`, `palms`).
- `app/src/ui/FinishView.tsx` : l'écran et son minutage. `app/src/ui/kit/HoldRing.tsx` : l'anneau à maintenir.
- `app/src/app/index.tsx` : quand la scène s'ouvre, et ce qui passe après.
- `game/scripts/kingdom/finish.gd` : la scène. Les appels : `rn_finish`, `rn_hold`, `rn_lay`, `rn_finish_end`.

La durée d'appui est écrite deux fois, à garder pareilles : `HOLD_MS` et `LET_GO` dans `HoldRing.tsx`, `HOLD` et
`LET_GO` dans `finish.gd`.

Un étage de plus refait toute la tour. Pour que l'impact ne gèle pas, ses pièces se lisent en arrière-plan dès que
l'étage est en chantier (`Models.ask_tower`), et la tour se calcule pendant que la brique attend (`Models.prepare_tower`).

## Pour l'essayer

- Dans l'appli : Réglages, Outils de test, onglet Cité, « Dernière brique » (bâtiment, étage, trois d'un coup), puis
  fermer le panneau. « Focus 25 » et « Tout finir » la déclenchent aussi.
- Sans l'appli : `bash art/ui/fin-chantier/render.sh maison film.gd` filme la vraie scène dans Godot. Les autres scènes
  sont en tête de `film.gd`, `NUIT=1` pour la nuit.
