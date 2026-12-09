# Calamités : se rapprocher encore des maquettes (9 décembre)

Analyse de l'état des cinq frappes contre leurs maquettes, deux recherches (techniques d'effets sur mobile, mise en scène des catastrophes dans les jeux et les films) et un plan. Rien de payant n'est lancé : les prompts du bas attendent ton accord.

## En bref

- Le cadrage n'est pas en cause. Une caméra plus proche et plus plongeante a été essayée (`art/calamites-vfx/essai-cadrage-frappe.jpg`) : la vue d'accueil est déjà celle des maquettes. Leur cité paraît plus grande parce qu'elle est plus dense.
- Notre recette (une image IA fixe sur une carte, relief déduit de la luminosité, petits effets calculés) plafonne. Les maquettes montrent ce que donnent des simulations : des lobes nets, éclairés d'un côté et ombrés de l'autre, qui évoluent. Le métier y arrive avec des **simulations cuites en planches d'images, éclairées dans six directions**. Les sources sont gratuites (simulations JangaFX en CC0) et Blender 5.3 est déjà installé.
- La moitié de la « force » vient de la mise en scène, pas de la matière : une annonce avant le coup, l'impact comme moment le plus clair, un temps d'arrêt, une masse lente et des débris rapides, et la cité qui réagit.

## Image par image

Planche : `art/calamites-vfx/etat-vs-maquettes.jpg` (maquette à gauche, jeu à droite, au moment le plus fort).

- **Pluie de feu** : la maquette montre une vraie pluie, une vingtaine de petites têtes brillantes avec de longues traînées fines, toutes dans le même sens, à toutes les profondeurs. Chez nous, peu de météores, trop gros, à grosse tête texturée « en cuillère ». Son nuage est de la fumée grise dont le dessous est éclairé en orange par les feux ; le nôtre est orange et gaufré, on dirait du corail. Ses maisons brûlent de l'intérieur ; chez nous, des anneaux de lave sur le sable.
- **Tempête de sable** : la plus proche, après le travail du 9 décembre. Il manque la lisière du mur posée au sol derrière le fleuve et le sable qui s'en déverse, et des volutes plus nettes.
- **Séisme** : la maquette a une colonne de poussière qui monte jusqu'au ciel, une percée de soleil sur l'horizon, et des fissures fines qui se ramifient à travers la place. Chez nous, un nuage gaufré de dessin animé, un dôme derrière la tour qui évoque un champignon atomique (même dôme à la pluie de feu), des tranchées noires épaisses et de la poussière en boules de coton.
- **Crue** : la maquette a de l'eau partout entre les maisons, qui brille et reflète les fenêtres, et des rideaux de pluie sous un vrai cumulonimbus. Chez nous, la boue est une bande sombre derrière la cité, le sol de devant reste sec, la pluie est clairsemée, la lune trop nette.
- **Foudre** : la maquette fait exploser le haut de la tour, avec des briques et des planches projetées et un nuage de poussière blanche. Chez nous, une boule blanche au sommet et un éclair épais, sans débris au moment fort.

## Les causes communes

1. **Le relief tiré de la luminosité** donne aux nuages un aspect de bas-relief en plastique. Il faut de vrais éclairages (six directions) ou de vraies normales.
2. **Une image fixe** : la masse ne fait que glisser et respirer. Une planche simulée bouge comme de la fumée.
3. **Peu d'éléments, trop gros, et ronds.** Les maquettes en mettent beaucoup, petits, en profondeur, avec des formes dirigées et effilochées.
4. **La cité ne réagit pas assez** : pas de feu dans les maisons, pas d'eau au sol, pas de débris, pas de bâtiment qui tremble.
5. **Le rythme** : pas d'annonce, pas d'arrêt sur l'impact, l'impact n'est pas toujours le moment le plus clair.

## Ce que disent les recherches

