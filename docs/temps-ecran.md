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
- **Le bouton « Bloquer 1 h »** (idée de Steven, 7 décembre) : le présage et chaque calamité proposent de bloquer ses applis pendant 1 h. C'est une session de focus comme une autre, donc pas de nouvelle règle. Au présage, l'orage se dissipe avant tout dégât. À une calamité, le mal est fait, mais l'escalade s'arrête pour la soirée et l'heure bloquée relève les ruines.
- **Applis et limite :** c'est l'utilisateur qui choisit ses applis, et la limite du jour est réglable. Un changement (limite ou applis, dans un sens comme dans l'autre) ne compte qu'à partir du lendemain (choix de Steven, 9 décembre) : sinon on monterait sa limite au moment où on a envie de scroller. Revenir à la valeur du jour annule le changement. Seule exception, la mise en place : pendant le premier lancement, ou tant qu'aucune appli n'est suivie, tout compte tout de suite. Les Réglages disent « 1 h 30 dès demain. Aujourd'hui, ça reste 1 h. », Mes applis montre la liste de demain avec « Suivie dès demain » ou « Suivie jusqu'à ce soir ». Le natif bascule seul à minuit, même appli fermée (`kingdom/tomorrow.ts`, `GuardStore.tracked`, `Storm.watch`).
- **Des matériaux classiques, du plus facile au plus dur.** Pas de bitume. Le bois s'obtient facilement (scierie, revenu rapide) et paie les bâtiments de base. La brique est plus dure à avoir (briqueterie, revenu plus lent) et paie ce qui fait évoluer le royaume : les bâtiments des paliers suivants et les étages de la tour. Puis vient le marbre (carrière de marbre), qui donne les plus beaux bâtiments et les plus performants. Quatre ressources en tout, pas plus. La première version a le bois, la brique et le marbre : le palier Empire débloque la carrière de marbre et le palais (choix de Steven, 7 décembre). Les joyaux viendront plus tard.
- **Les joyaux, pour personnaliser sa cité** (choix de Steven, 8 décembre, à la place du métal). La quatrième ressource ne construit rien : elle change le style d'un bâtiment. On touche un bâtiment, on choisit un style, on paie en joyaux, et il change de couleurs et reçoit des ornements. C'est purement visuel, sans bonus. Un style, c'est une palette et un petit kit d'ornements (toits, bannières, statues) partagés par tous les bâtiments, pas un modèle par bâtiment. Pistes de styles : chinois, japonais, égyptien, aztèque, qui pourraient aussi servir plus tard aux types de tours. Pour l'instant, les joyaux viennent d'une mine, en revenu passif comme les autres ressources. Piste gardée pour plus tard : chaque jour passé sous sa limite rapporte des joyaux.
- **Le joueur place chaque bâtiment** (choix de Steven, 7 décembre). En lançant un chantier, on choisit quoi construire et sur quelle case de la grille. La cité est vraiment la sienne. Le placement est libre : aucune case n'est proposée d'avance, on touche celle qu'on veut. On construit dans une zone autour de la tour, qui s'agrandit à chaque palier (Bourg, Ville, Empire). Les ruines restent à leur place et se relèvent sur place. Déplacer un bâtiment est gratuit (choix de Steven, 9 décembre) : « Déplacer » dans sa fiche, on touche une case libre, et il garde tout (son état, ses dégâts, son chantier en file). Ruines, chantiers et socle compris.
- **Chaque bâtiment a son emprise** (Steven, 8 décembre), sans rotation : maison et maison de brique 1 × 1, scierie et briqueterie 2 × 1 (le bâtiment et sa cour : grumes, briques qui sèchent), villa et palais 2 × 2, carrière de marbre 3 × 2 (la carrière et ses blocs). Une amélioration garde l'emprise de ce qu'elle améliore.
- **La pose** (style A, 8 décembre ; sur les parcelles en éventail depuis le 14) : les parcelles où le bâtiment tient sont marquées de fins pointillés dorés, autour du dernier toucher ; la part d'anneau choisie luit en doré avec le bâtiment fantôme doré par-dessus, tourné vers sa rue. Braise si ça ne tient pas. Plus de grille verte.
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
- **La cité s'embellit avec la tour** (choix de Steven, 9 décembre, [maquettes et rendus](https://claude.ai/artifact/1Nci3GhTCcWvow4SvF49Xj), source `art/progression/embellissements/`) : une raison de plus de monter la tour, donc de faire du focus. Dix marches (`EMBELLISH` dans `app/src/rules/defs.ts`), chacune pour toute la ville d'un coup : 3 étages, bordures de pierre le long des chemins ; 6, fanions sur le rempart ; 10, rues pavées ; 15, fontaine ; 20, braseros à la place des lanternes ; 30, rempart de pierre aux tours crénelées ; 45, avenues dallées bordées de cyprès ; 60, bannières sur la tour ; 80, place et rues de marbre ivoire ; 100, coupoles et vantaux dorés. Rien que du décor, aucune règle n'en dépend. Elles suivent le record de la tour (`floorsBest`) : un étage perdu dans une calamité ne les reprend pas. Bâtir montre la prochaine sous l'étage à construire (« Étage 15 : fontaine sur la place »). Côté Godot : `CitySnapshot.embellish` (le nombre de marches franchies), `KingdomView.EMB_*`, le pavage peint par le sable (`street_map`, `pave_k` dans `city.gdshader`), le reste dans `TownGround` et `Rampart`. Pas encore vu sur le Pixel.
  - **La fiche de la tour** (idée de Steven, 14 décembre, « liste + aperçu » choisi) : toucher la tour dans la cité ouvre sa fiche, comme pour un bâtiment (`app/src/ui/TowerSheet.tsx`). En tête, ses étages et l'étage du prochain embellissement (« 12/15 »). Dessous, les dix embellissements du premier au dernier : ceux qui sont acquis (cochés), le prochain (carte au bord doré, la seule qu'on touche), celui d'après (son nom seulement), les suivants (« ? ? ? » et leur étage). Tout n'est pas dévoilé, pour la curiosité (Steven, 14 décembre). La fiche monte jusqu'en haut, comme Mes applis : la flèche de retour dans le coin gauche, la liste qui défile si elle ne tient pas, et « Bâtir » (l'étage suivant) fixé en bas. Toucher le prochain embellissement le montre dans la cité : la fiche s'efface, la cité se redessine à cette marche pendant 6 secondes (`TowerPreview.tsx`, un fil de temps et « Retour », comme la fête), puis la fiche revient. Rien ne change dans le royaume : l'accueil envoie seulement à Godot un autre niveau d'embellissement (`showKingdom(..., embellish)`), puis le vrai. La tour garde sa vraie hauteur pendant l'aperçu (la faire grandir gèlerait la cité) : les bannières de l'étage 60 se voient donc peu sur une tour basse. Côté Godot, la tour répond au doigt sur toute sa hauteur (`KingdomView.tower_at`, `_on_tap`). Sur ordinateur, redessiner la cité à une autre marche prend 0,15 à 0,2 s ; pas encore mesuré sur le Pixel.
