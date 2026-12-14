# Faire connaître Calamity : tout ce qui est possible

14 décembre 2026. Question de Steven : par où commencer pour faire connaître l'appli pendant qu'il la développe (Product Hunt, X, réseaux, formats, sites payants), et lancer l'iPhone tôt parce que ça prend du temps. Ce document fait l'inventaire, donne mon avis piste par piste et propose un ordre.

**Choisi par Steven le 14 décembre : les trois temps** (section 2). Le reste de la section 6 est encore ouvert.

## En bref

- **Les supports sont prêts, il manque la diffusion.** Fiche Play, site, kit presse, 10 articles, ligne B pour les réseaux : tout existe. Ce qui n'existe pas, c'est le travail d'aller mettre ça devant des gens.
- **Trois temps (choisi).** Une sortie discrète maintenant pour avoir 50 à 100 vrais joueurs et réparer. Une poussée légère en janvier, la saison des résolutions. Le grand lancement à la sortie iPhone, avec Product Hunt et la presse.
- **Garder les cartouches à un coup pour le grand lancement.** Product Hunt, Hacker News et « nouvelle appli » auprès de la presse ne se tirent qu'une fois. Reddit, TikTok, le store et le site se retravaillent chaque semaine.
- **Ne pas payer de sites d'avis.** Ils n'amènent personne, et les avis achetés sont interdits par Google. Si on paie un jour, c'est un petit test de pub ou un créateur, pour apprendre.
- **Tout ce plan tient à 0 €.** Le coût, c'est 3 à 5 heures par semaine de Steven.
- **iPhone : la validation d'Apple n'est pas ce qui est long.** L'équipe a déjà Family Controls, les identifiants et la fiche App Store Connect sont créés depuis le 14 décembre. Ce qui est long, c'est le portage du blocage et de la cité.

## 1. Ce qui est déjà là

| Quoi | État |
| --- | --- |
| Fiche Play, anglais et français | Envoyée à Google le 10 décembre. Le site dit encore « Coming soon » (`PLAY = 'soon'`). |
| Captures du store v2 | En attente des nouveaux modèles 3D (choix du 14 décembre). |
| Site calamityapp.com | En ligne. Nouvel accueil (direction E) construit dans le dépôt, pas encore mis en ligne. |
| 10 articles | Écrits (`site/content/blog/`). |
| Kit presse | En ligne sur `/press`. Vidéo à ajouter. |
| Vidéo de 30 s | En pause. |
| Réseaux, ligne B « Pose ton téléphone » | Lot de 12 écrit, visuels prêts. Attend la semaine de tournage de Steven. |
| Statistiques | PostHog branché : premier lancement, focus, présage, calamité, paliers. |
| Demande de note | Dans l'appli, après un palier. |

## 2. L'ordre (choisi par Steven le 14 décembre)

### Temps 1 : sortie discrète (maintenant, jusqu'à fin décembre)

Le but n'est pas le volume. C'est d'avoir 50 à 100 personnes qui jouent pour de vrai, de voir si elles reviennent, et de corriger avant de faire du bruit. L'appli n'a jamais tourné sur d'autres téléphones que ceux de Steven, et l'audit du 11 décembre a laissé trois bugs ouverts (frappe sans présage, « Bloquer 1 h », masse qui ne recule pas).

1. Les proches et le premier cercle : un message personnel, pas un post. Dix personnes qui jouent une semaine valent plus que mille vues.
2. Un post honnête sur un ou deux forums Reddit (voir 3.2), du type « j'ai fait ça, dites-moi ce qui cloche ».
3. Réserver `@calamityapp` partout (TikTok, Instagram, X, YouTube, Threads, Bluesky), même sans poster.
4. Une liste d'attente iPhone sur le site (voir 3.6).
5. Commencer le carnet de fabrication : les avant/après de la nouvelle direction artistique font du contenu gratuit pendant le développement.
6. Apple : identifiants et nom réservés le 14 décembre (section 5).

### Temps 2 : la poussée de janvier

Début janvier est la saison du sujet. Opal dit que réduire son temps d'écran est la première résolution de ses utilisateurs (sondage maison, donc biaisé), Deloitte annonçait un « Analogue January » au Royaume-Uni, et la presse américaine en fait des sujets chaque année (Marketplace le 2 janvier 2026, « Bricking your phone is the new Dry January »). Je n'ai trouvé aucun chiffre publié sur un pic d'installations : c'est un signal d'intérêt, pas une mesure.

