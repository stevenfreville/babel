# Sortie en anglais : les briefs

Le but (Steven, 9 décembre 2026) : Calamity doit avoir l'air d'une appli sortie d'un vrai studio. Tout ce qu'on montre (fiche Play, site, articles, vidéo, posts, kit presse) doit inspirer confiance. Tout est en anglais américain. Chaque tâche a son brief ci-dessous, qui sert de prompt complet à l'agent qui la fait : il lit d'abord le socle commun, puis son brief.

## L'ordre

| # | Tâche | Attend | Ce que Steven choisit |
| --- | --- | --- | --- |
| T0 | Fondations : public, message, ton, mots-clés, glossaire (`docs/marketing/fondations.md`) | rien | fait : slogan B, catégorie Productivité, les 10 articles proposés |
| T1 | L'appli en anglais (`docs/marketing/i18n.md`) | glossaire de T0 | fait, pas commité ; écran de blocage, notifications d'orage et widget pas vus à l'écran |
| T2 | Fiche Play Store (textes, `docs/marketing/play-store-listing.md`) | T0 | fait : version A, localisation PostHog coupée, permission d'achat retirée de la 1.0 |
| T3 | Visuels du store : bannière, captures (`art/store/final/`) | T0, T1 | fait : direction A, bannière + 8 captures + icône 512 |
| T4 | Site (`site/`, `python site/build.py` puis `firebase deploy`) | T0, direction de T3 | en ligne sur calamityapp.com le 9 décembre ; badge en « Coming soon » (`PLAY`) ; SIRET et adresse à ajouter aux mentions légales |
| T5 | 10 articles SEO (`site/content/blog/`, suivi dans `docs/marketing/articles.md`) | T0, gabarit de T4 | écrits en Markdown ; mis en page par T4 |
| T6 | Vidéo promo de 30 s (`art/video/`) | T1, T3 | en pause (Steven, 9 décembre) : script C, 16:9 provisoire dans `art/video/final/` ; reste Sanctum à poser dans `art/video/music/sanctum.mp3`, recaler le montage, refaire le 16:9 (trait à gauche corrigé dans le projet) et rendre le 9:16 (`python art/video/film/build.py tall --low-memory`) |
| T7 | Posts réseaux, premier lot (`docs/marketing/social.md`, `art/social/`) | T0, T3 | ligne B, cité neuve, voix off ; visuels prêts ; vidéos et C3 attendent la semaine de tournage |
| T8 | Kit presse (`/press`, `art/press/`) | T2, T3, T4, T6 | en ligne ; vidéo à ajouter quand T6 reprend |

## Le socle commun

### Le produit

Calamity est un jeu de cité sur Android (iPhone plus tard) qui se joue en posant son téléphone. Trois règles :

- **Le temps donne** : la cité produit des matériaux, même appli fermée.
- **Le focus bâtit** : on lance un chantier, les applis choisies se bloquent, et un étage de la tour monte pendant ce temps.
- **Le scroll détruit** : au-delà de sa limite du jour sur les applis choisies, une calamité marche vers la cité et frappe. On répare, et on repart.

La Menace (de 0 à 100) dit où on en est de sa limite, jamais le temps d'appli brut. La cité passe des paliers, il y a un écran verrouillé et un widget. Pas de compte, pas de publicité, le temps d'écran ne quitte pas le téléphone, et les statistiques anonymes se coupent dans Confidentialité. Calamity+ existe dans le code mais dort : n'en parler nulle part, aucun prix.

Sources de vérité, à lire : `docs/temps-ecran.md`, `docs/concept-temps-ecran.md`, `docs/plan-appli.md`, `docs/pret-a-sortir.md`, `docs/fiche-play-store.md` (la fiche en français), `reports/Modèle économique de Calamity.md` (marché, personas, chiffres sourcés), les textes de l'appli dans `app/src` (dont `ui/HowSheet.tsx`, « Comment ça marche »), `site/public/confidentialite.html`. Quand un document contredit le code de l'appli, le code a raison.

Identité : désert au jour doux, tour ocre en spirale, nuit et tour dorée (écran de chargement, splash), icône néon (`app/assets/icon.png`, `art/ui/icone-logo`), interface en verre fumé et filet doré (`docs/ui-guidelines.md`), police Jost (`site/public/fonts`), couleurs douces, jamais vives : mesurer les couleurs sur les vraies images plutôt que les deviner.

