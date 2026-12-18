# La fiche Play Store en anglais (T2)

9 décembre 2026. Tout ce qui se colle dans la Play Console est en anglais, dans des blocs de code (à copier tel quel). Les notes sont en français. Sources : `docs/marketing/fondations.md` (slogan B, catégorie Productivité, glossaire, mots-clés), `docs/fiche-play-store.md`, et le code de l'appli, relu pour chaque affirmation (`app/src/rules/defs.ts`, `rules/phases.ts`, `kingdom/settings.ts`, `stats.ts`, `ui/*.tsx`, le manifeste du module `calamity-guard` et le manifeste fusionné de la dernière version de sortie).

## En bref

- **Mon choix : la version A** (les trois règles), titre **Calamity: Screen Time Game**.
- **Le nom** : un jeu d'action « Calamity » existe déjà sur Google Play, rien dans le temps d'écran. Le titre de travail suffit à se distinguer, pas besoin de le changer (section 1).
- **À décider avant de publier** (section 11) : le texte (1 sur 3) ; couper la localisation tirée de l'adresse IP dans PostHog, ou la déclarer ; garder ou retirer RevenueCat de la 1.0 (la permission d'achat est dans la version de sortie).
- **Ne pas publier avant** : l'appli en anglais (T1, les mots de la fiche sont ceux de l'appli) et la politique de confidentialité anglaise sur `/privacy` (T4).

## Mise à jour du 14 décembre 2026 : à publier (pas encore dans la Play Console)

Steven a fixé les deux phrases de l'écran d'ouverture de l'appli et demandé la même chose sur la fiche. Elles
deviennent la description courte, le texte le plus vu de la fiche.

Description courte (67 caractères)
```
Block your apps to build your city. Scrolling summons the calamity.
```

Description longue (version A, 2488 caractères) : retirer la deuxième ligne, « Focus builds your city. Scrolling
destroys it. ». La première ligne reste (« The city builder you play by putting your phone down. »), le reste ne
bouge pas. Google demande de ne pas répéter la courte dans la longue (« Don't repeat your short description in
your full description », bonnes pratiques relues le 14 décembre), donc les deux phrases ne sont pas reprises en
tête de la longue.

Ce qui attend la mise à jour de l'appli : le mot *focus* dans le reste de la longue (intertitres, autorisations,
notes de version). La version 1.0.0 en ligne dit encore « Focus », et la fiche garde les mots de l'appli. Le jour
où la version avec « blocking » sort, toute la longue se réécrit avec le glossaire des fondations (section 5).

### La longue pour la 1.1.0 : proposée le 14 décembre, à valider par Steven, pas dans la Play Console

La version avec *blocking* est partie en examen le 14 décembre : la longue se réécrit avec les mots de l'appli
(`app/src/i18n/en.ts` : *Block my apps*, *Blocking builds*, *Block 1 hr*). Trois changements de fond : plus de
*focus*, plus de durée à choisir (*The build sets the time*), et la liste des embellissements jusqu'à l'étage 100
devient une découverte. Le reste est le texte en ligne, mot pour mot. 2770 caractères, ASCII seulement.

```
The city builder you play by putting your phone down.

Calamity is a cozy city builder for Android that runs on your screen time. If you're trying to reduce screen time, pick the apps that eat your day, set a daily limit, and three rules do the rest.

Time pays
Your workshops make wood, bricks and marble all day, even with the app closed. Nothing to collect: they keep their stock, and pause when it's full.

Blocking builds
Pick what to build and tap "Block my apps". The build sets the time: 25 minutes for a house, an hour and a half for a villa. Until it's done, Calamity blocks the apps you picked, and your build moves forward: a house, a villa, the next floor of your tower. Open a blocked app and Calamity comes back to the front. You can stop anytime; the minutes you put in still count.

Scrolling destroys
The rest of the time, your apps open normally and count toward your daily limit. The Threat, from 0 to 100, shows how much of your screen time limit you've used. At 75 you get a quiet heads-up, and a calamity starts walking toward your city. Go 10 minutes past your limit on those apps and it strikes: rain of fire, sandstorm, earthquake or flood. Every 30 minutes after, it strikes again, harder, and from the third strike lightning takes the top floor of your tower. Tap "Block 1 hr" and it turns away.

Nobody lectures you about doomscrolling, and a bad night isn't the end: repairs cost blocking time, not materials, your first four buildings never fall, and the Threat goes back to zero at midnight. A new limit or app list counts from the next day, so the goalposts stay put mid-scroll.

Most days you open Calamity for a minute: pick what to build and where, block your apps, put the phone down. Your village grows into a town, a city, then an empire, and the tower has no top. The higher it climbs, the further the wall moves out and the better your city looks. What comes next, you find out floor by floor. A home screen widget shows your city and its Threat, and you can put your city on your lock screen too.

Your data
No account. No ads. Your city, the apps you track and your screen time stay on your phone. Anonymous stats (game events, phone model, a random ID, crash reports) help us improve the game; turn them off in Settings > Privacy and nothing leaves your phone. No Accessibility service.

Permissions, and why
Usage access: to count time on the apps you picked and notice when one opens while they are blocked.
Display over other apps: to bring you back to your city when a blocked app opens.
Notifications: the blocking countdown, plus finished builds and calamity warnings, which you can turn off.
Wallpaper: only if you choose to put your city on your lock screen.

Android only for now. Write to us: support@calamityapp.com
```

