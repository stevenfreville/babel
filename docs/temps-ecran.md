# Calamités contre le temps d'écran : piste à intégrer

7 décembre 2026. Notes d'une séance de recherche d'idées, à reprendre dans ce projet. Les grandes décisions d'intégration sont prises (voir « Décisions » plus bas). `game-design.md` décrit encore l'ancien jeu.

## L'idée en une phrase

Tu bâtis ta cité en bloquant tes applis. Si tu scrolles trop, les calamités s'abattent sur elle.

## D'où ça vient

Steven veut une nouvelle appli pour réduire le temps d'écran, qui donne vraiment envie : une progression, la peur de perdre ce qu'on a construit, la curiosité de découvrir de nouveaux visuels. Calamités a déjà la cité, la tour, les calamités, les présages et le fond d'écran animé sur Android. Plutôt que de repartir de zéro, on s'en sert comme base.

## Ce qu'on a appris en chemin

**Ce qui est trop faible.** Les récompenses passives ne motivent pas : une case qui reprend ses couleurs, une étoile qui s'allume, un morceau de tableau, une carte à collectionner. Personne n'y tient, et en perdre une ne fait rien ressentir.

**Ce qui est fort**, et pourquoi :
- **On choisit quoi construire,** donc la cité est vraiment à soi.
- **Bloquer ses applis devient le geste de construire :** une action qu'on lance soi-même, pas un compteur qui tourne en fond.
- **Une calamité est un événement :** le feu, le séisme, des maisons détruites. Ça se voit et ça fait peur.

**Les règles posées par Steven :**
- **Un mécanisme très simple.** C'est une appli pour passer moins de temps sur son téléphone : elle ne doit pas devenir un jeu qui en prend.
- **On ne mesure que le temps d'écran.** Pas de pas, pas de sport, pas de ménage, aucune action à faire dans la vraie vie.

## Le marché (vérifié le 7 décembre)