Éditeur : Unfried. Site : https://calamityapp.com (Firebase Hosting, dossier `site/`, mise en ligne avec `firebase deploy --only hosting --account steven.freville@gmail.com` depuis `site/`). Contacts : support@calamityapp.com, privacy@calamityapp.com.

### Le public

On part de la personne et de son besoin, pas de ce que font les autres applis. Les personas sont Léa, Thomas et Sophie (rapport sur le modèle économique, `art/personas/`) ; T0 les adapte au public anglophone. Le besoin : des gens qui trouvent qu'ils passent trop de temps sur leur téléphone, qui ont déjà essayé de réduire et ont échoué seuls, et qui en ont assez des applis qui culpabilisent.

### Ce qui fait « vrai studio »

1. Le même nom, la même icône, les mêmes couleurs, la même police et le même ton partout.
2. Chaque affirmation est vraie et se vérifie dans l'appli. Jamais de faux avis, de fausse note, de faux nombre de téléchargements, de logo de presse, de récompense, de témoignage ou d'auteur inventés, ni de « #1 » ou « best ». Un chiffre externe a une vraie source, avec le lien.
3. Être clair sur les données : ce qui reste sur le téléphone, ce qui part, comment le couper.
4. Le soin du détail : tailles exactes, aucune faute, aucun défaut d'image générée (texte illisible, formes cassées), contraste lisible, le même cadre de téléphone partout.
5. Une vraie présence : un contact qui répond, une page presse, la confidentialité et les conditions en anglais, un éditeur nommé.

### Le ton

