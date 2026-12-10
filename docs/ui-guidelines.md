# Guide de l'interface

Ce guide dit comment construire un écran de Calamity sans que l'interface parte dans tous les sens.
Le style vient de la maquette « Ligne et cadran », choisie le 8 décembre (art/ui/ui-raffinee, `gen5.py`) :
rien posé dans du verre sur l'accueil, des chiffres en Jost avec un halo doux, des anneaux fins, des icônes au
trait doré qui brillent un peu, un bouton principal doré tout à plat, et la cité bien visible.
Tout est à plat : ni dégradé ni halo autour d'un bouton (Steven, 8 décembre). Seule l'icône garde sa lueur fine.

Les pièces sont dans `app/src/ui/kit`, les valeurs dans `app/src/ui/theme.ts`.
Pour tout voir d'un coup : panneau de test (bouton réglages), « Voir le kit ». La vitrine montre chaque pièce
sur la cité et dans un panneau, de jour comme de nuit.

## La première règle : cinématique et épuré

L'appli se regarde comme un plan de film. Dans la vue par défaut, la cité se suffit à elle-même : pas de
chiffres, de barres ni de points flottant au-dessus des bâtiments. L'état d'un bâtiment se lit sur le modèle
lui-même (au moins trois états : en bonne santé, abîmé, détruit). Le détail (solidité, ce qu'il rapporte,
sa réparation) vient quand on tape sur le bâtiment.

## La règle d'or

Un écran ne prend jamais une couleur, une taille de texte ou une hauteur à la main. Il assemble des pièces du kit.
S'il manque une pièce, on l'ajoute au kit (et à la vitrine), puis on s'en sert. Jamais de version locale
« juste pour cet écran » : c'est comme ça que deux badges finissent par ne pas avoir la même couleur.

## Jour et nuit

L'interface suit l'heure du téléphone, avec la même courbe que le ciel de la cité (`isNight` dans theme.ts,
`DayCycle.apply()` côté Godot). Chaque pièce lit la palette du moment avec `useColors()`.
Pour une feuille de styles qui dépend des couleurs : `themed((c) => StyleSheet.create({...}))`.
Une pièce doit être vérifiée dans les deux thèmes avant d'être utilisée.

L'écran de chargement est la seule exception : toujours de nuit (`ui/LoadingView.tsx`), parce qu'il prend la
suite du splash natif, qui ne connaît pas l'heure. On ne voit jamais Godot démarrer ni l'interface à moitié
montée : splash natif, puis l'écran de chargement identique (même fond, même tour à 150 dp au centre), puis
un fondu sur la cité une fois le royaume dessiné. Les scènes et les bulles de l'ouverture attendent ce fondu.
Si on retouche la tour, refaire `assets/splash-tour.png` avec `python app/scripts/splash-tour.py`.

## L'accueil

En haut, sur une ligne : le cadran de la Menace (`Gauge`, 64), la ligne des matières (bois, briques, et le
marbre une fois débloqué) avec le petit chevron, et l'anneau des réglages à droite. Toucher le cadran ou la
ligne ouvre le récap de la cité juste dessous. Sous cette ligne, le fil d'or du palier sur toute la largeur
(`Progress hair`), son nom en capitales à gauche, les habitants à droite ; il ouvre le chemin des paliers.
En bas, au centre, l'anneau « Bâtir » (`RingButton`, 76) avec le nombre de chantiers en file en haut à droite,
et l'anneau recentrer à sa gauche quand la vue a bougé. Un voile crème le jour, bleu nuit la nuit, en haut et en bas
suffit pour lire : pas de pilule.

Bâtir n'est pas un panneau de verre : un voile monte du bas, et au milieu un choix à la fois. Le choix au
centre est un grand anneau doré (84), ses voisins plus petits de chaque côté (56) ; on glisse pour passer
de l'un à l'autre, on touche un voisin pour l'amener au centre, on touche le centre pour le lancer.
Dessous : son nom, son prix et son gain, puis le bouton principal (« Reprendre » les chantiers en file,
sinon « Bâtir » ou « Améliorer » le choix du centre).

## Les panneaux

Tous les panneaux sont faits comme Bâtir (Steven, 8 décembre : « harmoniser toutes les UI ») : le `Sheet` du kit,
un voile qui monte du bas, sans verre, sans bord ni filet doré, et une tête centrée (`SheetHead`) :

- le nom du panneau en capitales espacées (« RÉGLAGES », « PALIERS »), l'anneau fermer dans le coin à droite ;
  une ligne de pièces (les chantiers en file, les habitants) se range juste dessous ;
- ou bien ce dont il parle : son icône dans un anneau de 56 (`ring` : `primary` le chantier qu'on lance,
  `dashed` une amélioration, `loss` une calamité ou un bâtiment abîmé, `plain` sinon), son nom en `title`,
  puis une ligne dessous (son prix et son gain, son état, une phrase).

