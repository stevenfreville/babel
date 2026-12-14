# Le site de Calamity

https://calamityapp.com (domaine chez OVH), servi par Firebase Hosting sur le projet `calamity-cite` (celui de
Crashlytics). Direction « Plan-séquence » choisie le 9 décembre 2026 (`propositions/compare.html`), accueil refait le
10 décembre (`propositions/v2/`), puis le 14 décembre (`propositions/v3/`, proposition E).

## Construire

`python site/build.py` refait tout `public/` à partir de `src/` et `content/blog/`, puis vérifie chaque lien
interne (il s'arrête s'il en trouve un cassé). `public/` est produit : ne rien y changer à la main.
`python site/build.py --og` refait aussi les images de partage (Chrome sans fenêtre, rangées dans `src/og/`).
Il faut Pillow, fontTools, brotli et markdown (`pip install pillow fonttools brotli markdown`).

- `src/home.html` : l'accueil, « Deux gestes, un défi » (proposition E de `propositions/v3/`, choisie par Steven
  le 14 décembre 2026 ; elle remplace la proposition A de `propositions/v2/`). En haut, le défi « Can you scroll
  less? » puis les deux phrases de l'écran d'ouverture de l'appli, « Block your apps to build your city. » et
  « Scrolling summons the calamity. ». Ensuite deux écrans coupés en deux : téléphone posé, de jour (or) ; scroll,
  de nuit (braise), chaque geste dans un grand médaillon animé. Entre les deux, l'enjeu (« Everything you build is
  on the line. ») ; à la fin, « How high will you get? » devant le village du début : un pointillé d'or monte de la
  tour et les repères des étages 30 et 100 s'effacent dans la brume. Presque pas de texte : ce qui doit s'expliquer
  va sur `/faq`. Pas de script, les médaillons bougent en CSS.
  **Teaser, pas spoiler** (Steven, 14 décembre 2026) : l'accueil ne montre jamais la grande cité des paliers élevés,
  c'est la récompense du jeu. On montre le début et on suggère la suite (brume, pointillé, sommet de la tour).
- `src/faq.html` (`/faq`, styles `css/faq.css`) : les questions et le détail des données, repris de l'ancien accueil
  (texte et notes : `propositions/accueil.md`).
- `src/privacy.html` (anglais, `/privacy`) et `src/confidentialite.html` (français, `/confidentialite`) : la même
  politique, tenue d'après ce que l'appli envoie vraiment (`app/src/stats.ts`). Les changer ensemble.
  L'appli ouvre l'une ou l'autre selon sa langue (`PRIVACY_URL` dans `app/src/ui/PrivacySheet.tsx`).
