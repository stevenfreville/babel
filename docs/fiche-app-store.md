# La fiche App Store (iPhone)

14 décembre 2026. Tout ce qui se colle dans App Store Connect pour « Calamity: Screen Time Game » (identifiant
Apple `6847067062`). Les textes à copier sont dans des blocs de code, comptés par script, sans tiret long. Les
notes sont en français.

Sources : `docs/fiche-play-store.md` et `docs/marketing/play-store-listing.md` (version A, celle de Steven), les
deux phrases du 14 décembre, les mots actuels de l'appli (`app/src/i18n/en.ts` et `fr.ts`, « blocage » à la place
de « focus »), les chiffres de `app/src/rules/defs.ts`, et les champs lus dans App Store Connect le 14 décembre.

**État (14 décembre au soir) : la fiche est saisie en brouillon dans App Store Connect, avec mes choix, sur
l'accord de Steven (« saisis la fiche avec tes choix »). Rien n'est envoyé à Apple.** Chaque texte a été relu
dans App Store Connect après enregistrement, au caractère près.

Saisi : sous-titres, textes promotionnels, descriptions et mots-clés en anglais et en français, le nom français,
les deux catégories, la classification par âge (résultat : 9+), le prix gratuit, 174 pays sans la Chine
continentale, Mac et Vision Pro décochés, les adresses (assistance, marketing, confidentialité), la version
1.1.0, le copyright, la publication manuelle, « Connexion requise » décochée.

Pas saisi : les droits relatifs au contenu (une déclaration, à confirmer par Steven), les étiquettes de
confidentialité (elles dépendent du choix sur les statistiques, section 8), les captures, la compilation, les
coordonnées de Steven et les notes pour Apple (à relire sur l'iPhone d'abord).

**La 1.1.0 (2) n'est pas à soumettre telle quelle.** Sur iPhone elle fait la moitié du jeu : autorisation, sélecteur
d'Apple, blocage pendant un chantier (testés par Steven). Le temps passé sur les applis n'est pas compté
(`usageToday` renvoie 0) : pas de Menace, pas de présage, pas de calamité, pas de « Bloquer 1 h ». Vu dans le code
de fcf0701 et confirmé par la session du Mac le 14 décembre : « Bloquer 1 h » est écrit mais pas commité, les
seuils ne sont pas commencés. La description et les notes pour Apple décrivent le jeu complet. Mon conseil,
partagé par le Mac : soumettre la version qui a les seuils. Le choix reste à Steven.

Mis à jour le 14 décembre au soir pour la version 1.1.0 : même numéro qu'Android (commit fcf0701), et le blocage
dure maintenant le temps du chantier, il n'y a plus de durée à choisir (descriptions et notes pour Apple
corrigées).

## En bref

Les choix retenus et saisis le 14 décembre (Steven a pris mes choix) :

1. **Le sous-titre anglais** (section 2). Mon choix : `Stop Scrolling, Build a City`.
2. **Le sous-titre français** (section 5). Mon choix : `Bloque tes applis pour bâtir`.
3. **Le texte promotionnel** (section 3). Mon choix : ses deux phrases, telles quelles.
4. **Les mots-clés** (section 2). Mon choix : la série 2, moitié besoin, moitié jeu.
5. **La catégorie secondaire** (section 6). Mon choix : Style de vie.
6. **La classification par âge** (section 7) : violence de dessin animé « peu fréquente », peur « peu fréquente »,
   comme sur Google Play. Résultat calculé par Apple : 9+ dans 172 pays ou régions, avec une classification locale
   au Vietnam (12+), au Brésil et en Corée du Sud.
7. **La Chine continentale** (section 6) : laissée de côté à la sortie.

Ce qui attend la version iPhone, pas un choix : les captures, les notes pour Apple, et quelques phrases de la
description à vérifier sur le vrai téléphone (section 11).

## 1. Ce qu'Apple demande, champ par champ