Le reste du panneau est centré aussi : intitulés (`SectionLabel`), phrases d'aide, rangées de badges
(`BadgeRow center`). Les listes (rangées, choix de durée, boutons) prennent toute la largeur.
Le panneau mesure lui-même sa hauteur (`onHeight`) pour que la cité se cadre au-dessus : rien à mesurer dans l'écran.
Il ne monte jamais plus haut que le fil du palier de l'accueil (`HUD_BOTTOM` dans `theme.ts`, là où se posent aussi
les bulles), et son voile non plus : le haut de l'accueil reste lisible. Un panneau plus long défile, jusqu'au bord
du bas de l'écran (Réglages, une fois tous ses rangs ajoutés). `tall` est réservé aux longues listes (Mes applis).
Clavier ouvert, le panneau se pose dessus (`kit/useKeyboard.ts`) : on voit toujours le champ où l'on écrit.

## Le mouvement

Choix de Steven le 8 décembre (lot 5) : la glisse douce. Tout est déjà dans le kit, rien à animer dans un écran.

- Un panneau (`Sheet`, donc aussi les cartes de palier et de calamité) monte du bas en un quart de seconde et
  ralentit en arrivant ; il redescend en 0,2 s. Son voile se fond à l'arrivée et redescend avec lui.
- L'accueil et le focus (`Layer`) arrivent et s'en vont en fondu, l'un pendant que l'autre fait l'inverse.
- Un nombre entier qui monte (`Stat`, une ressource qui arrive) défile jusqu'à sa valeur ; une baisse est immédiate.
- `RingButton breathe` : l'anneau respire lentement quand quelque chose l'attend (Bâtir, un chantier en file).
- `HoldRing` : l'arc se remplit tant que le doigt tient, en un peu plus d'une seconde, et se vide s'il lâche.
- Les vibrations (`src/feel.ts`) restent légères : la pose d'un chantier qui attend, le lancement d'un focus, une
  calamité qui frappe, et la dernière brique (de petits coups qui montent, puis un coup sec). Rien d'autre ne vibre.

## Les surfaces

| Pièce | Où | Aspect |
| --- | --- | --- |
| `Pill` | posée sur la cité pour une consigne ou la calamité en vue (`TopBar`, `CalamityPill`, le focus) | verre dépoli, filet doré, arrondie à moitié de sa hauteur |
| `Bubble` | une bulle sur la cité qui dit quelque chose un moment (« Pendant ton absence », un message) | la pilule, le contenu en colonne et centré |
| `Panel` | un encart posé sur la cité, sous ce qui l'ouvre (le récap de la cité) | le même verre que la pilule, rayon 22, contenu en colonne ; ses disques et badges prennent la teinte des cartes |
| `Sheet` | le panneau du bas, de bord à bord (voir « Les panneaux ») | pas de verre : le voile qui monte du bas, transparent un peu au-dessus, presque plein dessous |
| `Scrim` | le voile du haut et du bas de l'écran, sur la cité (accueil, focus, scènes) | la teinte du voile, en dégradé ; `strong` presque plein en bas, derrière le chrono |
| `Card` | dans un panneau (tuiles de Bâtir) | fond clair léger, rayon 22 ; `selected` bord doré, `dashed` amélioration, `off` grisée |
| `Tip` | la bulle d'une première fois, dans le panneau de ce qu'on fait, jamais sur la cité | une carte au bord doré, une icône, une ou deux lignes ; elle ne revient pas, donc rien à fermer (`useFirstTime`) |

