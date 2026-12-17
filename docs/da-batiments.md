# Une seule famille de bâtiments

Demande de Steven, 10 décembre 2026 : les modèles 3D des bâtiments divergent (style, couleurs), et une
amélioration n'a pas l'air de prolonger le bâtiment qu'elle remplace. Ce document contient le prompt que
je déroule, les mesures de départ, et le processus pour refaire la famille sans retomber dans le même piège.

État : **Steven a choisi la direction B le 10 décembre.** Kit écrit, famille dessinée sur une planche
(`art/da-batiments/famille.jpg`) et validée. Logements, ateliers, jardin et ruines sont **branchés dans `game/` depuis le
14 décembre** (accord de Steven), avec les six variantes de maisons et les trois jardins de `tools/blender/famille_variantes.py`,
que le jeu choisit selon le bâtiment (`KingdomView.variant`). Les modèles viennent des cuissons validées, copiées telles
quelles. Suite : images par seconde sur le Pixel, icônes de Bâtir, retirer les anciens modèles du paquet.

**14 décembre, suite : Babylone émaillée.** Steven trouve les modèles génériques. Parmi trois nouvelles directions
(page https://claude.ai/artifact/JfgP9vtm6rs8CTHz7QiwMF, images et prompts dans `art/da-v2/`), il choisit A : des créneaux
en escalier, de la brique émaillée lapis et des lions dorés par-dessus la famille B, la tour comprise.
Le choix de la couleur de l'émail par le joueur est décidé mais remis à une deuxième version : une seule couleur pour toute
la cité, payée en joyaux. La première version sort en lapis, sans réglage (essais de couleurs : `tools/da-batiments/emaux.py`).
Planche de la famille à valider : `art/da-v2/famille-nette.jpg` (tâches dans `art/da-v2/famille.json`). Règle : maison en
argile nue, maison de brique avec un filet, villa avec un bandeau et la porte encadrée, palais ivoire aux arches cernées ;
créneaux sur le grand mur des ateliers, jamais d'émail ; la tour porte une bande de lions un étage sur trois.
Dosage du bleu sur les palais : « mélangé », choisi par Steven. Un modèle de palais sur trois porte la frise aux lions
(le palais à kiosque, `palais-c`), les deux autres un filet lapis et leurs trois arcs cernés.

**La couche Babylone (14 décembre) : `tools/blender/babylone.py`.** Steven a validé le pilote (maison et palais dans le
jeu) et choisi les arêtes nettes : « ok pour le pilote, arêtes nettes ». Le script importe `famille.py` et
`famille_variantes.py` sans les toucher et recuit toute la famille sous les mêmes noms de fichiers (`famille-*.glb`) :
logements et variantes, ateliers, jardins, cours, ruines. Il ajoute trois pièces : les créneaux (merlons à trois marches
sur le bord du toit, 42 triangles chacun, toujours à arêtes vives), l'émail (briques lapis `#3c4496`, en petits rangs
pour un filet ou un arc) et la frise (le mur de l'étage repeint à fleur, des lions d'or entre les fenêtres ; le lion est
une image, `tools/blender/babylone_lion.png`, refaite par `tools/da-batiments/lion.py`). Arêtes nettes par défaut : tous
les arrondis à 40 %, un segment de moins (`--doux` rend les arrondis de la famille). Cuissons à part dans
`tools/blender/bakes/babylone/`.
La règle telle qu'elle est construite : maison en argile nue ; maison de brique, un filet lapis sous les créneaux (à la
jonction des étages il aurait coupé le cadre de la porte) ; villa, le bandeau de l'étage et le cadre de la porte en
lapis, sans rosaces (illisibles sur 16 cm, et un étage bleu l'aurait rendue plus riche que deux palais sur trois) ;
palais, bandeau et trois arcs, ou la frise pour `palais-c`. Ateliers : des créneaux sur le grand mur de la scierie et
de la carrière, jamais d'émail. Ruines : la ruine du palais garde bandeau et arcs en lapis, sans morceau de frise ; un
gravat de brique sur deux est lapis dans la ruine de la maison de brique. Ces deux écarts avec la planche (pas de
rosaces, pas de frise dans la ruine) sont signalés à Steven, sans réponse encore.
La tour et le rempart se font dans le jeu, sans recuire : `tools/da-batiments/brancher_babylone.py <dossier du jeu>`
ajoute à `scripts/models.gd` une ceinture de lions (`_add_lion_bands`, une surface de plus dans `tower_body`, un étage
sur `BAND_EVERY`, la tuile `textures/babylone_frise.png` faite par `tools/da-batiments/frise_tour.py`) et remplace dans
`scripts/kingdom/rampart.gd` les créneaux par des merlons à trois marches (`_merlon`). Il se relance sans dégât.
Les essais se rendent dans une copie du jeu, `C:\dev\babylone-game` :
`blender -b --factory-startup -P tools/blender/babylone.py -- --out C:/dev/babylone-game/models`, puis
`Godot --headless --path C:/dev/babylone-game --import`. Les vitrines (toute la gamme, ateliers, ruines) :
`tools/da-batiments/vitrine_babylone.py`. Captures dans `art/da-v2/nette/` (le pilote : `art/da-v2/pilote/`).
Ce que l'essai a appris : des merlons aux arêtes lissées fondent en petits cônes, il les faut vives ; un vrai biseau les
triplerait. Triangles, comptés dans les fichiers, face aux modèles du jeu : maison 2 760 (+10 %), maison de brique
3 560 (-3 %), villa 4 130 (+3 %), palais 4 900 à 5 520 (+4 à +7 %), ruines -12 %. Les arêtes nettes paient presque les
créneaux.
**Branché dans `game/` le 14 décembre**, à la demande de Steven (« un sur trois, branche dans le jeu maintenant ») :
les 24 modèles `game/models/famille-*.glb` et leurs textures, `game/textures/babylone_frise.png`, la ceinture dans
`scripts/models.gd` (un étage sur trois, son choix) et les merlons dans `scripts/kingdom/rampart.gd`, par-dessus le plan
en éventail. L'export du paquet passe, le jeu tourne sans erreur de script. Commité le même jour (c73c0a6).
Pour refaire : `babylone.py --out game/models`, la tuile dans `game/textures/`, `brancher_babylone.py game`, un import
Godot. Écrire dans `game/` renvoie la cité sur le téléphone si `npm run mobile` tourne : tout poser d'un coup.
La tour a changé le même jour (une autre session, commit 76651ca) : un maillage par étage, `tower_floors`, et la
ceinture se pose étage par étage (`_add_lion_bands(out[i], tower, i)`). `brancher_babylone.py` suit : appliqué aux
scripts commités, il redonne ceux du jeu.
**Depuis les âges (16 décembre)**, la ceinture ne vient qu'à l'âge du lapis : `Models.lion_arrays` la calcule,
`KingdomView._dress` la pose avec le filet de la rampe, par morceaux de huit étages. Les mêmes lions gardent les portes
(`Rampart._great_tower`). Ne plus relancer `brancher_babylone.py` sur `scripts/` : il chercherait l'ancien code.
**Mesuré sur le Pixel le 14 décembre** (version dev, vue d'accueil, médiane des fps du jeu, téléphone tiède : 39 °C,
bridage 1, donc plus bas qu'à froid). Cité d'un an (104 bâtiments, tour de 136 étages), ancienne tour en un bloc :
34 de jour et 31 de nuit sans Babylone, 34 de jour avec. Babylone ne coûte rien de mesurable. Le jeu du soir (Babylone,
éventail, tour par étage) : 37 de jour, 33 de nuit, 42 sans la cité, 38 sans le flou. Cité de Steven (10 bâtiments,
11 étages) : 52 de jour, 46 de nuit, contre 51 et 45 avant Babylone à la même chaleur.
Ce que ça dit : la tour par étage retire les trois quarts des triangles et ne rend que 3 images par seconde, donc les
triangles ne sont pas le frein d'une grosse cité. Alléger les créneaux ne rapporterait rien. Pour le poids : la
ceinture ajoute 240 à 270 triangles par étage ceint, les merlons font plus du tiers des triangles d'une maison.
Script et relevés : rien de gardé dans le dépôt, la méthode est dans la mémoire (tests de perf sur le Pixel).

## Le prompt

> Tu es directeur artistique d'un city-builder mobile situé à Babel. Huit bâtiments, une tour. Tu juges la
> famille, jamais un modèle seul.
>
> **Ce que tu regardes**
> 1. Les modèles tels qu'ils sont dans le jeu : même caméra, même lumière, même échelle, côte à côte.
> 2. La tour : c'est elle la référence, tout le reste est sa ville.
> 3. `art/bible/04-minimal/heros-v2-jour.jpg`, la référence visuelle du moment.
>
> **Ce que tu notes, bâtiment par bâtiment**
> 1. Forme : arrondi des bords, épaisseur des murs, bord du toit. Est-ce la même main ?
> 2. Matière : combien de matières, et sont-elles partagées avec un voisin ?
> 3. Couleur : écart avec la tour et avec la maison, mesuré en Lab, pas à l'œil.
> 4. Détail : lisse ou chargé de joints et de veines ?
> 5. Échelle : taille des portes et des fenêtres par rapport aux habitants.
> 6. Accents : quelles couleurs vives, combien, et veulent-elles dire la même chose partout ?
> 7. Filiation : en passant du niveau 1 au niveau 2, qu'est-ce qui reste ? Il faut au moins trois signes.
> 8. Lecture : reconnaît-on le bâtiment en silhouette noire, à la taille d'un ongle ?
>
> **Ce que tu proposes**
> Trois directions vraiment différentes, pas trois réglages de la même. Chacune répond à trois questions :
> quelle est la règle commune à tous ? Qu'est-ce qui change quand on améliore ? Qu'est-ce qui distingue un
> atelier d'une habitation ? Montre chacune sur la famille entière et dans la cité. Recommande-en une.
>
> **Ce que tu ne touches pas**
> Les emprises au sol, la porte sur +z, les coûts, la tour, la lumière. Pas de teinte vive (la
> palette est douce), pas de blanc pur. Le téléphone impose environ 5 000 triangles et une texture de 1 024
> par bâtiment.
>
> **Ce que tu ne fais pas**
> Aucun modèle payant avant le choix. Aucun bâtiment dessiné seul : toujours à côté de la tour et de ses
> frères. Ne dis jamais que c'est proche de la maquette sans l'avoir mise à côté.

## D'où vient la divergence

Chaque bâtiment est né d'une image différente : la maison d'une maquette du désert, la maison de brique et
la villa d'une planche sur fond rose, le palais et la carrière de leurs icônes. Chacun a ensuite reçu sa
propre teinte à la cuisson. Les retouches de texture du 8 décembre ont rapproché les couleurs, pas les
formes.

## Les mesures de départ

Couleur propre des murs, lue sur les textures (sans la lumière). L'écart est un ΔE en Lab : sous 8, deux
murs passent pour la même matière ; au-dessus de 15, ce sont deux matières.

| Bâtiment | Mur | Écart avec la tour | Hauteur en jeu |
| --- | --- | --- | --- |
| Tour | `#b87e4c` | 0 | |
| Maison | `#977350` | 15 | 1,4 m |
| Maison de brique | `#af8269` | 16 | 2,0 m |
| Villa | `#b28c60` | 11 | 2,4 m |
| Palais | `#bbaa95` | 30 | 4,0 m |
| Four | `#8a7e59` | 24 | 1,5 m |
| Carrière | `#b6afa2` | 36 | creusée |
| Scierie (bois) | `#6a5340` | 31 | 1,1 m |

Le bois de la scierie et le marbre de la carrière ne sont pas de l'argile : leur écart est normal. Le
problème est ailleurs : le bois n'a pas la même teinte à la scierie, à la grue et sur les chantiers, et
aucun mur de la ville n'est de la couleur de la tour.

Mesures refaites avec `python tools/da-batiments/couleurs_murs.py`.

Autre fait qui pèse : dans une partie simulée d'un an, 44 bâtiments sur 70 sont des palais. Le style du palais
devient celui de la ville.

## Les trois directions

Page avec l'avant/après : https://claude.ai/artifact/6ocWSembd32vWb1CiDRCFB. Images et prompts dans
`art/da-batiments/` (`propositions.json`, premiers essais dans `essais/`, captures du jeu dans `avant/`).

- **A, filles de la tour** (recommandée). Argile ocre, bord de toit en pierre beige, quelques briques
  apparentes, portes encadrées de pierre. Améliorer ajoute un étage en retrait et un filet lapis ; la villa
  devient une petite ziggurat. Risque : une ville trop ocre.
- **B, la maison qui grandit**. Le cube arrondi, les bouts de poutres, la cour, la porte bleue. Améliorer
  change la matière : argile, brique, pierre ivoire. Risque : trois matières, la divergence peut revenir.
- **C, la cité des coupoles**. Murs ronds à la chaux crème, coupoles pointues. Améliorer ajoute des coupoles.
  Risque : la ville se détache de la tour, et tout est à refaire.

Fabrication proposée : Blender, avec les outils de la tour (`tools/blender/models.py`), les mêmes pièces pour
tous, sans crédit Meshy. Avec Meshy : 8 bâtiments et 3 ruines à 30 crédits, soit 330 sur 670. Le pilote
tranche.

## Le kit de la direction B

La règle : une silhouette qui grandit, une matière qui s'ennoblit, toujours à partir du sol.

### Matières et accents

| | Teinte | Où |
| --- | --- | --- |
| Argile | `#b87e4c` | celle de la tour, sur tous les murs |
| Brique | `#a96a48` | bas de la maison de brique et de la villa, four. Joints à peine marqués |
| Pierre ivoire | `#cdb387` | palais, carrière. La même partout (`#d8c3a0` sur la planche, trop blanc dans la lumière du jeu) |
| Bois | `#7f5a3c` | poutres, planches, rondins, grue, échafaudages : une seule teinte |
| Porte | `#6f86a3` | bleu gris, la même sur tous les logements : c'est la marque de la famille |
| Toile | `#dcc9a3` | auvents |
| Feuillage | `#a0a178` | celui des palmiers du jeu |
| Or éteint | `#b89d65` | palais seulement : le dôme et le bout des poutres |

Rien d'autre : pas de marbre blanc veiné, pas de bandeau de briques bleues, pas de bande blanche.

### Pièces, en mètres du jeu

| Pièce | Cote |
| --- | --- |
| Mur | 0,16 d'épaisseur, arêtes arrondies de 0,05 |
| Bord de toit | boudin de 0,16 de haut, dépasse de 0,06 (villa et palais : 1,4 fois plus épais) |
| Porte | 0,80 × 0,42, cadre de 0,07. Un habitant fait 0,80 |
| Fenêtre | 0,32 × 0,24, le haut arrondi à partir de la villa |
| Poutres | rondes, 0,10 de diamètre, une tous les 0,28 (0,60 pour la villa et le palais), dépassent de 0,12 |
| Muret de cour | 0,46 de haut (0,55 pour la villa et le palais), ouverture de 0,46 (0,62) |
| Brique | rangs de 0,125, briques de 0,30 |

### Volumes

| Bâtiment | Au sol | Haut | Garde du précédent | Ajoute |
| --- | --- | --- | --- | --- |
| Maison | 1,8 × 2,15 | 1,5 | | cube, cour, poutres, porte bleue |
| Maison de brique | 1,8 × 2,15 | 2,1 | tout | bas en brique, chambre sur le toit, auvent |
| Villa | 3,6 × 4,1 | 2,6 | les signes de la maison | un étage, palmier, bassin, muret en brique |
| Palais | 3,6 × 4,1 | 2,6, dôme à 3,4 | le volume, la cour, les poutres | pierre ivoire, trois arches, dôme |

Les ateliers prennent l'argile, le bord de mur et les poutres. Ils n'ont ni porte bleue ni toit plat : c'est ce
qui les distingue des logements. La scierie garde sa lame qui tourne, la carrière sa grue animée.

Les ruines sont les mêmes bâtiments tombés : même emprise, même cour. La cour de la ruine de brique est en
argile, comme celle de la maison (la planche la montre en brique, à corriger sur le modèle).

### Décidé

10 décembre, Steven : planche validée, et le palais reste **tout en ivoire**, comme sur la planche (j'avais
recommandé l'étage en argile, écarté).

### Les quatre logements (10 décembre)

Maison et maison de brique : validées par Steven (« oui »). Villa et palais : validés aussi (« oui, passe aux ateliers et au jardin »). Tout est
fait dans Blender avec le kit, sans crédit Meshy, et posé dans une **copie** du jeu ; `game/` n'a pas changé.

- Modèles : `tools/blender/famille.py`. Triangles : 2 808, 4 124, 4 426 et 5 190 (anciens : 5 046, 3 959, 6 056, 4 959),
  texture de 1 024.
- Scripts du jeu : `tools/da-batiments/brancher_famille.py <dossier du jeu>`, rejouable. Il branche les modèles et règle
  ce qui s'y accroche : pots et toiles, ombres de contact, hauteur des échafaudages, coupe des chantiers
  (`Models.FAMILY`), coin de toit arraché, gravats du palais, nuit des chantiers (ils restaient orange).
- Captures : `art/da-batiments/pilote/`, avec une cité simulée d'un an (`tools/cite-sim`, 42 palais).
- Écart de l'argile avec la tour (ΔE) : 2,5 à 2,8, contre 11 à 16 avant.
- Chaque fenêtre s'allume à son heure (`VITRES`), et non tout le bâtiment d'un coup.
- Les palais se ressemblaient trop dans une grande cité : leur cour et leur toit changent selon l'id (`_details`).

Pas encore fait : fps sur le Pixel.

### Les ateliers et le jardin (10 décembre)

Modelés avec le même kit, branchés par le même script. Validés par Steven (« oui, fais les trois ruines »).

- **Scierie** : un mur d'argile et son bord de toit, un auvent de planches, la lame dans sa fente. Elle fait face à la
  caméra d'accueil, sa cour à côté (`_work_rot`) ; le scieur d'un côté de la lame, les grumes de l'autre.
- **Briqueterie** : le four en ruche au milieu d'une cour fermée, la bouche vers l'ouverture, allumée la nuit.
- **Carrière** : la même fosse (ouverture, profondeur) en trois gradins ivoire au lieu de deux en marbre gris, la même
  grue animée, et un mur d'argile en équerre au fond du lot, jamais devant la fosse (`_around`). La pierre de la fosse
  est plus claire que celle du palais (`#ecd2a4` avant cuisson) : elle est presque toute à l'ombre.
- **Jardin** : la cour d'une maison, plantée, une vasque au milieu. Il remplace la forme faite en code.
- **Les cours** (`famille-cours.glb`) : planches, grumes, briques crues et cuites, blocs. Plus de dalle de terre battue
  dessous ; elles font maintenant une ombre portée.
- Triangles : scierie 1 944, briqueterie 1 834, jardin 2 073, carrière 1 878, cours de 756 à 1 616.
- ΔE : argile 2,1 à 3,8, brique du four 6,8, blocs de pierre 1,1.
- Très abîmée, la carrière garde sa grue entière : le morceau arraché la laissait en l'air.
- Un objet de moins de 0,25 m de haut fait une ombre hachurée (limite de SunMap) : plus haut, ou posé à plat.

Les petits jardins clos que la ville plante seule dans ses trous (`_enclosed_garden`) restent faits en code.

### Les ruines (10 décembre)

Huit au lieu des trois de la planche : la villa et les ateliers tombaient en blocs épars aux anciennes couleurs, le
jardin devenait une maison en ruine. Branchées par le même script, verdict de Steven attendu.

- Une ruine est posée comme le bâtiment debout (même place, même sens, `_xform`) et non plus tournée au hasard. Un atelier
  a aussi sa cour en désordre ; la carrière couvre tout son lot d'un seul modèle, sa fosse comblée (`KingdomView.RUINS`).
- `mur_casse` (famille.py) fait tous les murs d'un seul tenant, à partir d'un chemin et de hauteurs. L'argile et la pierre
  cassent en vagues douces, la brique par rangs entiers. Des murs unis par booléen cuisaient en noir aux angles ; deux pièces
  croisées à la même hauteur aussi.
- Triangles : maison 2 546, maison de brique 2 652, villa 4 982, palais 5 861, jardin 2 070, scierie 1 510, briqueterie 2 806,
  carrière 3 402 ; cours 372 et 848. Les anciennes ruines : 3 776, 3 803 et 4 881.
- ΔE avec le même bâtiment debout : 0 à 3,8 (villa 8,4 : il lui reste plus de brique que d'argile, les matières sont les mêmes).
- Vues de jour, de nuit, dans les deux sens, et avec la trace des quatre calamités (`RuinMarks`).
- `ruine-brique.glb` et `ruine-marbre.glb` ne servent plus une fois la famille branchée ; `ruine.glb` sert encore à l'ancien
  jeu (`map_view.gd`).

### Les maisons assemblées (16 décembre)

Steven a refusé les villas identiques alignées (« un truc un peu plus organique et hétérogène »). Une maison n'a donc plus de
modèle à elle : le jeu l'assemble avec un kit de 45 pièces, et aucune ne ressemble à une autre.

- **Le kit** : `tools/blender/pieces.py` cuit `game/models/kit-maisons.glb`, une seule texture pour toutes les pièces : pans de
  mur et fenêtres (étirés en largeur et en hauteur), bords de toit, porte, créneaux, filet d'émail, toiles, treilles, plantes,
  étal, bassin, coupoles. Ce qui se teinte est cuit en blanc cassé ; l'alpha du sommet dit comment (voir l'en-tête du fichier).
  `blender -b --factory-startup -P tools/blender/pieces.py -- --out game/models --tex 2048 --samples 48`
- **L'assembleur** : `game/scripts/kingdom/homes.gd`. L'id d'une maison fixe sa parcelle, ses teintes et la suite de ses gestes
  (une pièce, un étage). Son niveau dit jusqu'où la suite est jouée : la même maison grandit, elle n'en devient pas une autre.
- **Ce qui l'entoure se voit** (`near`) : jardin, de la verdure ; marché, des toiles et un étal ; fontaine, un bassin et le filet
  lapis ; statue, des créneaux, puis la coupole au niveau 4.
- **Les teintes sont multipliées telles quelles** : le rendu Compatibility calcule sur les couleurs brutes. Les convertir en
  linéaire donnait des murs rouge sombre.
- **Le coût** : les maisons d'un carré de 16 m ne font qu'un maillage (`_draw_homes`), monté sur plusieurs fils. Sur PC, cité d'un
  an : 189 dessins contre 184 avant, 615 000 triangles contre 571 000. Un chantier, une maison abîmée, une ruine ou le fantôme de
  pose gardent leur maillage à part. Chaque maison tremble seule : son pied est dans UV2 (`tremor.gdshaderinc`).
- Les anciens modèles de logement (`famille-maison`, `-brique`, `-villa`, `-palais`, leurs variantes et leurs ruines) ne servent
  plus à l'appli. Ils sont encore dans `game/models`, pour l'ancien jeu et les outils.

### Les niveaux d'atelier (14 décembre)

Un atelier amélioré change de modèle, comme la maison devient maison de brique (Steven : « je préférais faire des
évolutions de modèles 3D », puis « oui, branche-les dans le jeu »). Trois modèles par atelier, pas un de plus :

- **Niveau 1** : le modèle de la famille, en argile.
- **Niveau 2** : la brique monte du sol. La scierie prend deux ailes et un grand toit de planches, le four une cheminée
  et un enclos de brique, la fosse une margelle de brique coiffée d'argile.
- **Niveau 3 et tous les suivants** : la pierre ivoire. La scierie devient une halle à trois arches, le four monte sur
  un pied de pierre dans un enclos crénelé, la margelle de la fosse est en pierre avec des piliers aux angles.

Même emprise, même cour, même lame et même grue : seule la silhouette grandit. Toujours des ateliers : ni porte bleue,
ni émail, ni toit en terrasse.

- Modelés dans `tools/blender/evolutions.py` avec les pièces de `famille.py` et les arêtes nettes de `babylone.py`.
  Sorties : `famille-scierie-2/3`, `famille-briqueterie-2/3`, `famille-carriere-2/3`. La carrière a deux nœuds : `fosse`
  (tout d'un bloc, pour le chantier et la carrière abîmée) et `fosse_fixe` (sans la flèche, la corde ni le bloc, que le
  jeu anime).
- L'appli envoie `lvl` quand il dépasse 1 (`citySnapshot`), le jeu choisit le modèle dans `KingdomView._level_mesh`.
  Un modèle qui manque : le jeu garde celui du niveau 1.
- La fumée du four part du haut de sa cheminée, plus haute à chaque modèle (`kiln_tops`). Sa lueur reste au sol.
- En chantier, l'atelier a déjà son nouveau modèle : fondations, murs coupés (`cut` dans `Models.FAMILY`), puis toit.
  Une carrière qui prend un niveau garde sa fosse ouverte : sa grue est démontée, la margelle monte à mi-hauteur.
- Abîmé, même suie et mêmes fissures. Le four très abîmé perd un morceau de dôme sur l'épaule, jamais sous la cheminée
  (`bite`) : au sommet, elle restait en l'air.
- Triangles : scierie 4 122 et 4 248, briqueterie 1 976 et 3 540, carrière 2 566 et 4 066.
- Pas encore fait : la ruine d'un atelier amélioré est celle du niveau 1.
- Le banc d'essai (`tools/niveaux-atelier`) : `etats.test.ts` écrit des cités avec chaque état, `brancher.py` puis
  `banc.py` les rendent dans une copie du jeu.

## Le processus

Une étape ne commence que quand la précédente est validée.

1. **Choisir la direction.** Steven, sur la page des propositions.
2. **Écrire le kit.** Une planche unique : le mur, le bord de toit, la porte, la fenêtre, la poutre, le
   bandeau, l'escalier, l'auvent, avec leurs cotes et leurs couleurs. Tout bâtiment se fait avec ces pièces.
3. **Dessiner la famille en une seule image.** Les huit bâtiments, les trois ruines et la tour, sur la même
   planche. Validée par Steven avant tout modèle.
4. **Un pilote : maison et maison de brique.** C'est la paire la plus vue. Faite, posée dans le jeu,
   photographiée à côté de la tour, jugée. On corrige le kit ici, pas plus tard.
5. **Le reste, un par un** : villa, palais, briqueterie, scierie, carrière, jardin, puis les ruines.
6. **Contrôle de la famille** après chaque bâtiment (liste ci-dessous), sur la même planche que l'audit.
7. **Ce qui suit les modèles** : icônes de Bâtir, peintures et jardinets (`town_ground.gd`), coupe des
   chantiers, bâtiments abîmés, vues de la fiche Play Store.
8. **Pixel** : images par seconde, puis commit.

## Le contrôle

Un bâtiment entre dans le jeu s'il passe tout :

- [ ] Son mur est à moins de 8 de ΔE de la matière du kit.
- [ ] Il n'utilise que les matières et les accents du kit.
- [ ] Sa porte fait la taille d'un habitant (0,8 m), à 15 % près.
- [ ] Amélioré, il garde au moins trois signes du bâtiment d'avant.
- [ ] Sa silhouette noire se reconnaît à 48 px.
- [ ] De nuit, abîmé et en chantier, il tient encore.
- [ ] Posé à côté de la tour et de tous ses frères, rien ne saute aux yeux.
