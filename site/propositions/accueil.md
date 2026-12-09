# L'accueil de calamityapp.com : le contenu (T4, étape 1)

9 décembre 2026. Notes en français, texte du site en anglais américain, tel qu'il sera publié. Chaque affirmation vient de la fiche Play (version A, `docs/marketing/play-store-listing.md`), des fondations (`docs/marketing/fondations.md`) ou des textes anglais de l'appli (`app/src/i18n/en.ts`), et se vérifie dans le code. Aucun prix, aucun « free », aucun Calamity+, aucun chiffre, avis, note ou logo de presse.

Les mêmes mots que la fiche : le slogan B en tête, la règle de l'écran d'ouverture, les trois règles (*Time pays. Focus builds. Scrolling destroys.*), *Threat*, *Block 1 hr*, *Stop building*, *Settings > Privacy*, et la légende de la capture 1 (*Put your phone down. Build.*) pour le dernier appel.

## 1. L'en-tête : trois versions

Le slogan est fixé (choix de Steven). Les versions changent la phrase d'appui et la petite ligne sous le badge.

**Version 1, « La règle »** : la phrase de l'écran d'ouverture de l'appli, la plus courte.
```
CALAMITY
The city builder you play by putting your phone down.
Focus builds your city. Scrolling destroys it.
[badge]
For Android. No account, no ads.
```

**Version 2, « Le geste »** : ce qu'on fait, concrètement, en une phrase longue.
```
CALAMITY
The city builder you play by putting your phone down.
Start a focus and the apps you picked stay blocked while your next build goes up. Go past your daily limit and a calamity comes your way.
[badge]
Android · Focus for 25 min, 1 hr or 2 hr
```

**Version 3, « L'aveu »** : on part de l'échec que tout le monde connaît (les mots réels des avis, fondations section 2).
```
CALAMITY
The city builder you play by putting your phone down.
There's no "15 more minutes" button. Focus and your city grows. Go past your daily limit and a calamity comes for it.
[badge]
For Android. Nothing to snooze.
```

**Mon choix : la version 1.** Ce sont mot pour mot les deux premières lignes de la fiche et le premier écran de l'appli : on lit la même chose partout, et elle se lit en cinq secondes. Le détail (25 min, la limite, la calamité) arrive juste dessous avec les trois règles. La 2 est la plus claire pour qui ne sait rien, mais fait quatre lignes de plus sur mobile ; la 3 a la meilleure accroche, mais ouvre le site sur l'échec : elle ira mieux dans une pub ou l'article 4.

## 2. La page, dans l'ordre

### Menu
```
CALAMITY    How it works · Your data · FAQ · Blog
```
Sur mobile : le nom seul, et « Blog » à droite.

### En-tête (version 1)
Voir ci-dessus. Le badge suit les règles de Google (section 3).