À envoyer une fois l'examen de la 1.1.0 passé : avant, tout envoi relance l'examen.

## 1. Le nom sur Google Play

Recherche faite le 9 décembre (Play américain, `hl=en&gl=US`, déconnecté) sur « calamity », « calamity game », « calamity city » et « calamity screen time », plus une recherche web.

| Appli | Éditeur | Catégorie | Téléchargements |
| --- | --- | --- | --- |
| [Calamity](https://play.google.com/store/apps/details?id=com.somethingiscooking.calamity&hl=en&gl=US) | Something is Cooking | Jeux, Action (RPG), classé 18+ | 10 k+ |
| [Calamity: Bad Stuff Party Game](https://play.google.com/store/apps/details?id=com.snackdeck.calamity&hl=en&gl=US) | SnackDeck | Jeux, Cartes, 17+ | 5+ |
| [Crown & Calamity](https://play.google.com/store/apps/details?id=com.ajhstudio.crownandcalamity&hl=en&gl=US) | ajhstudio | Jeux, Cartes, 10+ | 0+ |

Hors Google Play : [Calamity! - Disaster Monitor](https://apps.apple.com/us/app/-/id6477748950) (iPhone seulement, suivi des catastrophes), à garder en tête pour la future version iPhone.

Ce que ça veut dire :
- Aucune appli de temps d'écran, de focus ou de jeu de cité ne porte ce nom. La recherche « calamity screen time » ne sort que des applis de temps d'écran, aucune homonyme.
- Le jeu d'action « Calamity » sortira devant nous sur la recherche du seul mot « calamity » tant qu'on n'a pas d'installations. C'est gênant pour qui tape juste le nom, pas pour la recherche par besoin. Parade : le suffixe du titre, et des liens directs vers la fiche partout (site, posts, vidéo).
- **Le titre n'a pas besoin de changer** : *Calamity: Screen Time Game* ne prête à confusion avec aucun des trois (autre catégorie, autre public, classement d'âge différent). Pas de recherche de marque déposée faite ici.

## 2. Le texte : trois versions

Les trois ouvrent sur le slogan choisi (B), comme décidé dans les fondations, puis divergent dès la deuxième ligne. Chacune est complète : titre, description courte, description longue. Le titre se choisit à part du texte : chaque version marche avec n'importe lequel des trois.

Comptes exacts, sauts de ligne compris (vérifiés par script ; aucun caractère hors ASCII, aucun tiret cadratin).

### Version A : les trois règles

L'angle : la fiche dit exactement « Comment ça marche » de l'appli. Structure en intertitres courts, rythme posé, faits chiffrés.

Titre (26 caractères)
```
Calamity: Screen Time Game
```

Description courte (80 caractères)
```
Focus blocks apps and builds your city. Scroll past your limit: a calamity hits.
```

Description longue (2535 caractères)
```
The city builder you play by putting your phone down.
Focus builds your city. Scrolling destroys it.

Calamity is a cozy city builder for Android that runs on your screen time. If you're trying to reduce screen time, pick the apps that eat your day, set a daily limit, and three rules do the rest.

Time pays
Your workshops make wood, bricks and marble all day, even with the app closed. Nothing to collect.

Focus builds
Start a focus timer for 25 min, 1 hr or 2 hr. Until it ends, Calamity blocks the apps you picked, and your build moves forward: a house, a villa, the next floor of your tower. Open a blocked app and Calamity comes back to the front. You can stop anytime; the minutes you put in still count.

Scrolling destroys
Outside a focus, your apps open normally and count toward your daily limit. The Threat, from 0 to 100, shows how much of your screen time limit you've used. At 75 you get a quiet heads-up, and a calamity starts walking toward your city. Go 10 minutes past your limit on those apps and it strikes: rain of fire, sandstorm, earthquake or flood. Every 30 minutes after, it strikes again, harder, and from the third strike lightning takes the top floor of your tower. Tap "Block 1 hr" and it turns away.

Nobody lectures you about doomscrolling, and a bad night isn't the end: repairs cost focus, not materials, your first four buildings never fall, and the Threat goes back to zero at midnight. A new limit or app list counts from the next day, so the goalposts stay put mid-scroll.

Most days you open Calamity for a minute: pick what to build and where, start a focus, put the phone down. Your village grows into a town, a city, then an empire, and the tower has no top. A home screen widget shows your city and its Threat, and you can put your city on your lock screen too.

Your data
No account. No ads. Your city, the apps you track and your screen time stay on your phone. Anonymous stats (game events, phone model, a random ID, crash reports) help us improve the game; turn them off in Settings > Privacy and nothing leaves your phone. No Accessibility service.

Permissions, and why
Usage access: to count time on the apps you picked and notice when one opens during a focus.
Display over other apps: to bring you back to your city when a blocked app opens.
Notifications: the focus countdown, plus finished builds and calamity warnings, which you can turn off.
Wallpaper: only if you choose to put your city on your lock screen.

Android only for now. Write to us: support@calamityapp.com
```

### Version B : une journée avec Calamity

L'angle : on vit une journée (matin, midi, soir, lendemain), au lieu d'expliquer des règles. Plus chaleureux, plus narratif, les faits arrivent dans l'histoire.

Titre (29 caractères)
```
Calamity: Screen Time & Focus
```

Description courte (79 caractères)
```
Reduce screen time: focus blocks your apps and your city rises, floor by floor.
```

Description longue (2362 caractères)
```
The city builder you play by putting your phone down.
Focus blocks your apps and builds. Go past your daily limit and a calamity comes.

Here's a day with Calamity.

Morning
Your sawmill and brickyard kept working while you slept. There's fresh wood and bricks waiting, and nothing to collect. You open the app for a minute, pick the next build and choose where it goes: a house by the river, a villa, the next floor of your tower.

Midday
You start a focus timer: 25 min, 1 hr or 2 hr. The apps you picked are blocked until it ends. Open one out of habit and Calamity comes back to the front and tells you when it opens again. You put the phone down. A live countdown sits in your notifications, and the build moves forward while you work.

Evening
Your apps open normally and count toward your daily limit: 30 min, 1 hr, 1 hr 30 min or 2 hr, your choice. The Threat climbs from 0 to 100 as you use them. At 75 you get a quiet heads-up: something stirs on the horizon, and it walks toward your city. Go 10 minutes past your limit and it strikes. "Block 1 hr" starts a focus and it turns away.

The next morning
If it struck, you see it play out: rain of fire, sandstorm, earthquake or flood, and which buildings are damaged or in ruins. Repairs cost focus, not materials. Your first four buildings never fall, and the Threat is back to zero. You go again.

Over time
Your village becomes a town, then a city, then an empire. The tower has no top. A home screen widget keeps your city and its Threat in view, and you can set your city as your lock screen if you like. No speeches about doomscrolling, no guilt, only a city you want to keep standing.

Your data
No account and no ads. Your city, the apps you track and your screen time stay on your phone. By default, anonymous stats go out (game events, phone model, a random ID, crash reports). Switch them off in Settings > Privacy and nothing leaves your phone.

Permissions
Usage access counts your time on the apps you picked and spots a blocked app during a focus. Display over other apps brings you back to your city when that happens. Notifications cover the focus countdown, finished builds and calamity warnings; you can switch off the last two. Wallpaper is only used if you turn on the lock screen city. No Accessibility service.

Calamity is for Android. Write to us anytime: support@calamityapp.com
```

### Version C : les questions qu'on se pose

L'angle : partir de l'échec qu'on connaît (le bouton « encore 15 minutes », mots réels des avis cités dans les fondations), puis répondre aux objections une par une. Rythme de FAQ, le plus direct.

Titre (29 caractères)
```
Calamity: Stop Scrolling Game
```

Description courte (79 caractères)
```
Block apps and reduce screen time. No snooze: past your limit, a calamity hits.
```

Description longue (2489 caractères)
```
The city builder you play by putting your phone down.
There's no "15 more minutes" button. Past your limit, a calamity comes for your city.

Calamity turns your screen time into a small desert city. Focus builds it. Scrolling past your daily limit sends a calamity its way. Here's how it works.

How do I build?
Start a focus timer for 25 min, 1 hr or 2 hr. The apps you picked stay blocked until it ends, and your build moves forward: houses, workshops, a villa, the next floor of your tower. You choose what to build and where.

Where do materials come from?
Your workshops make wood, bricks and marble around the clock, app closed or not. Nothing to collect.

What happens when I scroll?
Your apps open normally and count toward your daily limit. The Threat goes from 0 to 100 as you use them, and at 75 you get a quiet heads-up. Go 10 minutes past your limit and the calamity strikes, then again every 30 minutes, harder each time, until you stop or tap "Block 1 hr".

What if it wrecks my city?
You repair. Repairs cost focus, not materials, and your first four buildings never fall. A strong calamity can knock the top floor off your tower; you build it again. The Threat resets every night at midnight.

Can I just raise my limit?
Yes, from tomorrow. Same for the apps you track. The limit can't move in the middle of a scroll.

Isn't this just another app blocker?
Not really. Apps are blocked only during a focus you start. It isn't a digital detox that locks your phone all day; if that's what you want, a strict blocker will suit you better.

A game that keeps me on my phone?
It's made for short visits. Your city works while the app is closed, the only way to build is a focus, and a home screen widget (plus an optional lock screen city) lets you check on it without opening anything.

What about my data?
No account, no ads. Your city, the apps you track and your screen time stay on your phone. Anonymous stats (game events, phone model, a random ID, crash reports) are on by default; turn them off in Settings > Privacy and nothing leaves your phone.

Which permissions, and why?
Usage access, to count time on the apps you picked. Display over other apps, to bring you back to your city when you open a blocked app during a focus. Notifications, for the focus countdown, finished builds and calamity warnings. Wallpaper, only if you put your city on your lock screen. No Accessibility service.

iPhone?
Android only for now. Anything else: support@calamityapp.com
```

### Mon choix : A

A reprend les mots de l'appli (« Time pays. Focus builds. Scrolling destroys. »), se lit en diagonale grâce aux intertitres et porte le mieux les mots-clés. B est la plus chaleureuse mais met plus de temps à dire les faits ; C répond le mieux aux objections et fera une bonne base pour la FAQ du site (T4).

À ajouter à A **seulement si les embellissements partent dans la 1.0** (ils sont dans le code non commité, pas encore vus sur le Pixel), à la fin du paragraphe « Most days » (127 caractères de plus) :
```
As the tower climbs, the whole city gets something new: stone borders, cobbled streets, a fountain, golden domes at floor 100.
```

## 3. Les mots-clés dans la version A

| Mot-clé (fondations, section 7) | Où il tombe |
| --- | --- |
| screen time | titre ; 4 fois dans la longue (« runs on your screen time », « reduce screen time », « screen time limit », « your screen time stay on your phone ») |
| screen time game | titre |
| block apps | courte (« Focus blocks apps ») ; longue, 4 formes de « block » en phrase |
| reduce screen time | longue, deuxième paragraphe ; pas dans la courte, qui garde la règle du jeu (B et C l'ont dans la courte) |
| focus timer | longue (« Start a focus timer ») ; « focus » dans la courte |
| screen time limit, daily limit | longue (« daily limit » 2 fois, « screen time limit » 1 fois) |
| doomscrolling | longue, 1 fois |
| cozy city builder | longue, 1 fois |
| screen time widget | longue (« A home screen widget ») |
| digital detox | absent de A exprès : sonne brochure, et aucune phrase de A ne l'appelle naturellement. C l'a, une fois. |

Aucun terme n'apparaît plus de 4 fois, aucun en liste.

## 4. Les captures : 8 légendes

Cinq mots au plus, en anglais, à poser sur les captures de T3. Elles se lisent comme une histoire : ce qu'on bâtit, comment, ce qui menace, comment on s'en remet, ce qui grandit.

| # | Moment à capturer | Légende | Mots |
| --- | --- | --- | --- |
| 1 | La cité au matin, tour à plusieurs étages | `Put your phone down. Build.` | 5 |
| 2 | Un focus en cours : chrono, chantier, cadenas « 3 apps blocked » (à 3 applis suivies ou plus, l'appli écrit un nombre au lieu des noms) | `Focus builds. Your apps wait.` | 5 |
| 3 | Le présage : la masse sombre près de la cité, la Menace à 100, « Block 1 hr » | `A calamity is coming.` | 4 |
| 4 | La calamité qui frappe (pluie de feu de préférence, la plus lisible en vignette) | `Past your limit, it strikes.` | 5 |
| 5 | La carte après la frappe avec « Rebuild », ou un bâtiment « Being repaired » | `Repair with focus. Go again.` | 5 |
| 6 | Bâtir : la liste ou la pose d'un bâtiment sur une case | `Pick what goes where.` | 4 |
| 7 | La fête du palier (lanternes, feux) ou le chemin des paliers | `From village to empire.` | 4 |
| 8 | L'écran verrouillé et le widget, côte à côte | `Check it without opening it.` | 5 |

Ce qui change par rapport au plan de la fiche française (6 captures) :
- Les quatre premières racontent toute la boucle (bâtir en posant le téléphone, puis la calamité), parce que c'est souvent tout ce qu'on voit avant de décider. La récompense passe d'abord, la menace ensuite, comme le veut la section 2 des fondations.
- La réparation arrive juste après la frappe (5) : on montre tout de suite qu'on repart, pour la peur de Léa (« et si je rate ? »).
- Bâtir (6) et les paliers (7) viennent après : ils parlent à qui continue de faire défiler, Thomas surtout (« la nouveauté s'use »).
- L'écran verrouillé et le widget ferment la série (8) et répondent à « un jeu pour me garder sur mon téléphone ? ».
- Pas de panneau « Move » (« Free. Nothing is lost. ») dans les captures, ni aucun logo d'appli tierce : le cadenas dit « 3 apps blocked » plutôt qu'un nom d'appli.

## 5. Notes de version 1.0

« What's new » (315 caractères, limite 500)
```
Calamity 1.0, the first version.
Pick the apps that take up too much of your day and set a daily limit. Focus to block them and build your city, floor by floor. Go past your limit and a calamity comes your way.
Something feels off, or you have an idea? Tell us in Settings > Feedback, or at support@calamityapp.com.
```

**Envoyé avec la 1.1.0 (14 décembre 2026).** La 1.0.0 n'est jamais sortie (encore en examen quand la 1.1.0 l'a
remplacée) : la 1.1.0 est donc la première version publique, et ses notes reprennent celles du dessus, sans le
numéro et sans « focus ».

```
Calamity, the first version.
Pick the apps that take up too much of your day and set a daily limit. Block them to build your city, floor by floor. Go past your limit and a calamity comes your way.
Something feels off, or you have an idea? Tell us in Settings > Feedback, or at support@calamityapp.com.
```

```
Calamity, la toute première version.
Choisis les applis qui te prennent trop de temps et ta limite du jour. Bloque-les pour bâtir ta cité, étage par étage. Dépasse ta limite, et une calamité arrive.
Un souci, une idée ? Dis-le-nous dans Réglages > Ton avis, ou à support@calamityapp.com.
```

La description de la fiche (courte et longue), elle, n'a pas été changée dans la Play Console : elle parle encore de
« focus », de « 25 min, 1 hr or 2 hr » et de « no cap ». À réécrire et à faire valider.

## 6. Catégorie, tags, et le reste de « App content »

- **Type et catégorie** : App, **Productivity** (choix de Steven, fondations section 10).
- **Tags** (5 au plus, à choisir dans la liste de la Console, que je n'ai pas pu ouvrir) : *Productivity*, *Clock, alarm & timer* s'ils sont proposés pour une appli ; chercher aussi dans la Console un tag de bien-être numérique ou d'habitudes. Les tags de jeu (*City-building*, *Time management*) ne sont probablement proposés qu'aux jeux. Sources : [aide de Google sur les catégories et tags](https://support.google.com/googleplay/android-developer/answer/113475), [liste relevée par AppTweak](https://www.apptweak.com/en/aso-blog/complete-list-of-available-google-play-store-tags) (tierce, à confirmer dans la Console).
- **Ads** : *No, my app does not contain ads.*
- **Advertising ID** : *No.* Vérifié : pas de permission `AD_ID` dans le manifeste fusionné de la version de sortie.
- **Target audience** : 13 ans et plus, comme la fiche française et la politique de confidentialité (« pas destiné aux moins de 13 ans »), donc les tranches *13-15*, *16-17* et *18 and over*.
- **Content rating (IARC)** : répondre en jeu. Des catastrophes naturelles abîment des bâtiments, aucun personnage blessé à l'écran, pas de sang, pas d'échanges entre joueurs, pas de partage de position. Achats : voir section 11, point 3.
- **Health apps** : *My app does not have any health features*. La fiche ne fait aucune promesse de santé, c'est cohérent.
- **App access** : rien n'est verrouillé par un compte. Ajouter quand même ces instructions pour le testeur de Google :

```
No account or login. To see app blocking: open Settings > Permissions and allow Usage access and Display over other apps. In Settings > My apps, pick any app. Then tap Build, pick a building, place it and tap "Start focus". Opening the picked app during the focus brings Calamity back to the front. "Stop building" ends the focus.
```

## 7. Data safety (en anglais, depuis le tableau de la fiche française)

Réponses générales :

| Question de la Console | Réponse |
| --- | --- |
| Does your app collect or share any of the required user data types? | Yes |
| Is all of the user data collected by your app encrypted in transit? | Yes (HTTPS to PostHog EU and Firebase) |
| Which methods of account creation does your app support? | None: my app does not allow users to create an account |
| Do you provide a way for users to request that their data is deleted? | No (voir la note) |

Types de données :

| Category | Data type | Collected | Shared | Ephemeral | Required or optional | Purposes |
| --- | --- | --- | --- | --- | --- | --- |
| App activity | App interactions | Yes | No | No | Optional (Settings > Privacy) | Analytics |
| App activity | Other user-generated content | Yes | No | No | Optional (sent only from Settings > Feedback) | Analytics |
| App info and performance | Crash logs | Yes | No | No | Optional (Settings > Privacy) | Analytics |
| App info and performance | Diagnostics | Yes | No | No | Optional (Settings > Privacy) | Analytics |
| Device or other IDs | Device or other IDs | Yes | No | No | Optional (Settings > Privacy) | Analytics |
| Location | Approximate location | **À trancher** (note 1) | No | No | Optional | Analytics |

Non collectés (restent sur le téléphone) : Installed apps, le temps par appli, la liste des applis suivies, la cité. Rien dans Personal info, Financial info, Messages, Photos and videos, Audio, Files and docs, Calendar, Contacts, Web browsing, Health and fitness.

Notes :
1. **La localisation approximative.** Le projet PostHog « Calamity » a bien *Discard client IP data* allumé (`anonymize_ips: true`, vérifié). Mais d'après [PostHog](https://posthog.com/docs/privacy/data-collection), l'enrichissement GeoIP tourne avant que l'IP soit jetée : chaque événement reçoit quand même le pays et la ville. Google dit qu'une [localisation déduite de l'IP doit être déclarée](https://support.google.com/googleplay/android-developer/answer/10787469). Deux voies : couper la transformation GeoIP dans PostHog (Data pipeline, Transformations) et ne rien déclarer, ou la garder, cocher *Approximate location* et l'ajouter à la politique. Je recommande de la couper : la fiche, l'appli et la politique disent « anonyme », et on n'a pas besoin de la ville.
2. **« Ton avis »** : la fiche française le rangeait en « Messages ». Chez Google, *Messages* veut dire e-mails, SMS ou messagerie entre personnes ; un avis libre est *Other user-generated content* (« open-ended responses »).
3. **Diagnostics** : modèle du téléphone, version d'Android, langue, version de l'appli. **Device or other IDs** : l'identifiant tiré au hasard de PostHog et l'identifiant d'installation de Crashlytics ([Firebase](https://firebase.google.com/docs/android/play-data-disclosure)).
4. **Optional** : Google accepte « opt out » comme facultatif (« Optional includes the ability to opt into or opt out of data collection »). Les statistiques sont allumées par défaut et se coupent pour tout le monde dans Settings > Privacy, donc *Optional* est juste.
5. **Shared : No** partout. PostHog et Crashlytics traitent les données pour notre compte : ce sont des prestataires, pas un partage au sens de Google.
6. **Suppression : No.** Pas de compte, et les données ne sont reliées à rien qu'on puisse retrouver à partir d'une demande. Répondre « Yes » promettrait ce qu'on ne sait pas faire. Couper les statistiques arrête tout envoi ; c'est ce que dit la fiche.

## 8. Les autorisations, en anglais

Seul le service au premier plan a un formulaire dans la Play Console. Les autres n'en ont pas ([politique des autorisations sensibles](https://support.google.com/googleplay/android-developer/answer/16558241) : ni l'accès à l'usage ni le fond d'écran n'y figurent ; l'affichage par-dessus est cité comme autorisation spéciale à accorder dans les réglages d'Android, ce que fait l'appli). Leur texte sert dans l'appli (T1 reprend ces phrases dans l'écran des autorisations), dans la politique anglaise (T4) et en cas de question de Google. Pas d'accessibilité : rien à déclarer.

### Foreground service (App content > Foreground service permissions)

Type : `specialUse` (`FOREGROUND_SERVICE_SPECIAL_USE`). Cas d'usage : aucun de la liste ne colle, le saisir à la main.

Use case
```
Blocking the apps the user chose, during a focus session the user started.
```

Description
```
The user picks apps to block and starts a focus session of 25 minutes, 1 hour or 2 hours. For the length of that session, a foreground service checks which app is in front once per second, using usage access. If one of the chosen apps opens, Calamity comes back to the front and shows when that app opens again. A notification shows the build in progress and the time left. The service stops when the session ends or when the user taps "Stop building".
```

User impact if the task is deferred or interrupted
```
If deferred, the focus session would start without any blocking, so the apps the user asked to block would stay open. If interrupted, blocking would stop partway through a session the user started, and the build in the game would no longer match what the user sees.
```

La vidéo que Google demande (moins d'une minute, version anglaise, sur l'émulateur avec une cité de démonstration, jamais celle de Steven ; en ligne sur YouTube en « non répertoriée », lien dans le formulaire ; [Google](https://support.google.com/googleplay/android-developer/answer/13392821) ne fixe pas l'hébergeur, il demande de montrer les gestes de l'utilisateur qui lancent la fonction) :
1. Settings > My apps : une appli cochée (une appli neutre, Agenda ou Chrome).
2. Settings > Permissions : Usage access et Display over other apps sur « Allowed ».
3. Build, choisir un bâtiment, le poser, choisir 25 min et « Start focus ». Descendre le volet : la notification « Build in progress » avec le compte à rebours.
4. Bouton d'accueil, ouvrir l'appli cochée : Calamity revient devant (« Calendar can wait. It opens again at 2:45 PM. »). Toucher « Back ».
5. Toucher « Stop building » : la notification disparaît ; rouvrir l'appli cochée, elle s'ouvre normalement.

À corriger dans le code avant l'envoi (je n'y ai pas touché) : la valeur `PROPERTY_SPECIAL_USE_FGS_SUBTYPE` du manifeste de `calamity-guard` est en français (« Bloque les applis choisies par l'utilisateur… »). Google la lit pendant la revue. Proposition :
```
Blocks the apps the user chose during a focus session the user started
```

### Usage access (`PACKAGE_USAGE_STATS`)

```
Usage access lets Calamity count the time you spend on the apps you picked, so it knows where you are against your daily limit, and notice when one of them opens during a focus. This information stays on your phone and is never sent.
```

### Display over other apps (`SYSTEM_ALERT_WINDOW`)

```
Display over other apps lets Calamity come back to the front when you open a blocked app during a focus, so you land on your city instead of the app. It is not used outside a focus.
```

### Wallpaper (`SET_WALLPAPER`)

```
Calamity sets your city as your lock screen wallpaper only if you turn on "Lock screen" in Settings. It is off by default. Turn it off and your previous lock screen comes back.
```

Les autres permissions de la version de sortie ne demandent rien : notifications (`POST_NOTIFICATIONS`, et `POST_PROMOTED_NOTIFICATIONS` pour le compte à rebours sur Android 16 et plus), redémarrage (`RECEIVE_BOOT_COMPLETED`, pour reprendre le suivi de la limite), internet, vibrations. `com.android.vending.BILLING` vient de RevenueCat : voir section 11.

## 9. Le contact

| Champ de la Console | Valeur |
| --- | --- |
| Developer name | Unfried |
| Email | support@calamityapp.com |
| Website | https://calamityapp.com |
| Privacy policy | https://calamityapp.com/privacy (dès que T4 l'a mise en ligne ; aujourd'hui seule https://calamityapp.com/confidentialite existe, en français) |
| Phone | rien (facultatif) |

Ne pas publier la fiche anglaise avec le lien français : la politique doit se lire dans la langue de la fiche. Penser aussi à `PRIVACY_URL` dans l'appli (T4).

## 10. Passage contre la politique de Google Play

Pages lues le 9 décembre :
- [Metadata policy](https://support.google.com/googleplay/android-developer/answer/9898842)
- [Best practices for your store listing](https://support.google.com/googleplay/android-developer/answer/13393723)
- [Updated guidance for titles and preview assets, 2021](https://android-developers.googleblog.com/2021/04/updated-guidance-to-improve-your-app.html)
- [Permissions and APIs that access sensitive information](https://support.google.com/googleplay/android-developer/answer/16558241)
- [Foreground service requirements](https://support.google.com/googleplay/android-developer/answer/13392821)
- [User Data policy, prominent disclosure](https://support.google.com/googleplay/android-developer/answer/10144311)
- [Data safety section](https://support.google.com/googleplay/android-developer/answer/10787469)

| Règle | Les trois versions |
| --- | --- |
| Titre de 30 caractères au plus | 26, 29, 29 |
| Pas d'emoji, de majuscules en série, de caractères spéciaux répétés | aucun |
| Pas de classement ni de performance (« best », « #1 », « top », « popular », « new », prix) | aucun ; « top » n'apparaît que dans « the tower has no top » et « the top floor » |
| Pas de « free » ni « no ads » dans le titre ; pas de « free » dans la courte | respecté ; « No account. No ads. » seulement dans la longue, où c'est un fait |
| Pas de témoignage anonyme | aucun avis cité dans la fiche |
| Pas de mots-clés en liste ni répétés | chaque mot-clé dans une phrase, 4 fois au plus |
| Pas de comparaison avec une autre appli, pas de marque d'autrui | aucune appli nommée ; C dit « there's no 15 more minutes button » de Calamity, sans viser personne |
| Ne pas répéter la courte dans la longue | les courtes ne sont pas reprises mot pour mot |
| Captures fidèles à l'appli, texte minimal | 8 légendes de 5 mots au plus, sur de vraies captures (T3) |
| Autorisations nécessaires à ce que promet la fiche | chacune est nommée et expliquée dans la longue |
| Divulgation avant la demande, refus respecté | l'écran Permissions explique chaque autorisation avant d'ouvrir le réglage d'Android ; « Continue » marche même s'il en manque |
| Autorisation spéciale accordée dans les réglages d'Android | oui (usage, superposition) |
| Service au premier plan lancé par l'utilisateur et visible | oui : focus lancé à la main, notification avec compte à rebours, arrêt à la fin |
| Data safety identique à la fiche et à la politique | oui, sauf la localisation GeoIP (section 7, note 1) |
| Pas de promesse de santé | aucune |

Mots interdits du socle (tiret cadratin, unlock, elevate, seamless, journey, empower, game-changer, dive in, delve, harness, revolutionize, reclaim, take back control, mindful, science-backed, dopamine, in half, addiction, earn, reward) : vérifiés par script, aucun. Aucune mention de Calamity+, d'un prix ou de « free ».

## 11. Ce qui reste à décider ou à faire

1. **Le texte** : A, choisi par Steven le 9 décembre.
2. **La localisation de PostHog** : coupée (choix de Steven, 9 décembre) : `disableGeoip: true` dans `app/src/stats.ts`, et `$geoip_disable` sur l'avis envoyé à part. Rien à déclarer pour la localisation.
3. **RevenueCat dans la 1.0** : permission `com.android.vending.BILLING` retirée (choix de Steven, 9 décembre) par `android.blockedPermissions` dans `app/app.json`. À enlever de cette liste le jour où Calamity+ ouvre.
4. **Avant de publier** : l'appli en anglais (T1, mêmes mots que la fiche : Threat, Block 1 hr, Settings > Privacy, Settings > Feedback, Stop building) ; la politique anglaise sur `/privacy` (T4) ; la valeur `specialUse` du manifeste en anglais ; la vidéo du service au premier plan.
5. **Les embellissements** : ajouter la phrase de la section 2 seulement s'ils sont dans la 1.0.
