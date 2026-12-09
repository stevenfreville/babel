# Le kit presse (T8)

9 décembre 2026. Notes en français ; tout ce qui est publié est en anglais américain. Sources : `docs/marketing/briefs.md` (socle et T8), `fondations.md`, `play-store-listing.md` (version A), `docs/pret-a-sortir.md`, `docs/temps-ecran.md`, `docs/concept-temps-ecran.md`, le rapport sur le modèle économique, l'historique git.

## En bref

- **La page** : `site/src/press.html` et `site/src/css/presse.css`, construite par `python site/build.py` en `/press`. Indexée et dans le sitemap depuis les réponses de Steven (9 décembre). Captures : `site/captures/press-mobile.png` (390 px) et `press-desktop.png` (1440 px). Lighthouse en local : 100 en performance, accessibilité et bonnes pratiques (le SEO était à 66 à cause du noindex, retiré depuis).
- **Le kit** : `art/press/kit/` (31 fichiers) et `art/press/calamity-press-kit.zip` (15,6 Mo), refaits par `python art/press/gen.py`. `build.py` recopie le tout dans `site/public/press/` (chaque fichier se télécharge aussi seul).
- **Rien n'est en ligne.** Ni production ni canal d'aperçu.
- **Plus rien de bloquant pour la page presse.** Steven a répondu le 9 décembre (plus bas).
- **À FAIRE (obligation LCEN)** : ajouter le **SIRET** et l'**adresse professionnelle** de Steven dans le bloc « Legal notice » en bas de `site/src/terms.html`, dès qu'il les envoie. En attendant, ces deux lignes ne sont pas sur la page (pas de texte de remplacement). Détail et hébergeur : `site/README.md`.

## Ce qu'il y a sur la page