**Mise en scène** (sources ci-dessous) :
- Annonce, coup, retombée. Le coup a le plus fort contraste et le plus d'éléments ; la retombée est douce et courte. Chaque élément atteint son pic dans le premier quart de sa vie, puis s'éteint lentement.
- Un temps d'arrêt à l'impact (« hit-stop »), plus long pour l'électricité, avec l'objet touché qui vibre et dont la vibration décroît. Sakurai la renforce quand la caméra est loin, ce qui est notre cas.
- Tremblement de caméra piloté par un « trauma » qui décroît, au carré, avec du bruit lent pour rouler plutôt que trembloter.
- La grande masse bouge lentement (Dune : le mur « ne bouge presque pas »), la vitesse est dans les débris et les flots devant. Fury Road : sept couches de poussière, la cité cachée puis révélée.
- Le son change la qualité perçue de l'image (étude sur 108 personnes). Les vibrations doivent coller au son et à l'image, courtes pour un impact, continues pour un grondement.

**Par calamité** :
- **Feu** : cercles qui rougeoient sur les toits visés et ciel qui rougit avant la chute, un météore héros plus gros et plus lent, à l'impact un éclair, une onde qui ne dure qu'un instant, des pierres qui retombent et une fumée qu'on a le temps de voir.
- **Séisme** : un premier coup sec, puis le vrai roulement vers 1,5 s (c'est ainsi que les ondes arrivent) ; une fissure qui file droit avec de la poussière fine entre les lèvres ; les bâtiments qui vibrent puis oscillent lentement.
- **Sable** : la lumière vire à l'orange et baisse à l'arrivée du mur, le pied du mur sombre et dentelé, des éclairs dans la tempête, du sable sur les bords de l'écran.
- **Crue** : un front à la crête lisible avec des débris dedans, le plus clair sur la crête, un éclair qui révèle la vague.
- **Foudre** : des étincelles qui grimpent au sommet de la tour avant le coup, trois papillotements, un éclair de 0,3 à 0,4 s qui s'amincit en s'éteignant, un arrêt sur l'impact.

**Techniques, de la plus rentable à la moins** :
1. **Planches simulées éclairées dans six directions.** La simulation est rendue six fois, chacune sous une seule lumière (droite, haut, arrière, gauche, bas, avant), rangées dans deux textures ; le shader mélange les six selon le soleil de la scène. C'est ce qui donne des lobes nets éclairés comme la masse de la maquette, jour et nuit. Sources gratuites : les simulations CC0 de JangaFX (onde de poussière, impact de poussière, explosion au sol, tornade en boucle, panache de fumée, nuages), ouvertes dans Blender, rendues en six passes. Planche de 2048 px, 8 × 8 images de 256 px, environ 11 Mo par effet. Deux lectures de texture par pixel ; le vrai coût est la surface couverte, donc des cartes découpées au plus près.
2. **Vecteurs de mouvement entre les images** (MotionFrame, gratuit) : une boucle fluide avec 32 images au lieu de 120. Deux lectures de plus.
3. **Bouffées en maillage « pâte à modeler »** : des sphères déformées par du bruit, opaques, creux assombris. Sea of Thieves fait ses nuages ainsi. Le plus proche du rendu des maquettes pour l'avant du mur de sable et les panaches d'impact. Pas de `discard` sur PowerVR : on les fait disparaître en les rétrécissant.
4. **La lumière, presque gratuite** : 2 ou 3 lumières sans ombre pour les toits en feu, la foudre en 2 ou 3 éclats du soleil et du brouillard vers le blanc, la tempête qui baisse le soleil et l'opacité des ombres. Le glow marche en Compatibility.
5. **Effondrements cuits en texture de sommets (VAT)** : OpenVAT dans Blender, un greffon Godot qui marche avec tous les rendus. Pour les murs qui tombent et les débris de la tour. La crue est mieux servie par une grille qui suit une hauteur cuite.
6. **Vidéo IA convertie en planche** : bon pour ce qui brille (boule de feu, éclair, éclat), environ 3 $ le clip de 5 s, qualité inégale ; mauvais pour le sable et la poussière éclairés.
7. **Effets d'écran** : distorsion de chaleur seulement sur de petits quads, flou radial seulement sur l'image de l'éclair ; lire l'écran coûte cher sur ce type de puce.
8. **Volumes calculés rayon par rayon** : un test de nuages sur mobile tombait à 3 images par seconde avec 64 pas. On garde nos flots de sable, on n'en fait pas plus.

## Trois chemins

| | Quoi | Coût | Gain |
|---|---|---|---|
| **A. Mise en scène** | Annonce, arrêt sur l'impact, vibration des bâtiments, éclats de lumière, et les défauts nets ci-dessus (dôme, fissures, météores, boules de coton) | Gratuit, quelques jours | Moyen sur l'image, fort sur le ressenti |
| **B. Simulations cuites** | Planches éclairées en six directions depuis les simulations CC0 + Blender, vecteurs de mouvement, effondrements en VAT | Gratuit, plus long (la chaîne d'outils d'abord) | Fort : la matière des maquettes |
| **C. Vidéo IA** | Boules de feu, éclats, éclair en planches tirées de clips générés | Payant (~3 $ le clip), au cas par cas | Moyen, seulement pour ce qui brille |

**Recommandation : A puis B, sans C pour l'instant.** A d'abord, parce que c'est ce qui rend une frappe « forte » et que ça ne dépend d'aucun outil. Puis B, en commençant par la poussière du séisme, la plus loin de sa maquette : si la première planche tient sur le Pixel, le mur de sable, la fumée du feu et le nuage de la foudre suivent. C seulement si les boules de feu restent faibles après A.

## Ce qui est fait (9 décembre)

**A, la mise en scène :**

- Pour toutes : un arrêt sur l'impact (`Strike._hitstop`, le temps presque figé 0,08 à 0,2 s), une caméra qui roule au lieu de sauter au hasard (`CityCamera.shake(force, rythme)`, bruit lisse et léger roulis), des bâtiments qui vibrent sous le choc (`shaders/tremor.gdshaderinc`, quatre points de choc et l'oscillation de toute la cité), et de vrais débris en 3D, briques et planches qui volent, rebondissent et s'enfoncent (`scripts/debris.gd`).
- La foudre : des étincelles qui grimpent au sommet avant le coup, la tour qui frémit, trois passages de l'éclair, plus fin, puis le haut qui explose en briques, planches et poussière.
- La pluie de feu : quarante petites boules à longue traînée fine (la boule reste ronde, seule la queue s'étire), cœur chauffé à blanc, une grosse boule qui tombe près de la cité (arrêt, onde de sable, cailloux), les toits visés qui rougeoient avant le coup, une fumée grise éclairée par en dessous, plus d'anneaux de lave au sol. La masse est grise en haut et ne rougeoit qu'en bas.
- Le séisme : un coup sec, un silence, puis la vraie secousse à 1,4 s qui fait rouler toute la cité ; des fissures fines et ramifiées ; un mur de poussière qui monte du sol, sans le dôme derrière la tour.
- La crue : l'eau gris-bleu la nuit, des rides étirées le long du courant, le reflet des fenêtres et des torches ; une pluie plus dense et un rideau du fond plus marqué.

**B, la première planche cuite :** la poussière du séisme. Plutôt que des VDB à télécharger, la simulation est faite dans Blender (Mantaflow), donc libre de droits par construction : `tools/blender/vfx_sixway.py` simule et rend chaque image sous six lumières, `tools/vfx_sixway_pack.py` assemble deux planches de 8 x 8, `shaders/sixway_puff.gdshader` les mélange selon le soleil du moment, `FireCards.dust` les pose.

**Sur le Pixel (9 décembre, 13 h 30, téléphone frais) :** les quatre frappes, de jour et de nuit, masse au maximum, tiennent entre 55 et 61 fps (58 à 61 la plupart du temps ; le creux à 55 est la pluie de feu de jour). Les débris sortaient presque noirs la nuit : ils ont maintenant une faible lueur propre (`Debris.set_night`).

**La lisière du mur de sable (9 décembre, soir) :** deuxième planche cuite, `volutes-sable` (`vfx_sixway.py --name volutes-sable`, réglages dans `PRESETS`) : une bande au sol qui souffle par bouffées, avec du détail fin (bruit de Mantaflow) et la simulation ralentie, pour que les 64 images restent dans la partie en volutes (plus tard, la fumée gonfle en un dôme lisse). Cuisson : 12 min. Dans le jeu, des cartes de 26 à 42 m relancées tout le long de la tempête au pied du mur, derrière le fleuve, voilées par l'air chargé (`dust_haze`) pour se fondre dans le mur, jour et nuit. `FireCards.dust` prend maintenant une planche (`DUST_SHEETS`). Le bord des cartes s'estompe : le filtrage lisait le bas de l'image voisine et laissait des traits fins dans le ciel. Sur le Pixel, elles se voient bien de jour comme de nuit ; elles ne coûtent rien de mesurable (sable 50 à 57 fps de jour pour 45 à 49 sans frappe), mais tout le téléphone était plus lent ce soir-là (tiède, 38 fps la nuit sans aucune frappe, contre 60 le matin).

**Reste :** le voile clair entre le mur du séisme et l'horizon (la brume du fond, pas la masse) ; la poussière cuite se lit moins sur le téléphone que sur le PC ; les vecteurs de mouvement entre les images de la planche, si le fondu se voit.

## Les prompts prêts (payants, à valider)

**Images de référence pour le rythme** (Gemini, 3 images par calamité, 15 en tout) : la maquette ne montre que le moment fort, il manque l'annonce et la retombée.

> Same camera, same city, same style as the reference image (soft clay 3D diorama, warm and gentle light). Show the moment **just before** the [calamity] strikes: [annonce propre à chaque calamité, par exemple « the target roofs glow faintly red, the sky under the cloud turns deep crimson, tiny embers drift down, the city is still intact and calm »]. Keep the composition identical to the reference, only the state of the scene changes. No text.

La même avec « at the exact instant of impact, the brightest moment » et « five seconds after, smoke settling, damage visible ».

**Clips vidéo pour ce qui brille** (seulement si on choisit C) :

> Locked-off camera, pure black background, a single fireball impact centered in the frame, filling the central half only: a white-hot flash, a short orange shockwave ring, a burst of sparks falling back with gravity, then thick dark smoke curling upward. Soft 3D animated film look, warm glow, no ground, no environment, no text. 5 seconds, the last frame dark like the first.

## Sources

- Six directions : https://unity.com/blog/engine-platform/realistic-smoke-with-6-way-lighting-in-vfx-graph, https://docs.o3de.org/docs/learning-guide/tutorials/rendering/six-point-lighting-tutorial/
- Simulations CC0 : https://jangafx.com/software/embergen/download/free-vdb-animations/
- Vecteurs de mouvement : https://github.com/aki-null/MotionFrame
- Bouffées en maillage : https://quirkbit.itch.io/adrift-arena/devlog/122433/creating-stylised-explosions
- VAT dans Godot : https://github.com/antzGames/OpenVAT-for-Godot
- Rendus de Godot et leurs limites : https://docs.godotengine.org/en/4.7/tutorials/rendering/renderers.html
- Volumes sur mobile : https://80.lv/articles/creating-volumetric-clouds-for-mobile-in-unreal-engine-5
- Rythme et lisibilité : https://www.vfxapprentice.com/blog/10-league-of-legends-vfx-design-tips, https://80.lv/articles/vfx-staples-shape-color-and-motion/
- Arrêt sur l'impact : https://www.ssbwiki.com/Hitlag, https://sourcegaming.info/2015/11/11/thoughts-on-hitstop-sakurais-famitsu-column-vol-490-1/
- Fury Road, Dune : https://www.fxguide.com/?p=58491, https://beforesandafters.com/2021/11/06/the-dune-visual-effects-team-used-sandscreens-instead-of-bluescreens/
- Son et image : https://mikezyda.com/resources/pubs/Presence9.6.pdf
- Vibrations Android : https://developer.android.com/develop/ui/views/haptics/haptics-principles

Non vérifié : aucun coût mesuré sur PowerVR (les chiffres de coût sont des estimations), aucun shader six directions tout fait pour Godot (à écrire), aucun jeu sorti avec des planches tirées de vidéo IA.
