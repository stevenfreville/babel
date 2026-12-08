# Guide de l'interface

Ce guide dit comment construire un écran de Calamity sans que l'interface parte dans tous les sens.
Le style vient de la maquette choisie le 8 décembre (art/ui/ui-jour-nuit) : une pilule de verre fin en haut,
des icônes au trait doré qui brillent un peu, un bouton crème pour l'action principale, et la cité bien visible.

Les pièces sont dans `app/src/ui/kit`, les valeurs dans `app/src/ui/theme.ts`.
Pour tout voir d'un coup : panneau de test (bouton réglages), « Voir le kit ». La vitrine montre chaque pièce
sur la cité et dans un panneau, de jour comme de nuit.

## La règle d'or

Un écran ne prend jamais une couleur, une taille de texte ou une hauteur à la main. Il assemble des pièces du kit.
S'il manque une pièce, on l'ajoute au kit (et à la vitrine), puis on s'en sert. Jamais de version locale
« juste pour cet écran » : c'est comme ça que deux badges finissent par ne pas avoir la même couleur.

## Jour et nuit

L'interface suit l'heure du téléphone, avec la même courbe que le ciel de la cité (`isNight` dans theme.ts,
`DayCycle.apply()` côté Godot). Chaque pièce lit la palette du moment avec `useColors()`.
Pour une feuille de styles qui dépend des couleurs : `themed((c) => StyleSheet.create({...}))`.
Une pièce doit être vérifiée dans les deux thèmes avant d'être utilisée.

## Les surfaces

| Pièce | Où | Aspect |
| --- | --- | --- |
| `Pill` | posée sur la cité (barre du haut, « Reprendre ») | verre dense, filet doré, arrondie à moitié de sa hauteur |
| `Sheet` | le panneau du bas, de bord à bord | opaque, filet doré en haut, lueur douce à l'intérieur |
| `Card` | dans un panneau (tuiles de Bâtir) | fond clair léger, rayon 20 ; `selected` bord doré, `dashed` amélioration, `off` grisée |

Le verre est assez dense pour qu'une pilule ait la même couleur sur le ciel, l'herbe ou le sable.
Le panneau est opaque : à travers un panneau, même à 97 %, on devine les oiseaux et les braises de la cité.
Un panneau prévient ce qu'il contient : badges, boutons secondaires et disques y prennent la teinte des cartes,
et gardent celle du verre sur la cité. On ne choisit pas, c'est automatique.

À ne pas faire : un trait décoratif posé par-dessus une surface (reflet, liseré). Il finit toujours par dépasser
des coins arrondis. Seul le bord de la surface dessine son contour.

## Le texte

Une seule police, Quicksand. Sur Android, on change de graisse en changeant de police, jamais avec `fontWeight`.
Huit tailles, avec `<T v="...">` :

| v | Taille | Pour |
| --- | --- | --- |
| `display` | 64, léger | le compte à rebours du focus |
| `title` | 22, gras | le titre d'un panneau, le gros « Bâtir » |
| `heading` | 16, gras | un nom dans une carte |
| `button` | 18, gras | le libellé du bouton crème |
| `value` | 16, demi-gras | un chiffre dans une pilule, un badge, un choix |
| `body` | 15 | le texte courant, les consignes |
| `caption` | 13 | les précisions en dessous |
| `label` | 12, capitales | l'intitulé d'une rangée (« DURÉE DU FOCUS ») |

Cinq teintes avec `tone` : `text`, `dim`, `gain` (jade), `loss` (braise), `cream` (sur le bouton crème).
Un texte posé directement sur la cité prend `onCity` (ombre douce pour se lire partout).

## Chiffres et badges

- `Stat` : une icône et un chiffre, sans fond. Dans la barre du haut et pour le coût dans une tuile.
- `Badge` : une icône et un court texte dans une pilule de 32 de haut. `neutral` pour un coût ou une durée,
  `gain` pour ce qu'on gagne, `loss` pour ce qui manque. Toujours l'icône d'abord, puis le texte.
- Un temps restant s'écrit seul avec le sablier : « 19 min », jamais « 6 min sur 25 min ».
  La pastille au-dessus du chantier dans la cité suit la même règle et le même dessin
  (`kingdom_view.gd`, section « Étiquette du chantier en cours », couleurs recopiées de theme.ts).
- Un gain s'écrit avec son signe : « +5 », « +3/h ».

## Les boutons

- `PrimaryButton` : la pilule crème qui brille. Une seule par écran. 60 de haut, 70 avec `large` (accueil).
  Désactivé, elle devient une pilule vide au filet doré en pointillés : jamais un crème terni (brun la nuit),
  et jamais le même aspect qu'un bouton secondaire.
- `SecondaryButton` : tout le reste (« Plus tard », « Arrêter »). 52 de haut. `tone="loss"` pour arrêter ou perdre.
- `IconButton` : un disque de 48, jamais une icône seule à toucher.
- `Choices` : une rangée de choix de 52 de haut, un seul choisi (bord doré).
- `StepDisc` : un jalon du chemin des paliers. `done` disque doré coché, `here` le palier atteint (plus grand,
  il brille), `next` en pointillés avec un cadenas. Entre deux jalons, `Progress vertical`.
- Toute zone qu'on touche fait au moins 48 de haut.

## Les icônes

Toutes viennent de `ICON_PATHS` (kit/Icon.tsx), au trait fin sur une grille de 24, avec leur lueur.
Quatre tailles : 18 dans un badge, 22 dans une pilule ou un disque, 34 dans une carte, 44 en tête de panneau.
`color` seulement pour dire quelque chose : jade pour un gain, braise pour un manque, gris pour un bâtiment
pas encore débloqué. Une nouvelle icône se dessine dans le même esprit (trait seul, pas de remplissage)
et s'ajoute à la planche de la vitrine.

## Les espacements

4, 8, 12, 16, 20, 24 (`space.xs` à `space.xxl`). Les panneaux ont 20 de marge sur les côtés
et 12 entre leurs rangées. Les écrans gardent 16 de marge sur la cité.

## Avant de dire qu'un écran est fini

1. Il n'utilise que des pièces du kit (pas de couleur ni de taille écrite à la main).
2. Vérifié sur le Pixel, de jour et de nuit (le choix est dans le panneau de test).
3. Captures regardées en taille réelle, zoomées : rien qui dépasse, rien de décalé, mêmes couleurs
   pour les mêmes pièces.