1. La phrase d'une ligne, et le bouton « Download the press kit » (zip, poids écrit par `build.py`).
2. La fiche : nom, éditeur (« Steven Freville, solo developer, publishing as Unfried »), plateforme (Android, iPhone prévu), date (« Coming soon »), prix (« Free to download. No ads. »), compte (aucun), langues (anglais, français), Google Play (suit `PLAY` dans `build.py` : « Coming soon » aujourd'hui, le lien le jour où `PLAY = 'live'`), site, contact presse.
3. Calamity en une ligne, en un paragraphe (105 mots) et en 300 mots (312), dans des cartes faciles à copier.
4. Dix points clés, en mots simples, chacun vérifié dans l'appli ou la fiche Play.
5. L'histoire du projet (« How Calamity started »), réécrite d'après les réponses de Steven : qui la fait, le jeu de la tour de Babel début décembre, la bascule du 7 décembre, les deux règles.
6. Les images : les 8 captures du store ; 6 écrans sans légende (focus, carte après une calamité, pose d'un bâtiment, paliers, écran verrouillé, widget) ; la bannière et 4 rendus Godot sans interface.
7. Le logo (fond sombre, fond clair), l'icône (PNG 1024, 512, SVG), la tour seule (or et brun), en PNG transparent et SVG.
8. La vidéo : une phrase d'attente (« A 30-second trailer is on its way »), à remplacer par le lien quand T6 est fait.
9. Le contact, et l'autorisation d'utiliser textes et images.

Pas de citation de presse, de récompense, de note ni de nombre de téléchargements : il n'y en a pas. Aucune mention de Calamity+ ni d'un prix.

## Les textes : trois versions

Les trois disent la même chose de l'appli ; elles changent d'angle, de structure et de rythme.

**A. Les trois règles** (mon choix, sur la page)
- Une ligne : *Calamity is a city builder for Android that you play by putting your phone down: focus builds your city, and scrolling past your daily limit sends a calamity its way.*
- 300 mots : pour qui, la mise en place, puis « Time pays », « Focus builds », « Scrolling destroys », la réparation, les données. Voir la page.

**B. Une journée avec Calamity**
- Une ligne : *A city builder that runs on your screen time: block your apps to build, and scroll too long to watch a calamity strike.*
- 300 mots (287) :

> Here is a day with Calamity, a city builder for Android that runs on your screen time.
>
> Morning. The sawmill and the brickyard worked through the night, and fresh wood and bricks are waiting. Nothing needs collecting. You open Calamity for a minute, choose the next build and the tile it goes on: a house by the river, a villa, the next floor of the tower.
>
> Midday. You start a focus of 25 min, 1 hr or 2 hr. The apps you picked during setup are blocked until it ends. Open one out of habit and Calamity comes back to the front and tells you when that app opens again. You put the phone down. A countdown sits in your notifications while the build moves forward.
>
> Evening. Your apps open normally now, and they count toward the daily limit you chose, from 30 min to 2 hr. The Threat climbs from 0 to 100 as you use them. At 75, a quiet heads-up: something stirs on the horizon and walks toward your city. Ten minutes past your limit, it strikes. Tap Block 1 hr instead and it turns away.
>
> Next morning. If it struck, you watch it play out: rain of fire, sandstorm, earthquake or flood, and which buildings are damaged or in ruins. Repairs cost focus, not materials. The first four buildings never fall, and the Threat is back to zero. You go again.
>
> Over the weeks, the village becomes a town, a city, then an empire, and the tower keeps climbing. A home screen widget shows the city and its Threat without opening the app.
>
> Calamity is made by Steven Freville, a solo developer, under the name Unfried. It has no account and no ads, and screen time stays on the phone.

**C. Le bouton qu'on n'a pas**
- Une ligne : *Calamity turns the apps you keep reopening into the weather over a small desert city.*
- 300 mots (295) :

> Anyone who has tried to cut down on their phone knows the button. Fifteen more minutes. Ignore for today. It's easy to tap and easy to forget.
>
> Calamity, a city builder for Android made by Steven Freville under the name Unfried, doesn't have that button. It has a city.
>
> The city sits in a soft desert, around a spiral tower. You build it yourself: you choose each building and the tile it goes on. Workshops make wood, bricks and marble all day, with the app closed, so there's nothing to come back for. Building takes focus. A focus lasts 25 min, 1 hr or 2 hr, and blocks the apps you picked while it runs. Open one by reflex and Calamity comes back to the front, with your build still going.
>
> The apps stay yours the rest of the time. They open normally and count toward a daily limit you set, from 30 min to 2 hr. The Threat, a number from 0 to 100, shows where you stand. Past 75, a calamity appears on the horizon and walks toward the city. Ten minutes past the limit, it strikes: rain of fire, sandstorm, earthquake or flood, then again every 30 minutes, harder. From the third strike, lightning takes the top floor of the tower. One tap on Block 1 hr starts a focus and sends it away.
>
> None of this is meant to make anyone feel bad. Repairs cost focus, not materials. The first four buildings never fall. The Threat goes back to zero at midnight, and a new limit only counts from the next day, so it can't move in the middle of a scroll.
>
> Over weeks, the village becomes a town, a city, an empire. There's no account and no ads, and screen time never leaves the phone.

**Pourquoi A** : ce sont les mots de la fiche Play choisie (version A) et de l'appli, donc la presse reprendra exactement ce que le lecteur trouvera sur le store. B est la plus chaleureuse, C a la meilleure accroche : elle servira pour les e-mails aux journalistes.

## Les choix faits

- **« Free to download. No ads. »** C'est vrai pour la 1.0 : aucun achat, la permission d'achat est retirée (`play-store-listing.md`, section 11), et les fondations autorisent « free, no ads ». Pas de « forever ». Le jour où Calamity+ ouvre, cette ligne change.
- **Le logo** est composé depuis ses sources, comme sur le canevas Néon A choisi le 9 décembre : la tour de `art/ui/icone-logo/gen.py` au-dessus du mot CALAMITY en Jost 300 espacé, mis en contours depuis la police (le SVG s'ouvre sans police installée). Une seule différence : la tour a la même taille sur les deux versions, alors que le canevas la montrait un peu plus petite en or qu'en brun.
- **Les écrans sans légende** sont les captures brutes de l'émulateur (`art/store/final/src/`, cité de démonstration), dont j'ai seulement coupé la barre d'état (64 px).
- **La tour du splash** (`app/assets/splash-tour.png`) n'est pas dans le kit : c'est la même que « la tour seule ».
- **`about-calamity.txt`** reprend tout le texte de la page (fiche, trois longueurs, points clés, histoire, contact) et la liste des fichiers. `gen.py` le tire de `press.html` : un seul texte à tenir.
- **Le contact presse** : support@calamityapp.com, choisi par Steven le 9 décembre (pas de press@).

## L'histoire : ce qui est sûr, ce qui ne l'est pas

Sûr, d'après les docs et git :
- Le premier document du projet date du 3 décembre 2026 (« first doc ») : un jeu de cité sur la tour de Babel, où des calamités frappent la cité (`docs/game-design.md`).
- Le 7 décembre, le projet devient une appli de temps d'écran : Steven voulait une nouvelle appli pour réduire le temps d'écran, qui donne vraiment envie, et le jeu avait déjà la cité, la tour, les calamités (`docs/temps-ecran.md`, « D'où ça vient »).
- Ce qui ne marchait pas : les petites récompenses passives (une case qui reprend ses couleurs, une étoile, une carte), « personne n'y tient ». Ce qui marchait : choisir quoi bâtir, bloquer ses applis comme geste de bâtir, la calamité comme événement (même doc).
- Les deux règles de Steven : un mécanisme très simple qui ne mange pas de temps d'écran ; on ne mesure que le temps d'écran, pas de pas ni de sport (même doc).
- Steven a déjà fait d'autres applis sur le sujet : Unfried (blocage), Dr Brainrot et Screen Time Machine, Moonies, Rebranch, The Time Slot Machine, Running Torch (`docs/temps-ecran.md`, « Déjà construit par Steven »). Je ne sais pas lesquelles sont sorties ni si on peut les nommer.

Sur la page, seuls restent les faits confirmés par Steven : son nom, le jeu de la tour de Babel début décembre, la bascule du 7 décembre et les deux règles. Les petites récompenses et les applis d'avant n'y sont plus.

## Les réponses de Steven (9 décembre 2026), questions closes

1. **Qui** : Steven Freville, développeur solo, qui publie sous le nom Unfried. Son nom est sur la page (« Made by Steven Freville, a solo developer, under the name Unfried »). Pas de photo.
2. **Statut** : entrepreneur individuel (EI) en France, nom commercial Unfried. Droit applicable : la France. Repris dans les conditions (`site/src/terms.html`), avec les mentions légales en bas de page.
3. **L'origine** : commencé début décembre 2026 comme jeu de cité sur la tour de Babel, devenu une appli contre le scroll le 7 décembre 2026. Raconté simplement, sans dramatiser, sans sentiment ni citation inventés.
4. **Les applis d'avant** : on n'en cite aucune.
5. **Anecdote sur son téléphone** : aucune.
6. **L'IA** : rien sur la page. Réponse prête, **seulement si un journaliste pose la question** :
   > AI tools helped with parts of the code, some images and some 3D models. Steven designed the game and made every decision.
7. **Contact presse** : support@calamityapp.com. Pas de press@.
8. **« Free to download. No ads. »** : validé.

## Ce qui reste

- **À FAIRE (LCEN)** : SIRET et adresse professionnelle dans les mentions légales de `site/src/terms.html`, dès que Steven les envoie.
- La vidéo (T6) : remplacer la phrase de la section « Trailer » par le lien YouTube, et ajouter la vidéo au kit si on la fournit en fichier.
- La date de sortie (« Coming soon » dans la fiche) ; le lien Play se met tout seul avec `PLAY = 'live'`.
- Si T3 refait les captures du store ou les rendus : relancer `gen.py` puis `build.py` (le kit copie les fichiers au moment où on le fait). `build.py` prévient seulement si `press.html` est plus récent que le zip.
- Poids : `site/public/press/` fait environ 30 Mo (les fichiers et le zip). À savoir si `public/` est commité.
- La mise en ligne (aperçu puis production) : pas faite, à lancer par toi.