Il ne reste du verre que pour les pilules, les bulles et l'encart du récap. Il est dépoli, comme sur la maquette :
une teinte translucide (crème le jour, bleu nuit la nuit) posée sur la cité floutée fort. Pas de blanc plein.
Les anneaux, les boutons secondaires et les badges posés sur la cité n'ont pas de verre : un aplat léger et un
filet fin. L'appli ne peut pas flouter la cité (Godot dessine dans une surface à part sur Android) : chaque pilule
et chaque encart envoie son rectangle à Godot (`ui/frost.ts`), qui floute dessous (`tiltshift.gdshader`,
16 rectangles au plus).
Le kit le fait tout seul. Un écran n'a rien à faire, sauf entourer de `GlassOff` ce qu'il cache sans le démonter
(le bas de l'accueil sous un panneau) ou ce qui n'est pas sur la cité (une fenêtre par-dessus).
Un panneau prévient ce qu'il contient : badges, boutons secondaires et disques y prennent la teinte des cartes,
et gardent celle du verre sur la cité. On ne choisit pas, c'est automatique.

À ne pas faire : un trait décoratif posé par-dessus une surface (reflet, liseré). Il finit toujours par dépasser
des coins arrondis. Seul le bord de la surface dessine son contour.

## Le texte

Une seule police, Jost (léger 300, normal 400, moyen 500, demi-gras 600). Sur Android, on change de graisse en
changeant de police, jamais avec `fontWeight`. Le texte reste fin : normal pour le texte et les chiffres, moyen
pour les noms et les intitulés en capitales espacées. Huit tailles, avec `<T v="...">` :

| v | Taille | Pour |
| --- | --- | --- |
| `display` | 64, léger | le compte à rebours du focus |
| `title` | 21, normal | le titre d'un panneau, le nom du choix au centre de Bâtir, le nombre du cadran |
| `heading` | 15, moyen | un nom dans une carte, un bouton secondaire, un choix |
| `button` | 13, moyen, capitales espacées | le libellé du bouton principal |
| `value` | 18, normal | un chiffre sur la cité ou dans un badge |
| `body` | 15, normal | le texte courant, les consignes |
| `caption` | 13, normal | les précisions en dessous, les prix et les gains écrits |
| `label` | 11, moyen, capitales espacées | un intitulé (« BOURG », « BÂTIR », « DURÉE DU FOCUS ») |

Les capitales espacées poussent le mot vers la gauche : on rend la même marge à gauche (`paddingLeft`) pour
qu'il reste centré.

Six teintes avec `tone` : `text`, `dim`, `accent` (l'or des icônes, le nom sous l'anneau Bâtir), `gain` (jade),
`loss` (braise), `onPrimary` (sur le bouton principal).
Un texte posé directement sur la cité prend `onCity` (un halo doux pour se lire partout).

## Chiffres et badges

- `Stat` : une icône et un chiffre, sans fond. Dans la ligne du haut (avec `onCity`). `tone` teinte les deux : `loss` quand il en manque, `gain` pour ce qu'on a gagné.
- Toute quantité s'écrit en icône et en nombre, jamais en mot (Steven, 8 décembre) : « [bois] 40 », pas
  « 40 bois ». Le mot ne reste que pour la lecture vocale (`accessibilityLabel`).
- `Amount` : une icône et un nombre en petit, sans fond. La pièce de base des lignes qui suivent.
- `CostLine` : un prix, chaque matière en icône et nombre (en braise s'il en manque), puis la durée de focus au
  sablier (`focusMin`). Dans les tuiles de Bâtir et sous le nom d'un chantier.
- `GainLine` : ce que rapporte un chantier, en jade : « [population] +5 », « [bois] +3/h » (`buildGain`).
- Le haut de l'accueil ouvre sur la Menace, pas sur le temps d'applis (Steven, 8 décembre) : le cadran
  (`Gauge`) et un nombre de 0 à 100, la part de la limite déjà scrollée (`menacePercent`). Arc et nombre en
  braise à 100. Ni minutes, ni « / limite ». Avec les trois matières, quatre chiffres : c'est le maximum.
- `Badge` : une icône et un court texte dans une pilule de 32 de haut. `neutral` pour un coût ou une durée,
  `gain` pour ce qu'on gagne, `loss` pour ce qui manque. Toujours l'icône d'abord, puis le texte.
- Une durée de focus à côté du sablier : le nombre de minutes seul, « 19 », « 90 » (`focusNum`), jamais
  « 19 min de focus » ni « 6 min sur 25 min ». Dans une phrase, elle garde son unité (« encore 19 min »),
  et les choix de durée aussi (« 25 min », « 1 h »).
  La pastille au-dessus du chantier dans la cité suit la même règle et le même dessin
  (`kingdom_view.gd`, section « Étiquette du chantier en cours », couleurs recopiées de theme.ts).
- Une phrase d'aide tient sur une ligne et ne répète pas un chiffre déjà affiché au-dessus
  (« La maison sera finie pendant ce focus. »).
- Un gain s'écrit avec son signe : « +5 », « +3/h ».
- Le récap de la cité (`CityRecap`) : toucher le cadran ou la ligne du haut l'ouvre juste dessous, à la place
  du fil du palier. Une rangée par matière (le stock, ce qui la produit en icône et nombre, le gain par heure en jade),
  puis les habitants et ce qui les loge, et une ligne courte sous chaque groupe. Rien d'autre.
- Au retour dans l'appli après 30 min ou plus, une bulle sous le palier dit ce qui a poussé :
  « Pendant ton absence » puis les gains en jade (`Stat` avec `tone="gain"`). Elle passe après les autres bulles
  (fin du focus, calamité), seulement à l'accueil, et s'en va au bout de 5 s (`kingdom/away.ts`).

## Les boutons

- `PrimaryButton` : la pilule dorée à plat, libellé en capitales espacées (le bouton les met). Une seule par écran.
  56 de haut, 64 avec `large` (l'écran du premier lancement). Ni dégradé ni halo.
  `sub` : une ligne en petit dessous, sans chiffre déjà affiché ailleurs (« Tes applis se bloquent », « 2 chantiers »).
  On ne met pas la durée dans le libellé.
  Désactivé, elle devient une pilule vide au filet doré en pointillés : jamais un or terni,
  et jamais le même aspect qu'un bouton secondaire.
- `SecondaryButton` : tout le reste (« Plus tard », « Arrêter », « Passer »). 52 de haut. `tone="loss"` pour arrêter
  ou perdre. `tall` : 56 de haut, à côté du bouton principal. Sur la cité, comme un anneau (aplat léger, filet fin) ;
  dans un panneau, la teinte des cartes.
- `ActionRow` : le bas d'un panneau qui lance un focus, « Plus tard » (ou « Retour ») à gauche et le bouton
  principal à côté, à la même hauteur. Placer, Améliorer et Reprendre l'utilisent.
- `CalamityPill` : la petite pilule de la calamité, sous la pilule du palier : le même verre au bord de braise
  (`Pill tone="loss"`), la spirale, une ligne, puis dès le présage « · [sablier] 10 » en braise. Jamais le nom de
  la calamité. Elle ouvre le panneau du présage, dont la tête a la spirale en braise (`SheetHead ring="loss"`).
- `TopBar` : en haut d'un écran où l'on choisit dans la cité, le disque retour à gauche et une petite pilule
  centrée avec une icône et une consigne courte (« Touche une case libre »). Pas de phrase longue.
- Une pilule qui ouvre un encart juste dessous porte le chevron (retourné quand l'encart est ouvert) ;
  une pilule qui ouvre un panneau porte la flèche.
- `IconButton` : un anneau de 48, jamais une icône seule à toucher. Sur la cité, un filet fin et un aplat
  léger (pas de verre) ; dans un panneau, la teinte des cartes.
- `RingButton` : un grand anneau et son nom dessous en capitales (« BÂTIR »). `primary` filet et aplat dorés,
  `plain` filet fin, `dashed` une amélioration, `loss` filet et icône en braise ; `count` le petit nombre doré en
  haut à droite.
- `Ring` : le même anneau, qu'on ne touche pas. En tête d'un panneau (56), par `SheetHead`.
- `Gauge` : le cadran de la Menace, anneau fin, arc doré depuis le haut, nombre au milieu.
- `UpMark` : la marque des bâtiments qu'on peut améliorer, une petite flèche dorée sur un point de lumière.
  La même que dans la cité (`game/ui/fleche-amelioration.png`, une seule image pour le jour et la nuit).
- `Progress hair` : le fil d'or d'un point sur un filet fin (le palier en haut de l'accueil, le focus, les scènes).
  La barre de 4 reste dans les panneaux (un chantier, le prochain palier).
- `Choices` : une rangée de choix de 52 de haut, un seul choisi (bord doré).
- `HoldRing` : le grand anneau qu'on maintient (132), son icône dans un anneau `primary` de 96, son nom dessous. Un seul
  usage : la dernière brique d'un chantier fini (`docs/derniere-brique.md`). Jamais pour une action qu'un appui suffit à faire.
- `StepDisc` : un jalon du chemin des paliers, à plat. `done` l'anneau doré coché, `here` le palier atteint
  (plus grand, en or plein comme le bouton principal), `next` en pointillés avec un cadenas.
  Entre deux jalons, `Progress vertical`.
- `Check` : la coche d'une rangée qu'on choisit, en or plein ; vide, un anneau au filet doré.
- Toute zone qu'on touche fait au moins 48 de haut.

## Les icônes

Toutes viennent de `ICON_PATHS` (kit/Icon.tsx), au trait fin sur une grille de 24, avec leur lueur.
Quatre tailles : 18 dans un badge, 22 dans une pilule ou un disque, 30 dans une carte, 36 en grand.
Dans un anneau, l'icône fait un peu moins de la moitié de l'anneau (26 dans l'anneau de 56 d'une tête de panneau).
`color` seulement pour dire quelque chose : jade pour un gain, braise pour un manque, gris pour un bâtiment
pas encore débloqué. Une nouvelle icône se dessine dans le même esprit (trait seul, pas de remplissage)
et s'ajoute à la planche de la vitrine.

## Les espacements

4, 8, 12, 16, 20, 24 (`space.xs` à `space.xxl`). Les panneaux ont 24 de marge sur les côtés (comme Bâtir)
et 12 entre leurs rangées. Les écrans gardent 16 de marge sur la cité.

## Avant de dire qu'un écran est fini

1. Il n'utilise que des pièces du kit (pas de couleur ni de taille écrite à la main).
2. Vérifié sur le Pixel, de jour et de nuit (le choix est dans le panneau de test).
3. Captures regardées en taille réelle, zoomées : rien qui dépasse, rien de décalé, mêmes couleurs
   pour les mêmes pièces.