Je propose une poussée légère, avec ce qui se refait sans dommage :

1. La semaine de tournage de la ligne B, pour poster du 1er au 21 janvier (3 posts par semaine).
2. Deux ou trois posts Reddit, chacun écrit pour son forum.
3. Un mail court aux rédactions Android qui tiennent une liste mensuelle des nouvelles applis (voir 3.4), envoyé avant Noël pour les sujets de janvier.
4. AlternativeTo et les annuaires (voir 3.2).
5. Le formulaire de mise en avant de Google (voir 3.1).

Ce qu'on ne tire pas en janvier : Product Hunt, Hacker News, les créateurs payés, la grande presse. L'appli va changer de visage avec les nouveaux bâtiments, et il n'y a pas d'iPhone.

### Temps 3 : la sortie iPhone, le grand lancement

Une deuxième sortie est une chance : on a des chiffres, des avis, le nouveau visuel, et les deux téléphones.

1. Product Hunt, le jour de la sortie iPhone.
2. Hacker News (« Show HN »).
3. La presse, avec une vraie nouvelle : « maintenant sur iPhone », des chiffres d'usage réels, la vidéo.
4. Le mail à la liste d'attente.
5. La demande de mise en avant d'Apple, deux à trois semaines avant.
6. Les créateurs, gratuits puis payés si un format marche.

## 3. L'inventaire, piste par piste

### 3.1 Le store

C'est la première source d'installations d'une appli gratuite, et elle travaille seule.

| Piste | Coût | Mon avis |
| --- | --- | --- |
| Titre, descriptions, mots-clés | fait | Revoir dans un mois avec les vraies recherches de la Play Console. |
| Captures v2 | fait en partie | Attendre les nouveaux modèles, comme décidé. |
| Tests A/B de la fiche (Play Console, « Store listing experiments ») | gratuit | Oui, dès qu'il y a assez de visites : icône, première capture, description courte. C'est le seul endroit où on mesure ce qui fait installer. |
| Fiche traduite en espagnol, allemand, portugais du Brésil | gratuit | Plus tard. L'appli elle-même n'est qu'en anglais et français. |
| Répondre à chaque avis | gratuit | Oui, toujours, sous 48 h. Ça se voit sur la fiche. |
| Vidéo sur la fiche | en pause | À reprendre avec le nouveau visuel. |
| Demande de mise en avant à Google | gratuit | Oui, 15 minutes. Formulaire officiel à remplir 4 semaines avant la date voulue pour une nouvelle appli ; un second formulaire vise les applis indépendantes qui montent. Peu de chances, mais ça ne coûte rien. |

