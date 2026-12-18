# Les calamités : l'expérience

8 décembre 2026. Steven a choisi **C, elle marche vers ta cité** (8 décembre). Les trois points du bas sont tranchés (Steven, 8 décembre, mes recommandations). Maquettes de chaque phase, de jour (tempête de sable) et de nuit (pluie de feu) : [canvas](https://claude.ai/artifact/98vDk7A37y5pPKw9aJturs), source et fonds Gemini dans `art/ui/calamites-phases/` (`gen.py` refait les écrans).

Ce qu'on veut : plusieurs calamités, une montée par phases qu'on sent venir petit à petit, de vrais visuels et de vraies animations, et une interface qui ne dit jamais « l'orage » ni le nom de ce qui arrive, seulement qu'**une calamité** approche.

Les règles ne bougent pas : mêmes seuils (moitié de la limite, limite, +10 min, puis toutes les 30 min), mêmes bâtiments touchés au hasard, même « Bloquer 1 h ». Depuis le 8 décembre, un coup abîme avant d'abattre : chaque bâtiment a des points de solidité (docs/temps-ecran.md, « Les dégâts »). Tout ce qui suit est de la mise en scène posée sur la Menace qui existe déjà.

## La règle des mots

- **Avant qu'elle frappe, c'est toujours « une calamité ».** Jamais orage, feu, séisme. Dans la pilule, les panneaux et les notifications.
- **Son nom ne se dévoile que dans l'appli, une fois qu'elle a frappé** : en titre pendant la scène rejouée, puis sur la carte bilan. Les notifications ne la nomment jamais, ce qui donne une raison de quitter Instagram pour ouvrir Calamity, là où « Bloquer 1 h » attend.
- **Une icône neutre** pour la calamité inconnue (une spirale, en filet néon braise), puis une icône propre à chaque calamité, qui n'apparaît qu'après qu'elle a frappé.
- Les textes à changer tout de suite : le panneau « Un orage se forme sur ta cité », les notifications du doc `temps-ecran.md`, et les commentaires de `menace.ts` qui parlent d'orage côté interface.

## Trois propositions

### A. Le ciel se charge

Tout se joue dans le ciel et la lumière, pareil chaque soir : le ciel se voile, le vent se lève, la lumière baisse, un grondement. On ne sait rien de ce qui vient. La calamité est tirée au moment de frapper, et c'est la surprise.

- Pour : le moins de travail (une seule montée pour toutes, une scène de frappe par calamité). Ajouter une calamité plus tard, c'est une scène de plus.
- Contre : la montée est la même tous les soirs, et il y a peu de choses à regarder dans la cité.

### B. Les signes parlent

La calamité du soir est tirée dès la moitié de la limite. L'interface dit seulement « une calamité », mais la cité montre ses signes à elle, de plus en plus forts : l'horizon rougit et des braises volent (feu), les lanternes se balancent et du sable coule des murs (séisme), les palmes se couchent et l'horizon devient beige (sable), le fleuve monte (crue). On apprend à lire les présages.

- Pour : chaque soir est différent, la cité raconte sans un mot, ça pique la curiosité.
- Contre : le plus de travail (trois étapes de signes par calamité, plus la frappe), et des signes faciles à rater puisqu'on est sur ses applis pendant la montée.

### C. Elle marche vers ta cité (recommandé)

La calamité est une masse sombre qui naît à l'horizon du désert et avance vers la cité à mesure qu'on scrolle : **la distance, c'est la Menace**. Floue et sans forme tant qu'elle est loin, elle ne se dévoile qu'en arrivant sur la cité. Quand on bloque ses applis, on la voit reculer.

- Pour : la montée se lit d'un coup d'œil, même sur une image de l'écran verrouillé. Le mystère reste entier jusqu'à la frappe. Lâcher son téléphone a une récompense visible : elle repart. Travail raisonnable : une seule masse pour toutes, puis une scène par calamité.
- Contre : un gros objet de plus dans la scène Godot (à faire en quelques plans texturés, sans particules, pour le Pixel). La vue d'accueil doit garder assez d'horizon.

**Pourquoi C :** c'est la seule où « petit à petit » se voit vraiment, et c'est le miroir de la fête. Le focus fait monter la tour, le scroll fait avancer la calamité. Plus tard, on pourra y greffer un seul signe de B au moment du présage, pour ceux qui regardent bien.

## Le déroulé de C, phase par phase

Exemple avec une limite d'1 h. Les minutes sont des minutes d'applis suivies, pas d'horloge.

| Phase | Quand | Dans la cité | Dans l'interface | Notification |
|---|---|---|---|---|
| 0. Calme | avant 30 min | Ciel normal, horizon vide | Pilule du haut : sablier doré, « 22 / 60 » | |
| 1. Une ombre au loin | 30 min (moitié) | Une tache sombre et basse sur l'horizon. La lumière baisse un peu | Le sablier vire lentement à la braise | |
| 2. Elle approche | 45 min (trois quarts) | La masse traverse la plaine, floue. Le vent soulève du sable, les fumées des fours se couchent, les lanternes vacillent | Une petite pilule sous celle du haut : [spirale] « Une calamité approche » | Silencieuse : « Quelque chose se lève à l'horizon de ta cité. Encore 15 min d'applis avant ta limite. » |
| 3. Le présage | 60 min (limite) | La masse touche les premières maisons. Ciel sombre, premier grondement, petite secousse de caméra | La petite pilule compte : [spirale] « Une calamité approche » [sablier] 10. À l'ouverture de l'appli, le panneau du présage | « Une calamité approche de ta cité. Lâche tes applis dans les 10 min pour l'éloigner. » + Bloquer 1 h |
| 4. Elle frappe | 70 min | Elle se dévoile et frappe : des bâtiments abîmés (suie, fissures, gravats), d'autres en ruines | Au retour : la scène rejouée, puis la carte | « Une calamité frappe ta cité : 2 bâtiments touchés. Elle reviendra plus forte si tu continues. » + Bloquer 1 h |
| 5. Elle redouble | 100 min | La même, plus forte : ses coups peuvent abattre d'un coup, surtout ce qui était déjà abîmé. Elle reste au-dessus de la cité | Petite pilule : [spirale] « La calamité rôde » [sablier] 28 | « La calamité frappe encore : 4 bâtiments touchés. Dans 30 min d'applis, elle visera ta tour. » + Bloquer 1 h |
| 6. La tour | 130 min, puis toutes les 30 min | La foudre tombe sur le dernier étage, qui s'écroule dans la poussière | Pareil | « La calamité frappe ta tour : elle perd son dernier étage. » + Bloquer 1 h |
| L'accalmie | Bloquer 1 h, présage écarté, ou minuit | La masse recule vers l'horizon et s'efface, la lumière revient. Les ruines fument encore quelques heures | Bulle : « La calamité s'éloigne » | « La calamité s'éloigne. Elle reviendra si tu retournes sur tes applis. » |

Une seule calamité par soir : tirée au hasard, jamais la même que la veille. Les niveaux 1 et 2, c'est elle. Au niveau 3, la foudre s'ajoute et vise la tour, quelle que soit la calamité du soir. C'est le seul changement dans les règles (`calamityKind` tire par soir au lieu de suivre le niveau), et il ne touche que ce qu'on voit.

## Les écrans

**La pilule du haut.** Rien de neuf tant que tout va bien. Le sablier passe du doré à la braise entre la moitié et la limite. Pas de jauge en plus, pas de trait.

**La petite pilule de la calamité** (phases 2 à 6). Sous la pilule du haut, centrée, en verre fumé avec la spirale braise. Une ligne : « Une calamité approche », puis le compte à rebours en icône + chiffre dès le présage. On la touche, elle ouvre le panneau du présage.

**Le panneau du présage** (remplace l'écran « Orage » de la maquette). La cité derrière, la masse sombre à la lisière. Titre « Une calamité approche », une ligne : « Encore 10 min d'applis et elle frappe. » Bouton crème « Bloquer 1 h » (sous-ligne : « Elle s'éloigne », la seule qui tienne à côté de « Plus tard »), et « Plus tard ».

**Bloquer 1 h, la récompense.** On voit la masse reculer vers l'horizon et la lumière revenir (3 s), avant l'écran du focus. C'est le moment à soigner le plus, c'est lui qui donne envie de recommencer.

**Le retour après une frappe** (lot 2 de `pret-a-sortir.md`, même chemin que la fête) :
1. La scène rejouée, 3 à 6 s, « Passer » toujours là. La masse arrive en accéléré, son nom s'écrit au centre (« La tempête de sable »), elle frappe les vrais bâtiments en ruines. S'il y a eu plusieurs frappes dans la soirée, elles s'enchaînent, 2 s chacune, la tour en dernier. Une vibration à chaque coup.
2. La carte, au format de celle des paliers : l'icône de la calamité, son nom, puis en icône + chiffre : bâtiments en ruines, habitants perdus, minutes au-delà de la limite. Tant qu'elle rôde (le soir même), le bouton crème est « Bloquer 1 h » (« Elle s'éloigne, tes ruines se relèvent ») : c'est un focus, donc il arrête l'escalade et relève les ruines d'un seul geste. Le lendemain, il devient « Reconstruire » (Bâtir, les ruines en tête). Toujours avec « Voir ma cité ».

**Le retour après une calamité éloignée.** Une bulle courte à l'ouverture : « Hier soir, tu as éloigné une calamité. » Pas de carte. Ça compte autant que le reste pour l'envie de revenir.

**Les ruines gardent la trace** de ce qui les a frappées : murs noircis, à moitié sous le sable, fendus, marqués de boue. Seulement visuel, et ça raconte la soirée le lendemain matin sans un mot.

## Les calamités

| Calamité | Comment elle se dévoile | La frappe | La trace sur les ruines |
|---|---|---|---|
| Pluie de feu | La masse rougeoit de l'intérieur | Des boules de feu tombent en traînées, les toits s'embrasent | Murs noircis, braises qui fument |
| Séisme | La masse est un nuage de poussière soulevé par le sol | Le sol ondule, la caméra tremble fort, les murs s'affaissent | Fissures, murs penchés |
| Tempête de sable | La masse devient un mur beige | La cité disparaît dans le sable puis réapparaît | Sable amassé contre les murs |
| Crue | La masse crève en pluie, le fleuve gonfle | Une vague brune sort du lit et traverse les cases | Traces de boue, flaques |
| Foudre (niveau 3, toutes) | | Un éclair sur le dernier étage, qui s'écroule | Le haut de la tour fume |

Pour plus tard : nuée de sauterelles, trombe de sable, grêle. Une scène de plus chacune, rien d'autre.

Pas de particules de Godot sur le Pixel : tout passe par les bouffées de `Fx` (animées par la carte graphique, comme les étincelles de la fête), le brouillard et deux maillages faits à la main. Les scènes sont dans `game/scripts/strike.gd` (étape 5).

## L'ordre de travail

1. **Les mots** (fait le 8 décembre) : plus d'« orage » ni de nom de calamité dans l'interface et les notifications (`Storm.kt`, Mes applis, Autorisations, Réglages), canal « Les calamités », spirale pour la petite icône des notifications (`calamity_orage.xml`, nom gardé) et dans le kit (`calamite`, avec `feu`, `sable`, `seisme`, `crue`, `foudre` pour après la frappe ; `menace` retirée, puis revenue le 8 décembre au trait, en nuage à l'œil, pour la Menace de 0 à 100 dans la pilule du haut). Restent « Orage » dans le panneau de test et les noms internes (`storm`, canal `orage`).
2. **Les phases** (fait le 8 décembre) : `menacePhase` (`app/src/rules/phases.ts`) donne la phase (calme, ombre, approche, présage, frappe), l'avancée de la masse (0 absente, 0,05 à l'horizon à la moitié de la limite, 0,4 aux trois quarts, 0,8 à la lisière à la limite, 1 à la première frappe), le niveau atteint et les minutes avant la prochaine frappe. L'appli l'envoie à Godot (`rn_menace(ciel, avancée, phase)`, gardés dans `menace_approach` et `menace_phase` pour l'étape 3). `calamityOfDay` tire la calamité du soir (feu, sable, séisme, crue), la même pour tout le monde ce jour-là, jamais celle de la veille ; la foudre n'est plus un type, elle suit la perte d'un étage. Le natif envoie la notification silencieuse des trois quarts sur un canal « Les signes » sans son (`MENACE.omen`). Le panneau de test saute d'une phase à l'autre. Tests dans `rules/__tests__/phases.test.ts`.
3. **La masse qui avance** (fait le 8 décembre, premier jet) : `Front` (`game/scripts/front.gd`, `shaders/front.gdshader`), un mur d'environ 1 100 volutes tournées vers la caméra en un seul maillage, comme la brume (pas de particules, que le Pixel dessine mal). Elle suit l'avancée reçue (`rn_menace`) et y glisse en une vingtaine de secondes ; à l'ouverture, elle y est tout de suite. Au loin, une bande basse et voilée à droite de l'horizon ; puis elle grandit, s'élargit vers la gauche et couvre le ciel à la lisière. Son pied suit le sable et se perd dans une jupe de poussière. La brume s'efface derrière elle et s'assombrit avec le ciel. Le vent (global `wind`) couche la fumée des fours et fait vaciller les torches. Captures : `-- --kphases=<dossier>` ; sur le téléphone, le mot `menace=0.8` dans debug.txt. Pixel : 58 à 60 images par seconde au présage. Rendus : `art/progression/rendu-godot/calamite-masse-*.jpg`. Pas fait : le sable soulevé au sol par le vent.
4. **La petite pilule et le panneau du présage** (fait le 8 décembre, vu sur le Pixel de jour) : `CalamityPill` dans le kit, posée par l'accueil sous la pilule du palier dès les trois quarts de la limite (« Une calamité approche », puis « · [sablier] 10 » dès le présage, « La calamité rôde » après une frappe). Les bulles descendent d'un cran quand elle est là. On la touche : le panneau du présage (`OmenSheet`), qui s'ouvre aussi tout seul au présage, une fois par retour dans l'appli. C'est un panneau du bas du kit plutôt que la carte en haut de la maquette : la cité et la masse restent visibles au-dessus. « Bloquer 1 h » (sous-ligne « Elle s'éloigne ») lance un focus d'une heure ; « Plus tard » ferme. Les minutes avant la frappe se comptent dès l'approche (`strikeIn`).
5. **Les frappes** (fait le 8 décembre, premier jet) : `Strike` (`game/scripts/strike.gd`), joué par `rn_calamity`, qui rend la durée de la scène. La masse se dévoile d'abord (`Front.reveal`, 1,2 s) : rouge sombre qui rougeoit du dedans pour le feu, nuage de poussière ocre pour le séisme, mur beige pour le sable, gris-bleu avec des rideaux de pluie pour la crue ; après une frappe, l'appli lui envoie la calamité du soir (`cityMenace`) et elle en garde l'allure tant qu'elle rôde. Pluie de feu : des boules de feu avec leur traînée et leur fumée tombent l'une après l'autre sur les bâtiments touchés (et quelques-unes dans le sable), éclat, braises, toit en flammes 3 s et colonne de fumée noire couchée par le vent. Séisme : grondement, grande secousse, deux vagues de poussière qui roulent depuis le pied de la tour, tout le sol qui fume, les bâtiments touchés dans un nuage de gravats, une réplique. Tempête de sable : le brouillard monte jusqu'à cacher la cité, des traînées de sable filent devant la caméra, puis elle réapparaît. Crue : la pluie (traits étirés), une nappe de boue sort du lit et traverse toute la cité, éclaboussures sur les bâtiments touchés, puis elle se retire (`shaders/flood.gdshader`). Foudre, en dernier : un éclair brisé à deux branches (`shaders/bolt.gdshader`), deux éclats, l'image blanchit (moins le jour), gravats et fumée en haut de la tour. Les traces : chaque ruine garde la calamité qui l'a abattue (`Building.struck`, posé dans `time.ts`, effacé quand elle est relevée), dessinée par `RuinMarks` (`game/scripts/kingdom/ruin_marks.gd`, `shaders/ruin_mark.gdshader`) : sol noirci et filet de fumée (braises la nuit), dune de sable contre la ruine, sol fendu, boue et flaque. Captures : `-- --kstrikes=<dossier>` et `-- --kruins=<dossier> --sample=<royaume>` ; sur le téléphone, `strike=fire` (ou `quake`, `sand`, `flood`, avec `+foudre`) dans debug.txt joue une frappe sans toucher au royaume. Pixel : 56 à 60 images par seconde pendant les frappes. Rendus : `art/progression/rendu-godot/calamite-frappes.jpg`, `calamite-traces-ruines.jpg`. Pas fait : les murs eux-mêmes noircis ou penchés (seul le sol autour est marqué), la fumée en haut de la tour après la foudre, le sol qui ondule au séisme, aucun son.
6. **Le retour** : la scène rejouée enchaînée et la carte, sur le chemin déjà fait pour la fête. Écrit le 8 décembre (`CalamityView`, `CalamityCard`, `kingdom/struck.ts`), détails au lot 2 de `pret-a-sortir.md`. Si `rn_calamity` rend la durée de sa scène, la dernière frappe dure ce temps-là (6 s au plus).
7. **Le recul** quand on bloque (fait le 17 décembre, vu sur l'émulateur) : « Bloquer 1 h » passe la Menace en `calm`, la masse s'en va et le ciel s'éclaircit tout de suite. L'heure tenue, la calamité ne revient pas avant minuit ; arrêtée, elle revient là où elle en était.
8. Essai sur le Pixel, de jour et de nuit, à chaque étape. Le panneau de test garde ses boutons pour sauter d'une phase à l'autre.

## Se rapprocher des maquettes : la méthode (8 décembre)

Les effets faits de petites bouffées en code plafonnent loin des maquettes. La règle choisie : **l'IA fait la forme et la matière, Godot fait la lumière**, pour que tout suive le jour, la nuit et la caméra qui tourne.

- **Ce que le soleil éclaire** (masses, fumée, poussière) : généré par Gemini en gris neutre, éclairé uniformément, sur fond magenta uni, avec la maquette en référence de style (`art/calamites-vfx/*.json`, `node tools/gemini-image.mjs`). Détouré par `tools/key-magenta.py`, posé en grandes cartes face à la caméra (`MassCards`, `shaders/mass_card.gdshader`) : le relief est déduit de l'image, la lumière vient de la scène, les cartes dérivent et roulent lentement.
- **Ce qui brille par soi-même** (boules de feu, flammes, impacts) : généré entier sur fond noir uni, préparé par `tools/key-black.py`, dessiné en ajout de lumière (`FireCards`, `shaders/fire_card.gdshader`) ; les flammes ondulent dans le shader.
- **La lumière du feu sur la scène** : les flammes et les impacts prennent des points de lumière des torches (`Glows.set_fires`), et l'ambiance de nuit tire vers l'orangé (`DayCycle.fire`).
- **Le banc** : une capture au cadrage de l'accueil, à côté de la maquette, avec les tons mesurés au pixel (masse, sol, ciel), et une vidéo (`--write-movie`). On corrige jusqu'à ce que l'image fixe tienne, puis le mouvement, puis le Pixel.

**La pluie de feu, finie** (8 décembre). La masse en cartes remplace l'ancien front à toutes les phases (`Front.painted`, vrai ; `Front.cards`) : une seule masse de fumée générée (`fumee-mur`, `fumee-voile`, gris normalisé par `key-magenta.py --norm`), qui suit l'avancée (`MassCards.STOPS` : distance, taille, bord gauche, voile de l'air, flou au loin, décalage vers la droite, distance des bancs bas) et ne monte en hauteur qu'à la lisière. Les bancs de fumée basse viennent jusque derrière la cité à la frappe (juste après le fleuve, comme la maquette) en gardant leur taille à l'écran, et leur pied s'efface au ras du sable (`base_y`, `foot_h` de `mass_card.gdshader`) : plus de ligne nette. Steven a aimé la masse : bien éclairée par la scène, assez stylisée ; à garder.

Ce qui brille : les boules de feu restent peintes (`meteore-c`, `meteore-a`, `fire_card.gdshader`) ; le reste est calculé (`fire_proc.gdshader`, une seule matière, une passe) : des langues de flammes rondes en bas, effilées en haut, que le bruit ronge et fait monter (des lambeaux se détachent), leur halo et des braises qui montent ; à chaque impact, un éclair, une boule qui enfle, blanchit, rougit et part en fumée, des étincelles qui retombent, une trace de suie au sol dont les braises refroidissent en quatre secondes, une bouffée de fumée grise qui part avec le vent. Une vingtaine d'impacts tombent tout autour de la cité bâtie (un tiers derrière, un tiers sur les côtés, un tiers devant, de biais), quelques-uns plus loin sous la masse. Les murs touchés se couvrent de suie et de fissures qui rougeoient (`Glows.set_burns`, `burn_at` dans `torch_light.gdshaderinc`).

La lumière (mesurée au pixel sur `nuit-4-frappe.jpg`) : sous la pluie de feu, l'orage ne voile plus la lumière, la lune éclaire plus fort, l'ambiance tire vers le mauve chaud, l'argile garde sa couleur chaude la nuit (`night_blue` baisse), le sable passe au mauve et ses rides se creusent (`Strike._sand_fire`), les feux et les impacts posent des flaques de lumière chaude (rayon 15 m). Cité 0,44 / 0,31 / 0,32 contre 0,45 / 0,29 / 0,31 sur la maquette, quartiles 0,24 à 0,40 contre 0,24 à 0,42 ; sol 0,29 / 0,21 / 0,33 contre 0,27 / 0,21 / 0,29. `Strike.painted` (vrai) choisit cette version. Banc : `-- --kfire=<dossier>` (nuit ; un dossier finissant par `jour` : de jour), avec `--write-movie x.avi --fixed-fps 30` pour la vidéo ; `-- --kphases=<dossier>` pour les phases. Rendus : `art/calamites-vfx/pluie-de-feu-nuit.mp4`, `pluie-de-feu-jour.mp4`, `pilote-pluie-de-feu-vs-maquette.jpg`, `masse-phases-vs-maquettes.jpg`. Reste loin : au loin et à l'approche, la masse est plus sombre et plus découpée que sur la maquette.

**Les quatre autres, même recette** (8 décembre). Quatre images Gemini de plus (`art/calamites-vfx/autres.json` : `sable-mur`, `sable-rafale`, `poussiere-mur`, `orage-nuage`), le reste calculé dans `fire_proc.gdshader`. Chaque calamité a sa lumière, mesurée sur sa maquette (`DayCycle.GRADES`, une ligne de jour et une de nuit : ambiance, soleil, ombres, et pour la crue la nuit bleue qui s'efface), et sa matière de masse (`MassCards.LOOK_MAT`, `LOOK_STOP`).

- **Tempête de sable** (`jour-4-frappe.jpg`) : la masse devient un mur de grosses volutes dorées (`poussiere-mur` seule, teinte poussée au-dessus de 1, relief marqué, détail fin effacé), plus près (36 m) et deux fois plus grand, qui descend jusque derrière le fleuve par des bancs bas de la même couleur, voilés ; lumière ambrée, brouillard doré qui voile le fond sans effacer la cité ; de larges flots de sable roulent au ras du sol dans le sens du vent, à travers la cité et devant elle (`GustCards`, `scripts/gust_cards.gd`, `shaders/sand_flow.gdshader`). Ils ont du volume : une seule nappe posée à 2,4 m au-dessus du sable sert de toit, et chaque pixel suit son rayon à travers la tranche en 8 pas (décalés d'un pixel à l'autre). Un bruit raccordable (`textures/vfx/flot-bruit.png`) étiré le long du vent, qui file à 8 m/s et serpente, donne la hauteur du flot en chaque point ; le dessus prend la lumière, le cœur reste dans l'ombre, la pente tournée vers le soleil s'éclaire, de fines stries de vent passent dedans. Le rayon s'arrête sur ce qu'il touche (profondeur) : le sable enveloppe le pied des bâtiments et passe devant les passants, sans ligne nette. Couleur propre (non éclairés), du ton du sable le jour, bleu de lune la nuit. Premier plan 0,41 / 0,45 / 0,47 / 0,49 / 0,54 (5e à 95e centiles) contre 0,40 / 0,46 / 0,48 / 0,50 / 0,55 sur la maquette ; avant et après : `art/calamites-vfx/flots-de-sable-avant-apres.jpg`. Mur 0,47 / 0,59 / 0,68 (5e, 50e, 95e centiles) contre 0,48 / 0,58 / 0,69, teinte 0,73 / 0,57 / 0,32 contre 0,73 / 0,57 / 0,33 ; cité 0,64 / 0,46 / 0,28 contre 0,58 / 0,40 / 0,23, sol juste. Avant et après : `art/calamites-vfx/mur-de-sable-avant-apres.jpg`. Pixel avec ce mur : 60 images par seconde le jour, 57 à 61 la nuit.
- **Séisme** (`jour-x-seisme.jpg`) : masse de poussière gris mauve, plus claire que l'orage, lumière terne et mauve ; trois fissures partent du pied de la tour vers la caméra et les côtés, avec une branche chacune, s'ouvrent en moins d'une seconde (fond noir, une paroi qui prend le jour, lèvres de sable clair) et crachent de la poussière là où elles s'ouvrent ; les bâtiments touchés s'effondrent dans un nuage. Cité 0,48 / 0,35 / 0,28 contre 0,45 / 0,33 / 0,30, ciel 0,35 contre 0,40, sol juste.
- **Crue** (`nuit-x-crue.jpg`) : nuage d'orage gris, nuit grise et chaude au lieu du bleu de lune, pluie près de la caméra et rideau de pluie sous la masse, boue grise et brune qui sort du fleuve et entre par l'arrière de la cité jusqu'un peu après la tour. Cité 0,36 / 0,32 / 0,32 contre 0,39 / 0,33 / 0,33, sol 0,37 contre 0,35.
- **Foudre** (`nuit-6-tour.jpg`, `jour-6-tour.jpg`) : un éclair plus épais, un éclat blanc et bleuté au sommet de la tour qui papillote deux fois, des gravats plus gros et un nuage de poussière claire que l'éclair éclaire en blanc ; l'écran ne blanchit presque plus.

Pixel : 58 à 61 images par seconde pendant les quatre, un seul creux à 51 au séisme. Vues sur le Pixel, de jour et de nuit : les traînées sont claires et dorées le jour, sourdes la nuit. Pour tester sur le téléphone, le mot `hour=` s'applique désormais avant `strike=`. Avant, une frappe lancée dans le même mot prenait les couleurs de l'heure d'avant, et les traînées sortaient sombres en plein jour.

Banc : `-- --kstrikes=<dossier> --kkind=sand,jour` (une ou plusieurs calamités, `jour` ou `nuit`). Rendus : `art/calamites-vfx/autres-calamites-vs-maquettes.jpg` et une vidéo par calamité (`tempete-de-sable-jour.mp4`, `seisme-jour.mp4`, `crue-et-foudre-nuit.mp4`). Reste loin : les volutes du mur sont plus floues et plus granuleuses que les lobes bien dessinés de la maquette, et il couvre tout l'horizon là où la maquette laisse voir le désert à gauche ; les flots de sable sont moins hauts et moins dramatiques au premier plan que ceux de la maquette, et le séisme n'a pas la percée de soleil rasant de la maquette ; les gravats de la foudre sont encore petits.

## Tranché (Steven, 8 décembre)

- **Une notification silencieuse aux trois quarts** de la limite : « Quelque chose se lève à l'horizon de ta cité. » Elle vient avec l'étape 2.
- **Jamais le nom dans les notifications.** Le nom vit dans l'appli, une fois qu'elle a frappé.
- **Une calamité par soir**, tirée au hasard, jamais la même que la veille.