- **Les notifications** (7 décembre, revues le 8 : jamais le nom de la calamité, voir `docs/calamites.md`), sur le ton du conteur avec une consigne claire :

| Moment | Texte |
|---|---|
| Trois quarts de la limite (silencieuse, canal « Les signes ») | Quelque chose se lève à l'horizon de ta cité. Encore 15 min d'applis avant ta limite. |
| Présage (limite atteinte) | Une calamité approche de ta cité. Lâche tes applis dans les 10 min pour l'éloigner. |
| Calamité, niveau 1 | Une calamité frappe ta cité. 2 bâtiments touchés. Elle reviendra plus forte si tu continues. |
| Calamité, niveau 2 | La calamité frappe encore. 4 bâtiments touchés. Dans 30 min d'applis, elle visera ta tour. |
| Calamité, niveau 3 et plus | La calamité frappe ta tour. Elle perd son dernier étage. Elle ne faiblit pas, lâche tes applis. |
| Calamité éloignée | La calamité s'éloigne de ta cité. Elle reviendra si tu retournes sur tes applis. |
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
- **Le blocage dure le temps du chantier** (choix de Steven, 14 décembre). Plus de choix 25 min / 1 h / 2 h : une maison bloque 25 min, un palais 2 h, l'étage 50 bloque 4 h 40, sans plafond. On choisit quoi bâtir selon le temps qu'on a. Le chantier qu'on lance passe devant ceux qui attendent (`siteFirst`, `floorsFirst`), et le blocage dure pile ce qu'il lui reste, en minutes entières (`sessionMinutes`). Pourquoi : avant, rien ne donnait de raison de bloquer 2 h plutôt que 25 min, et les minutes en trop étaient perdues. Écartés : un bonus pour les longues sessions, un joyau en cadeau. La file garde 3 chantiers payés au plus (« Plus tard »), et la progression se garde d'une session à l'autre. Les « Bloquer 1 h » du présage et de la calamité restent d'une heure.
- Si on ouvre une appli bloquée, la session s'arrête, mais rien n'est perdu.
- **Un chantier se fait en plusieurs fois** (choix de Steven, 8 décembre). Arrêter le focus met le chantier en pause, sans rien perdre, et ça se voit : une étiquette avec un sablier et le temps qui reste (« 13 min ») flotte au-dessus du chantier en cours (Steven, 8 décembre : le temps restant seulement, plus de « 12 min sur 25 min »), et Bâtir propose « Reprendre · Ta maison · encore 13 min », qui relance un blocage pour ce qu'il reste (Steven, 8 décembre : plus de pilule « Reprendre » sur l'accueil, seulement « 2 chantiers · 1 h 10 » sous Bâtir, comme la maquette). Une maison d'1 h se fait donc en deux focus de 30 min. Le chantier passe par trois étapes visibles, à parts égales de son focus : les fondations (muret, planches et briques), les murs (le bâtiment sans son toit), puis le toit. C'est seulement visuel, aucune règle en plus. Écarté : un chantier qui avance seul, plus lentement, sans focus.