Sources : [formulaire de mise en avant](https://support.google.com/googleplay/contact/featuring_review?hl=en), [formulaire « Indie Games / Up-and-Coming Apps »](https://support.google.com/googleplay/contact/indie_corners?hl=en), [guide de Google](https://play.google.com/intl/ja_ALL/console/about/guides/featuring/).

### 3.2 Les communautés

Gratuit, à la main, et c'est là que les gens parlent du problème. Nos outils n'ouvrent pas Reddit : c'est Steven qui poste, et il lit les règles de chaque forum avant (beaucoup interdisent la promo, ou la limitent à un jour).

| Piste | Pour qui | Mon avis |
| --- | --- | --- |
| Reddit, le problème : r/nosurf, r/digitalminimalism, r/dopaminedetoxing, r/getdisciplined, r/productivity | les gens qui veulent décrocher | Le meilleur canal gratuit. Un post = l'histoire vraie (un jeu de cité sur la tour de Babel devenu une appli contre le scroll), une vraie question, le lien à la fin, et répondre à tout le monde. Aucune anecdote inventée (réponses de Steven du 9 décembre, `press.md`). Jamais le même texte deux fois. Premiers textes : `docs/marketing/reddit.md`. |
| Reddit, Android : r/androidapps, r/AndroidGaming | les curieux d'applis | Oui. Public habitué aux applis de développeurs seuls. |
| Reddit, le jeu : r/incremental_games, r/CozyGamers, r/indiegaming, r/playmygame | les joueurs | Oui, après les nouveaux bâtiments. Ici c'est l'image qui fait le post. |
| Reddit, les faiseurs : r/SideProject, r/IndieDev | d'autres développeurs | Bon pour des retours, pas pour des joueurs. |
| Product Hunt | des gens de la tech, surtout sur iPhone et ordinateur | Une cartouche. À garder pour la sortie iPhone (voir plus bas). |
| Hacker News, « Show HN » | développeurs | Une cartouche, une loterie, gratuite. Le sujet (anti-scroll, fait seul) y plaît. À tirer avec l'iPhone. |
| Indie Hackers | développeurs | Un récit de fabrication, utile pour le réseau. Faible priorité. |
| AlternativeTo | des gens qui cherchent « une alternative à Forest » | Oui, vite. Ce sont des visiteurs qui veulent déjà installer quelque chose, et la page reste. |
| itch.io | joueurs indés | Possible : une page et un carnet de bord. Plus tard. |
| Annuaires de lancement (BetaList, Uneed, Peerlist, Microlaunch, Fazier) | développeurs | Peu de joueurs, mais des liens vers le site, dont les articles ont besoin pour se classer. Une demi-journée, une fois. Refuser les options payantes pour « passer plus vite ». |

**Product Hunt, en détail.** C'est un classement quotidien de nouveaux produits. Ça rapporte une journée de visibilité chez des gens de la tech, un badge, des liens, parfois une reprise dans une newsletter. Rarement beaucoup d'installations pour une appli grand public. Je n'ai trouvé aucun chiffre sur un lancement Android seul ; mon jugement est qu'on y perd la moitié du public qui clique avec un iPhone. Ça se prépare deux semaines (galerie d'images, vidéo courte, premier commentaire du créateur, des gens prévenus). On peut le poster soi-même : Product Hunt dit qu'un « hunter » connu n'apporte pas d'avantage clair. Donc : une seule fois, le jour de l'iPhone.

Sources : [guide de lancement 2026](https://screenhance.com/blog/product-hunt-launch-checklist-2026) et [où lancer en 2026](https://screenhance.com/blog/where-to-launch-your-app-2026) (blogs d'un vendeur d'outil, à lire comme des avis).

### 3.3 Les réseaux

La ligne est choisie (B, « Pose ton téléphone », voix off, cité neuve, `docs/marketing/social.md`). Ce qui suit la complète.

| Réseau | Ce qu'on y fait | Mon avis |
| --- | --- | --- |
| TikTok, Reels, Shorts | Le même fichier vertical sur les trois, 3 par semaine | Le canal qui peut faire décoller. Focus Friend, Opal et one sec sont tous partis de vidéos courtes. Il faut tenir la durée : la médiane est à quelques centaines de vues par post. |
| X | Le carnet de fabrication, 2 posts par semaine | Oui, mais petit. On y touche des développeurs et des journalistes, pas Léa, Thomas ou Sophie. Ça sert à avoir des soutiens le jour de Product Hunt. |
| Threads, Bluesky | La copie de X | Gratuit si c'est du copier-coller, sinon non. |
| LinkedIn | Un post personnel à la sortie, un à l'iPhone | Oui, une fois. Le premier cercle professionnel installe et relaie volontiers « j'ai sorti une appli ». |
| YouTube, format long | Un vrai journal de développement | Non pour l'instant. Trop de travail pour un seul. |
| Discord | Un serveur de joueurs | Plus tard, quand il y a des joueurs qui demandent où parler. Un serveur vide dessert. |

**Les formats qui peuvent marcher ici**

1. La boucle en 10 secondes : focus, un étage monte ; trop de scroll, la calamité frappe.
2. « Une semaine, ma vraie cité » : le fil de la ligne B.
3. L'avant/après d'un bâtiment, ancien modèle contre le nouveau. Idéal pendant le développement.
4. La calamité qui approche, sans dire laquelle. C'est le teasing que Steven aime.
5. La cité à 7, 30, 90 et 365 jours. On a déjà l'outil (`WRITE_CITIES`, cités simulées) ; à présenter comme une simulation, jamais comme la cité de quelqu'un.
6. La réponse en vidéo à un commentaire, épinglée.
7. Le carrousel « comment ça marche » en 4 images, pour Instagram.
8. Un chiffre des simulations ou un bug raconté, pour X.

Rappels déjà notés : jamais `#calamity` seul (le mod de Terraria), toujours `#calamityapp` ; dire « Android » dans la bio ; jamais de « regardez comme je ne touche plus mon téléphone ».

### 3.4 La presse et les créateurs

| Piste | Mon avis |
| --- | --- |
| Rubriques mensuelles des sites Android | La porte la plus réaliste. Android Authority publie chaque mois « the best new Android apps and games », écrit par un journaliste qui teste lui-même ; je n'ai pas trouvé de formulaire, donc un mail court à l'auteur. Même approche pour Android Police, 9to5Google, How-To Geek, MakeUseOf. |
| Presse tech généraliste | TechCrunch a écrit sur Island le 16 novembre 2026 : un jeu contre le scroll intéresse, mais « le premier » est pris. Notre angle doit être autre : Android d'abord, une cité qu'on peut perdre, un développeur seul. À garder pour l'iPhone. |
| Presse française | Frandroid, Numerama, Les Numériques, Journal du Geek, Korben. Un développeur français seul est un bon sujet local. Possible dès janvier. |
| Presse du jeu mobile | Pocket Gamer, Droid Gamers. Après les nouveaux bâtiments. |
| Newsletters | Minimalisme numérique, productivité, applis Android. Liste à construire avec de vrais liens, une par une. |
| Créateurs | Des petits comptes (5 000 à 100 000 abonnés) : productivité, révisions, minimalisme, jeux cosy, chaînes « meilleures applis Android du mois ». D'abord un message personnel et l'appli, sans rien demander. Payer vient après, avec la mention de partenariat. |

Un bon mail de presse fait cinq lignes : la phrase du concept, pourquoi maintenant, le lien du kit presse, une image, un contact. Jamais de communiqué.

Sources : [Android Authority, nouveautés de novembre 2026](https://www.androidauthority.com/best-new-android-apps-games-november-2026-3730049/), [TechCrunch sur Island](https://techcrunch.com/2026/11/16/island-is-a-new-screen-time-app-that-turns-staying-off-your-phone-into-a-game/).

### 3.5 L'appli qui se partage toute seule

Le levier le moins cher, parce qu'il travaille à chaque joueur gagné.

| Piste | Effort | Mon avis |
| --- | --- | --- |
| Bouton « Partager ma cité » | Petit : la photo de la cité existe déjà (`city.jpg`), il faut un cadre avec le nom et calamityapp.com | Oui, en premier. Une cité se montre, un bloqueur non. |
| Bilan partageable (le mois, l'étage atteint, les soirées calmes) | Moyen | Oui ensuite. C'est le joueur qui choisit de partager : la promesse « le temps d'écran reste sur le téléphone » tient. |
| Widget et écran verrouillé | fait | Ils se voient par-dessus l'épaule. Rien à faire. |
| Inviter un ami, visiter sa cité | Gros | Plus tard, c'est prévu. C'est le vrai moteur de bouche à oreille. |

### 3.6 Le site

| Piste | Mon avis |
| --- | --- |
| Les 10 articles | Ils sont là. Il leur faut du temps (3 à 6 mois) et des liens, d'où les annuaires et la presse. |
| Liste d'attente iPhone | Oui, tout de suite. Chaque post aura son « et sur iPhone ? ». Un champ e-mail, un seul envoi le jour de la sortie. Le site promet zéro traceur tiers : choisir l'outil en conséquence, et le dire dans la politique de confidentialité. |
| Page « What's new » | Oui, petite. Un studio vivant montre ses mises à jour. |
| Passer le badge en « Get it on Google Play » | Dès que l'appli est en ligne (`PLAY = 'live'`). |

### 3.7 Payer : quoi oui, quoi non

**Non**

- Les sites qui vendent un test ou un avis de l'appli (50 à 500 $). Personne ne les lit, et ça n'amène pas d'installations.
- Acheter des avis, des notes ou des installations. Google l'interdit et filtre ou retire les applis ; un ancien compte de Steven a déjà été fermé, donc aucun risque à prendre. C'est aussi contraire à la règle « vrai studio » : rien d'inventé.
- Les communiqués de presse diffusés contre paiement, et les offres « top 5 garanti sur Product Hunt ».
- Un outil d'analyse payant. PostHog et la Play Console suffisent pour l'instant.

**Peut-être, plus tard**

- Un petit test de pub (100 à 300 €, Google App Campaigns, ou pousser un TikTok qui a déjà marché). Tant que l'appli ne rapporte rien, chaque installation payée est à perte : on paie pour avoir assez de joueurs et mesurer s'ils restent, pas pour grossir.
- Un créateur payé, quand un format a fait ses preuves gratuitement.
- Un outil de mots-clés pour le store, si le store devient la source principale.

Source : [règle de Google sur les avis et installations incités](https://support.google.com/googleplay/android-developer/answer/9898684?hl=en).

### 3.8 Les dates

- Début janvier : les résolutions.
- Début mars : Global Day of Unplugging.
- Début mai : Screen-Free Week.
- Les périodes d'examens (janvier et mai) pour Léa.
- Septembre : la rentrée.

Dates exactes à vérifier le moment venu.

Sources : [Opal, sondage des résolutions](https://www.opal.so/blog/screen-time-new-years-resolution-2025), [Deloitte, « Analogue January »](https://www.advanced-television.com/2025/12/17/forecast-analogue-january-among-top-new-years-resolutions/), [Marketplace, 2 janvier 2026](https://www.marketplace.org/episode/2026/01/02/trying-to-stay-off-your-phone-theres-an-app-for-that), [« Bricking your phone is the new Dry January »](https://www.aol.com/articles/bricking-phone-dry-january-105201314.html).

## 4. Ce qu'on regarde avant de pousser fort

Dans PostHog et la Play Console, sur les 50 à 100 premiers joueurs :

- la part qui voit sa première maison debout le jour 1 ;
- la part qui rouvre l'appli le lendemain et à 7 jours ;
- ce qui se passe après la première calamité : on répare, ou on désinstalle ;
- d'où viennent les installations (recherche du store, lien du site, autre).

Si les gens ne reviennent pas, on répare le jeu avant de dépenser les cartouches.

## 5. iPhone : où on en est

La relecture d'Apple n'est pas l'étape longue, et on ne peut rien publier sans une appli compilée. Même une page de précommande demande une version déjà validée par Apple (sortie fixée entre 2 et 180 jours plus tard).

Fait le 14 décembre, par une autre session :

- L'équipe de Steven a déjà Family Controls (Distribution) : c'est une case à cocher sur chaque nouvel identifiant, sans demande ni attente.
- Les identifiants de l'appli et des trois extensions Screen Time sont créés.
- La fiche App Store Connect « Calamity: Screen Time Game » existe (même titre que sur Google Play), version 1.0 en attente d'une compilation.
- Choix de Steven : compiler sur le Mac comme Unfried, même contenu que sur Android, et on ne fait pas ce qu'iOS ne permet pas.

Ce qui reste :

| # | Étape | Qui |
| --- | --- | --- |
| 1 | Porter le blocage : `react-native-device-activity` et les trois extensions reprises d'Unfried. Le dossier `app/targets/` n'existe pas encore. | Nous |
| 2 | Faire tourner la cité Godot sur iPhone. Pas encore essayé, à tester tôt. | Nous, sur le Mac |
| 3 | Les textes et images de la fiche (on reprend ceux de Play, les tailles de captures changent), les étiquettes de confidentialité, la classification d'âge. | Nous |
| 4 | TestFlight, puis l'envoi à Apple. | Steven |
| 5 | Demande de mise en avant dans App Store Connect (« Featuring Nominations »), au moins deux semaines avant la date. | Steven |

Sources : [précommandes](https://developer.apple.com/app-store/pre-orders), [mise en avant sur l'App Store](https://developer.apple.com/app-store/getting-featured), [nominations dans App Store Connect](https://developer.apple.com/help/app-store-connect/manage-featuring-nominations/nominate-your-app-for-featuring/).

## 6. À trancher par Steven

1. **Janvier** : poussée légère avec l'appli telle qu'elle est, ou rien avant les nouveaux bâtiments ?
2. **Le temps** : combien d'heures par semaine pour la diffusion ? À 3 heures, je garde Reddit, TikTok et le store. À 5, j'ajoute X et la presse.
3. **Le budget** : 0 €, ou une petite enveloppe de test (100 à 300 €) une fois les premiers chiffres connus ?
4. **Ce que je prépare ensuite** : le mail aux rédactions (3 versions), la liste d'attente iPhone sur le site, ou le bouton « Partager ma cité » ? Le premier post Reddit est dans `docs/marketing/reddit.md`.