### Les trois règles
```
Three rules
Time pays. Focus builds. Scrolling destroys.

Time pays
Your workshops make wood, bricks and marble all day, even with the app closed. Nothing to collect, no cap.

Focus builds
Start a focus for 25 min, 1 hr or 2 hr. Until it ends, the apps you picked are blocked and your build moves forward: a house, a villa, the next floor of your tower.

Scrolling destroys
Outside a focus, your apps open normally and count toward your daily limit. Go 10 minutes past it and a calamity strikes: rain of fire, sandstorm, earthquake or flood. Tap Block 1 hr and it turns away.

Then you go again.
Repairs cost focus, not materials. Your first four buildings never fall, and the Threat goes back to zero at midnight.
```
Images (rendus Godot de la vraie cité, cités de démonstration) : les ateliers (scierie et briqueterie), l'équipe au sommet de la tour pendant un focus, la pluie de feu de nuit. Les captures anglaises de l'interface (après T1, sur l'émulateur) pourront s'ajouter.

Textes alternatifs :
- *Close-up of the city: the sawmill with its log piles, the brickyard with bricks drying in rows.*
- *Builders laying bricks on the top floor of the tower during a focus.*
- *Rain of fire falling on the tower and the city at night.*

### Une journée
```
A day with Calamity
Most days, you open it for a minute and put your phone down.

Morning
Your sawmill and brickyard worked while you slept. You open Calamity for a minute, pick the next build and where it goes.

Midday
You start a 1 hr focus. The apps you picked stay blocked until it ends. Open one out of habit and Calamity comes back to the front and tells you when it opens again.

Evening
Your apps open normally. The Threat climbs from 0 to 100 as you use up your daily limit. At 75 you get a quiet heads-up: something stirs on the horizon.

Next morning
If it struck, you watch it play out, then repair with focus. The Threat is back to zero, and you go again.
```
Images : la tour au matin avec son échafaudage ; l'équipe au sommet ; la masse sombre au-dessus de la cité, la nuit ; la tempête de sable de jour (la frappe rejouée).

### Your data stays on your phone
```
Your data stays on your phone
No account. No ads. Here's exactly what stays, what leaves, and how to stop it.

Stays on your phone
- Your city: its buildings, materials and past calamities.
- The apps you track and your daily limit.
- Your time on those apps. Calamity reads it from Android's usage access, on the phone, and never sends it.
- The picture of your city for the widget and the lock screen.

Leaves, unless you turn it off
- Anonymous stats: what you do in the game (a focus started or stopped, a calamity, a new tier), with your daily limit and how many apps you track, never their names.
- Your phone's make and model, Android version, screen size, language, time zone and app version.
- A random ID that doesn't say who you are. No name, no email, no advertising ID, no location.
- Crash reports.
They go to PostHog, on servers in the EU, and to Firebase Crashlytics.

How to turn it off
Settings > Privacy > Anonymous stats. Switch it off and nothing leaves your phone, not even crash reports. Feedback you write in Settings > Feedback is sent only when you tap Send.

Read the privacy policy
```
Note : si la localisation déduite de l'adresse IP reste allumée dans PostHog (fiche Play, section 11, point 2), il faudra l'ajouter à « Leaves » et à la politique. Le texte ci-dessus ne promet rien sur la localisation, il reste vrai dans les deux cas tant qu'on ne l'allonge pas.

### FAQ (8 questions, tirées des objections des fondations)
```
Questions

Isn't this just another app blocker?
Not really. Calamity blocks your apps only during a focus you start, for 25 min, 1 hr or 2 hr. The rest of the time they open normally and count toward your daily limit. What's different is what happens next: a city you built, and a calamity if you go past your limit. If you want apps locked all day no matter what, a strict blocker will suit you better.

A game to keep me on my phone?
It's made for short visits. Your city makes materials with the app closed, there's nothing to collect, and the only way to build is a focus, while your apps are blocked. A home screen widget shows your city and its Threat without opening anything. Most days you open Calamity for a minute.

What if a calamity wrecks my city?
Nothing is lost for good. A calamity damages buildings, and the worst can leave some in ruins or knock the top floor off your tower. Repairs cost focus, not materials, and your first four buildings never fall. The Threat starts again from zero at midnight.

Can't I just raise my limit?
You can, but a new limit counts from tomorrow. Same for the apps you track. That way the limit can't move in the middle of a scroll.

Can I stop a focus early?
Yes. Tap Stop building whenever you need your apps back. The minutes you already put in still count toward your build.

What happens to my data?
Your city, the apps you track and your screen time stay on your phone. There's no account and no ads. Anonymous stats and crash reports go out by default, never the names of your apps. Turn them off in Settings > Privacy and nothing leaves your phone.

Which permissions does it ask for?
Usage access, to count time on the apps you picked and notice when one opens during a focus. Display over other apps, to bring you back to your city when you open a blocked app. Notifications, for the focus countdown, finished builds and calamity warnings. Wallpaper, only if you put your city on your lock screen. No Accessibility service.

Is there an iPhone version?
Not yet. Calamity is on Android only for now.
```
La question « C'est payant ? » des fondations est remplacée par « Can I stop a focus early? » : on ne parle ni de prix ni de « free » tant que le modèle n'est pas tranché.

### Dernier appel
```
Put your phone down. Build.
[badge]
```

### Pied de page
```
CALAMITY
Made by Unfried.
support@calamityapp.com
Privacy · Terms · Press · Blog · Français (confidentialité)
© 2026 Unfried
Google Play and the Google Play logo are trademarks of Google LLC.   (seulement quand le badge Google est affiché)
```

## 3. Le badge Google Play et l'état « bientôt »

Règles de Google ([Partner Marketing Hub, badges](https://partnermarketinghub.withgoogle.com/brands/google-play/google-play/lockups-icons-badges/), lu le 9 décembre) :
- le badge officiel téléchargé sur le Partner Marketing Hub, jamais redessiné, recoloré ni recomposé ;
- 28 px de haut au minimum à l'écran (on vise 52 px sur ordinateur, 48 px sur mobile) ;
- une marge libre d'un quart de sa hauteur tout autour (13 px à 52 px) ;
- un fond uni ou une image simple et assez contrastée (le badge est noir à filet gris : on le pose sur le crème ou sur un voile, jamais sur une zone sombre et chargée) ;
- la version dans la langue de la page (anglais ici ; badge français sur `/confidentialite` s'il y en a un) ;
- le badge pour faire télécharger, jamais le « lockup » (logo seul) ;
- au moins aussi grand que tout autre badge de store (le jour où l'iPhone arrive).
- La ligne « Google Play and the Google Play logo are trademarks of Google LLC. » n'est plus exigée sur cette page, mais c'est l'usage : on la met dans le pied de page quand le badge est affiché.

Les maquettes utilisent le badge anglais officiel (fichier de Google, auto-hébergé, `img/google-play-badge.png`) ; pour le site, reprendre la dernière version en SVG sur le Partner Marketing Hub.

Les trois états, réglés par une seule valeur dans le script de construction (`PLAY = soon | preregister | live`) :
1. **`soon`** (aujourd'hui) : une ligne de statut « Coming soon to Google Play » précédée d'un point doré (pas une pilule : elle ne se touche pas, donc elle n'a pas l'air d'un bouton), sans le logo de Google (un badge doit mener à une fiche qui existe), et pas de ligne de marque.
2. **`preregister`** (si Steven ouvre la préinscription dans la Play Console) : le badge officiel « Pre-register on Google Play », qui mène à la fiche.
3. **`live`** : le badge « Get it on Google Play », lien `https://play.google.com/store/apps/details?id=app.calamity`, la ligne de marque, et `downloadUrl` dans les données structurées.

Le script remplace le bloc aux trois endroits (en-tête, dernier appel, pied de page) ; un seul déploiement fait passer tout le site d'un état à l'autre.
