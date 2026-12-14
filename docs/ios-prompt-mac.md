# Mission : la version iPhone de Calamity

Tu travailles sur ce Mac parce que c'est la seule machine qui compile pour iPhone. Le reste du projet se fait sur un PC Windows, dans d'autres sessions. Tu n'as pas leur mémoire : tout ce qu'il faut savoir est ici et dans les docs du dépôt.

## Le projet en deux lignes

Calamity est une appli de temps d'écran : bloquer ses applis fait bâtir une cité, scroller au-delà de sa limite déclenche des calamités qui la détruisent. C'est une appli Expo (SDK 58, React Native 0.88, expo-router), et la cité est une scène Godot 4.7.2 intégrée avec `@preeternal/react-native-godot`. La version Android 1.0.0 est partie au Play Store le 10 décembre 2026. La version iPhone n'existe pas encore.

## Le dépôt

- `github.com/stevenfreville/babel`, branche `master`. L'appli est dans `app/`, la cité Godot dans `game/`.
- À lire d'abord : `app/AGENTS.md`, `docs/plan-appli.md` (l'architecture et l'étape 5), `docs/temps-ecran.md` (les décisions), `docs/concept-temps-ecran.md` (ce qui change selon le téléphone), `docs/pret-a-sortir.md` (les lots, le lot 6 pour les widgets), `docs/ui-guidelines.md`.
- `app/AGENTS.md` le dit et c'est vrai : Expo change à chaque version, lis la doc de la version 58 avant de toucher à une API Expo.
- Tout va sur `master`, pas de branche (choix de Steven). Plusieurs sessions du PC y poussent aussi, et elles modifient sans arrêt `app/src/ui/*`, `app/src/i18n/*`, `app/src/rules/*`, `app/src/city/*`, `app/src/stats.ts` et `app/src/app/index.tsx`. Donc : des petits commits, seulement tes fichiers, un `git pull --rebase` avant chaque push, et le moins de changements possible dans ces fichiers-là. Si un rebase accroche sur un fichier du PC, ne tranche pas seul, montre le conflit à Steven.
- La session du PC qui a préparé ce brief s'appelle « Publication iOS en validation ». Elle peut répondre à tes questions sur le code Android et sur ce qui a été fait chez Apple.
- Pas dans git, à demander à Steven : `app/.env` (`EXPO_PUBLIC_POSTHOG_API_KEY`, `EXPO_PUBLIC_POSTHOG_HOST`, `EXPO_PUBLIC_DEV_TOOLS`, `EXPO_PUBLIC_REVENUECAT_ANDROID_KEY`). Le dossier `app/godot-export/` se régénère (voir « Godot sur iPhone »).

## Déjà fait chez Apple (14 décembre 2026)

- Équipe `8ZQMS8B2G4`.
- Identifiants créés : `app.calamity`, `app.calamity.ActivityMonitorExtension`, `app.calamity.ShieldAction`, `app.calamity.ShieldConfiguration`, tous avec App Groups et Family Controls (Distribution).
- Groupe d'applis : `group.app.calamity`. Il n'est pas encore rattaché aux identifiants. La signature automatique de Xcode devrait le faire, sinon ça se règle dans le portail développeur.
- Family Controls (Distribution) est déjà accordé à l'équipe : la case se coche sur un nouvel identifiant, aucune demande à envoyer. À confirmer à la première archive signée pour l'App Store.
- App Store Connect : « Calamity: Screen Time Game », identifiant Apple `6847067062`, langue principale anglais (États-Unis), UGS `calamity`, version 1.0 sans compilation.
- Garde les noms de dossiers `ActivityMonitorExtension`, `ShieldAction` et `ShieldConfiguration` dans `app/targets/` pour tomber sur ces identifiants. Le widget aura le sien, que Xcode créera.

## Les décisions de Steven

- Compilation sur ce Mac, comme Unfried : `expo prebuild --platform ios --clean`, `xcodebuild archive`, puis `-exportArchive`, signature automatique, pas d'EAS. Modèles : `scripts/release-ios.sh` et `scripts/verify-ios-archive.sh` du dépôt Unfried.
- Contenu à égalité avec Android. Ce que l'iPhone ne permet pas, on ne le fait pas : pas de fond d'écran posé par l'appli, pas de « Enregistrer en fond d'écran », pas d'écran par-dessus les autres applis (c'est le bouclier d'Apple qui joue ce rôle).
- Live Activity pour le chrono pendant un blocage : comptée dedans comme jumelle de la notification Android, mais Steven ne l'a pas confirmée. Demande-lui avant de la construire.
- iPhone seulement (`supportsTablet: false`).

## Ce qu'on reprend d'Unfried

Le dépôt Unfried est sur ce Mac (demande le chemin à Steven si tu ne le trouves pas). Même équipe Apple, même mécanique Screen Time, déjà en production. Attention : Unfried est en Expo 55 et React Native 0.83, Calamity en 58 et 0.88. Vérifie que `react-native-device-activity` et `@kingstinct/expo-apple-targets` suivent avant de copier.