- **Bloquer pour construire existe déjà :** [Focus Kingdom](https://apps.apple.com/mx/app/focus-kingdom/id6762085398), [Focusity](https://apps.apple.com/app/id6776654515), [Focus & Mindfulness](https://apps.apple.com/us/app/-/id1453085205), et [MindDoom](https://apps.apple.com/ca/app/minddoom/id6752542846) avec son île à dinosaures.
- **Aucune n'utilise des catastrophes pour punir le scroll.** Chez Focus Kingdom, le royaume « dépérit », c'est tout. Les calamités sont notre différence.
- **Gagner du temps d'écran avec des pompes ou des pas :** une vingtaine d'applis quasi identiques, sans univers. On n'y va pas.

## Les deux règles

**1. Bloquer = construire.**
Tu lances un chantier : tes applis sont bloquées pendant sa durée (par exemple 30 min, 1 h, 2 h). Plus le chantier est long, plus ce qu'on bâtit est grand. Si tu ouvres une appli bloquée, le chantier s'arrête.

**2. Scroller = attirer le malheur.**
Le temps passé sur les applis choisies fait monter la Menace. Le ciel s'assombrit, un présage prévient, puis la calamité frappe et détruit des bâtiments.

Deux façons de déclencher la calamité :
- **A. En direct (recommandé) :** la Menace monte pendant qu'on scrolle. Le présage arrive en notification au moment même où on craque (« un orage se forme sur ta cité »). Si on continue, la calamité frappe.
- **B. Le soir :** si la limite du jour est dépassée, une calamité tombe dans la nuit. C'est plus simple, mais ça arrive trop tard pour arrêter le scroll.

**La curiosité :** de nouveaux bâtiments se débloquent par paliers, avec leur silhouette visible avant, et la cité passe du village à l'empire. La tour monte.

**Le rappel permanent :** sur Android, le fond d'écran animé montre la cité, et le ciel qui s'assombrit, chaque fois qu'on prend son téléphone. Sur iPhone, l'écran de blocage peut jouer ce rôle.

## Ce que Calamités a déjà et qui sert

| Dans Calamités | Ce que ça devient |
|---|---|
| La Menace (section 11) | Elle monte avec le temps de scroll |
| Les présages, 1 h avant (section 15) | L'alerte pendant qu'on scrolle |
| Les calamités ciblées (section 12) | La punition, visible dans la cité |
| La tour et la cité qui montent (sections 5, 10) | La progression, nourrie par le temps bloqué |
| La partie longue en temps réel (section 4) | Le rythme naturel de l'appli |
| Le fond d'écran animé Android (section 26) | Le rappel à chaque prise en main |
| L'absence rejouée au retour (section 16) | Le point du matin : ce qui s'est passé pendant qu'on vivait |

## Le point de friction : tranché

Calamités était conçu comme un vrai jeu : des sessions de 2 à 5 minutes plusieurs fois par jour, des bonus d'étage à choisir, des reliques, des bâtisseurs et des prêtres à répartir. Trop pour une appli qui veut réduire le temps d'écran. Les réponses de Steven (7 décembre) :

1. **Un seul produit.** Calamités devient l'appli temps d'écran.
2. **Le moins possible à l'écran.** Le seul vrai choix : quoi construire au lancement d'un chantier.
3. **Les bâtisseurs construisent un bâtiment ou un étage de la tour.** On les voit travailler sur le chantier choisi pendant la session de focus, mais on ne les compte plus et on ne les répartit plus.
4. **Pas d'effondrement total, seulement des pertes.** Des bâtiments en ruines, un étage de tour au plus, et tout se reconstruit.
5. **L'utilisateur choisit ses applis,** et règle sa limite du jour.

## Décisions (7 décembre)

- **Un seul produit : Calamity.** Calamités devient l'appli de temps d'écran Calamity (nom choisi le 7 décembre, après « Scroll Kingdom » comme nom de travail, trop proche du concurrent Focus Kingdom). Sous-titre proposé pour les stores : « Scroll less, save your city ». Le jeu complet reste dans l'historique git, en pause.
- **Technique : une appli Expo avec la cité Godot dedans.** On reprend les modules de blocage d'Unfried (`expo-app-blocker`, `expo-usage-stats`, extensions Screen Time sur iPhone), et la cité Godot s'affiche dans l'appli grâce à [@preeternal/react-native-godot](https://github.com/Preeternal/react-native-godot), un fork maintenu de la lib de Born, sur Godot 4.7.2. Test réussi sur le Pixel le 7 décembre (voir « Test technique » plus bas). Le fond d'écran animé Android sera à recâbler.
- **La tour reste au cœur du jeu.** C'est elle qui rend l'appli unique et mémorable : on la monte, et sa hauteur sert de score, et elle n'a pas de limite. Envie de Steven : plusieurs types de tours pour changer de décor et de style (pagode chinoise, tour japonaise, pyramide aztèque ou égyptienne).
- **Trois gestes, trois rôles :**
  - **Les ressources arrivent toutes seules.** Les bâtiments de production (scierie, briqueterie...) rapportent un revenu passif, tout le temps, ramassé automatiquement : pas besoin d'ouvrir l'appli pour ça.
  - **Le focus construit.** Un bâtiment ou un étage de la tour coûte des ressources, et son chantier n'avance que pendant une session de focus (applis bloquées). Les bâtisseurs y travaillent, visibles dans la cité, mais il n'y a plus rien à gérer. Plus de prêtres.
  - **Le scroll détruit.** Le temps d'écran attire les calamités.
- **La population est le niveau du royaume.** Les maisons la font grandir. Elle débloque les nouveaux bâtiments par paliers (village, ville, empire) et fixe ce qu'une calamité peut détruire : plus le royaume est grand, plus l'enjeu est gros. Le temps de scroll, lui, fixe la force de la calamité.
- **Une perte partielle, qu'on peut rattraper.** Une calamité met des bâtiments en ruines, visibles, qu'on reconstruit avec du focus seulement, sans matériaux. Une briqueterie en ruines, c'est moins de revenu. La tour peut perdre un étage, mais elle ne s'effondre jamais. Plus de Dispersion. Le socle ne tombe jamais : les 2 maisons, la scierie et la briqueterie du départ (choix de Steven, 7 décembre). Même un gros scrolleur garde toujours un toit et un revenu.
- **La calamité se déclenche en direct (A).** La Menace monte pendant le scroll, le présage arrive en notification, et si on continue, la calamité frappe.
- **Le bouton « Bloquer 1 h »** (idée de Steven, 7 décembre) : le présage et chaque calamité proposent de bloquer ses applis pendant 1 h. C'est une session de focus comme une autre, donc pas de nouvelle règle. Au présage, l'orage se dissipe avant tout dégât. À une calamité, le mal est fait, mais l'escalade s'arrête pour la soirée et l'heure bloquée relève les ruines. Codé pour de vrai le 17 décembre : l'heure tenue jusqu'au bout éloigne la calamité jusqu'à minuit ; arrêtée avant la fin, elle revient. Revers connu : après une heure tenue, plus rien ne menace la cité ce jour-là, même si on scrolle.
- **Applis et limite :** c'est l'utilisateur qui choisit ses applis, et la limite du jour est réglable. Un changement (limite ou applis, dans un sens comme dans l'autre) ne compte qu'à partir du lendemain (choix de Steven, 9 décembre) : sinon on monterait sa limite au moment où on a envie de scroller. Revenir à la valeur du jour annule le changement. Seule exception, la mise en place : pendant le premier lancement, ou tant qu'aucune appli n'est suivie, tout compte tout de suite. Les Réglages disent « 1 h 30 dès demain. Aujourd'hui, ça reste 1 h. », Mes applis montre la liste de demain avec « Suivie dès demain » ou « Suivie jusqu'à ce soir ». Le natif bascule seul à minuit, même appli fermée (`kingdom/tomorrow.ts`, `GuardStore.tracked`, `Storm.watch`).
- **Des matériaux classiques, du plus facile au plus dur.** Pas de bitume. Le bois s'obtient facilement (scierie, revenu rapide) et paie les bâtiments de base. La brique est plus dure à avoir (briqueterie, revenu plus lent) et paie ce qui fait évoluer le royaume : les bâtiments des paliers suivants et les étages de la tour. Puis vient le marbre (carrière de marbre), qui donne les plus beaux bâtiments et les plus performants. Quatre ressources en tout, pas plus. La première version a le bois, la brique et le marbre : le palier Empire débloque la carrière de marbre et le palais (choix de Steven, 7 décembre). Les joyaux viendront plus tard.
- **Les joyaux, pour personnaliser sa cité** (choix de Steven, 8 décembre, à la place du métal). La quatrième ressource ne construit rien : elle change le style d'un bâtiment. On touche un bâtiment, on choisit un style, on paie en joyaux, et il change de couleurs et reçoit des ornements. C'est purement visuel, sans bonus. Un style, c'est une palette et un petit kit d'ornements (toits, bannières, statues) partagés par tous les bâtiments, pas un modèle par bâtiment. Pistes de styles : chinois, japonais, égyptien, aztèque, qui pourraient aussi servir plus tard aux types de tours. Pour l'instant, les joyaux viennent d'une mine, en revenu passif comme les autres ressources. Piste gardée pour plus tard : chaque jour passé sous sa limite rapporte des joyaux.
- **Le joueur place chaque bâtiment** (choix de Steven, 7 décembre). En lançant un chantier, on choisit quoi construire et sur quelle case de la grille. La cité est vraiment la sienne. Le placement est libre : aucune case n'est proposée d'avance, on touche celle qu'on veut. On construit dans une zone autour de la tour, qui s'agrandit à chaque palier (Bourg, Ville, Empire). Les ruines restent à leur place et se relèvent sur place. Déplacer un bâtiment est gratuit (choix de Steven, 9 décembre) : « Déplacer » dans sa fiche, on touche une case libre, et il garde tout (son état, ses dégâts, son chantier en file). Ruines, chantiers et socle compris.
- **Chaque bâtiment a son emprise** (Steven, 8 décembre), sans rotation : maison et maison de brique 1 × 1, scierie et briqueterie 2 × 1 (le bâtiment et sa cour : grumes, briques qui sèchent), villa et palais 2 × 2, carrière de marbre 3 × 2 (la carrière et ses blocs). Une amélioration garde l'emprise de ce qu'elle améliore.
- **La pose** (style A, 8 décembre ; libre depuis le 16) : un pointillé clair entoure les endroits où le bâtiment tient ; son emprise luit en doré avec le bâtiment fantôme par-dessus. Braise si ça ne tient pas. Plus de grille verte.
- **Un royaume plus grand que l'écran** (envie de Steven, 7 décembre). Le royaume reste une île flottante, mais elle devient vaste : au bout d'un an, elle dépasse largement l'écran. On s'y déplace du doigt, on pince pour voir plus large, et l'accueil revient toujours sur la tour.
- **Le style graphique** (7 décembre) : parmi six pistes ([maquettes](https://claude.ai/artifact/H2WH4bBtNrjswUaJjVfEeP), images dans `art/styles/` et `art/progression/`), Steven aime l'île dans les nuages (C) et le nocturne (D). Piste en cours : C le jour, D la nuit. Pas encore tranché.
- **Les écrans** (7 décembre), dans le style verre fumé et filet doré, la cité toujours visible :
  - **Premier lancement :** la promesse en une phrase, le choix des applis, la limite, les autorisations (temps d'écran, notifications), puis on pose sa première maison et on propose tout de suite un focus de 25 min, avec un « plus tard » possible.
  - **Accueil :** la cité en plein écran ; en haut le bois, les briques et les habitants ; un seul gros bouton doré « Bâtir ». La Menace se voit dans le ciel, avec un petit compteur (« 32 min sur 60 »).
  - **Bâtir :** un panneau qui monte, avec les chantiers en cours (3 au plus) et les bâtiments disponibles, ceux du palier suivant en silhouette. On choisit, on touche une case, et on lance : le blocage dure le temps du chantier, écrit sous le bouton (Steven, 14 décembre : plus de durée à choisir).
  - **Pendant le focus :** la cité, les bâtisseurs sur le chantier, le temps qui reste. Rien d'autre.
  - **Réglages :** les applis, la limite, les notifications.
  - **Une seule liste d'applis :** les mêmes comptent pour le scroll et sont bloquées pendant le focus.
  - **Maquette :** [les sept écrans](https://claude.ai/artifact/6cop3mNTwTNcTG1JxW1o7Z), source dans `art/ui/maquette-ecrans/`.
- **Les calamités** (7 décembre) : trois, une par niveau, pour que l'escalade se voie. Niveau 1, la pluie de feu ; niveau 2, le séisme ; niveau 3 et plus, la foudre sur la tour, qui lui fait perdre son dernier étage. Le type ne change que ce qu'on voit : les bâtiments mis en ruines sont tirés au hasard dans la cité, avec le même calcul pour tous. Pas de maladie, elle touchait les habitants et non les bâtiments.
- **Le retour dans l'appli** (7 décembre) : à la première ouverture après une calamité, la scène est rejouée sur la cité (3 à 5 secondes, on peut la passer), puis une carte résume, par exemple « La pluie de feu a détruit 2 maisons. Hier, 42 min au-delà de ta limite. » Deux boutons : « Reconstruire » (ouvre Bâtir, les ruines en tête) et « Voir ma cité ». On repart de l'absence rejouée de l'ancien jeu.
- **Le passage de palier** (choix de Steven, 8 décembre, parmi [4 concepts](https://claude.ai/artifact/KMdnAfKuKKhbJkezk2Y2zZ), source dans le scratchpad) : deux pistes retenues, la fête (D) et le chemin des paliers (C).
  - **La fête, le miroir de la calamité :** le scroll a son orage rejoué, le focus a sa fête. À la première ouverture après un palier, la cité fait la fête (3 à 5 secondes, on peut passer) : des fontaines d'étincelles s'allument sur les toits, des gerbes éclatent au-dessus de la tour (le 14 décembre, les étincelles en traits nets ont remplacé les lanternes et les feux en ronds flous, que Steven n'aimait pas). Puis une carte au même format que celle des calamités : « Ta cité devient une ville », ce qui se débloque, le prochain palier, et deux boutons « Bâtir une villa » et « Voir ma cité ». Pas de particules sur le Pixel : fontaines et gerbes sont animées à la main dans Godot. Fait le 8 décembre : `Fx.fete` dans `game/scripts/fx.gd` (des émetteurs joués une fois par la carte graphique, comme la poussière des séismes ; colorés et ajoutés à la lumière la nuit, peints en couleurs franches le jour), `rn_fete` / `playFete`, et côté appli `FeteView` (5 s, « Passer ») puis `TierCard`. La fête part dès que le palier monte (fin d'un focus, ou « Palier +1 » du panneau de test) ; la bulle « Ton royaume passe un palier ! » a disparu, ce que le focus a fini passe dans le bilan. Le bouton crème mène tout droit à la pose du bâtiment débloqué s'il est payable, sinon à Bâtir.
  - **Le chemin des paliers :** la ligne du palier de l'accueil devient un bouton avec une petite jauge (« Ville · 252/500 habitants »). Elle ouvre les quatre paliers empilés du bas vers le haut, comme la tour : ce qui est atteint, ce que chacun débloque, ce qui vient. Fait le 8 décembre (`app/src/ui/TiersSheet.tsx`) : seul le prochain palier montre ses déblocages en badges, les autres tiennent en deux lignes pour laisser voir la cité. La pilule ne montre plus le nombre d'étages.
  - Remarque : le Bourg (100 habitants) ne débloque que la maison de brique, c'est le palier le plus maigre et le premier que tout le monde voit.
- **Le désert reverdit et la cité change d'âge avec la tour** (choix de Steven, 16 décembre, [vues de chaque marche](https://claude.ai/artifact/6KPZWCLkfdAi9MPm5MDG43), source `art/progression/recompenses/` ; avant, depuis le 9 : dix petits embellissements qu'on ne voyait pas). On part d'une terre morte et craquelée, le lit du fleuve à sec, et chaque marche doit se voir du premier coup d'œil. Onze marches (`EMBELLISH` dans `app/src/rules/defs.ts`), chacune pour toute la ville d'un coup : étage 1, le fleuve revient ; 3, l'herbe pousse ; 7, l'âge du cuivre ; 12, le canal ; 16, les champs ; 22, l'âge du lapis ; 30, les vergers ; 45, la forêt ; 60, l'âge d'or ; 80, les collines vertes ; 100, les jardins suspendus. Le rythme est calé sur un joueur régulier : jours 1, 3, 7, 14, 20, 32, 56, 113, 190, 320, puis plus d'un an (Steven : le début allait « un peu trop vite », les derniers niveaux étaient « très saturés »). Elles suivent le record de la tour (`floorsBest`) : un étage perdu dans une calamité ne les reprend pas.
  - **Certains étages demandent quelque chose à la cité** (idée de Steven, 16 décembre). Des jardins : 1 à l'étage 3, 2 au 12, 3 au 16, 5 au 30, 7 au 45, 10 au 80, 14 au 100. Des logements aux âges : 8 au 7, 6 maisons de brique au 22, 4 palais au 60. Seul cet étage-là attend, les autres restent libres (`floorNeed` dans `rules/kingdom.ts`). Ce qui est en chantier compte comme « bientôt », une ruine ne compte pas, un étage déjà atteint ne redemande rien. Pas de cul-de-sac : s'il ne reste plus de parcelle, **un jardin prend un niveau sur place** (40 bois, 30 min) et compte pour un de plus. Bâtir montre l'étage en pâle, ce qui manque, et le bouton doré mène à ce qu'il faut bâtir.
  - **Ce qui est dans le jeu** (lot 1, 16 décembre) : le sol, l'eau et le ciel de chaque marche, les conditions d'étages. `CitySnapshot.embellish` (le nombre de marches franchies) commande tout, `KingdomView.EMB_*` les nomme, `game/scripts/kingdom/greening.gd` dit ce que montre le sol (`ROWS`) et pose le canal et les champs, `city.gdshader` peint l'herbe et les craquelures avec une tuile faite d'avance (`tools/sol_verdure_texture.py`, pas un bruit calculé par pixel), `DayCycle.fresh` éclaircit le ciel. Quand une marche est franchie, l'herbe gagne du terrain et l'eau monte en 3 s. Dans les murs, les carrés de culture n'arrivent qu'à la marche « Les champs ». Dès que le canal est là, l'accueil recule pour montrer le canal et les champs devant la porte (`HOME_LAND`, `kingdom_city.gd`).
  - **Les âges** (lot 2, 16 décembre, `game/scripts/kingdom/ages.gd`) : le métal de l'âge va sur ce qui est à tout le monde, jamais sur les maisons. **Cuivre** (7) : rempart de pierre à bandeau de cuivre, fanions, coupoles et vantaux de cuivre aux portes, filet de cuivre le long de la rampe, fontaine ronde, rues pavées. **Lapis** (22) : large bandeau bleu sur le mur, deux grandes tours carrées aux lions à chaque porte, ceinture de lions sur la tour un étage sur trois (elle attend cet âge), fontaine en étoile à deux vasques, braseros et cyprès. **Or** (60) : coupoles et frises dorées aux portes, rampe dorée et une couronne d'or à chaque étage, fontaine à trois vasques, place et rues de marbre à bordure d'or. Les bannières de l'étage 60 sont parties, le filet doré les remplace. Au changement d'âge, le rempart remonte du sable et le métal grimpe la tour étage par étage, en 2,6 s (`KingdomView._dress`). À l'accueil, l'âge change 25 % de l'image au cuivre, 12 % au lapis, 8 % à l'or : sur une grande cité, le rempart et ses portes sortent du cadre, l'or se voit surtout sur la tour, la place et les rues. Vues : `art/progression/recompenses/ages-en-jeu.jpg`. Pas encore mesuré sur le Pixel.
  - **Les plantations** (`game/scripts/kingdom/plants.gd`) : à l'étage 30, un champ sur deux devient un verger ; à 45, une forêt pousse derrière la ville et des nénuphars sur le canal ; à 80, elle monte sur les collines ; à 100, des haies et des lianes pendent à la rampe de la tour et deux filets d'eau tombent de tour de rampe en tour de rampe. Rien ne pousse dans les murs, sauf des fleurs qui s'effacent là où on bâtit, et la forêt laisse libre le devant de la vue d'accueil. Chaque marche change 11 à 19 % de l'image d'accueil, les jardins suspendus 7 % seulement (la tour occupe une bande étroite).
  - **Mesuré sur le Pixel** le 17 décembre : les âges et les plantations ne coûtent rien de mesurable. Cité d'un an (100 étages), de jour à l'accueil : 34 à 35 img/s avec, 34 sans ; cité de 30 étages : 40 avec et sans. Le frein trouvé le même jour : **l'anneau Bâtir qui respire** (`useBreath`, `app/src/ui/kit/Button.tsx`). Cité d'un an à l'accueil : 34 img/s quand il respire, 45 quand il est immobile, deux fois de suite (peau 37 à 40 °C). La respiration est retirée le jour même (Steven : « pas de respiration »), remplacée par une pastille immobile au-dessus des bâtiments à réparer. De nuit, anneau immobile : 40 ; téléphone chaud (42 °C), de jour : 36 à 38. Donc pas d'animation sans fin par-dessus la cité. Pas mesurés : la petite cité, et le verre des boutons. Le sol, l'eau et le ciel, mesurés le 16 décembre (img/s de jour / de nuit, peau 37 à 41 °C) : 36 / 33 sur une cité d'un an (140 bâtiments, 100 étages), contre 38 / 34 sans l'herbe ni le canal ; 48 à 51 / 45 sur la cité de Steven (12 étages), contre 53 / 47. Le recul de l'accueil ne coûte rien.
  - **La fiche de la tour** (idée de Steven, 14 décembre, « liste + aperçu » choisi) : toucher la tour dans la cité ouvre sa fiche, comme pour un bâtiment (`app/src/ui/TowerSheet.tsx`). En tête, ses étages et l'étage du prochain embellissement (« 12/15 »). Dessous, les onze marches de la première à la dernière : ceux qui sont acquis (cochés), le prochain (carte au bord doré, la seule qu'on touche, avec ce que son étage demande et une jauge), celui d'après (son nom seulement), les suivants (« ? ? ? » et leur étage). Tout n'est pas dévoilé, pour la curiosité (Steven, 14 décembre). Pendant ce temps, la caméra monte jusqu'au sommet de la tour et s'en approche un peu (Steven, 17 décembre : une haute tour sort de l'écran à l'accueil ; `rn_tower`, `cityTower`). La fiche commence sous lui, aux deux cinquièmes de l'écran, dans un long dégradé : la flèche de retour dans le coin gauche, la liste qui défile, et « Bâtir » (l'étage suivant, ou ce qui lui manque : « Planter un jardin ») fixé en bas. Toucher le prochain embellissement le montre dans la cité : la fiche s'efface, la cité se redessine à cette marche pendant 6 secondes (`TowerPreview.tsx`, un fil de temps et « Retour », comme la fête), puis la fiche revient. Rien ne change dans le royaume : l'accueil envoie seulement à Godot un autre niveau d'embellissement (`showKingdom(..., embellish)`), puis le vrai. La tour garde sa vraie hauteur pendant l'aperçu (la faire grandir gèlerait la cité) : l'or de l'étage 60 se voit donc moins sur une tour basse. Côté Godot, la tour répond au doigt sur toute sa hauteur (`KingdomView.tower_at`, `_on_tap`). Sur ordinateur, redessiner la cité à une autre marche prend 0,15 à 0,2 s ; pas encore mesuré sur le Pixel.
- **Les notifications** (7 décembre, revues le 8 : jamais le nom de la calamité, voir `docs/calamites.md`), sur le ton du conteur avec une consigne claire :

| Moment | Texte |
|---|---|
| Trois quarts de la limite (silencieuse, canal « Les signes ») | Quelque chose se lève à l'horizon. Encore 15 min d'applis avant ta limite. |
| Présage (limite atteinte) | Une calamité approche. Tu as 10 min pour lâcher tes applis. (Le vrai reste ; titres raccourcis le 17 décembre, repliés ils étaient coupés.) |
| Calamité, niveau 1 | Une calamité frappe ta cité. 2 bâtiments touchés. Elle reviendra plus forte si tu continues. |
| Calamité, niveau 2 | La calamité frappe encore. 4 bâtiments touchés. Dans 30 min d'applis, elle visera ta tour. |
| Calamité, niveau 3 et plus | La calamité frappe ta tour. Ta tour perd son dernier étage. Lâche tes applis avant la prochaine frappe. |
| Calamité éloignée | La calamité s'éloigne. Elle reviendra si tu retournes sur tes applis. Après une heure bloquée tenue : « La calamité s'est éloignée. Tes applis sont rouvertes. » |
| Chantier terminé | Ta maison est debout : +5 habitants. (Pour un étage : « Ta tour gagne un étage, elle en compte 6. ») |

Le présage et les calamités portent un bouton « Bloquer 1 h ».

Tout est tranché pour la première version.

## Rythme : chiffres de départ

Hypothèse : un utilisateur type fait 1 h 30 de focus par jour (deux sessions) et s'est fixé 1 h de limite sur ses applis suivies. Ces chiffres sont vérifiés par `tools/rythme-sim.py`, qui simule une année de jeu (voir « Ce que dit la simulation » plus bas).

**L'arc visé**

| Moment | Ce qui se passe |
|---|---|
| 1re session (25 min) | Première maison construite |
| Fin de semaine 1 | Palier Bourg (100 habitants), tour à 5 étages |
| Semaine 3 | Palier Ville (250 habitants) |
| Semaine 6 | Palier Empire (500 habitants), tour à 20 étages. Elle n'a pas de limite et continue de monter. La carrière de marbre et le palais se débloquent |
| Un an | Environ 2 400 habitants, tour à 86 étages, une trentaine de palais : le royaume dépasse largement l'écran |

**Le focus**
- **Le blocage dure le temps du chantier** (choix de Steven, 14 décembre). Plus de choix 25 min / 1 h / 2 h : une maison bloque 25 min, un palais 2 h, l'étage 50 bloque 4 h 40, sans plafond. On choisit quoi bâtir selon le temps qu'on a. Le blocage dure pile le temps du chantier, en minutes entières (`sessionMinutes`). Pourquoi : avant, rien ne donnait de raison de bloquer 2 h plutôt que 25 min, et les minutes en trop étaient perdues. Écartés : un bonus pour les longues sessions, un joyau en cadeau. Les « Bloquer 1 h » du présage et de la calamité restent d'une heure.
- **Un seul chantier à la fois, et rien ne se reprend** (Steven, 17 décembre : « Normalement, il n'y a pas de reprise de construction », après une cité coincée sur « Reprendre l'étage 101 », file pleine, sans pouvoir annuler). Un chantier ne vit que pendant son blocage : le lancer bloque les applis, plus de « Plus tard » ni de file d'attente. L'arrêter l'annule : la cité est comme avant, et les matériaux reviennent (`closeSites` dans `rules/actions.ts`). Un chantier resté d'une sauvegarde d'avant est annulé et remboursé à l'ouverture (`closeIdleSites`). Les réparations ne bloquent rien : « Réparer la cité » est le premier choix de Bâtir, on glisse pour bâtir autre chose.
- **Arrêter, c'est zéro** (choix de Steven, 16 décembre ; avant, depuis le 8, un chantier se faisait en plusieurs fois sans rien perdre). « 0 partout » : le chantier est annulé, une réparation repart de zéro (`dropWork` dans `rules/time.ts`, `Report.lost`). Ce que la session a déjà fini reste fini. Pourquoi : ce qui est bâti doit montrer le temps vraiment tenu. Dès qu'il y a une minute à perdre, « Arrêter le chantier » demande confirmation et dit combien (« Tu perds 12 min, tes matériaux te reviennent. »), le bouton doré est « Continuer ». Sur iPhone, l'écran de blocage arrête sans redemander : il prévient dans son texte. Une heure bloquée (« Bloquer 1 h ») menée au bout sans finir les réparations garde leur avancée : rien n'a été arrêté. Conséquence à surveiller : un étage haut se fait d'une traite (2 h au 18e, 2 h 40 au 26e, 4 h 40 au 50e, 8 h 50 au 100e).
- Ouvrir une appli bloquée n'arrête rien : Calamity revient devant, et c'est le joueur qui choisit.
- **Le chantier en cours se voit** : une étiquette avec un sablier et le temps qui reste (« 13 min ») flotte au-dessus du chantier en cours (Steven, 8 décembre : le temps restant seulement, plus de « 12 min sur 25 min »). Le chantier passe par trois étapes visibles, à parts égales de son focus : les fondations (muret, planches et briques), les murs (le bâtiment sans son toit), puis le toit. C'est seulement visuel, aucune règle en plus. Écarté : un chantier qui avance seul, plus lentement, sans focus.

**Les ressources (revenu passif)**
- Au départ : 1 scierie, 1 briqueterie, 2 maisons (10 habitants), 160 bois, 30 briques. De quoi bâtir un bâtiment de chaque (maison, scierie, briqueterie, jardin) et le premier étage, soit 2 h 25 de chantiers avant d'attendre la production (Steven, 14 décembre ; avant : 50 bois et 20 briques, une maison puis plus rien). Simulé (Python et bot de l'appli) : Bourg au même jour, la tour un ou deux étages plus haut, Ville 2 jours et Empire 3 à 4 jours plus tard, parce que le bot met plus dans la tour et un peu moins dans les habitants.
- Une scierie rapporte 3 bois par heure (environ 70 par jour), une briqueterie 2 briques par heure (environ 50 par jour), une carrière 1 marbre par heure (environ 24 par jour).
- **Les ateliers stockent** (choix de Steven, 14 décembre, à la place de « pas de plafond de stock ») : chaque atelier debout garde 200 bois, 100 briques ou 100 marbre. Quand ils sont pleins, la production attend ; un stock déjà au-dessus n'est jamais coupé. Un prix plus gros que la réserve demande un atelier de plus (« Il te faut une briqueterie de plus. ») : les étages coûtent 10 briques de plus à chaque fois, donc la tour demande une briqueterie de plus tous les 10 étages. Le bois et le marbre ne bloquent rien (prix maximum 100 et 60).
- Toujours rien à ramasser : ouvrir l'appli ne vide pas un stock plein, seul un chantier le fait, et un chantier demande de bloquer ses applis. Les réserves tiennent 2 à 4 jours de production.
- Simulé sur les vraies règles (15 parties par joueur, un an) : le rythme ne bouge pas (étages à un an : Léa 40 → 38, Thomas 54 → 52, Sophie 110 → 108 ; paliers aux mêmes jours). Le stock de briques est plein 60 à 85 % du temps.
- **La tour pousse le rempart** (choix de Steven, 14 décembre) : la cité part avec un anneau de parcelles (60), et la tour fait reculer le rempart à des étages fixes, pour de bon (depuis les rues rondes du 17 décembre : 12, 24, 38, 55, 75, 100, 130, 165, 205, 250 et 300, `RAMPART_FLOORS` ; avant : 18, 52, 88, 132 et 172). Les paliers et une cité pleine n'en ouvrent plus. Bâtir dit l'étage qui fera de la place (« Plus de place avant l'étage 12 »), et le prochain étage annonce « le rempart recule » quand il vient avant le prochain embellissement.
- **On ne démolit rien** (Steven, 14 décembre ; **changé le 16** : on peut détruire, voir « Les maisons évoluent seules ») : déplacer oui, raser non. Pour qu'une cité pleine de maisons ne bloque jamais la tour, **un atelier s'améliore sur place** : chaque niveau lui fait produire et garder autant qu'un atelier de plus, sur la même parcelle, sans maximum. Un niveau coûte le double d'un atelier neuf, en matériaux et en blocage (briqueterie : 120 bois et 90 min) : tant qu'il reste une place, bâtir vaut mieux. Au même prix, plus personne n'aurait bâti de deuxième briqueterie. Le niveau se prend dans la fiche de l'atelier, ou dans Bâtir quand la place manque. Pendant les travaux, l'atelier ne produit et ne garde rien.
- Simulé (8 parties par joueur, un an). Le joueur qui alterne tour et cité ne manque jamais de place et n'améliore aucun atelier : mêmes étages qu'avant (Léa 37, Thomas 52, Typique 89, Sophie 108). Celui qui remplit sa cité de maisons : sans rien, sa tour se bloque vers l'étage 48 et il perd 53 à 78 min de blocage par jour ; avec les niveaux, 21 / 42 / 82 / 94 étages et rien de perdu. Test de rythme de l'appli : l'Empire vient 2 jours plus tard pour le joueur typique (jour 40,8) et l'accro (47,3), le reste ne bouge pas.

**Ce qu'on construit**

| Bâtiment | Coût | Focus | Effet | Palier |
|---|---|---|---|---|
| Maison | 40 bois | 25 min | +5 habitants | Village |
| Scierie | 40 bois | 25 min | +3 bois/h | Village |
| Briqueterie | 60 bois | 45 min | +2 briques/h | Village |
| Maison de brique (en améliorant une maison) | 30 briques | 20 min | +7 habitants (12 en tout) | Bourg |
| Villa | 100 bois, 80 briques | 1 h 30 | +30 habitants | Ville |
| Carrière de marbre | 80 bois, 60 briques | 1 h | +1 marbre/h | Empire |
| Palais de marbre (en améliorant une villa) | 20 briques, 60 marbres | 30 min | +30 habitants (60 en tout) | Empire |
| Étage n de la tour | 20 + 10 × n briques | 30 + 5 × n min | +5 habitants | dès le départ |

**Ce tableau est celui du 14 décembre** : depuis le 16, la maison de brique, la villa et le palais ne se bâtissent plus (voir « Les maisons évoluent seules »).

**Améliorer sur place** (choix de Steven, 8 décembre, remplacé le 16) : la maison de brique et le palais ne se construisent pas, on les obtient en améliorant une maison ou une villa, sur sa case. L'amélioration coûte la différence de prix et de focus entre les deux. Pendant les travaux, le bâtiment passe en chantier : il ne loge personne, mais aucune calamité ne le touche. Un bâtiment du socle amélioré reste du socle.

Exemples : l'étage 1 coûte 30 briques et 35 min de focus, l'étage 20 coûte 220 briques et 2 h 10. La tour entière demande environ 27 h de focus. Un palier atteint reste acquis, même si des maisons tombent ensuite.

**Le scroll (temps cumulé dans la journée sur les applis suivies)**

| Seuil | Ce qui se passe |
|---|---|
| 50 % de la limite | Le ciel s'assombrit, dans l'appli et sur le fond d'écran |
| 100 % de la limite | Présage en notification : « un orage se forme sur ta cité » |
| Limite + 10 min | Calamité de niveau 1 |
| Puis toutes les 30 min | Une nouvelle calamité, d'un niveau de plus |
| Minuit | Le ciel s'éclaircit, la Menace repart de zéro |

Si on quitte les applis dans les 10 minutes qui suivent le présage, l'orage se dissipe. Le bouton « Bloquer 1 h » du présage fait la même chose, en plus sûr. Sur une calamité, il arrête l'escalade de la soirée, et l'heure bloquée compte comme du focus : elle relève les ruines.

**Les dégâts (la taille fixe l'enjeu, le niveau fixe la force)**
- **La solidité** (choix de Steven, 8 décembre) : chaque bâtiment a des points. Maison et scierie en ont 2 ; briqueterie, maison de brique et villa 3 ; carrière et palais 4. Son état se lit sur le modèle, et une petite pastille dorée au marteau, immobile, flotte au-dessus de lui tant qu'il est à réparer (Steven, 17 décembre ; avant, rien ne flottait). Abîmé : noirci par le haut, fissures, une fenêtre sur deux éteinte, gravats et un filet de fumée. Très abîmé (plus de la moitié de ses points perdus) : plus noirci, un bout de toit arraché, fenêtres noires, fumée plus épaisse. Détruit : la ruine. On le touche pour sa fiche : état, solidité, ce qu'il rapporte, et « Réparer » ou « Relever », qui répare toute la cité d'un coup, lui d'abord.
- Nombre de bâtiments touchés : 1 par tranche de 75 habitants (au moins 1, au plus 10), multiplié par le niveau. Ils sont tirés au hasard, abîmés ou pas.
- **Un soir ne touche jamais plus d'un tiers de la cité** (choix de Steven, 17 décembre) : toutes les frappes de la journée comptent ensemble (`nightCap` dans `rules/kingdom.ts`). Une fois le tiers atteint, les frappes suivantes retombent sur les bâtiments déjà touchés. Pourquoi : avant, une soirée à 3 h de trop touchait les trois quarts d'une cité de trois mois. Remesuré avec quatre cités de Thomas (60 tirages chacune) : jamais plus de 33 %, quel que soit le nombre de frappes. La tour, elle, perd toujours un étage par frappe à partir de la troisième.
- Chaque coup retire 1 point au niveau 1, de 1 à 2 au niveau 2, de 1 à 3 au niveau 3 et au-delà. La première calamité du soir ne fait donc qu'abîmer. Si on continue de scroller, elle peut abattre d'un coup une maison, et elle finit ce qu'elle a commencé.
- Un bâtiment abîmé loge et produit moitié moins. À 0 point, il tombe en ruines : il ne produit plus et ne loge plus personne.
- Le socle (les 4 bâtiments du départ) n'est jamais touché.
- À partir du niveau 3, la tour perd aussi son dernier étage.
- **Réparer ne coûte que du focus**, selon les points perdus. Relever une ruine (tous ses points perdus) demande la moitié de son temps de focus, et un point en demande sa part : 6 min pour une maison, 15 min pour un palais. **Tout se répare d'un coup** (choix de Steven, 14 décembre) : « Réparer la cité » (premier choix de Bâtir, « Reconstruire » sur la carte d'une calamité, ou la fiche d'un bâtiment touché) relève toutes les ruines puis tous les bâtiments abîmés (`repairAll`) en un seul blocage, du temps qu'il faut pour tout. Un bâtiment en réparation reste debout et peut reprendre un coup : la réparation s'allonge d'autant, et devient une reconstruction s'il tombe. Améliorer un bâtiment abîmé le remet à neuf. Personne n'est jamais bloqué.

**Ce que dit la simulation (8 décembre, avec l'amélioration sur place et 1 ruine par 150 habitants)**

Trois profils, avec 1 h 30 de focus par jour. Les soirs où il atteint sa limite, le joueur accepte de bloquer 1 h une fois sur trois au présage, sinon 4 fois sur 10 à la première calamité (supposé, à vérifier avec les testeurs) :

| Profil | Bourg | Ville | Empire | Tour au jour 42 | À un an |
|---|---|---|---|---|---|
| Visé | jour 7 | jour 21 | jour 42 | 20 étages | |
| Ne dépasse jamais sa limite | jour 7 | jour 24 | jour 42 | 25 | 3 000 habitants, tour à 98 étages |
| Dépasse 2 soirs par semaine (+20 min) | jour 7 | jour 21 | jour 40 | 25 | 2 400 habitants, tour à 86 étages, 3 ruines |
| Dépasse 4 soirs par semaine (+50 min) | jour 7 | jour 22 | jour 45 | 23 | 690 habitants, tour à 49 étages, 13 ruines |

Ce qui a changé en route :
- **Avec les premiers chiffres, le royaume ne se relevait pas.** Les scieries et briqueteries tombaient, le revenu disparaissait et on ne pouvait plus payer les reconstructions. Un gros scrolleur était bloqué dès la première semaine. D'où la reconstruction sans matériaux.
- **Ça allait trop vite** (Ville au jour 9, Empire au jour 25). Les paliers sont passés de 50, 150 et 400 habitants à 100, 250 et 500, et les dégâts d'un bâtiment par 50 habitants à un par 100.
- **Baisser les revenus n'aide pas** : on perd du focus faute de matériaux. Le bois s'accumule quand même, c'est le focus qui freine, et la brique freine un peu la tour.
- **Perdre un étage dès le niveau 2 est trop dur** : le gros scrolleur retombe à 2 étages. On garde le niveau 3.
- **Sur un an, le joueur typique stagnait vers 800 habitants** et sa tour s'arrêtait à 32 étages : plus le royaume grandissait, plus chaque calamité faisait de ruines, et tout son focus partait dans les reconstructions. D'où le plafond de 4 bâtiments par niveau. Avec lui, il continue de grandir toute l'année.
- **Le bouton « Bloquer 1 h » change beaucoup.** Sans lui, le joueur typique atteignait l'Empire au jour 46 (2 800 habitants à un an), et le gros scrolleur une partie sur trois seulement, vers le jour 280 (250 habitants). Avec lui, le typique va aussi vite que celui qui ne dépasse jamais jusqu'à l'Empire (jour 38, un peu avant le jour 42 visé), et le gros scrolleur y arrive dans toutes les parties, vers le jour 46. Tout dépend du taux d'acceptation, supposé ici : on retouchera les paliers avec les vrais chiffres.
- **Améliorer sur place ralentit surtout le gros scrolleur** (8 décembre). Le joueur typique passe de l'Empire au jour 38 au jour 42, pile sur l'objectif. Le gros scrolleur passe du jour 46 au jour 55 et finit l'année vers 470 habitants au lieu de 750 : ses bâtiments sont moins nombreux mais plus gros, donc chaque ruine lui coûte plus d'habitants. La tour monte un peu plus vite, parce que le bot alterne tour et cité à chaque chantier et qu'une amélioration est un chantier court. Avec un bot qui partage son focus à la minute, l'amélioration ne change presque rien pour le joueur typique.
- **La solidité adoucissait trop les calamités** (8 décembre). Avec les mêmes réglages (1 bâtiment touché par 150 habitants, 4 au plus), un coup n'abat plus tout de suite : le gros scrolleur arrivait à l'Empire au jour 39 et finissait l'année à 2 000 habitants, comme le réglage jugé trop généreux plus bas. Avec 1 bâtiment touché par 75 habitants et 10 au plus, on retrouve presque le rythme d'avant (bot de l'appli, `rythme.test.ts`) : joueur typique à l'Empire au jour 39, 2 560 habitants et 91 étages à un an ; gros scrolleur à l'Empire au jour 45, 760 habitants, 54 étages, 8 ruines et 13 bâtiments abîmés à un an. `tools/rythme-sim.py` n'a pas encore la solidité.
- **D'où 1 ruine par tranche de 150 habitants au lieu de 100** (choix de Steven, 8 décembre). Le gros scrolleur revient à l'Empire au jour 45, avec 690 habitants à un an, à peu près comme avant l'amélioration sur place. Le joueur typique y arrive au jour 40, deux jours avant l'objectif. Autres réglages essayés : reconstruire avec 40 % du focus au lieu de la moitié (gros scrolleur au jour 49, 780 habitants), ou faire redescendre d'un cran un bâtiment amélioré au lieu de le ruiner (jour 45, mais 1 700 habitants : trop généreux).

Reste ouvert :
- **Plus rien de nouveau après le palais.** Une fois le marbre débloqué (semaine 6 à 7), on n'ajoute que des palais et des étages. Des monuments uniques ont été essayés (voir « Plus tard : les monuments »), mis de côté pour l'instant.
- **Le gros scrolleur ne voit le marbre que s'il accepte le bouton.** S'il l'ignore toujours, on retombe sur l'Empire une partie sur trois, vers le jour 280.
- **Bloquer 1 h juste avant de dormir ne coûte presque rien**, et ça compte comme du focus. Tant que ça fait moins scroller, ça va dans le sens de l'appli. À surveiller.

## Les maisons évoluent seules (choisi le 16 décembre, dans l'appli depuis le même soir)

Choix de Steven : la cité organique et des maisons toutes différentes, à la place des maisons identiques alignées. **Une maison gagne un niveau pour chaque belle chose différente à moins de 11 m** (de milieu à milieu : jardin, marché, fontaine, statue : deux jardins ne comptent qu'une fois). Si la belle chose tombe, la maison redescend. Écarté : une condition à remplir avant de bâtir une villa. La maison de brique, la villa et le palais ne se bâtissent plus : ce sont des niveaux. Maquette à essayer : `art/progression/quartier/page`.

**Dans l'appli** (étape 1, non commitée) : les anneaux de parcelles sont partis. La ville a d'abord été faite de quartiers irréguliers, remplacés dès le lendemain par des rues rondes (section suivante) ; le bâtiment glisse seul vers la place la plus proche où il tient. « Détruire » est dans la fiche, avec une confirmation, et ne rend rien (pas pour les quatre bâtiments du départ). Une cité d'avant est rangée une fois sur le nouveau plan, sans rien perdre, et sa sauvegarde d'avant est gardée à côté (`kingdom-eventail.json`). Une maison améliorée avant garde au moins son niveau (maison de brique 2, villa 4, palais 5). La fiche d'une maison dit ce qu'il lui manque, l'écran de pose dit combien de maisons seront embellies. Reste à faire : les maisons assemblées en pièces (étape 2), celles qui s'allument pendant la pose (étape 3).

Simulé avec `python tools/logis/rythme.py` (un an, 30 parties par joueur, habitudes supposées, chaque chantier fait d'une traite).

| Chantier | Durée | Coût | Palier |
|---|---|---|---|
| Maison | 25 min | 40 bois | Village |
| Jardin | 45 min | 40 bois | Village |
| Marché | 1 h 30 | 80 bois, 40 briques | Bourg |
| Fontaine | 2 h | 100 briques | Ville |
| Statue | 3 h | 60 marbre | Empire |

Réglages que la simulation demande :
- **Habitants d'une maison : 5, 10, 20, 35, 60** selon son niveau. Avec 5 à 30, l'Empire venait trop tard (jour 80 au lieu de 41 à 7 h de blocage par semaine).
- **Un rempart de départ à 24,5 m dans la simulation, 26 m dans l'appli** (les rues en biais prennent un peu de place). À 17,7 m, il n'y a que 12 maisons, et la cité se bloque au 6e étage.
- **Pas de plafond sur la durée d'un étage** (Steven, 16 décembre : « c'est pas grave si à la fin ça prend beaucoup de temps »). Un étage se fait d'une traite, 5 min de plus à chaque fois : 1 h 30 au 12e, 3 h au 30e, 4 h 40 au 50e.
- **Le rempart recule donc plus tôt : étages 12, 24, 38, 55, 75**, puis 100, 130, 165, 205, 250 et 300 (avant : 18, 52, 88, 132, 172). Sans ça, la cité manquait de place dès que les étages devenaient longs : chez qui bloque 1 h 30 au plus, 34 parcelles pour toujours et jamais d'Empire. Avec, il a 68 parcelles et l'Empire au jour 41, même si sa tour attend au 12e étage.
- La tour demande des maisons avec deux belles choses à côté, le niveau 3 de l'appli (10 à l'étage 22, 25 à l'étage 60), jamais plus : les suivants demandent des blocages de 2 h et 3 h, ils sont là pour la beauté.

Joueur à 7 h de blocage par semaine, au bout d'un an :

| | Bourg, Ville, Empire | Tour | Habitants | Maisons de niveau 3 et 4 |
|---|---|---|---|---|
| Blocages de 1 h 30 | jours 9, 21, 41 | 12 étages | 900 | 0 |
| Blocages de 3 h | jours 9, 18, 42 | 30 étages | 2 840 | 53 |
| Blocages de 5 h | jours 10, 22, 45 | 34 étages | 2 830 | 52 |

Avec les règles d'aujourd'hui, bloquer 3 h d'un coup ne rapporte rien de plus que deux fois 1 h 30 (3 882 habitants contre 3 950). Celui qui ne bâtit que des maisons, ou qui pose tout au hasard, avance aussi et ne se bloque jamais. Non simulé : où le joueur pose ses bâtiments dans une cité sans anneaux, et l'effet sur l'envie de continuer.

## Les rues rondes (choisi et mis dans l'appli le 17 décembre)

Les quartiers de la veille gênaient Steven (« the path and buildings positionning are now weird ») : les rues faisaient des alvéoles, et les maisons ne regardaient pas les chemins. Trois façons de faire pousser les chemins ont été simulées, page [Les chemins de la cité](https://claude.ai/artifact/R3hduCuGwPFcf1kCpaNbhT) (source : `art/progression/chemins/page/`, simulateur : `tools/logis/chemins/simu/`). Choisi : **C, les rues rondes**.

- **Des rues font le tour de la tour**, tous les 9,8 m, jamais tout à fait rondes. Trois avenues vont aux portes, et des ruelles relient une rue à la suivante. Tout vient de la graine du royaume.
- **Une rue se trace quand on bâtit à côté**, et s'arrête au dernier bâtiment. Le rempart qui recule ouvre les rues suivantes, sans toucher aux autres.

### Des parcelles fixes (le même jour)

Posées au pas près (30 cm), les maisons se plaçaient presque au pixel. Steven : « il faudrait que ça soit prédéfini, les slots ». Les deux côtés de chaque rue sont donc découpés d'avance en parcelles.

- **Un bâtiment, une parcelle**, quel que soit son type, la porte vers la rue. Une parcelle fait 4,8 m sur 3,6. **La carrière en prend deux côte à côte** ; son fond passe de 4,8 à 4,2 m, pour ne pas bloquer les maisons de derrière.
- **On touche un cadre, il est pris en entier.** Tous les cadres libres restent visibles pendant qu'on choisit, et la vue s'ouvre sur les plus proches de la tour (dans une grande cité, tout est pris autour d'elle).
- **Pas de cité au cordeau** : le recul et l'angle changent un peu d'une parcelle à l'autre, et l'écart aussi.
- **Place** : 35 à 37 parcelles dans le premier rempart, puis 67 à 69, 105 à 112, 169 à 173, 216 à 218. Autant de maisons qu'avant ; une petite chose (statue, fontaine) prend maintenant autant de place qu'une maison.
- **Une belle chose porte à 11 m au lieu de 10**, pour compenser : une dizaine de parcelles autour d'elle.
- **Effet sur le rythme** : les paliers viennent 0 à 4 jours plus tôt qu'avec les quartiers. La tour ne change pas.
- **Une cité d'avant est rangée une fois** : chaque bâtiment va à la parcelle libre la plus proche. Vérifié sur quatre cités simulées (1 à 2 m de déplacement pour la plupart, 23 m au plus) et sur celle de Steven (3 m au plus) : aucun bâtiment perdu, aucune maison qui baisse de niveau. La sauvegarde d'avant est gardée (`kingdom-rues.json`).

## Trois joueurs sur un an (7 décembre, chiffres refaits le 8 avec l'amélioration sur place et 1 ruine par 150 habitants)

Trois personnes inventées, avec leurs horaires de focus, leurs sessions coupées et leur usage des applis suivies. Les soirs d'orage, elles acceptent le bouton « Bloquer 1 h » aussi souvent que dans la simulation de rythme. On suppose que leurs habitudes s'améliorent un peu les premières semaines. Ce sont des hypothèses, pas des mesures : à remplacer par les vrais chiffres des testeurs. Simulation : `python tools/personas-sim.py` (médiane de 40 parties). Images : `art/personas/`.

| | Léa, 22 ans, étudiante | Thomas, 34 ans, salarié | Sophie, 41 ans, freelance |
|---|---|---|---|
| Habitudes | 3 h de scroll par jour avant l'appli, limite 1 h 30. Une session de 30 min l'après-midi, souvent coupée au début | Limite 1 h, dépassée 2 soirs par semaine. 45 min de focus le matin au bureau, parfois 25 min le soir | Limite 45 min, rarement dépassée. Blocs de travail de 2 h le matin et 1 h l'après-midi |
| Focus par jour, heures bloquées comprises | 30 à 40 min | 45 min | 1 h 55 |
| Applis suivies par jour | 1 h 40 la première semaine, 1 h 20 à un an | 55 min | 37 min |
| Heures bloquées par le bouton, sur un an | 72 | 59 | 15 |
| Semaine 1 | 35 habitants, 3 étages, 2 ruines (4 calamités) | 50 habitants, 4 étages, aucune ruine | 75 habitants, 4 étages, aucune ruine |
| Mois 1 | Bourg, 100 habitants, 10 étages, aucune ruine | Bourg, 160 habitants, 13 étages, aucune ruine | Ville, 420 habitants, 22 étages |
| Un an | Empire, 520 habitants, 37 étages, 4 ruines, 2 palais | Empire, 870 habitants, 49 étages, 4 ruines, 8 palais | Empire, 3 300 habitants, 109 étages, 43 palais, aucune ruine |

Ce que ça montre :
- **Sans protection, Léa passait son premier mois dans les ruines** (5 habitants en semaine 1, 10 au mois 1) : ses 4 bâtiments de départ tombaient et se relevaient sans cesse. C'est elle qui a le plus besoin de l'appli, et elle risquait de lâcher avant que ses habitudes changent. D'où le socle (choix de Steven, 7 décembre) : 15 habitants en semaine 1, 30 au mois 1, et toujours une maison, une scierie et une briqueterie debout. L'autre piste testée, au plus une ruine par soir au palier Village, donnait des chiffres proches avec une règle de plus à expliquer. Rien ne change pour Thomas et Sophie.
- **Le bouton « Bloquer 1 h » fait le reste** (choix de Steven, 7 décembre, aux deux moments) : Léa passe de 15 à 35 habitants en semaine 1, de 30 à 105 au mois 1, et de 300 à 590 à un an. Elle voit le marbre. Thomas passe de 550 à 1 270 habitants à un an. Le socle reste utile : le bouton n'aide que ceux qui l'acceptent, le socle protège ceux qui l'ignorent.
- **L'écart reste grand à un an** : 520 habitants contre 3 300, 37 étages contre 109. C'est le focus qui fait tout (170 h dans l'année pour Léa, 700 h pour Sophie). Ça rend les royaumes très différents à visiter.
- **Thomas garde quelques cicatrices** : 4 ruines à un an. Son royaume a l'air d'un empire un peu abîmé, ce qui raconte bien son année.
- **Sophie confirme le manque de nouveautés** : après le premier palais (semaine 6), elle en construit 42 autres.

## Test technique Expo + Godot (7 décembre)

L'appli de test est dans `C:\dev\sk-spike` (Expo SDK 58, React Native 0.88, `@preeternal/react-native-godot` 0.2.2). Elle affiche la cité de `game/` en plein écran, avec des boutons React Native par-dessus. `scripts/sync-godot.sh` exporte la cité depuis `game/` et la range dans l'appli.

Résultats sur le Pixel :

| Point testé | Résultat |
|---|---|
| Démarrage | La cité est prête en 1,3 s |
| Fluidité | 56 à 58 images par seconde, comme le jeu seul |
| Appli vers Godot | Le bouton « Séisme » déclenche un séisme dans la cité |
| Godot vers appli | Un toucher sur la cité remonte à l'appli avec ses coordonnées |
| Toucher | Les boutons de l'appli passent devant, l'interface Godot reste utilisable |
| Pause | 11 % d'un cœur en pause, 0 % appli en arrière-plan |
| Mémoire | 553 Mo, environ 90 Mo de plus que le jeu seul |
| Taille | Moteur Godot : 84 Mo par architecture, comme le jeu seul (APK de 158 Mo) |

À savoir :
- **Le fork n'a qu'un seul mainteneur.** La lib officielle de Born est restée sur Godot 4.5 depuis un an, alors que son équipe annonce la 4.7 et pousse LibGodot dans Godot 4.8. On peut repasser sur l'officielle quand elle aura rattrapé son retard.
- **Les chemins trop longs de Windows cassent la compilation Android** (limite de 260 caractères). C'est pour ça que l'appli de test est dans `C:\dev\sk-spike`. La vraie solution : activer les chemins longs de Windows (droits administrateur) et passer à une version récente de CMake.
- **Pas d'anticrénelage MSAA sur téléphone** (`msaa_3d.mobile=0` dans `project.godot`). Sur le Pixel, le MSAA fait fuir la mémoire d'environ 100 Mo par minute : au bout de quelques heures, la cité tombe à 7 images par seconde et de grands triangles bleus apparaissent. Sans lui, la mémoire reste stable et on garde 60 images par seconde.
- **Le jeu tourne à pleine vitesse (un cœur à 100 %).** Pour une appli de temps d'écran, la cité pourra se limiter à 30 images par seconde.
- **Pas encore testé :** un téléphone plus faible, et l'iPhone (il faut le Mac).

## Plus tard : les autres tours et les autres univers

Reporté par Steven (7 décembre) : on en fait d'abord une, celle de Babel, et on regarde si elle plaît aux gens. Piste de départ : une tour terminée (20 étages) ouvre une nouvelle civilisation, acquise pour de bon. À décider ce que devient l'ancien royaume :
- **A. Une nouvelle terre :** on repart petit dans un nouveau décor, l'ancien royaume est figé, à l'abri des calamités, et se visite comme un monument (ma préférence).
- **B. Une nouvelle tour à côté :** le même royaume s'agrandit, rien n'est perdu, mais le décor ne change pas.
- **C. La tour continue dans un autre style :** tous les 20 étages, elle change de civilisation, une seule tour et une seule hauteur.

## Plus tard : les monuments

Essayés le 7 décembre pour garder la curiosité après le palais, mis de côté par Steven (« on verra plus tard »). Choix faits avant de les ranger : des bâtiments uniques, de prestige seulement (beaucoup d'habitants, aucun effet à apprendre), qui coûtent du marbre et un long focus, peuvent tomber en ruines comme les autres, et se débloquent un par un à des seuils d'habitants après l'Empire, leur silhouette visible avant.

Liste essayée : Porte d'Ishtar, Jardins suspendus, Grand temple, Lion de Babylone, Voie processionnelle, Observatoire des astres, Palais royal, Bibliothèque des tablettes. Avec des seuils à 600, 900, 1 150, 1 400, 1 650, 1 900, 2 150 et 2 400 habitants, le joueur typique en débloque un par mois environ (jours 68 à 326), le joueur sage un toutes les deux semaines. Pour les rejouer : `python tools/rythme-sim.py "MONUMENTS=MONUMENTS_TEST"`.

## Plus tard : visiter les royaumes de ses amis

Envie de Steven (7 décembre) : à terme, chaque utilisateur peut visiter le royaume de ses amis, voir jusqu'où s'étendent leurs constructions et la hauteur de leur tour. Ce n'est pas pour la première version, mais on en tient compte dès maintenant : la sauvegarde du royaume reste un petit fichier de données (bâtiments, ruines, étages, style de tour), facile à envoyer sur un serveur (Firebase, comme Unfried) et à afficher chez un ami, sans qu'il puisse rien toucher.

À décider le moment venu : est-ce qu'un ami voit tes ruines ?

## Déjà construit par Steven, à ne pas refaire

Unfried (blocage, code de blocage réutilisable), Dr Brainrot et Screen Time Machine (des jeux pour débloquer), Moonies (un compagnon qui meurt au-delà de la limite), Rebranch (un paysage qui pousse), The Time Slot Machine, Running Torch.