- `src/terms.html` (`/terms`), avec les mentions légales (LCEN) en bas, et `src/404.html`.

  > **À FAIRE (obligation LCEN) :** ajouter dans le bloc « Legal notice » de `src/terms.html` deux lignes,
  > le **SIRET** et l'**adresse professionnelle** de Steven, dès qu'il les envoie. Rien n'est affiché à leur
  > place en attendant. Hébergeur : Google LLC tant que le projet `calamity-cite` est sur le forfait gratuit
  > (Firebase Hosting suit les [Google APIs Terms of Service](https://developers.google.com/terms), qui nomment
  > Google LLC). S'il passe au forfait Blaze avec une adresse de facturation en France, l'hébergeur devient
  > Google Cloud France, 8 rue de Londres, 75009 Paris ([Google Contracting Entity](https://cloud.google.com/terms/google-entity)).
- `src/press.html` (`/press`, styles `css/presse.css`) : le kit presse de T8, indexée depuis que Steven a
  validé l'histoire du projet le 9 décembre 2026 (`docs/marketing/press.md`). Ses fichiers viennent de `art/press/kit/` et du zip,
  faits par `python art/press/gen.py` (à relancer d'abord si le texte de la page ou les visuels du store changent),
  et que `build.py` recopie dans `public/press/` avec des vignettes WebP dans `public/img/press/`.
- `content/blog/*.md` : les articles (T5). Chacun devient `/blog/<slug>`, avec l'index `/blog`, les données
  structurées Article, son image de partage et sa ligne dans `sitemap.xml`.
- `src/css/` : `base.css` (tout le site), `home.css`, `faq.css`, `texte.css`. Mis en ligne dans chaque page.
- `src/fonts/` : Jost ; le script en fait des WOFF2 réduits aux caractères des pages.
- Les icônes viennent de l'appli (`app/src/ui/kit/Icon.tsx`), seulement celles dont la page se sert.

## Les images : des emplacements à remplacer

Chaque image de l'accueil est un fichier `src/img/<emplacement>.webp` (ou `.jpg`, `.png`), que le script décline en
AVIF et WebP. Ce sont de vrais rendus du jeu, sur des cités dessinées pour le site ; `propositions/v2/rendus/LISEZMOI.md`
dit comment les refaire. Pour en changer une, remplacer le fichier en gardant son nom, puis reconstruire.

| Emplacement | Où |
| --- | --- |
| `rise` | « Phone down. Your city rises. » : la jeune cité entière dans son enceinte |
| `wake` | « Scrolling. Something wakes up. » : la cité de nuit, fenêtres allumées |
| `empire` | « Phone down. It becomes an empire. » : le sommet de la tour et ses bâtisseurs, très haut dans le ciel, sans la cité en dessous |
| `strike` | « Scrolling. The calamity strikes. » : la pluie de feu |
| `start` | la fin, « How high will you get? », sur téléphone : le village de l'étage 3 sous un grand ciel (1080 x 1500) |
| `start-wide` | la même fin sur ordinateur (1920 x 1080, le village à droite, le texte à gauche) |
| `tower-gold` | la tour d'or du pied de page et de la 404 |

Les quatre images des écrans coupés font 1080 x 771 (rapport 1,4:1, la même pour le téléphone et l'ordinateur) :
un plan serré, le sujet au centre, et rien d'important dans le quart du haut, qui se fond sous la phrase. Celles
du 14 décembre 2026 sont des recadrages des anciens rendus (`floor-07`, `night`, `scroll`, et `focus` pour
`empire`, qui ne fait que 720 px de large) : Steven veut les refaire, bien centrées, quand les nouveaux modèles 3D
seront dans le jeu. À ce moment-là, `strike` est à tourner sur une cité moyenne : aujourd'hui elle montre encore
une grande cité, de nuit.

La fin : `start` et `start-wide` viennent de `floor-03` et `floor-03-wide`. Le pointillé part du sommet de la tour,
dont la place dans l'image est donnée par `--tx` et `--ty` sur `.scene` dans `css/home.css` (une paire pour le
téléphone, une pour l'ordinateur) : à remesurer si l'image change. Les anciens rendus en pleine page (`floor-*`, `focus*`, `scroll*`, `night*`) restent dans `src/img/` comme
base de ces recadrages mais ne sont plus publiés ; `floor-22-wide` sert toujours de fond aux images de partage.

## Le badge Google Play : une ligne

En haut de `build.py` : `PLAY = 'soon'`. Trois valeurs :

- `soon` (aujourd'hui) : « Coming soon to Google Play », une ligne de statut sans logo ni lien (elle ne se touche
  pas, donc elle n'a pas l'air d'un bouton), et pas de mention de marque.
- `preregister` : le badge officiel « Pre-register on Google Play », à poser dans `src/img/google-play-preregister.svg`.
- `live` : le badge officiel « Get it on Google Play » (`src/img/google-play-badge.svg`, sinon le PNG officiel
  déjà là), lien vers `https://play.google.com/store/apps/details?id=app.calamity`, la ligne « Google Play and the
  Google Play logo are trademarks of Google LLC. » dans le pied, et `downloadUrl` dans les données structurées.

Changer la valeur, `python site/build.py`, mettre en ligne. Les règles de Google, respectées par le gabarit : le
fichier officiel sans retouche ; 28 px de haut au minimum (ici 48 sur téléphone, 52 sur ordinateur) ; une marge
libre d'un quart de sa hauteur (16 px) ; un fond uni ou simple et contrasté (le crème) ; la version de la langue
de la page. Les SVG à jour se téléchargent sur le Partner Marketing Hub de Google (il faut un compte) : le PNG
officiel sert en attendant.

## Mettre en ligne

1. Aperçu (rien ne change sur calamityapp.com), depuis `site/` :
   `firebase hosting:channel:deploy preview --account steven.freville@gmail.com --expires 7d`
2. Production, seulement après l'accord de Steven :
   `firebase deploy --only hosting --account steven.freville@gmail.com`

`/privacy` n'est plus une redirection vers `/confidentialite` : ce sont maintenant deux pages.

## Search Console

La propriété `https://calamityapp.com/` est validée par deux choses, à ne jamais retirer : le fichier
`src/static/googlebecc31bd201b3e18.html` et la balise `google-site-verification` de l'accueil
(`GOOGLE_VERIF` dans `build.py`). Après la mise en ligne d'un article, demander son indexation dans
l'inspection d'URL (environ dix demandes par jour). Le suivi est dans `docs/marketing/articles.md`.