- `app.config.ts` : le bloc `ios` (entitlements, `NSFamilyControlsUsageDescription`, `usesNonExemptEncryption`, manifeste de confidentialité), le plugin `react-native-device-activity` avec `copyToTargetFolder: false` (lis son commentaire, c'est vital), `expo-build-properties`.
- `targets/` : les trois extensions et le widget `FryWidget`. À alléger : pas de frite, pas de base SQLite, un simple stockage clé-valeur dans le groupe d'applis.
- `plugins/` : `withIphoneOnlyExtensions`, `withPodDeploymentTarget` et les autres garde-fous de compilation.
- `patches/react-native-device-activity+0.5.3.patch` (son de notification, délai). Regarde si la version actuelle de la lib en a encore besoin.
- Pièges déjà rencontrés : pas de `_` dans les noms d'événements, 20 événements par activité, `includeEntireCategory={false}` obligatoire dans le sélecteur d'applis, l'extension de surveillance plafonne à 6 Mo de mémoire.
- Règle d'Apple (DPLA 3.3.3(P)) : les données d'usage de Family Controls ne sortent pas du téléphone. Sur iPhone, aucune minute d'usage ne part vers PostHog. Vérifie ce qu'envoie `app/src/stats.ts`.

## Comment ça se branche dans Calamity

- Le principe (`docs/plan-appli.md`) : le natif note des faits, TypeScript calcule le royaume, Godot ne fait que dessiner.
- `app/src/guard/index.ts` est le seul pont vers le natif. Aujourd'hui `native` vaut `null` hors Android. L'iPhone doit offrir la même interface (`Native`), quitte à répondre « rien » là où iOS ne sait pas faire (`installedApps`, `openOverlay`, `setLockCity`).
- Côté Android, tout est dans `app/modules/calamity-guard/android`, et `expo-module.config.json` ne déclare qu'Android. Lis `Storm.kt`, `FocusGuardService.kt`, `CityWidget.kt` et `CityPhoto.kt` pour voir ce que fait chaque fonction.

Ce qu'iOS impose de différent. À traiter une par une, et à montrer à Steven avant de coder :

- iOS ne donne ni la liste des applis ni les minutes. Le choix passe par le sélecteur d'Apple (des jetons opaques), et le temps ne se connaît que par des seuils DeviceActivity. `usageToday()` et la Menace de 0 à 100 doivent se déduire de seuils, avec 20 événements au plus par activité.
- Pas d'historique d'usage au premier lancement : sur Android le point de départ vient de l'historique, sur iPhone `docs/concept-temps-ecran.md` prévoit 3 h par défaut.
- Le blocage est le bouclier d'Apple, personnalisé, avec « Retour » et « Arrêter le chantier ».
- « Bloquer 1 h » depuis la notification d'une calamité, sans ouvrir l'appli. À tester tôt, avec l'arrêt de l'escalade pour la soirée et la remise à zéro à minuit (`docs/plan-appli.md`, section « À tester tôt »).
- Les réglages qui comptent à partir du prochain minuit (`setTrackedNext`, `nextLimit`).

## Godot sur iPhone

- La lib a sa partie iOS (un pod et des xcframeworks). Le pack de la cité s'ajoute au bundle avec l'option `iosPacks` de son plugin, et se charge par `--main-pack <bundle>/main.pck` (voir le README de la lib). Aujourd'hui `cityArgs()` dans `app/src/city/godot.ts` ne connaît que le chemin Android `--path /main`.
- `app/scripts/sync-godot.sh` est écrit pour Windows : chemin de Godot, `cygpath`, préréglage « Android », copie dans `android/`. Il faut Godot 4.7.2 sur le Mac (variable `GODOT_EDITOR`) et une sortie `.pck` pour iOS. `game/export_presets.cfg` n'a que le préréglage Android.
- Le jeu tourne en Compatibility (OpenGL), et les arguments le forcent déjà (`opengl3`, `gl_compatibility`). Sur iPhone la lib passe par défaut à Metal. Garde Compatibility : c'est le rendu réglé au pixel sur Android. Si ça ne marche pas, dis-le à Steven avant de changer.
- Les plugins `withCmake`, `withDevSuffix`, `withGodotAssets` et `withReleaseSigning` ne touchent qu'Android.

## Autres points

- Firebase (Crashlytics) : il faut une appli iOS dans le projet Firebase et son `GoogleService-Info.plist`. Les versions de dev n'ont pas Firebase (sur Android : `app.calamity.dev`, Google Services coupé en debug). Vois avec Steven.
- Achats : rien à vendre pour la sortie (`PLUS_FOR_SALE` est dormant, `plusReady` vaut faux hors Android). Ne branche pas RevenueCat sur iPhone.
- Textes : tout existe en anglais et en français dans `app/src/i18n`. Les textes natifs Android sont dans `calamity_strings.xml`, il leur faudra un pendant iOS.
- Sur téléphone : toujours un Development Build, jamais Expo Go.

## Les étapes, dans cet ordre

1. La config iOS dans `app/app.json` et une commande `release:ios`. Vérifie que rien ne casse côté Android : `npm run typecheck`, `npm test`, `npx expo-doctor`.
2. La cité seule sur un iPhone, puis sur TestFlight. Rien d'autre tant que Godot ne tourne pas bien : c'est le plus gros risque du projet.
3. Le temps d'écran : autorisation, sélecteur d'applis, blocage pour bâtir, seuils, présage, calamités, « Bloquer 1 h ».
4. Les widgets (accueil : la cité et la Menace ; écran verrouillé : la Menace) et la Live Activity si Steven dit oui.
5. La fiche App Store (textes de `docs/marketing/play-store-listing.md` ; les captures attendent les nouveaux modèles 3D), puis l'envoi en validation.

## Travailler avec Steven

- En français, court, le résultat d'abord. Pas de tirets cadratins.
- Un plan court avant un gros changement. Pour un choix de conception : deux ou trois options, leurs compromis, ta recommandation.
- Pose tes questions en une fois, et seulement ce que tu ne peux pas vérifier toi-même.
- Rien ne part chez Apple (testeurs externes, validation) sans son oui.
- Il veut des systèmes simples, pas de mécaniques empilées.

Commence par lire les docs et le dépôt Unfried. Donne ensuite à Steven ton plan pour les étapes 1 et 2, et la liste de ce qu'il te manque : `.env`, Godot 4.7.2, le chemin d'Unfried, un iPhone de test.