| Champ (page d'App Store Connect) | Limite | Valeur | État |
| --- | --- | --- | --- |
| Nom (Informations sur l'app) | 30 | `Calamity: Screen Time Game` (26) | déjà saisi à la création |
| Sous-titre (Informations sur l'app) | 30 | `Stop Scrolling, Build a City`, et `Bloque tes applis pour bâtir` en français | saisi |
| Catégorie principale | | Productivité | saisi |
| Catégorie secondaire | | Style de vie | saisi |
| Droits relatifs au contenu | | « Non, l'app ne contient pas de contenu tiers » | pas saisi : à confirmer par Steven (sons, modèles 3D, polices) |
| Classification par âge | | section 7 | saisi, 9+ |
| Contrat de licence | | le contrat type d'Apple (déjà en place) | rien à faire |
| Texte promotionnel (version) | 170 | section 3, version A | saisi, anglais et français |
| Description (version) | 4 000 | section 4 (2 332) | saisie, anglais et français, à vérifier sur l'iPhone |
| Mots-clés (version) | 100 | section 2, série 2 | saisi, anglais et français |
| URL de l'assistance | | `https://calamityapp.com/faq` | saisi ; il manque une adresse de contact sur cette page (section 12) |
| URL marketing | | `https://calamityapp.com` | saisi |
| Version | | `1.1.0` | saisi : la fiche est renommée de « 1.0 » en « 1.1.0 », comme la compilation et Android |
| Copyright | 200 | `2026 Steven Freville` | saisi ; le vendeur affiché par Apple est « Steven Freville », comme pour Unfried |
| Captures d'écran | 10 par taille | section 10 | en attente |
| Build | | la 1.1.0 (2) est sur TestFlight depuis le 14 décembre, 16 h 41 (commit fcf0701, sans statistiques, testeurs internes seulement), avec la 1.0.0 (1) | à choisir à l'envoi |
| Connexion requise (vérification) | | décochée : pas de compte | saisi |
| Coordonnées (vérification) | | prénom, nom, téléphone, e-mail de Steven | à saisir par Steven |
| Remarques (vérification) | 4 000 | section 9 (1 375) | brouillon, pas saisi : à relire sur l'iPhone d'abord |
| Publication de la version | | « Publier cette version manuellement » | saisi |
| Politique de confidentialité (Confidentialité de l'app) | | `https://calamityapp.com/privacy`, et `/confidentialite` pour le français | saisi ; la page ne parle que d'Android (section 12) |
| Étiquettes de confidentialité | | section 8 | pas saisi : dépend du choix sur les statistiques |
| Prix (Tarifs et disponibilité) | | Gratuit | saisi |
| Disponibilité | | 174 pays ou régions, sans la Chine continentale | saisi |
| Mac à puce Apple, Vision Pro | | les deux décochés | saisi ; pas testé, et Temps d'écran n'y marche pas pareil |
| Mode de distribution | | Public | par défaut |
| Législation sur les services numériques | | déjà déclaré commerçant | rien à faire |
| Achats intégrés, abonnements | | aucun | rien à faire |

Pas de champ « Nouveautés » pour une première version.

## 2. Nom, sous-titre, mots-clés (anglais, langue principale)

### Comment Apple lit ces trois champs

Le nom, le sous-titre et les mots-clés se combinent pour former les recherches. Un mot écrit une fois suffit : le
répéter dans deux champs gaspille de la place. La description n'est pas lue par la recherche. Le nom pèse le
plus, puis le sous-titre, puis les mots-clés. Un nouveau nom, sous-titre ou jeu de mots-clés ne part qu'avec une
version envoyée en validation.

### Ce que j'ai mesuré (App Store américain, 14 décembre)

Avec le script d'Unfried (`unfried/scripts/aso-keywords.mjs`, sources gratuites). « Demande » : à quelle vitesse
la saisie automatique d'Apple propose l'expression, de 0 à 100. Ce n'est pas un volume. « Top 10 » : nombre
médian d'avis des dix premiers résultats, et combien ont moins de 1 000 avis. Un top 10 de petites applis est un
terrain qu'on peut gagner.

| Expression | Demande | Top 10 (avis médians) | Moins de 1 000 avis |
| --- | --- | --- | --- |
| stop scrolling | 59 | 3 | 8 sur 10 |
| scroll less | 59 | 30 | 8 |
| screen time game | 27 | 31 | 7 |
| digital detox | 37 | 29 | 8 |
| productivity game | 40 | 123 | 7 |
| tower builder | 51 | 671 | 6 |
| less screen time | 66 | 710 | 7 |
| screen time limit | 30 | 1 235 | 5 |
| idle city builder | 61 | 2 702 | 5 |
| reduce screen time | 74 | 9 028 | 3 |
| block apps | 37 | 12 167 | 3 |
| city builder | 45 | 19 274 | 2 |
| doomscrolling | 61 | 20 273 | 5 |
| screen time | 61 | 24 005 | 2 |
| app blocker | 59 | 24 005 | 1 |

Ce que ça dit : « screen time » et « app blocker » sont tenus par des applis à des dizaines de milliers d'avis.
« stop scrolling » et « scroll less » sont aussi demandés, et presque vides. « screen time game », notre nom, est
libre.

### Le nom

```
Calamity: Screen Time Game
```
26 caractères. Déjà réservé, on ne le change pas.

### Le sous-titre : trois versions

| | Sous-titre | Ce qu'il fait |
| --- | --- | --- |
| A | `Stop Scrolling, Build a City` (28) | Le défi. Met « stop scrolling » dans le champ qui pèse, là où on peut être dans les premiers. |
| B | `Block Apps to Build Your City` (29) | La phrase de Steven, raccourcie. La même que l'appli, le site et Google Play. |
| C | `Cozy City Builder, App Blocker` (30) | Deux étiquettes de genre. Vise les mots les plus cherchés, les plus disputés aussi. |

**Mon choix : A.** Sous le nom, ça se lit comme une raison d'installer, et c'est la seule des trois qui place une
expression très demandée sur un terrain vide. La phrase de Steven n'est pas perdue : elle ouvre la page, dans le
texte promotionnel (section 3). B dit la même chose que le texte promotionnel juste en dessous, et « block apps »
est hors de portée pour l'instant. C range Calamity parmi les bloqueurs, ce que les fondations voulaient éviter.

À savoir : le prochain nom prévu pour Unfried est « Unfried: Stop Scrolling ». Les deux applis viseraient la même
recherche. Ce n'est pas un problème (deux places dans la même liste), mais c'est voulu ou non, à toi de voir.

### Les mots-clés : trois séries

Écrites pour le sous-titre A. Aucun mot du nom ni du sous-titre n'y est répété.

Série 1, le besoin d'abord (95)
```
less,scroll,doomscrolling,detox,digital,limit,reduce,block,blocker,app,social,media,phone,habit
```

Série 2, moitié besoin, moitié jeu (97)
```
less,scroll,doomscrolling,detox,digital,limit,reduce,block,blocker,app,productivity,tower,builder
```

Série 3, le jeu d'abord (96)
```
builder,tower,idle,kingdom,empire,cozy,simulation,strategy,tycoon,productivity,habit,less,scroll
```

**Mon choix : la série 2.** Avec le nom et le sous-titre A, elle forme : stop scrolling, scroll less, less screen
time, screen time limit, reduce screen time, screen time app, app blocker, block apps, digital detox,
doomscrolling, productivity game, city builder, tower builder. La série 1 ajoute « social media blocker » et
« phone detox », tenus par les mêmes géants que « app blocker ». La série 3 amène des joueurs qui cherchent un jeu
de gestion classique : ils risquent de ne pas installer, et ça fait baisser le classement.

Si le sous-titre B est choisi, la série 2 devient (96) :
```
less,scroll,doomscrolling,detox,digital,reduce,blocker,productivity,tower,builder,stop,scrolling
```

Si c'est C (98) :
```
less,scroll,doomscrolling,detox,digital,limit,reduce,block,productivity,tower,stop,scrolling,build
```

## 3. Le texte promotionnel (170 caractères)

Il s'affiche en haut de la description. Il se change à tout moment, sans nouvelle version, et la recherche ne le
lit pas.

A, les deux phrases de Steven (67)
```
Block your apps to build your city. Scrolling summons the calamity.
```

B, le défi (151)
```
A patch of desert and a tower to raise. It climbs while your apps are blocked. Scroll past your limit and a calamity walks in. How high will you build?
```

C, les faits (164)
```
A city builder that runs on your screen time. Pick your apps, set a daily limit, block them to build. No account, no ads, and your screen time stays on your iPhone.
```

**Mon choix : A.** C'est la première chose qu'on lit dans l'appli, sur le site et sur Google Play. B est à garder
pour un essai plus tard, puisque ce champ se change sans validation.

## 4. La description (anglais, 2 332 caractères)

La version A de Google Play, avec les mots d'aujourd'hui (« Blocking builds », « Block my apps ») et ce qui change
sur iPhone : un écran de blocage à la place du retour forcé dans l'appli, Temps d'écran à la place des
autorisations d'Android, plus de fond d'écran verrouillé, aucun mot sur Android (Apple le refuse). La liste des
embellissements est retirée : on dit que la cité change, pas en quoi.

```
The city builder you play by putting your phone down.

Calamity is a cozy city builder for iPhone that runs on your screen time. If you want to stop scrolling and reduce your screen time, pick the apps that eat your day, set a daily limit, and three rules do the rest.

TIME PAYS
Your workshops make wood, bricks and marble all day, even with the app closed. Nothing to collect.

BLOCKING BUILDS
Pick what to build: a house, a garden, the next floor of your tower. Your apps are blocked for as long as the build takes, from 25 min for a house to hours for a high floor. Until it ends, the apps you picked stay behind a shield. You can stop anytime: you get your materials back, but the build starts over.

SCROLLING DESTROYS
The rest of the time, your apps open normally and count toward your daily limit. The Threat, from 0 to 100, shows how much of that limit you've used. At 75 you get a quiet heads-up, and a calamity starts walking toward your city. Go 10 minutes past your limit and it strikes: rain of fire, sandstorm, earthquake or flood. Every 30 minutes after, it strikes again, harder, and from the third strike lightning takes the top floor of your tower. Tap "Block 1 hr" and it turns away.

Nobody lectures you about doomscrolling, and a bad night isn't the end: repairs take blocked time, not materials, your first four buildings never fall, and the Threat goes back to zero at midnight. A new limit or app list counts from the next day, so the goalposts stay put mid-scroll.

Most days you open Calamity for a minute: pick what to build and where, block your apps, put the phone down. Your village grows into a town, a city, then an empire, and the tower has no top. The higher it climbs, the more the whole city changes.

YOUR DATA
No account. No ads. Your city, the apps you pick and your screen time stay on your iPhone. Picking and blocking apps goes through Apple's Screen Time, and Calamity never reads what's inside your apps. Anonymous stats (game events, phone model, a random ID, crash reports) help us improve the game; turn them off in Settings > Privacy and nothing leaves your phone.

WHAT IT ASKS FOR
Screen Time access: to let you pick your apps, count your time on them and block them while you build.
Notifications: finished builds and calamity warnings. You can turn them off.

A question or an idea? support@calamityapp.com
```

À ajouter à la fin du paragraphe « Most days » si le widget part dans la première version iPhone :
```
A home screen widget shows your city and its Threat.
```

## 5. La fiche française

À ajouter comme deuxième langue dans App Store Connect (Français). Les captures françaises peuvent rester vides
au début : Apple montre alors les anglaises.

### Ce que j'ai mesuré (App Store français, 14 décembre)

| Expression | Demande | Top 10 (avis médians) | Moins de 1 000 avis |
| --- | --- | --- | --- |
| bloquer application | 80 | 1 297 | 5 sur 10 |
| doomscrolling | 69 | 927 | 6 |
| concentration | 69 | 2 931 | 3 |
| screen time | 52 | 927 | 6 |
| temps d ecran (tapé sans accent) | 45 | 1 297 | 4 |
| digital detox | 37 | 654 | 6 |
| scroll | 35 | 1 297 | 4 |
| jeu de construction | 55 | 16 535 | 1 |
| city builder | 52 | 8 343 | 2 |

Le terrain français est bien plus ouvert que l'américain : les premiers ont autour de 1 000 avis, pas 24 000.

### Nom

```
Calamity : ta cité, ton temps
```
29 caractères. Le même que sur Google Play.

### Sous-titre : trois versions

| | Sous-titre | Ce qu'il fait |
| --- | --- | --- |
| A | `Bloque tes applis pour bâtir` (28) | La première phrase de l'appli, mot pour mot. Dit le concept. |
| B | `Jeu de cité et temps d'écran` (28) | Deux étiquettes. Place « temps d'écran » en clair, mais redit « cité » et « temps » du nom. |
| C | `Le scroll provoque la calamité` (30) | La deuxième phrase de l'appli. Intrigue, mais ne dit pas ce que fait l'appli. |

**Mon choix : A.** Sous le nom, on comprend tout de suite : on bloque ses applis, et ça bâtit. C va mieux en
deuxième, dans le texte promotionnel. Les mots à chercher (« bloquer », « application », « ecran ») vont dans les
mots-clés.

### Texte promotionnel : trois versions

A, les deux phrases de Steven (69)
```
Bloque tes applis pour bâtir ta cité. Le scroll provoque la calamité.
```

B, le défi (161)
```
Au départ, du sable et une tour à élever. Elle monte quand tes applis sont bloquées. Trop de scroll, et une calamité se met en marche. Jusqu'où montera ta tour ?
```

C, les faits (167)
```
Un jeu de cité qui avance quand tes applis sont bloquées. Tu choisis tes applis et ta limite du jour. Sans compte, sans pub, et ton temps d'écran reste sur ton iPhone.
```

**Mon choix : A**, pour la même raison qu'en anglais.

### Mots-clés (96)

```
bloquer,application,ecran,doomscrolling,concentration,screen,time,digital,detox,scroll,jeu,ville
```

« ecran » sans accent : c'est la forme que la saisie d'Apple propose (« temps d ecran »). Avec « temps » du nom,
ça forme « temps d'écran ». Je n'ai pas pu vérifier comment Apple coupe « d'écran » : à contrôler une fois en
ligne, en cherchant « temps d'écran » sur un iPhone.

### Description (2 417 caractères)

```
Calamity est un jeu de cité qui se joue en posant ton téléphone.

Choisis les applis qui te prennent trop de temps et ta limite du jour. Trois règles font le reste.

LE TEMPS DONNE
Tes ateliers produisent du bois, de la brique et du marbre toute la journée, même appli fermée. Rien à récolter.

LE BLOCAGE BÂTIT
Choisis quoi bâtir : une maison, un jardin, le prochain étage de ta tour. Tes applis sont bloquées le temps du chantier, de 25 min pour une maison à plusieurs heures pour un étage très haut. Jusqu'à la fin, elles restent derrière un écran de blocage. Tu peux arrêter quand tu veux : tes matériaux te sont rendus, mais le chantier repart de zéro.

LE SCROLL DÉTRUIT
Le reste du temps, tes applis s'ouvrent normalement et comptent dans ta limite du jour. La Menace, de 0 à 100, montre où tu en es. À 75, un signe discret : une calamité se met en marche vers ta cité. Dix minutes au-delà de ta limite, elle frappe : pluie de feu, tempête de sable, séisme ou crue. Elle recommence toutes les 30 minutes, plus fort, et dès la troisième frappe la foudre emporte le dernier étage de ta tour. Touche « Bloquer 1 h » et elle fait demi-tour.

Pas de leçon de morale, et une mauvaise soirée n'est pas la fin : réparer demande du temps de blocage, pas des matériaux, tes quatre premiers bâtiments ne tombent jamais, et la Menace repart de zéro à minuit. Si tu changes ta limite ou tes applis, ça compte à partir du lendemain.

La plupart des jours, tu ouvres Calamity une minute : tu choisis quoi bâtir et où, tu bloques tes applis, tu poses ton téléphone. Ton village devient un bourg, une ville, puis un empire, et la tour n'a pas de sommet. Plus elle monte, plus la cité s'embellit.

TES DONNÉES
Pas de compte. Pas de publicité. Ta cité, les applis choisies et ton temps d'écran restent sur ton iPhone. Le choix des applis et le blocage passent par Temps d'écran, l'outil d'Apple, et Calamity ne lit jamais ce qu'il y a dans tes applis. Des statistiques anonymes (ce que tu fais dans le jeu, le modèle du téléphone, un identifiant tiré au hasard, les plantages) nous aident à améliorer le jeu. Coupe-les dans Réglages > Confidentialité et plus rien ne part de ton téléphone.

CE QUE CALAMITY DEMANDE
Accès à Temps d'écran : pour te laisser choisir tes applis, compter le temps que tu y passes et les bloquer pendant un chantier.
Notifications : les chantiers finis et les calamités qui approchent. Tu peux les couper.

Une question, une idée ? support@calamityapp.com
```

## 6. Catégories, prix, pays

**Catégorie principale** : Productivité, comme sur Google Play. Unfried y est aussi.

**Catégorie secondaire**, trois options :

| | Option | Pour | Contre |
| --- | --- | --- | --- |
| A | Style de vie | Aucune déclaration en plus. Colle à « reprendre ses soirées ». | Catégorie fourre-tout, peu parcourue. |
| B | Jeux (Simulation) | C'est notre différence, et le nom dit « Game ». | Apple applique alors des règles de jeux, et certains pays demandent une licence pour les jeux. |
| C | Utilitaires | Ce qu'a fait Unfried. | Ne dit rien du jeu. |

**Mon choix : A.** Le mot « Game » est déjà dans le nom, la catégorie n'a pas à le redire, et on évite les
règles propres aux jeux. Je n'ai pas pris « Forme et santé » : App Store Connect demande alors de déclarer si
l'appli est un dispositif médical, et la fiche ne promet rien sur la santé.

**Prix** : gratuit. Aucun achat intégré : RevenueCat n'est pas dans la version iPhone.

**Pays** : tous, **sauf la Chine continentale** à la sortie. Apple y demande, pour toute nouvelle appli, une
évaluation de sécurité et une déclaration sur le contenu généré par IA (les deux sont marquées « Infos
manquantes » dans Conformité de l'app). On pourra l'ajouter plus tard.

**Europe** : le compte est déjà déclaré commerçant pour cette appli (législation sur les services numériques).

## 7. La classification par âge

Le questionnaire d'Apple a sept familles. Réponses proposées, cohérentes avec celles de Google Play (violence
implicite, éléments effrayants rares) :

| Famille | Réponse |
| --- | --- |
| Contrôles intégrés (contrôle parental, validation de l'âge) | Non, non |
| Capacités (web sans restriction, contenu d'utilisateurs, réseaux sociaux, messagerie, position partagée, publicité) | Non partout |
| Thèmes matures : vulgarité, alcool, tabac, drogues, rencontres | Aucun |
| Thèmes matures : horreur ou peur | Peu fréquent ou modéré (le ciel noir, la calamité qui approche) |
| Médical ou bien-être | Aucun. La fiche ne donne aucun conseil de santé. |
| Sexualité ou nudité | Aucun |
| Violence de dessin animé ou fantastique | Peu fréquent ou modéré (des catastrophes abîment des bâtiments, aucun personnage blessé) |
| Violence réaliste, armes | Aucun |
| Hasard, jeux d'argent simulés, concours, coffres à butin | Aucun |

Résultat probable : **9+** (c'est App Store Connect qui calcule, je n'ai pas ouvert le questionnaire). Unfried est
en 4+, sans violence du tout. Répondre « aucun » partout donnerait 4+ ici aussi, mais une pluie de feu sur une
ville se défend mal en « aucun ».

Apple permet de monter la classification à la main. La politique de confidentialité dit « pas destiné aux moins
de 13 ans » : on peut laisser 9+, Apple ne demande pas de public cible comme Google.

## 8. Les étiquettes de confidentialité

Le pendant de « Sécurité des données » de Google. À remplir dans Confidentialité de l'app, bouton Démarrer.

Question d'entrée : « Collectez-vous des données depuis cette app ? » **Oui.**

| Type de données (Apple) | Collecté | Lié à l'identité | Suivi | Finalité |
| --- | --- | --- | --- | --- |
| Données d'utilisation : interactions avec le produit | Oui | Non | Non | Analyse |
| Diagnostics : données de plantage | Oui | Non | Non | Analyse |
| Diagnostics : autres données de diagnostic (modèle, version d'iOS, langue, version de l'appli) | Oui | Non | Non | Analyse |
| Identifiants : identifiant de l'appareil (l'identifiant au hasard de PostHog, celui de Crashlytics) | Oui | Non | Non | Analyse |
| Contenu utilisateur : autre contenu (l'avis envoyé depuis Réglages > Ton avis) | Oui | Non | Non | Analyse |

Rien d'autre : pas de coordonnées, pas de position (la localisation par adresse IP est coupée dans PostHog depuis
le 9 décembre), pas d'achats, pas d'historique, pas de suivi publicitaire.

**La règle propre à l'iPhone** : ce qui vient de Temps d'écran ne doit pas quitter le téléphone, c'est dans le
contrat d'Apple pour Family Controls. Choix de Steven (14 décembre, rapporté par la session du Mac) : « seulement
les minutes », comme Unfried. Sur iPhone, aucun nombre de minutes ne part (l'événement « une calamité approche »
perd son délai avant la frappe), les autres événements restent les mêmes que sur Android. Le tableau ci-dessus
ne change pas. J'avais conseillé de couper aussi « une calamité approche » et « une calamité a frappé », qui
découlent de Temps d'écran : pas retenu. Unfried est en ligne avec la même règle.

Aujourd'hui les versions iPhone n'envoient rien du tout (ni PostHog ni Firebase) : la 1.0.0 (1) de TestFlight, et
la 1.1.0 (2) que le Mac compile sans `app/.env`. Ces étiquettes décrivent une version avec statistiques : à relire
le jour de l'envoi. Si la version envoyée à Apple part sans statistiques, la réponse à la question d'entrée
devient **Non** et le tableau disparaît.

**À corriger avant de brancher PostHog sur iPhone** (vu par le Mac le 14 décembre, vérifié dans
`app/src/stats.ts`) : `track()` ajoute `tracked_apps`, le nombre d'applis choisies, à chaque événement, et l'envoi
d'un avis aussi. Sur iPhone ce nombre vient du sélecteur de Temps d'écran : le garder ou non reste à trancher par
Steven. Mon conseil : il ne part pas sur iPhone, et on garde `limit`, un réglage choisi dans l'appli. Le délai de
« une calamité approche » (`strike_in`) ne part plus depuis le 17 décembre, sur Android non plus : avec la limite, il
donnait le temps d'écran exact.

## 9. Les notes pour la vérification d'Apple (brouillon, 1 375 caractères)

Apple regarde de près les applis qui utilisent Family Controls. Ces notes disent quoi tester et pourquoi on s'en
sert. Le parcours et les mots de l'écran de blocage viennent de la session du Mac (14 décembre, test en cours sur
l'iPhone XR). À relire sur la version finale : les noms des boutons doivent être exacts. Sur iPhone, le bouton des
autorisations dit « Continue » et pas « Allow » : Apple refuse qu'on pousse à accepter (règle 5.1.1, leçon
d'Unfried).

```
Calamity is a city-building game that runs on the user's own Screen Time. There is no account, no login, no purchase and no ads.

How to see the main flow (about 3 minutes):
1. Open the app and tap "Get started". On "My apps", tap "Choose apps": iOS asks for Screen Time access, then shows Apple's app picker. Pick one or more apps, then a daily limit.
2. The app walks you to your first house. Place it and tap "Block my apps". The build sets the length of the block: 25 min for this house.
3. Leave Calamity and open one of the apps you picked: the shield says "[app name] can wait", with "Back" and "Stop building". "Stop building" ends the block at any time.
4. Outside a block, time spent on the picked apps counts toward the daily limit. Near the limit the app warns that a calamity is coming; past the limit, buildings in the city get damaged. Nothing else on the phone is affected.

Family Controls: the app requests individual authorization (AuthorizationCenter, .individual). It is a self-control tool for the person who owns the phone, not a parental control app. We use FamilyActivityPicker to let the user pick apps, DeviceActivity to count time on those apps against the limit the user chose, and ManagedSettings to shield them during a block. Screen Time data stays on the device: it is never sent to us or to any third party.

Contact: support@calamityapp.com
```

## 10. Les captures

- En attente, comme celles de Google Play : on ne les refait pas avant que les nouveaux modèles 3D soient dans le
  jeu (décision du 14 décembre).
- Apple veut des captures de l'appli iPhone. Les rendus de la cité servent aux deux magasins, mais pas une
  capture avec la barre d'état ou les boutons d'Android.
- Une seule taille est obligatoire, le grand iPhone (6,9 pouces, 1320 × 2868 ou 1290 × 2796). Pas d'iPad :
  l'appli est réservée à l'iPhone (`supportsTablet: false`). Les tailles exactes sont à relire sur la page au
  moment de charger les images.
- Les légendes : la série choisie pour Google Play (`docs/marketing/captures-v2.md`), sans la capture « écran
  verrouillé », qui n'existe pas sur iPhone.
- App Store Connect propose aussi un en-tête de page (5244 × 2950 ou 3840 × 1646). Facultatif, à voir avec les
  captures.

## 11. À vérifier sur la version iPhone avant d'envoyer

Chaque phrase ci-dessous est écrite d'après Android et le plan iPhone. La 1.0.0 (1) de TestFlight n'a pas le
blocage. La 1.1.0 (2) a le blocage pendant un chantier, pas les seuils : les lignes sur la Menace, les
calamités et « Bloquer 1 h » attendent la version suivante.

| Phrase de la fiche | Ce qu'il faut voir sur l'iPhone |
| --- | --- |
| « Your apps are blocked for as long as the build takes » | Pas de durée à choisir : sous « Block my apps », l'appli écrit la durée du chantier (25 min pour une maison), et l'écran de blocage dit « It opens again at [heure], when the build ends. » |
| « the apps you picked stay behind a shield » | L'écran de blocage s'affiche bien sur une appli choisie, pendant tout le blocage. |
| « You can stop anytime » | « Stop building » lève le blocage tout de suite. |
| « At 75 you get a quiet heads-up » | La notification arrive à 75 % de la limite. |
| « Go 10 minutes past your limit and it strikes », « Every 30 minutes after » | Les seuils de Temps d'écran déclenchent bien aux mêmes minutes qu'Android. D'après le Mac, 20 seuils par activité et 20 activités suffisent jusqu'à 10 h au-delà de la limite. |
| « Tap "Block 1 hr" and it turns away » | Le bouton existe et bloque une heure. Prévu aussi depuis la notification, avec repli sur l'ouverture de l'appli. |
| « A new limit or app list counts from the next day » | Même règle que sur Android. |
| « Anonymous stats [...] turn them off in Settings > Privacy » | PostHog et Crashlytics sont branchés, et le réglage coupe tout. Si la version sort sans statistiques, retirer cette phrase des deux descriptions : le réglage est à l'écran sur iPhone mais ne fait rien sans clé. |
| « Notifications: finished builds and calamity warnings » | Les deux existent. Si le compte à rebours en direct (Live Activity) est fait, on peut l'ajouter. |
| La phrase du widget (section 4) | Seulement si le widget est dans la version. |

## 12. À faire ailleurs avant l'envoi

- **La politique de confidentialité** (`site/src/privacy.html` et `confidentialite.html`) ne parle que d'Android :
  « read from Android's usage log », les autorisations d'Android, la note Google Play. Apple ouvre ce lien. Il
  faut une partie iPhone : le temps est compté par Temps d'écran sur l'iPhone, deux autorisations (Temps d'écran,
  notifications), et rien de ce qui vient de Temps d'écran ne part.
- **La page d'assistance** : `calamityapp.com/faq` n'a aucune adresse de contact, et répond « Not yet. Calamity is
  on Android only for now. » à la question de l'iPhone. Ajouter support@calamityapp.com et changer la réponse le
  jour de la sortie.
- **Le site** : un bouton App Store à côté de celui de Google Play, le jour de la sortie.
- **La version** : fait le 14 décembre, la fiche s'appelle « 1.1.0 » dans App Store Connect, comme la compilation
  et Android.
- **Les mots de l'appli** : la description dit « blocking ». Les textes « blocage » de l'appli sont commités
  depuis le 14 décembre (4b02234) : la version envoyée à Apple doit être compilée après ce commit, sinon la fiche
  et l'appli ne disent pas la même chose. La version 1.0.0 (1) de TestFlight dit encore « focus », la 1.1.0 (2)
  est compilée après.
