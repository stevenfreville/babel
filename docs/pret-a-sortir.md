# Calamity : ce qu'il faut pour sortir

8 décembre 2026. Tour complet de l'appli : code lu écran par écran, tests et typecheck passés (34 tests). Pas encore rejoué à la main sur le Pixel.

## En bref

- **Le jeu marche.** Bâtir, poser, améliorer sur place, revenu automatique, focus avec pause et reprise, paliers et fête.
- **Le temps d'écran n'existe pas encore.** Aucune appli choisie, rien n'est bloqué, le scroll est un chiffre qu'on règle dans le panneau de test. C'est le cœur du produit et le plus gros morceau.
- **Rien n'explique l'appli.** Pas de premier lancement, pas de tutoriel, pas de réglages, pas de moyen de donner son avis.
- **Aucune animation d'interface.** Les panneaux apparaissent d'un coup. La cité, elle, bouge (fête, calamités, jour et nuit, fumée des fours).

## L'état des lieux

| # | Quoi | Où on en est | Ce qui manque |
|---|---|---|---|
| 1 | Bâtir et poser | Fait | |
| 2 | Améliorer sur place | Fait (flèches dorées, fiche) | |
| 3 | Revenu automatique | Fait dans les règles (rattrapé à l'ouverture et chaque minute) | On ne voit pas ce qui est arrivé pendant l'absence |
| 4 | Focus | Compte à rebours dans l'appli, pause et reprise | Rien n'est bloqué |
| 5 | Paliers et fête | Fait | |
| 6 | Calamités | Règles et scènes Godot prêtes, lancées seulement depuis le panneau de test | Vrai déclenchement, scène rejouée au retour, carte bilan |
| 7 | Ruines et bâtiments abîmés | Points de solidité (8 décembre) : un bâtiment abîmé se voit sur son modèle (suie, fissures, gravats), ruines dessinées ; ruines puis réparations relevées d'office par le focus | Les relever en priorité (« Reconstruire ») |
| 8 | Menace | Compteur « 32 min / 1 h » factice, perdu à la fermeture | Vrai compteur, ciel qui s'assombrit |
| 9 | Choix des applis | Manque | |
| 10 | Autorisations | Manque | |
| 11 | Blocage et écran de blocage | Manque | |
| 12 | Notifications | Manque | |
| 13 | Premier lancement | Manque (on tombe direct sur la cité) | |
| 14 | Tutoriel et explications | Manque | |
| 15 | Réglages | Manque (le bouton ouvre le panneau de test) | |
| 16 | Donner son avis | Manque | |
| 17 | Transitions et animations d'interface | Manque | |
| 18 | Vie de la cité (bâtisseurs, habitants) | Manque dans la nouvelle scène | |
| 19 | Vibrations et sons | Manque | |
| 20 | Écran verrouillé, fond d'écran, widgets | Manque | |
| 21 | Statistiques et crashs | Manque | |
| 22 | Préparer la sortie (store, confidentialité, iPhone) | Manque | |
| 23 | Paiement (Calamity+) | En attente (9 décembre) : sortie gratuite, on monétise si l'appli prend | Rien pour la sortie ; modèle, maquettes et plan prêts |

## Les plans, lot par lot

Chaque lot finit par une version sur le Pixel. L'ordre compte : le premier lancement, les notifications et les réglages dépendent tous du lot 1.

### Lot 1 : le temps d'écran sur Android (le cœur)

C'est ce qui fait de Calamity une appli et pas seulement un jeu. Le plan suit les étapes 2 et 3 de `plan-appli.md`.

1. **Le module natif `calamity-guard`**, repris d'Unfried (compteur d'usage, service de premier plan, écran par-dessus les applis), avec un simple stockage clé-valeur.
2. **L'écran « Mes applis »** : les applis installées avec leur icône, une case à cocher, une recherche, les réseaux sociaux proposés en tête. Une seule liste : comptées pour le scroll et bloquées pendant le focus.
3. **Les autorisations** : une carte par autorisation (accès à l'usage, superposition, notifications), avec pourquoi en une phrase et un bouton qui ouvre le bon réglage puis revient tout seul. L'accessibilité reste facultative.
4. **Le blocage pendant le focus** : ouvrir une appli bloquée ramène Calamity au premier plan, sur l'écran du focus (la vraie cité en direct, le chantier), avec « Retour » et « Arrêter le chantier ». Choix de Steven le 8 décembre, plutôt qu'un écran natif posé par-dessus l'appli comme Unfried : un seul écran à faire, avec le kit, pour une demi-seconde de plus avant que l'appli bloquée disparaisse.
5. **Le vrai compteur** : le service compte les minutes d'applis, l'appli les lit en revenant. Le ciel s'assombrit dès la moitié de la limite. Remise à zéro à minuit.
6. **Présage, calamités, « Bloquer 1 h »** : les notifications du doc, le natif note les faits, les règles les rejouent à l'ouverture.

Test : une vraie journée sur le Pixel, avec ses vraies applis.

**Où on en est (8 décembre)**
- Étape 1 faite dans le code : le module `app/modules/calamity-guard` (liste des applis avec icône et temps de la semaine, état des trois autorisations, ouverture des bons réglages), et trois panneaux : Réglages (ouvert par le disque de l'accueil, le panneau de test passe au bout), Mes applis, Autorisations. Les applis suivies et la limite sont gardées dans `settings.json` ; la limite remplace le « 1 h » écrit en dur. `npm run phone:install` recopie maintenant `modules/` dans `C:\dev\calamity`.
- Étape 2 faite et vérifiée sur le Pixel le 8 décembre (vrai compteur « 1 min / 1 h » sur une appli suivie, orage visible à 1 h 16) : le compteur d'Unfried (`UsageOracle`, `EventsWalker`, `UsageTracker`, repris tels quels dans `calamity-guard/usage/`, la base SQLite remplacée par un stockage clé-valeur) compte le temps du jour sur les applis suivies, depuis minuit. L'appli le relit à l'ouverture, au retour et toutes les 30 s. Retirer une appli garde son temps du jour jusqu'à minuit. Le ciel de la cité se voile en gris doux dès la moitié de la limite (0,6 à la limite, plein orage 40 min après), en 3 s (`DayCycle.storm`, `rn_menace`). Le panneau de test ajoute ses minutes par-dessus le vrai compteur. Une appli cochée en cours de journée, ou l'accès à l'usage accordé tard, fait recompter la journée depuis minuit.
- Étape 3 faite et vérifiée sur le Pixel le 8 décembre (Agenda bloquée : Calamity revient en moins d'une seconde ; « Retour », le bouton retour d'Android et « Arrêter le chantier » marchent ; après l'arrêt, Agenda s'ouvre normalement) : pendant un focus, un service Android (`FocusGuardService`, avec sa notification « Chantier en cours » et le compte à rebours) lit le journal d'Android chaque seconde. Si une appli suivie s'ouvre, Calamity revient devant, sur l'écran du focus, avec un panneau « Instagram attendra · Elle rouvre à 14 h 45 » et deux boutons : « Retour » (le chantier continue) et « Arrêter le chantier ». Sous la ligne du chantier, un cadenas dit ce qui est bloqué, ou ce qui manque (accès à l'usage, superposition), à toucher pour l'accorder. Le service s'arrête seul à la fin du focus ; l'appli le relance à son ouverture si Android l'a coupé.
- Étape 4 écrite (pas encore essayée sur le Pixel). Choix de Steven le 8 décembre : pas de notification permanente, Android réveille Calamity toutes les 15 min environ (`StormJob`), quitte à prévenir un peu en retard. À chaque réveil, `Storm.check` relit le temps du jour : présage à la limite (« Un orage se forme au-dessus de ta cité »), calamité de niveau 1 à la limite + 10 min, puis une d'un niveau de plus toutes les 30 min d'applis, avec les textes du doc et le nombre de ruines calculé par les règles (`ruinsFor`, poussé par l'appli). Si on lâche ses applis après un présage, « L'orage s'éloigne de ta cité ». Le présage et les calamités ont un bouton « Bloquer 1 h » : un focus d'une heure lancé depuis la notification, que l'appli adopte à son ouverture ; sur une calamité, il arrête l'escalade pour la soirée. Le natif note les calamités comme des faits, l'appli les rejoue à l'ouverture (la scène sur la cité et une phrase, la carte viendra au lot 2). Minuit remet l'orage à zéro. Panneau de test : « Orage, vérifier maintenant ».

### Lot 2 : raconter ce qui s'est passé

1. **La calamité au retour** : la scène rejouée sur la cité (3 à 5 s, « Passer »), puis une carte au format de celle des paliers : « La pluie de feu a détruit 2 maisons. Hier, 42 min au-delà de ta limite. » Boutons « Reconstruire » et « Voir ma cité ».
2. **Reconstruire** : Bâtir s'ouvre avec les ruines en tête. Toucher une ruine dans la cité ouvre sa fiche (comme une amélioration).
3. **Le bilan d'absence** : en revenant, les chiffres de la pilule montent sous les yeux, avec une bulle courte (« Pendant ton absence : +86 bois, +20 briques »).
4. **Chantier fini hors de l'appli** : la notification « Ta maison est debout », et la bulle au retour.

**Où on en est (8 décembre)** : vérifié sur le Pixel le 8 décembre. « Hier soir ×3 » : le séisme rejoué, puis la carte « Hier, 3 frappes · 2 ruines · −17 habitants · +1 h 10 » et « Reconstruire », qui ouvre Reprendre sur la maison en ruines (la deuxième ruine attend : la file est pleine à 3). « Ce soir » au seuil de la frappe : « Bloquer 1 h · Elle s'éloigne », qui lance le focus sur la maison. Un focus fini appli en arrière-plan : la notification de fin arrive et l'ouvre ; un focus fini appli à l'écran : pas de notification, la bulle seule. Texte de la notification choisi par Steven : « Ta maison est debout · Tes applis sont rouvertes. »
- Point 3 fait par une autre session (`kingdom/away.ts`, bulle « Pendant ton absence »). Les chiffres qui montent restent pour le lot 5.
- Points 1 et 2 : les frappes notées appli fermée (ou par le panneau de test) attendent dans `kingdom/struck.ts` ; dès que l'accueil est libre (cité prête, pas de focus, rien d'ouvert), la scène se rejoue (`CalamityView` : le nom de la calamité, 4,5 s, ou 2 s par frappe s'il y en a plusieurs, la tour en dernier, « Passer »), puis la carte (`CalamityCard`) : icône et nom, « Hier, 3 frappes », puis en icône + chiffre les ruines, les abîmés, les habitants perdus, les étages et les minutes d'applis au-delà de la limite. Tant qu'elle rôde le soir même, « Bloquer 1 h » ; sinon « Reconstruire », qui met les bâtiments touchés en tête de file et ouvre Reprendre. Toujours « Voir ma cité ». Toucher une ruine ouvre déjà sa fiche (« Relever »).
- Point 4 : le service du focus tourne maintenant pendant chaque focus, même sans appli suivie (sa notification « Chantier en cours » avec le compte à rebours). À la fin, si Calamity n'est pas à l'écran, il envoie « Ta maison est debout · Tes applis sont rouvertes. », texte calculé par l'appli au lancement du focus (`focusDoneNote`). La bulle au retour existait déjà.
- Panneau de test : « Retour après une frappe », « Ce soir » et « Hier soir ×3 », racontés en fermant le panneau.
- Pas fait : la bulle « Hier soir, tu as éloigné une calamité » (`docs/calamites.md`), et les vibrations à chaque coup (lot 5).

### Lot 3 : comprendre l'appli

Choix de Steven le 8 décembre : tutoriel C (les premières fois guidées, plus « Comment ça marche » dans Réglages) ; premier lancement en deux temps, la promesse en plein écran sur la cité, puis chaque étape dans un tiroir du kit, la cité au-dessus ; la promesse : « Le focus bâtit ta cité. Le scroll la détruit. »

1. **Le premier lancement** (déjà décidé) : la promesse en une phrase, les applis, la limite, les autorisations, puis on pose sa première maison et on propose un focus de 25 min, avec « Plus tard ».
2. **Le tutoriel** (à trancher, voir plus bas).
3. **Relire chaque texte** avec un regard neuf : faire tester à 2 ou 3 personnes sans rien leur expliquer, noter où elles bloquent.

Où on en est (8 décembre) : le premier lancement est écrit et vérifié sur le Pixel (Outils de test, « 1er lancement ») : la promesse en plein écran (ui/IntroView.tsx), puis Mes applis, la limite (LimitSheet), les Autorisations, chacun avec « Continuer » à la place de la croix, puis la pose de la première maison, 25 min proposées sur un royaume neuf, « Plus tard » dès qu'une case est choisie. Il ne s'ouvre que sur un royaume tout neuf (rien que le socle, rien en file) ; un joueur qui avait déjà une cité est marqué « fait » sans le voir (`introDone` dans settings.json). Sans le module natif (hors Android), on passe de la promesse à la maison. Deux explications des Autorisations raccourcies pour ne plus être coupées.

Le tutoriel C est écrit (texte A choisi par Steven le 8 décembre). « Comment ça marche » dans Réglages (ui/HowSheet.tsx) : « Le temps donne · Ta cité produit, même appli fermée. », « Le focus bâtit · Un chantier avance pendant que tes applis sont bloquées. », « Le scroll détruit · Au-delà de ta limite, une calamité approche. » Les bulles des premières fois sont une pièce du kit (`Tip`, une carte dorée dans le panneau, jamais sur la cité), chacune une seule fois (`useFirstTime`, liste `seen` dans settings.json) :
- premier chantier (pose) : « Le focus bâtit : ton chantier n’avance que pendant un focus, maintenant ou plus tard. »
- première amélioration : « Il s’améliore sur place : tu ne paies que la différence. »
- premier présage : « Le scroll détruit : chaque minute d’applis la rapproche, un focus l’éloigne. »
- premier palier : « Les paliers suivent tes habitants : loge-en plus pour atteindre le suivant. »

« 1er lancement » dans les Outils de test remet aussi les bulles à zéro. Vérifié sur le Pixel le 8 décembre : la page, la bulle du premier chantier et celle de la première amélioration (une seule fois chacune, elles ne reviennent pas). Les bulles du présage et du palier ne sont pas vues sur le téléphone : il faudrait monter la menace ou passer un palier sur la cité de Steven (même pièce et même code que les deux autres).

Reste : la relecture des textes par 2 ou 3 personnes qui ne connaissent pas l'appli.

### Lot 4 : réglages et avis

Choix de Steven le 8 décembre : l'avis par un petit formulaire dans l'appli, envoyé à PostHog (A) ; statistiques et plantages comme Unfried : PostHog (projet « Calamity ») et Crashlytics. La version de test n'envoie rien.

1. **L'écran Réglages** : mes applis, limite du jour, notifications (par type), comment ça marche, donner son avis, confidentialité, version. Le panneau de test se cache derrière 7 touchers sur la version.
2. **Donner son avis** : un petit formulaire dans l'appli, envoyé à PostHog.
3. **La demande de note du store**, au bon moment seulement : juste après la fête d'un palier.
4. **Statistiques et crashs**, comme Unfried : PostHog pour les événements de l'étape 4 de `plan-appli.md` (présage vu, « Bloquer 1 h » accepté, focus fini ou arrêté, paliers), Crashlytics pour les plantages.

Où on en est (8 décembre) : version de test réinstallée sur le Pixel, presque tout vérifié (voir la fin de la liste).
- Réglages : Mes applis, la limite, Autorisations, **Notifications** (`NotifsSheet` : les calamités, les signes, les chantiers finis, chacun coupé d'un toucher ; le natif les lit dans les réglages de l'orage, `quiet`, et l'orage passe quand même), Comment ça marche, **Ton avis**, **Confidentialité**, et la version en bas. Les outils de test restent visibles dans la version de test ; ailleurs, 7 touchers sur la version les montrent (`devTools` dans settings.json).
- **Ton avis** (`FeedbackSheet`) : une note de 1 à 5 et quelques mots (pièce du kit `TextField`), envoyés directement à l'API de PostHog (`sendFeedback`), même statistiques coupées ; sans réseau, le panneau le dit. L'appli est bord à bord, le clavier passe par-dessus : `Sheet` se pose sur le clavier (`kit/useKeyboard.ts`), pour tous les panneaux.
- **Confidentialité** (`PrivacySheet`) : ce qui reste sur le téléphone (la cité, les applis suivies, le temps d'écran), et l'interrupteur des statistiques anonymes (`noStats`).
- **Statistiques** (`src/stats.ts`, PostHog chargé à la première utilisation) : `focus_started`, `focus_finished`, `focus_stopped`, `block_hour` (présage, carte de calamité ou notification), `omen_seen`, `calamity_struck`, `tier_reached`, `intro_step`, `review_asked`, chacun avec la limite et le nombre d'applis suivies, jamais leurs noms. La version de test n'envoie rien, sauf « Stats : envoi on » dans les outils de test.
- **Plantages** : PostHog 5 avec son extension native (`@posthog/react-native-plugin`) attrape les erreurs JS, les plantages Kotlin et ceux de Godot (NDK, Android 12 et plus). Steven a gardé Crashlytics en plus, comme Unfried : projet Firebase `calamity-cite` (« Calamity », compte steven.freville, créé le 8 décembre), `app/google-services.json` et `app/firebase.json` (NDK allumé, rien depuis la version de test). `google-services.json` et la clé PostHog (`app/.env`) restent hors de git ; `phone.mjs` recopie les deux fichiers Firebase dans la copie de compilation.
- **La note du store** (`src/review.ts`) : une seule fois, de retour sur la cité après la carte d'un palier. « Note du store » dans les outils de test la demande tout de suite.
- PostHog : le compte était plein (6 projets sur 6), Steven a choisi de reprendre « Demon Wars » (250936), renommé « Calamity ». Clé dans `app/.env`.
- Vérifié sur le Pixel le 8 décembre : Réglages et ses nouvelles lignes, Notifications (couper « Les signes » arrive bien jusqu'au natif, puis rallumé), Ton avis (l'avis d'essai est arrivé dans PostHog, quelques minutes après), Confidentialité. Crashlytics démarre avec la capture NDK et reste muet dans la version de test (`crashlytics_debug_enabled` faux).
- Reste : voir les stats du jeu arriver dans PostHog (« Stats : envoi on » envoie `dev_stats_on` tout de suite) ; la note du store ne s'affiche que sur une appli installée par le Play Store (test interne) ; les vrais plantages ne se verront qu'avec la bêta.

### Lot 5 : le ressenti

Choix de Steven le 8 décembre : la glisse douce (A) pour les panneaux et les cartes, un quart de seconde, qui ralentit en arrivant ; les sons plus tard. Ordre : transitions, petites animations, vibrations, puis la vie de la cité.

Remplacé le 10 décembre par « L'anneau » (C, sur trois propositions) : l'anneau doré voyage d'un écran à l'autre, la caméra glisse avec lui, le reste se fond sur place. Voir « Le mouvement » dans `docs/ui-guidelines.md`.

1. **Les transitions** : les tiroirs glissent, les cartes montent, l'accueil et le focus passent en fondu. Un seul composant de tiroir animé dans le kit, et tous les écrans suivent (Reanimated est déjà installé).
2. **Les petites animations** : un chiffre qui monte quand une ressource arrive, le bouton Bâtir qui respire quand un chantier attend.
3. **La vie de la cité** : les bâtisseurs sur le chantier pendant le focus (décidé), quelques habitants qui marchent, repris de l'ancien jeu (sans MultiMesh sur le Pixel).
4. **Les vibrations** : légères, à la pose, au lancement du focus, à une calamité.
5. **Les sons** (plus tard, choix de Steven le 8 décembre) : quelques sons doux, coupables dans Réglages.

Où on en est (8 décembre) : les quatre étapes faites, à valider par Steven (règles de l'interface dans `docs/ui-guidelines.md`, « Le mouvement »).
- Transitions : `Sheet` monte du bas en 0,25 s et ralentit, redescend en 0,2 s avec son voile (Reanimated, `entering`/`exiting`) ; toutes les cartes et tous les panneaux suivent. L'accueil et le focus passent en fondu (`Layer`).
- Petites animations : les ressources défilent quand elles montent (`Stat`), Bâtir respire quand un chantier est en file (`RingButton breathe`).
- Vibrations (`src/feel.ts`, expo-haptics) : pose d'un chantier qui attend, lancement d'un focus, calamité qui frappe. Trois boutons dans les outils de test pour les sentir sans toucher à la cité. Pour la version publique : expo-haptics prévient que R8 peut mal garder ses énumérations, à vérifier sur la première version de sortie (lot 7).
- La vie de la cité (`game/scripts/kingdom/crew.gd`, `Crew`) : pendant le blocage, les bâtisseurs (refaits le 2026-12-14, choix de Steven, essais dans `art/habitants/batisseurs/`). Sur un bâtiment, « la chaîne » : quatre en file, du tas de briques au pied du mur, la brique passe de main en main et le dernier la pose sur le mur ; la file se met côté rue si la caméra la voit, sinon sur la face la mieux vue, jamais chez le voisin. Sur l'étage de la tour, « chacun son métier » : un maçon au bout du mur de briques (il pose, cale au maillet) et trois porteurs sur la rampe, les briques sur la tête à la montée. Dix passants : un sur trois fait le tour de la place, les autres longent la ville du côté de la caméra ; arrêts, demi-tours devant un bâtiment ; le soir, deux restent dehors. Un nœud par personnage (pas de MultiMesh, le Pixel les dessine mal). Le personnage (choisi le 2026-12-09, planche `art/habitants/cones-affines.jpg`) : un petit cône facetté à 8 pans, une tête ronde et deux bras, 0,8 m ; les bras se balancent en marchant, le maçon tient un maillet, les porteurs lèvent les briques à deux mains. Robes blanc cassé, indigo, terre cuite, ocre. Pixel : 56 à 60 images par seconde avec les passants. Banc : `-- --kcrew=<dossier>`. Rendu : `art/progression/rendu-godot/vie-de-la-cite.jpg`. Pas vu ni mesuré sur le téléphone : les nouveaux bâtisseurs (il faut un blocage en cours sur la cité de Steven ; sur le PC, 7 objets de plus à dessiner par chantier).
- Les stats de la version de test arrivent dans PostHog (« Stats : envoi on » : `dev_stats_on`, plus `Application Opened` que le SDK envoie seul).

### Lot 6 : l'écran verrouillé et l'écran d'accueil du téléphone

- **Android** : choix C de Steven (9 décembre) : la cité en image sur l'écran verrouillé, plus un widget d'accueil.
- **Pendant le focus, sur les deux téléphones** : le chrono et le chantier en direct sur l'écran verrouillé. Sur Android, une notification permanente avec le compte à rebours. Sur iPhone, une Live Activity (écran verrouillé et Dynamic Island).
- **iPhone** : pas de fond d'écran animé possible chez Apple. À la place, un widget d'écran verrouillé (temps d'applis et Menace), un widget d'accueil (la cité en image), et « Enregistrer en fond d'écran » pour poser soi-même une belle image de sa cité. Unfried a déjà un widget (`FryWidget`) à reprendre.

Où on en est (9 décembre), côté Android :
- **Notification du focus en direct** (`FocusGuardService`) : le chantier en titre (« Étage 4 en chantier », écrit par l'appli : `setFocusLive`, `siteWhat` dans `words.ts`), le compte à rebours, une barre dorée avec le sablier qui avance (redessinée toutes les 30 s). Android 16 et plus : Live Update (`ProgressStyle`, `setRequestPromotedOngoing`, permission `POST_PROMOTED_NOTIFICATIONS`), donc une puce « sablier 01:42 » dans la barre d'état et la notification en haut de l'écran verrouillé. Vu sur le Pixel (Android 17) : `art/progression/rendu-godot/notification-focus-direct.jpg`. Outils de test, onglet Appli : « Notification du focus » la montre 2 min sans focus.
- **Photo de la cité** (`src/city/photo.ts`, `rn_photo` dans `kingdom_city.gd`) : à l'accueil nu, caméra au repos, Godot photographie l'écran sans étiquettes ni flèches, quand ce qui se voit change, et au plus tard toutes les 20 min appli ouverte. `files/city.jpg`, plus `city.jpg.json` (où est la cité dans l'image).
- **Écran verrouillé** (Réglages, « Écran verrouillé », coupé par défaut) : la photo y est posée à chaque nouvelle photo (`CityPhoto.setLock`, seulement l'écran verrouillé) ; coupé, l'écran reprend le fond de l'accueil (`clear(FLAG_LOCK)`). Pas essayé sur le Pixel de Steven : son fond est une vidéo, on attend son accord.
- **Widget d'accueil** (`CityWidget`) : la photo recadrée sur toute la cité, tour comprise (une haute tour dans un 4×2 : les côtés prolongent le bord de la photo en flou), et la Menace en haut à gauche (œil dans le nuage + nombre, jamais le temps d'applis, comme le cadran). Redessiné à chaque photo, quand la Menace bouge, et toutes les 15 min par la vérification de l'orage. Aperçu sans le poser : outils de test, « Widget 4×2 » et « 2×2 » ; `art/progression/rendu-godot/widget-cite.png`.
- Reste : l'iPhone (Live Activity, widgets, « Enregistrer en fond d'écran ») demande un Mac pour compiler.

### Lot 7 : la sortie

1. Couper le panneau de test des versions publiques (`DEV_TOOLS` dans `DevMenu.tsx`).
2. Icône, écran de démarrage, captures et texte du store.
3. Politique de confidentialité, et les déclarations du Play Store pour l'accès à l'usage et l'accessibilité (Google les vérifie de près).
4. Test sur un téléphone faible, puis envoi sur le Play Store. Le compte est un compte pro (Steven, 9 décembre) : pas de test fermé obligatoire de 12 testeurs pendant 14 jours, on peut publier directement en production.
5. iPhone (étape 5 de `plan-appli.md`) : Family Controls est déjà accordé à l'équipe, les identifiants et la fiche App Store Connect sont créés (14 décembre). Reste le code iPhone, compilé sur le Mac.
6. Le paiement : en attente (section suivante). La sortie est gratuite, sans achat.

**Où on en est (9 décembre)** (choix de Steven : garder `app.calamity`, une clé d'envoi neuve, un site Calamity, test sur son téléphone d'entrée de gamme)
- Outils de test coupés de la version du store : `DEV_TOOLS` vaut `__DEV__`, ou `EXPO_PUBLIC_DEV_TOOLS=1` pour une version de sortie d'essai.
- Clé d'envoi créée hors du dépôt (`C:\Users\Steven-PC\keystores\calamity-upload.jks`, mots de passe dans `~/.gradle/gradle.properties`), branchée par `app/plugins/withReleaseSigning.js` (repris de Scrolless). À sauvegarder ailleurs que sur ce PC.
- `node scripts/phone.mjs release` : la cité exportée et le code embarqués, signée, en `.aab` pour le store et `.apk` pour un essai (`--dev-tools` garde les outils de test). `versionCode` 1 dans `app.json`, à monter à chaque envoi.
- Le site (`site/`) : accueil et politique de confidentialité, en ligne sur https://calamityapp.com (domaine OVH, www redirige vers la racine ; aussi https://calamity-cite.web.app ; Firebase Hosting, projet `calamity-cite`, `firebase deploy --only hosting` depuis `site/`). Éditeur « Unfried » (choix de Steven) ; contacts privacy@calamityapp.com et support@calamityapp.com, redirections OVH vers la boîte Gmail d'Unfried. Confidentialité, dans l'appli, a un bouton « Tout lire » vers la politique.
- La fiche du store : `docs/fiche-play-store.md` (trois textes, déclarations, sécurité des données, captures).
- Le paiement (choix de Steven : RevenueCat, écran dans le style des panneaux) : la mécanique est écrite (`src/plus.ts`, `src/ui/PlusSheet.tsx`, ligne de Réglages, « Résilier mon abonnement », deux moments de vente) mais en sommeil (`PLUS_FOR_SALE` faux) : rien du jeu n'est bloqué (Steven, 9 décembre), et Calamity+ attend son contenu, l'atelier à joyaux et la personnalisation. La Play Console et RevenueCat sont à remplir par Steven, étapes dans `docs/calamity-plus-mise-en-place.md`.

## Le modèle économique

**En attente** (Steven, 9 décembre) : on sort l'appli gratuite, tout ouvert, et on monétise seulement si elle attire beaucoup de monde. Ce qui suit est le modèle prêt pour ce jour-là. Les maquettes des écrans de vente sont sur le canvas https://claude.ai/artifact/GNWmdxTHc35Hy5LeBCgnbn (source `art/ui/ecrans-vente/gen.py`), sans choix arrêté ; le paiement passera par RevenueCat. D'ici là, rien ne promet « gratuit pour toujours » au-delà de ce qui restera gratuit (fiche Play : « Gratuit, sans pub »).

**Précisé par Steven le 9 décembre après-midi** : dans un premier temps rien n'est bloqué. Ensuite, Calamity+ donnera le droit de bâtir un bâtiment qui récupère des joyaux, et les joyaux serviront à la personnalisation : le style de la tour, des bâtiments, les jardins, les routes, les murs de l'enceinte, tout ce qui donne son cachet à la cité. Le modèle B ci-dessous (Ville et Empire payants) ne vaut donc plus pour le contenu ; ses règles d'écran de vente, de prix et d'essai restent la base.

Piste de Steven (9 décembre), à trancher le jour venu : faire payer la personnalisation (thèmes de tour et de décor, joyaux), qui devient intéressante une fois qu'on utilise bien l'appli, et laisser toute la progression gratuite, Ville et Empire compris. Personne ne perd ce qu'il avait. Le revenu par personne est plus faible qu'en réservant la Ville, donc ce modèle a besoin de beaucoup d'utilisateurs.

Choisi par Steven le 9 décembre : modèle B de l'étude `reports/Modèle économique de Calamity.md` (marché, concurrents, persona, chiffres et sources), avec les thèmes rangés dans l'abonnement. Le village est offert, l'empire et le style sont payants. Jamais de pub, jamais de puissance à acheter.

**Gratuit pour toujours** : les applis suivies, la limite, les calamités, le focus qui bloque, les réparations et la tour. La cité grandit jusqu'au seuil de la Ville, vers la semaine 3.

**Calamity+** : la Ville, l'Empire, les joyaux et tous les thèmes (autres tours et décors : pagode, pyramide...). Chaque nouveau thème entre dans Calamity+ et donne une raison de rester abonné. Les thèmes ne se vendent pas à part. Au lancement il n'y a que Babel, donc ce sont la Ville et l'Empire qui portent l'offre.

**Prix** : 29,99 € par an (présélectionné), 4,99 € par mois, 69,99 € à vie. Pas de formule à la semaine, pas de tarif étudiant au lancement (le gratuit est le plan de Léa).

**Les moments de vente**
1. Fiche Play : « Gratuit, sans pub. Calamity+ en option. »
2. Accueil de moins de 2 min, avec ses vrais chiffres de la semaine (temps passé sur ses applis) avant de choisir la limite.
3. Première maison debout, après ses 25 min de focus : un seul écran avec le chemin des paliers, l'annuel et l'achat à vie en achat direct, et « Continuer gratuitement » aussi visible que les offres. Pas d'essai ici : avant la Ville, il n'ouvrirait rien de visible.
4. Fête du Bourg, semaine 1 : rien à vendre.
5. Seuil de la Ville, vers la semaine 3 : un bilan personnel (minutes de scroll en moins, maisons bâties, calamités surmontées), puis l'essai de 7 jours sur l'annuel, avec le mensuel et l'achat à vie à côté.
6. Ensuite : le même écran, seulement quand on touche un bâtiment, un joyau ou un thème de Calamity+.

Jamais d'écran d'achat juste après une calamité, aucun compte à rebours, chaque écran montré une fois par moment.

**L'essai** : 7 jours, sur l'annuel seulement, par Google Play (un moyen de paiement est enregistré). La date de fin est écrite sur l'écran, et une notification prévient 2 jours avant.

**Sans payer, ou à la fin de l'essai** : l'appli redevient gratuite. Tout ce qui est bâti reste, y compris pendant l'essai. Le blocage, les calamités, les réparations et la tour continuent. Seuls les nouveaux chantiers de la Ville et de l'Empire, les nouveaux joyaux et les thèmes attendent ; un thème choisi repasse en Babel.

**Les règles à tenir**
- L'écran de vente a une croix bien visible, et il écrit le prix annuel en entier (pas surtout en prix par mois), le renouvellement, la date de fin d'essai et comment résilier (Google Play).
- Réglages : une ligne « Résilier mon abonnement » qui ouvre les abonnements Play (résiliation en ligne obligatoire en France, bouton de rétractation européen).
- Jamais de ressource (bois, brique, marbre, joyaux) ni de monnaie vendue contre des euros.

**À mesurer avec les premiers testeurs** (PostHog)

| Mesure | Si ça ne tient pas |
|---|---|
| Part qui voit sa première maison debout le jour 1 | Raccourcir l'accueil |
| Part qui atteint la Ville | Sous un testeur sur cinq : avancer le seuil payant au Bourg |
| Essais payés au seuil de la Ville | Sous 20 % : Calamity+ est trop mince, réserver aussi la tour au-delà d'un étage |
| Achats directs le jour 1 | Quasi nuls : proposer l'essai dès la première maison |
| Part de l'achat à vie | Plus de la moitié des ventes : passer à 79,99 € |
| Minutes au-delà de la limite, semaines 1 à 6 | Pas de baisse : réparer le produit avant de toucher au prix |
| Abonnés qui utilisent un thème | Si les thèmes portent l'offre : envisager de rendre la Ville et l'Empire gratuits |

## À trancher

**Le tutoriel**
- **A. Des premières fois guidées.** Une bulle la première fois qu'on fait chaque chose (premier chantier, première amélioration, premier présage, premier palier), puis plus rien. Rien à lire d'avance.
- **B. Cinq cartes au début.** Vite fait, mais lu en diagonale et oublié.
- **C. A, plus une page « Comment ça marche » dans Réglages** (recommandé, choisi par Steven le 8 décembre) : les trois gestes en trois lignes (le temps donne, le focus bâtit, le scroll détruit), pour qui veut relire.

**Donner son avis**
- **A. Un petit formulaire dans l'appli** (recommandé, choisi par Steven le 8 décembre) : une note, un texte, une capture facultative, envoyés à PostHog. Le plus simple pour l'utilisateur, et tout arrive au même endroit que les statistiques.
- **B. Un e-mail prérempli** (version, téléphone). Aucun serveur, mais peu de gens écrivent.
- **C. Un sondage qui s'affiche après 3 jours.** Bon complément de A pour la bêta, trop insistant seul.

**L'écran verrouillé sur Android**
- **A. Le fond d'écran animé** : la cité vivante sur l'accueil et l'écran verrouillé, comme l'ancien jeu. Le plus beau, mais le plus risqué (une deuxième cité Godot dans un service à part, mémoire, batterie).
- **B. Un fond d'écran image qui se met à jour tout seul** : l'appli dessine la cité et la pose sur l'écran verrouillé à chaque changement (chantier fini, calamité, ciel qui s'assombrit). Simple, sans batterie, presque en direct.
- **C. B, plus un widget d'accueil** (recommandé, choisi par Steven le 9 décembre) : la cité, le temps d'applis et la Menace. Puis A plus tard si les testeurs adorent.