**Les ressources (revenu passif)**
- Au départ : 1 scierie, 1 briqueterie, 2 maisons (10 habitants), 160 bois, 30 briques. De quoi bâtir un bâtiment de chaque (maison, scierie, briqueterie, jardin) et le premier étage, soit 2 h 25 de chantiers avant d'attendre la production (Steven, 14 décembre ; avant : 50 bois et 20 briques, une maison puis plus rien). Simulé (Python et bot de l'appli) : Bourg au même jour, la tour un ou deux étages plus haut, Ville 2 jours et Empire 3 à 4 jours plus tard, parce que le bot met plus dans la tour et un peu moins dans les habitants.
- Une scierie rapporte 3 bois par heure (environ 70 par jour), une briqueterie 2 briques par heure (environ 50 par jour), une carrière 1 marbre par heure (environ 24 par jour).
- **Les ateliers stockent** (choix de Steven, 14 décembre, à la place de « pas de plafond de stock ») : chaque atelier debout garde 200 bois, 100 briques ou 100 marbre. Quand ils sont pleins, la production attend ; un stock déjà au-dessus n'est jamais coupé. Un prix plus gros que la réserve demande un atelier de plus (« Il te faut une briqueterie de plus. ») : les étages coûtent 10 briques de plus à chaque fois, donc la tour demande une briqueterie de plus tous les 10 étages. Le bois et le marbre ne bloquent rien (prix maximum 100 et 60).
- Toujours rien à ramasser : ouvrir l'appli ne vide pas un stock plein, seul un chantier le fait, et un chantier demande de bloquer ses applis. Les réserves tiennent 2 à 4 jours de production.
- Simulé sur les vraies règles (15 parties par joueur, un an) : le rythme ne bouge pas (étages à un an : Léa 40 → 38, Thomas 54 → 52, Sophie 110 → 108 ; paliers aux mêmes jours). Le stock de briques est plein 60 à 85 % du temps.
- **La tour pousse le rempart** (choix de Steven, 14 décembre) : la cité part avec un anneau de parcelles (60), et la tour en ouvre un de plus aux étages 18, 52, 88, 132 et 172, pour de bon. Les paliers et une cité pleine n'en ouvrent plus. Bâtir dit l'étage qui fera de la place (« Plus de place avant l'étage 18 »), et le prochain étage annonce « le rempart recule » quand il vient avant le prochain embellissement.
- **On ne démolit rien** (Steven, 14 décembre) : déplacer oui, raser non. Pour qu'une cité pleine de maisons ne bloque jamais la tour, **un atelier s'améliore sur place** : chaque niveau lui fait produire et garder autant qu'un atelier de plus, sur la même parcelle, sans maximum. Un niveau coûte le double d'un atelier neuf, en matériaux et en blocage (briqueterie : 120 bois et 90 min) : tant qu'il reste une place, bâtir vaut mieux. Au même prix, plus personne n'aurait bâti de deuxième briqueterie. Le niveau se prend dans la fiche de l'atelier, ou dans Bâtir quand la place manque. Pendant les travaux, l'atelier ne produit et ne garde rien.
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

**Améliorer sur place** (choix de Steven, 8 décembre) : la maison de brique et le palais ne se construisent pas, on les obtient en améliorant une maison ou une villa, sur sa case. L'amélioration coûte la différence de prix et de focus entre les deux. Pendant les travaux, le bâtiment passe en chantier : il ne loge personne, mais aucune calamité ne le touche. Un bâtiment du socle amélioré reste du socle.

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
- **La solidité** (choix de Steven, 8 décembre) : chaque bâtiment a des points. Maison et scierie en ont 2 ; briqueterie, maison de brique et villa 3 ; carrière et palais 4. Rien ne flotte au-dessus d'un bâtiment abîmé (la vue par défaut reste épurée) : son état se lit sur le modèle. Abîmé : noirci par le haut, fissures, une fenêtre sur deux éteinte, gravats et un filet de fumée. Très abîmé (plus de la moitié de ses points perdus) : plus noirci, un bout de toit arraché, fenêtres noires, fumée plus épaisse. Détruit : la ruine. On le touche pour sa fiche : état, solidité, ce qu'il rapporte, et « Réparer » ou « Relever », qui répare toute la cité d'un coup, lui d'abord.
- Nombre de bâtiments touchés : 1 par tranche de 75 habitants (au moins 1, au plus 10), multiplié par le niveau. Ils sont tirés au hasard, abîmés ou pas.
- Chaque coup retire 1 point au niveau 1, de 1 à 2 au niveau 2, de 1 à 3 au niveau 3 et au-delà. La première calamité du soir ne fait donc qu'abîmer. Si on continue de scroller, elle peut abattre d'un coup une maison, et elle finit ce qu'elle a commencé.
- Un bâtiment abîmé loge et produit moitié moins. À 0 point, il tombe en ruines : il ne produit plus et ne loge plus personne.
- Le socle (les 4 bâtiments du départ) n'est jamais touché.
- À partir du niveau 3, la tour perd aussi son dernier étage.
- **Réparer ne coûte que du focus**, selon les points perdus. Relever une ruine (tous ses points perdus) demande la moitié de son temps de focus, et un point en demande sa part : 6 min pour une maison, 15 min pour un palais. **Tout se répare d'un coup** (choix de Steven, 14 décembre) : « Réparer la cité » (bouton doré de Bâtir, « Reconstruire » sur la carte d'une calamité, ou la fiche d'un bâtiment touché) met toutes les ruines puis tous les bâtiments abîmés devant les chantiers payés (`repairAll`) et lance un seul blocage du temps qu'il faut pour tout. Relever et réparer ne prennent pas de place dans la file : elle n'est pleine que de chantiers payés. Un bâtiment en réparation reste debout et peut reprendre un coup : la réparation s'allonge d'autant, et devient une reconstruction s'il tombe. Améliorer un bâtiment abîmé le remet à neuf. Personne n'est jamais bloqué.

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
