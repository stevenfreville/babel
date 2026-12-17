# Calamity : plan pour coder l'appli

7 décembre 2026. Le design est tranché (`temps-ecran.md`, section « Décisions »). Ce document dit comment on le code : l'architecture, ce qu'on reprend d'Unfried et du jeu Godot, et les étapes, chacune testable sur le Pixel.

## Les choix d'architecture

Tranchés par Steven le 7 décembre : 1A, 2A, 3A, et l'écran de blocage avec « Retour » et « Arrêter le chantier ».

**1. Où vivent les règles du jeu (ressources, chantiers, calamités, paliers)**
- **A. En TypeScript, dans l'appli (recommandé).** Godot ne fait que dessiner. Les règles se testent sans téléphone, l'interface React Native les lit directement, et le royaume reste un petit fichier JSON, prêt pour la visite chez les amis.
- **B. En GDScript, dans Godot, comme l'ancien jeu.** On garde un seul langage pour le jeu, mais l'interface doit tout demander à Godot à travers le pont, et Godot ne tourne pas quand l'appli est fermée.

**2. Où vit le code de l'appli**
- **A. Un dossier `app/` dans ce dépôt (recommandé, si ça compile).** Un seul dépôt pour la cité et l'appli. Il faut d'abord activer les chemins longs de Windows (une commande administrateur) et une version récente de CMake, puis vérifier que la compilation Android passe.
- **B. Un dépôt à part dans `C:\dev\calamity`.** Ça marche déjà (c'est ce que fait le test technique), mais deux dépôts à tenir et un script qui copie la cité de l'un à l'autre.

Si A échoue au premier essai, on passe à B sans perdre de temps.

**3. Le code natif de blocage**
- **A. Un nouveau module `calamity-guard`, avec les morceaux utiles d'Unfried (recommandé).** Le service Android d'Unfried lit et écrit directement sa base SQLite (`unfried.db`, une dizaine de tables propres à Unfried). On reprend le compteur d'usage, l'écran de blocage, le service et le réveil par accessibilité, avec un simple stockage clé-valeur à la place.
- **B. Copier les modules d'Unfried tels quels.** Plus rapide au départ, mais on traîne la base d'Unfried, ses frites et ses quêtes, et chaque correction devient risquée.

Sur iPhone, la question ne se pose pas : la lib `react-native-device-activity` fait le gros du travail, et on reprend les extensions d'Unfried en les allégeant.

## L'architecture recommandée

```
app/                      appli Expo (SDK 58, React Native 0.88, expo-router)
  src/app/                les écrans
  src/rules/              les règles du jeu, en TypeScript pur, testées
  src/kingdom/            la sauvegarde et le journal des faits venus du natif
  src/city/               le pont vers Godot (commandes et événements)
  modules/calamity-guard/ Android : blocage, compteur d'usage, seuils, notifications
  targets/                iPhone : extensions Screen Time
game/                     la cité Godot, devenue une simple vue
```

**Le principe : le natif note des faits, TypeScript calcule le royaume.**
- Le natif ne connaît pas les règles. Il note ce qui se passe quand l'appli est fermée : « session de focus finie à 10 h 25 », « session arrêtée à 10 h 12 », « calamité de niveau 2 à 23 h 04 », « Bloquer 1 h accepté ».
- À chaque ouverture, TypeScript relit ces faits et fait avancer le royaume : revenu passif depuis la dernière fois, minutes de focus sur le chantier et les réparations, ruines tirées au sort (avec une graine fixée par le fait, donc toujours le même résultat).
- Ce que le natif doit savoir pour écrire ses notifications (applis suivies, limite, nombre de ruines par niveau selon la population) lui est poussé par TypeScript à chaque changement.

**La sauvegarde** : un fichier JSON (bâtiments, cases, ruines, étages, ressources, chantier et réparations en cours, palier, style de tour), plus le journal des faits déjà traités. C'est aussi le format qu'on enverra au serveur pour la visite des amis.

**Godot ne dessine que.** On lui envoie l'état du royaume, il le montre. Il renvoie les touchers (case touchée, bâtiment touché). Il joue les scènes : pluie de feu, séisme, foudre, bâtisseurs sur le chantier, ciel qui s'assombrit. Toute l'interface (barre du haut, Bâtir, focus, cartes) est en React Native, dans le style verre fumé et filet doré.

## Ce qu'on reprend

**Du jeu Godot (`game/`)** : l'île et les nuages, la tour, la caméra (glisser, pincer), les bâtisseurs et les habitants, les effets, le jour et la nuit, les modèles Meshy. On retire l'ancienne simulation (`sim.gd` : bâtisseurs formés, prêtres, solidité, cartes d'étage) et l'interface Godot (`game_ui.gd`). Ils restent dans l'historique git. On plafonne la cité à 30 images par seconde.

**D'Unfried (Android)** : le compteur d'usage exact (`UsageOracle`, `EventsWalker`), le service de premier plan, l'écran de blocage par-dessus les applis, le réveil par accessibilité (facultatif), le redémarrage au démarrage du téléphone, la liste des applis installées pour le choix, les écrans d'autorisations.

**D'Unfried (iPhone)** : la lib `react-native-device-activity` et son correctif (son de notification, délai), l'extension qui surveille l'usage et envoie les notifications aux seuils, l'écran de blocage personnalisé et ses boutons, le sélecteur d'applis d'Apple, les garde-fous de compilation (extensions iPhone seulement, plugins de config). Les pièges notés dans Unfried s'appliquent : pas de `_` dans les noms d'événements, 20 événements par activité, `includeEntireCategory={false}` obligatoire dans le sélecteur.

## Deux précisions imposées par les téléphones

- **Les seuils se comptent en minutes d'applis, pas en minutes d'horloge.** L'iPhone ne sait compter que le temps passé sur les applis. Donc la calamité de niveau 1 tombe après 10 minutes d'applis de plus que la limite, puis une de plus toutes les 30 minutes d'applis. Si on lâche son téléphone après le présage, l'orage ne frappe pas, et il revient si on reprend plus tard dans la soirée. C'est exactement ce que dit la notification « Orage éloigné ».
- **On ne peut pas vraiment « ouvrir une appli bloquée ».** Pendant un focus, elle affiche l'écran de blocage. Décidé : cet écran montre la cité et deux boutons, « Retour » (le chantier continue) et « Arrêter le chantier » (la session s'arrête, rien n'est perdu). C'est le seul moyen d'arrêter un focus en route, sur les deux téléphones. Sur Android (choix de Steven le 8 décembre), cet écran est Calamity elle-même, ramenée au premier plan sur l'écran du focus avec la vraie cité ; sur iPhone, c'est l'écran de blocage d'Apple, personnalisé.

## Les étapes

Chaque étape finit par une version installée sur le Pixel, que Steven peut tester.

**Étape 0 : le socle**
- Créer l'appli (selon le choix 2), avec la cité Godot dedans comme dans le test technique.
- Écrire les règles en TypeScript (`src/rules/`), avec les chiffres du doc dans un seul fichier.
- Rejouer en test les profils de `rythme-sim.py` et `personas-sim.py` : les paliers doivent tomber aux mêmes jours (Bourg jour 7, Ville jour 20, Empire jour 38 pour le joueur typique). Ça garantit que l'appli suit la simulation.

**Étape 1 : la cité dans l'appli (sans blocage)**
- Godot affiche le royaume à partir de l'état envoyé : bâtiments, chantiers, ruines, étages, zone constructible qui grandit à chaque palier.
- Accueil : la cité, bois, briques et habitants en haut, le bouton doré « Bâtir ».
- Bâtir : le panneau, les chantiers en cours (3 au plus), les bâtiments du palier suivant en silhouette, le choix de la case dans la cité, la durée.
- Un panneau de debug pour avancer le temps et simuler du focus et du scroll. On peut jouer une semaine en quelques minutes.
- Modèles 3D qui manquent : maison de brique, villa, carrière de marbre, palais (Meshy, un par un, avec l'accord de Steven pour chaque appel).

**Étape 2 : le focus pour de vrai (Android)**
- Choix des applis (une seule liste), autorisations (accès à l'usage, superposition, notifications, accessibilité facultative).
- Lancer un chantier bloque les applis le temps qu'il demande : 25 min pour une maison, 2 h pour un palais, plusieurs heures pour un étage haut. Pas de durée à choisir, pas de plafond (Steven, 14 décembre). L'écran de blocage aux couleurs de Calamity.
- Les bâtisseurs travaillent sur le chantier, l'écran de focus montre le temps qui reste.
- Notification « Ta maison est debout » programmée au lancement, annulée si on arrête.

**Étape 3 : le scroll détruit (Android)**
- Le service compte les minutes d'applis du jour. Le ciel s'assombrit à 50 % de la limite, dans l'appli.
- Présage à 100 %, calamités ensuite, avec les textes du doc et le bouton « Bloquer 1 h » qui bloque sans ouvrir l'appli.
- Après « Bloquer 1 h » sur une calamité, plus d'escalade ce soir-là. Remise à zéro à minuit.
- Au retour dans l'appli : la scène rejouée (3 à 5 s, on peut la passer), puis la carte « La pluie de feu a détruit 2 maisons » avec « Reconstruire » et « Voir ma cité ».

**Étape 4 : bêta Android**
- Premier lancement complet : la promesse, les applis, la limite, les autorisations, la première maison, le focus de 25 min proposé.
- Réglages : applis, limite, notifications.
- Statistiques anonymes pour régler l'équilibre : présage vu, « Bloquer 1 h » accepté ou non, sessions finies ou arrêtées, calamités, paliers. C'est ce qui remplacera les taux d'acceptation supposés.
- Crashs remontés. Test sur les téléphones plus faibles de Steven. Mise en test fermé sur le Play Store.

**Étape 5 : iPhone**
- Demander à Apple l'autorisation Family Controls pour Calamity **dès l'étape 0** : elle est liée à chaque identifiant d'appli et peut prendre des semaines.
- Seuils d'usage, notifications et blocage par les extensions Screen Time ; bouton « Arrêter le chantier » sur l'écran de blocage.
- Compilation par EAS ou sur le Mac, puis TestFlight.

**Étape 6 : le fond d'écran animé (Android)**
- Le recâbler sur la cité intégrée : il montre le royaume et le ciel de la Menace. C'est le morceau le plus incertain techniquement, d'où sa place à la fin.

## Où on en est

**Étape 0 (7 décembre, en cours)**
- L'appli est dans `app/` : Expo SDK 58, React Native 0.88, expo-router, identifiant `app.calamity` (Android et iPhone, à garder pour la demande Family Controls).
- Les règles sont dans `app/src/rules/`. Les tests (`npm test`) rejouent le bot de `rythme-sim.py` sur les vraies règles : 40 parties par profil, mêmes paliers que la simulation Python (joueur typique : Bourg jour 7,3, Ville jour 19,8, Empire jour 39,1).
- Précision ajoutée en codant : le focus relève aussi les ruines qu'on n'a pas choisies, une fois le chantier fini. C'est ce qui permet à « Bloquer 1 h » de relever les ruines.
- La place, c'est la tour qui la donne : le rempart part à 26 m et recule de 6,8 m aux étages de `RAMPART_FLOORS` (12, 24, 38, 55, 75, 100, 130, 165, 205, 250, 300), pour de bon. Les paliers n'en ouvrent pas. L'île et le fleuve reculent avec lui. Une cité pleine n'est jamais coincée : on détruit un bâtiment, ou un atelier prend un niveau sur place (voir `docs/temps-ecran.md`, « Les ateliers stockent »).
- Le plan de ville est en rues rondes (choix de Steven le 17 décembre, à la place des quartiers libres de la veille et des anneaux de l'éventail ; voir `docs/temps-ecran.md`, « Les rues rondes »). Autour de la place ronde, des rues tirées de la graine font le tour de la tour, reliées par des ruelles, et trois avenues vont aux portes. Les deux côtés de chaque rue sont découpés en parcelles fixes : un bâtiment en prend une, la porte vers la rue, et une carrière deux côte à côte. (i, j) n'est plus une case mais un code de place (la rue et son côté, puis le numéro de la parcelle), que seul `app/src/rules/streets.ts` sait lire (géométrie, pose, contour libre, rues, champs) ; `kingdom.ts` s'en sert pour le royaume, et `oldPlans.ts` range une fois les cités des plans d'avant. Godot ne connaît pas les rues rondes : l'état lui donne, pour chaque bâtiment, son emprise en mètres (`rect` : x, z, lacet, largeur, fond), son modèle (`pol`, `fit`), sa cour (`yard`), et pour une maison son niveau (`home`) et ce qui l'entoure (`near`, en bits), dont Godot tire sa forme (`homes.gd`), et pour le plan les rues à tracer et le rayon du rempart. Un toucher du sol remonte en mètres, et ce sont les règles qui en font une place (`pickAt`, `buildingOn`).
- Les cités d'avant (le quadrillage à rues carrées, en jeu du 14 décembre au matin jusqu'à la bascule du même jour) passent sur les parcelles à l'ouverture de leur sauvegarde, une fois : `settle` pose chaque bâtiment sur l'emplacement libre le plus proche de là où il était (`fanFromGrid`), marque la sauvegarde (`plan: 'fan'`) et garde l'ancienne à côté (`kingdom-quadrillage.json`). Rien n'est perdu : ni bâtiment, ni chantier, ni dégât. Le moteur sait encore dessiner un état du quadrillage (les cités simulées d'avant), mais l'appli n'en envoie plus.
- Deux plans ont été quittés le 14 décembre : le rond sur cases carrées (39 % de cases où bâtir, du sable entre les façades et les pavés) et le carré à place ronde (gardé quelques heures). Les comparaisons sont sur les pages de `art/progression/plans-de-ville/`.
- Pour voir des cités d'une semaine à un an sur les vraies règles : `WRITE_CITIES=<dossier> npx vitest run src/city/__tests__/cites.test.ts`, puis une copie du jeu avec `--sample=<dossier>/thomas-j090.json`.
- La tour se dessine étage par étage (14 décembre) : `Models.tower_floors` rend un maillage par étage, avec les niveaux de détail calculés à l'import de `tower.glb`, et `KingdomView` pose un nœud par étage. Le jeu ne dessine que les étages à l'écran et allège ceux qui sont loin. En un seul bloc, une tour de 136 étages envoyait 960 000 triangles à chaque image, même quand on n'en voyait que le pied : la cité d'un an tournait à 32 images par seconde sur le Pixel, contre 56 pour une cité de 10 bâtiments. Compté sur l'ordinateur, la même vue passe de 1,11 million de triangles à 261 000, et de 244 appels de dessin à 137, images identiques. Sur le Pixel, le gain est plus petit que ce compte ne le laissait croire : cité d'un an, téléphone tiède (39 °C), 34 images par seconde de jour et 31 de nuit avec la tour en un bloc, 37 et 33 étage par étage. Les triangles n'étaient donc pas le frein principal ; ce qui reste à chercher est du côté des pixels à peindre (le flou de profondeur coûte 6 à 8 images par seconde à lui seul) et de la chaleur du téléphone. La forme de la tour ne change pas et rien n'est à recuire. `Models.tower_body` (le bloc unique) ne sert plus qu'à la démo.

**Étape 5, iPhone (14 décembre, lancée côté Apple)**
- Choix de Steven : compilation sur le Mac, comme Unfried (`prebuild`, puis `xcodebuild`, signature automatique, sans EAS). Contenu à égalité avec Android, sauf ce que l'iPhone ne permet pas ; pas de « Enregistrer en fond d'écran ».
- Identifiants créés dans le compte développeur (équipe `8ZQMS8B2G4`) : `app.calamity`, `app.calamity.ActivityMonitorExtension`, `app.calamity.ShieldAction`, `app.calamity.ShieldConfiguration`, tous avec App Groups et Family Controls (Distribution). Groupe d'applis : `group.app.calamity`.
- Family Controls (Distribution) est déjà accordé à l'équipe : c'est une simple case à cocher sur un nouvel identifiant, aucune demande à envoyer.
- Fiche créée dans App Store Connect : « Calamity: Screen Time Game », identifiant Apple `6847067062`, langue principale anglais (États-Unis), version 1.0 en attente d'une compilation.
- Les dossiers de `app/targets/` doivent garder les noms `ActivityMonitorExtension`, `ShieldAction` et `ShieldConfiguration` pour tomber sur ces identifiants.
- Fait sur le Mac le 14 décembre : la config iOS d'`app.json`, la cité exportée en `main.pck`, `npm run release:ios`, et la version 1.0.0 (1) envoyée sur TestFlight (testeurs internes). Elle part sans PostHog ni Firebase.
- Mesuré sur l'iPhone XR (iOS 18.7, version de sortie) : cité prête en 2,5 s, environ 40 images par seconde, 487 Mo, 52 % d'un cœur. iOS 16.4 au minimum, celui d'Expo 58.
- RevenueCat est hors d'iOS : son pod demande PurchasesHybridCommon 21.3.0, introuvable sur CocoaPods.
- La fiche du magasin est prête dans `docs/fiche-app-store.md`. À aligner avant la validation : la fiche dit « 1.0 », la compilation « 1.0.0 ».
- Reste : le temps d'écran sur iPhone (rien dans `calamity-guard`, pas de `targets/`), les statistiques et les plantages, le widget.

**Commandes (depuis `app/`)**
- `npm test` : les règles et le rythme.
- `npm run typecheck`
- `npm run sync-godot` : exporte la cité de `game/` dans l'appli. À relancer après chaque changement dans le jeu.
- Sur téléphone, on tourne toujours dans un Expo Development Build (`expo-dev-client`), jamais dans Expo Go : la cité Godot, Firebase et `modules/` sont du code natif.
- `npm run phone:install` : compile le development build dans `C:\dev\calamity` (chemins trop longs dans le dépôt) et l'installe sur le téléphone branché. Une fois, puis après un changement natif (paquet, `app.json`, plugins).
- `npm run phone` : les modifications en direct sur le téléphone, dans le development build. Une sauvegarde dans `src/` recharge l'appli tout de suite ; une sauvegarde dans `game/` réexporte la cité, la pousse et relance l'appli (une quinzaine de secondes). La version dev lit cette cité avant celle de l'APK. Metro prend le port 8081, ou le premier libre après lui.
- À la main : `npx expo prebuild --platform android`, puis `cd android && ./gradlew assembleDebug -PreactNativeArchitectures=arm64-v8a`, puis `adb install -r app/build/outputs/apk/debug/app-debug.apk`.

## Ce qui n'est pas dans la première version

La visite des amis (mais la sauvegarde est prête pour), les autres tours, les monuments, les joyaux et les styles de bâtiments, le paiement (modèle à décider avant la sortie publique).

## À tester tôt, parce que ça peut casser le plan

- **Le bouton « Bloquer 1 h » sur iPhone,** depuis une notification envoyée par l'extension, sans ouvrir l'appli. Repli : le bouton ouvre l'appli sur une confirmation.
- **Arrêter l'escalade pour la soirée sur iPhone** : il faut retirer les seuils restants du jour, puis les remettre à minuit, alors que les rappels d'Apple en début et fin de période sont peu fiables.
- **La mémoire sur un téléphone faible** : 553 Mo sur le Pixel avec la cité intégrée.
- **Le service Android tué par certains fabricants** : l'accessibilité le réveille, mais elle doit rester facultative (règle du Play Store).
- **Le fork Godot n'a qu'un mainteneur** : on garde le pont vers Godot dans un seul fichier (`src/city/`), pour pouvoir changer de lib sans toucher au reste.