- De l'anglais américain naturel, comme écrit par une petite équipe qui aime son jeu. Des phrases courtes et concrètes. Le tutoiement de l'appli devient « you ».
- Pas de morale ni de culpabilité : on ne sermonne pas, on propose un jeu.
- Interdits : le tiret cadratin (—) ; les mots creux des textes générés (unlock, elevate, seamless, journey, empower, game-changer, dive in, delve, harness, revolutionize, « in today's fast-paced world », « it's not just X, it's Y ») ; les rafales d'emojis ou de points d'exclamation ; les MAJUSCULES pour crier.
- Relire à voix haute : si ça sonne comme une pub générée, réécrire.

### Les règles de travail

- Textes : 3 versions vraiment différentes (angle, structure, rythme), puis dire laquelle on prend et pourquoi, en une ou deux lignes.
- Visuels : 3 propositions qui sont 3 langages visuels différents (matière, mise en page, police, palette), jamais 3 variantes d'une même idée. Montrer avant de produire le lot entier.
- Politique de Google Play pour la fiche : pas de « free », « best », « #1 », « top », de prix ni de promo dans le titre, l'icône ou les captures ; pas d'emoji ni de majuscules en série dans le titre ; les captures montrent la vraie appli.
- D'autres sessions travaillent en même temps : ne pas toucher au téléphone de test (Pixel) sans prévenir, utiliser l'émulateur ; ne jamais toucher à la cité de Steven ; pas de commit sans accord, et pour commiter, `git add` et `git commit` dans une seule commande (l'index est partagé).
- Pas de navigateur Chrome sans demande : c'est la session de Steven.
- Les livrables publiés sont en anglais. Les notes pour Steven sont en français et courtes.

## T0. Fondations

But : une base commune pour que tout le reste parle d'une seule voix et vise les bonnes recherches.

Méthode :

1. Lire le socle et les sources de vérité. Résumer l'appli en cinq lignes pour vérifier qu'on l'a comprise.
2. Le public anglophone (États-Unis d'abord, puis Royaume-Uni, Canada, Australie) : adapter Léa, Thomas et Sophie (âge, journée type, applis qui leur mangent du temps, ce qu'ils ont déjà essayé, ce qui les ferait installer, ce qui les ferait partir, leurs mots à eux). Chercher ces mots dans des sources publiques (Reddit r/nosurf et r/digitalminimalism, avis Play Store des applis de temps d'écran, études Pew) et citer 10 à 15 phrases réelles avec leur lien. Aucune citation inventée.
3. Le positionnement : pour qui, quel besoin, quelle différence (une cité qu'on bâtit soi-même et qu'on a envie de protéger, sans morale), quelle preuve (ce que l'appli fait vraiment). En une phrase.
4. Le message : 3 slogans vraiment différents et ton choix ; 3 piliers avec leurs preuves ; les objections (« encore un bloqueur ? », « et mes données ? », « c'est payant ? », « un jeu de plus pour rester sur mon téléphone ? ») avec des réponses honnêtes.
5. Le glossaire français-anglais des mots de l'appli (cité, tour, étage, chantier, focus, Menace, calamité, présage, palier, Bâtir, réparer, habitants, ressources, noms des bâtiments et des calamités, etc.) : un seul mot anglais par terme, avec la raison quand ce n'est pas évident. Faire la liste en lisant l'appli (`app/src`) et la cité (`game/scripts`), pas seulement les docs. Il sert à T1 et à tout le reste.
6. Les mots-clés :
   - Play Store : 30 à 50 requêtes en anglais (screen time, app blocker, focus, digital detox, city builder, etc.), chacune avec son intention, un signal de volume (suggestions du Play Store et de Google, Google Trends, titres des concurrents) et la concurrence. En garder 10 pour le titre, la description courte et la longue.
   - Articles : 25 idées, chacune avec la requête visée, l'intention, la difficulté estimée (qui est en première page) et la raison pour laquelle Calamity est légitime sur le sujet. En garder 10, du problème (haut) aux méthodes (milieu) puis aux comparatifs honnêtes et guides (bas). Pas de volume inventé : écrire « estimation » et expliquer comment on l'a faite.
7. La concurrence, en dernier, comme preuve de marché et pas comme modèle : comment Opal, one sec, Forest, Island, Finch, BePresent et Jomo se présentent sur le store (titre, description courte, captures, ton), ce qui revient partout, et donc ce qui nous distinguerait.

Livrable : `docs/marketing/fondations.md` (notes en français, tout ce qui sera publié en anglais), sources en lien. Finir par les choix de Steven (slogan, 10 sujets d'articles) avec ta recommandation.

Barre de qualité : chaque affirmation sur le marché a un lien ; les citations d'utilisateurs sont réelles ; le glossaire couvre tous les textes visibles de l'appli.

## T1. L'appli en anglais

But : sur un téléphone en anglais, toute l'appli est en anglais, écrite comme si elle était née en anglais ; sur un téléphone en français, rien ne change.

Méthode :

1. L'inventaire : tous les textes visibles (`app/src`, notifications et widget en Kotlin dans `app/modules`, textes de la cité dans `game/` s'il y en a, premier lancement, écrans d'autorisation). Les compter.
2. La mécanique : `expo-localization` (déjà installé) et un petit module de traduction maison, sans grosse bibliothèque. Langue du téléphone ; anglais par défaut, français si le téléphone est en français. Côté Kotlin, ressources `values/` (anglais) et `values-fr/`. Pluriels (1 floor, 2 floors), nombres, dates et heures au format local.
3. Écrire l'anglais avec le glossaire de T0 et le ton du socle. Chaque phrase doit tenir dans la même place : vérifier boutons et bulles.
4. Vérifier sur l'émulateur, chaque écran dans les deux langues, avec des captures ; rien ne déborde.
5. La fiche et le site reprendront exactement les mots de l'appli.

Livrables : le code, un fichier de textes par langue, la liste des écrans vérifiés et leurs captures dans `art/i18n/`. Pas de commit sans accord.

## T2. La fiche Play Store (texte)

But : une fiche anglaise qui transforme une visite en installation et dit exactement ce que fait l'appli.

Méthode :

1. Partir de T0 (persona, slogan choisi, mots-clés, glossaire) et de la fiche française.
2. Titre (30 caractères), description courte (80), description longue (4 000 au plus, viser 1 500 à 2 500) : 3 versions vraiment différentes et ton choix. Les mots-clés retenus apparaissent naturellement : titre, description courte, premières lignes, 3 à 5 fois en tout dans la longue, jamais en liste.
3. La description longue : une accroche de deux lignes qui tient seule (c'est ce qu'on voit avant « plus »), les trois règles, ce qu'on fait chaque jour, ce qu'on ne fait pas (compte, pub, données), les autorisations demandées et pourquoi, le contact.
4. Les 8 légendes des captures (5 mots au plus chacune), qui racontent une histoire dans l'ordre.
5. Les notes de version 1.0, la catégorie et les tags, la section Data safety en anglais (reprendre le tableau de la fiche française), les déclarations d'autorisations en anglais (usage stats, foreground service, overlay, wallpaper).
6. Relire contre la politique de Google Play (métadonnées, autorisations sensibles).

Livrable : `docs/marketing/play-store-listing.md`.

## T3. Les visuels du store

But : la bannière (1024 × 500), 8 captures (1080 × 1920) et l'icône 512 × 512 vérifiée. Elles doivent faire studio et montrer la vraie appli.

Méthode :

1. La matière : de vraies captures de l'appli en anglais (après T1), sur l'émulateur, avec une cité de démonstration (jamais celle de Steven), aux bons moments : cité au matin, focus en cours, présage, calamité qui frappe, Bâtir, réparation, palier, écran verrouillé et widget. Des rendus de la cité en haute définition par Godot si besoin (voir les outils de capture dans `game/` et `art/progression`).
2. 3 directions vraiment différentes pour la bannière et le gabarit des captures (cadre, légende, fond, police, palette), à partir de l'identité. Pour chacune : la bannière et 2 captures, sur une page de comparaison, avec ta recommandation. Puis s'arrêter : Steven choisit.
3. Produire le lot dans la direction choisie : gabarits HTML/CSS rendus en PNG à la taille exacte (Chrome sans fenêtre ou Playwright). Aucun texte dessiné par une IA d'image. Une image générée (`tools/gemini-image.mjs`) seulement pour un décor, jamais pour l'interface, et vérifiée en entier.
4. Vérifier : tailles et formats (PNG ou JPEG 24 bits, sans transparence pour la bannière), lisibilité en vignette (réduire à 25 %), rien d'important près des bords, cohérence d'une capture à l'autre.

Livrables : `art/store/propositions/`, `art/store/final/` (noms de fichiers prêts pour la Play Console), la page de comparaison.

## T4. Le site

But : calamityapp.com devient la vitrine d'un vrai studio : on comprend l'appli en cinq secondes, on lui fait confiance, on va sur le Play Store.

Méthode :

1. Le contenu avant le design : l'en-tête (slogan choisi, une phrase, badge Google Play officiel), les trois règles avec de vraies images de l'appli, une journée type, « Your data stays on your phone » en concret, une FAQ (8 vraies questions, tirées des objections de T0), le pied de page (Unfried, contact, Privacy, Terms, Press, Blog). 3 versions du texte d'en-tête et ton choix.
2. Le design : 3 directions vraiment différentes, en accord avec celle choisie pour le store ; maquettes de l'accueil, mobile d'abord ; Steven choisit.
3. La construction : HTML et CSS statiques dans `site/`, sans framework lourd. Rapide (Lighthouse à 95 ou plus partout), accessible (contraste AA, textes alternatifs, clavier), images en WebP ou AVIF avec leurs dimensions, Jost hébergée sur le site, aucun traceur tiers.
4. Le reste du site : la Privacy Policy en anglais (traduction fidèle de `confidentialite.html` ; la version française reste sur `/confidentialite`), des Terms of Use simples, une page 404, `/press` (T8), `/blog` (T5). Le lien de l'appli (`PRIVACY_URL`) doit ouvrir la bonne langue.
5. Le SEO technique : titres et descriptions, Open Graph et carte Twitter avec une image 1200 × 630, `sitemap.xml`, `robots.txt`, données structurées SoftwareApplication et Organization (sans note ni avis inventés), canonical, hreflang en/fr.
6. Le badge Google Play officiel, avec ses règles (taille, marges, texte).
7. Mettre en ligne d'abord sur un canal de prévisualisation (`firebase hosting:channel:deploy`), donner le lien à Steven, et passer en production après son accord.

Livrables : `site/`, captures des pages sur mobile et ordinateur, rapport Lighthouse.

## T5. Les 10 articles

But : 10 articles qui aident vraiment la personne qui cherche, se classent sur leur requête, et donnent envie d'essayer Calamity sans le vendre à chaque ligne.

Méthode, pour chaque article :

1. La requête et l'intention (de T0). Lire les 5 premiers résultats de Google : ce qu'ils couvrent, ce qui leur manque, leur longueur. Notre angle apporte quelque chose de plus : une méthode concrète, des données récentes, le regard de gens qui font un jeu sur ce sujet.
2. Le plan (H2, H3) avant d'écrire ; la réponse directe dans les 100 premiers mots.
3. L'écriture : 1 200 à 2 000 mots selon la requête, en anglais naturel, avec des exemples concrets. Les études sont réelles et citées avec leur lien. Aucun chiffre sans source, aucune promesse de santé, aucun conseil médical.
4. Calamity apparaît là où c'est utile (une ou deux fois, plus un encadré à la fin), sans jamais dénigrer d'autres applis. Les comparatifs sont honnêtes : dire quand une autre appli convient mieux.
5. La signature : « The Calamity team » (pas de faux auteur, et pas le mot Unfried dans les articles, choix de Steven du 14 déc. 2026 ; le pied de page et les mentions légales gardent l'éditeur), la date, le temps de lecture, les sources en bas.
6. Le SEO : titre de 60 caractères au plus, meta description de 155 au plus, URL courte, liens internes (l'accueil et deux autres articles), image de partage, données structurées Article, ajout au sitemap.
7. La relecture : un passage sur le ton (socle), et la vérification de chaque source (le lien s'ouvre et dit bien ce qu'on lui fait dire).

Livrables : `site/` (blog : index et 10 articles, dans le gabarit du site), `docs/marketing/articles.md` (requête, intention et état de chaque article).

## T6. La vidéo promo (30 s)

But : une vidéo de 30 secondes pour la fiche Play (via YouTube) et les réseaux, qui fait comprendre la boucle même sans le son.

Méthode :

1. Avec le skill hyperframes. 3 scripts vraiment différents (par exemple : une journée en accéléré ; la calamité qui approche ; la tour qui monte étage par étage) et ton choix ; un storyboard plan par plan.
2. Les images : vraies captures et enregistrements de l'appli en anglais (émulateur), rendus de la cité par Godot. Textes à l'écran courts, en Jost, lisibles sans le son. Musique libre de droits, licence notée.
3. Les formats : 16:9 en 1920 × 1080 (Play et YouTube) et 9:16 en 1080 × 1920 (réseaux), sous-titres incrustés.
4. Les règles de Play : pas de prix, pas de « free », pas d'appel à noter l'appli, la vraie appli à l'écran.

Livrables : `art/video/` (projet, rendus, script retenu). Steven met la vidéo sur YouTube, puis on ajoute le lien à la fiche.

## T7. Les posts réseaux

But : un premier lot qui donne envie de suivre Calamity sur TikTok et Instagram.

Méthode :

1. Partir de T0 (persona, mots) et regarder ce qui marche dans la niche (#screentime, #digitalminimalism, #cozygames, #indiedev) : formats, durées, accroches. Noter 10 exemples réels avec leur lien.
2. 3 lignes éditoriales vraiment différentes (par exemple : les coulisses d'un petit studio ; le défi « une semaine avec Calamity » ; la cité comme jeu cosy) et ton choix.
3. Un lot de 12 : 6 vidéos courtes (script plan par plan, texte à l'écran, son), 4 carrousels (images finales en 1080 × 1350), 2 posts image ; légendes et quelques hashtags ciblés ; un calendrier sur trois semaines.
4. Aucun faux témoignage, aucune fausse capture, aucune culpabilisation.

Livrables : `art/social/` (images, scripts), `docs/marketing/social.md` (calendrier, légendes).

## T8. Le kit presse

But : un journaliste ou un créateur trouve tout sur une page et peut écrire sur Calamity sans avoir à nous écrire.

Méthode : une page `/press` sur le site, avec la présentation en une ligne, en un paragraphe et en 300 mots ; la fiche (éditeur, plateforme, date de sortie, prix, langues, lien Play) ; l'histoire du projet (pourquoi un jeu contre le scroll), écrite avec Steven ; les points clés ; captures, bannière, logo (PNG et SVG, fond clair et fond foncé), vidéo ; un zip de tout ; le contact presse (press@calamityapp.com, redirection OVH à créer avec l'accord de Steven). Aucune citation de presse tant qu'il n'y en a pas.

Livrables : la page presse dans `site/`, `art/press/calamity-press-kit.zip`.
