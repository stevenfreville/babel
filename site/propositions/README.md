# Le site : plan de construction (après ton choix)

Rien n'est construit tant que tu n'as pas choisi une direction dans `compare.html`. Ensuite, dans cet ordre.

## Pages

- **Accueil** `/` : la direction choisie, texte de `accueil.md`. Les questions en `<details>` (sans script).
- **`/privacy`** : la politique traduite en anglais d'après `public/confidentialite.html`, même contenu, mêmes dates. On garde `/confidentialite` en français, chacune renvoie à l'autre. On retire la redirection `/privacy` vers `/confidentialite` de `firebase.json`.
- **`/terms`** : des conditions courtes et vraies (pas de compte, pas d'achat aujourd'hui, l'appli telle quelle, contact). À relire par toi avant la mise en ligne.
- **`/press`** : le dossier de presse de T8 (une phrase, captures, icône, logo, contact). Une page vide d'abord si T8 n'est pas prêt, sinon pas de lien dans le pied de page.
- **`/blog`** : l'index des 10 articles, puis `/blog/<slug>` pour chacun, tirés de `content/blog/*.md`.
- **404** : une page courte dans le même style, avec un lien vers l'accueil.

## Construction

- Un petit script Python (`site/build.py`, sans dépendance à part un convertisseur Markdown) : il lit les fichiers `.md` du blog et leur en-tête (title, description, slug, date, last_reviewed, author, related), remplit un gabarit, et écrit le tout dans `public/`.
- Une seule valeur `PLAY = soon | preregister | live` change le badge partout (en-tête, dernier appel, pied de page, données structurées). Aujourd'hui `soon`.
- Les icônes au trait viennent de l'appli (`app/src/ui/kit/Icon.tsx`), recopiées par le script comme dans `gen.py`.

## Référencement

- Un titre et une description par page ; l'URL canonique ; `hreflang` en/fr pour les deux politiques.
- Open Graph et Twitter avec une image 1200 x 630 (la bannière du store recadrée).
- `sitemap.xml` (accueil, pages, articles avec `lastmod` = last_reviewed) et `robots.txt`.
- Données structurées : `SoftwareApplication` (Android, catégorie, lien Play quand `live`, **aucune note ni prix**), `Organization` (Unfried, contact), `Article` pour chaque billet, `FAQPage` seulement si les réponses restent identiques à la page.
- Liens internes : chaque article renvoie à l'accueil et à ses articles liés (`related`).

## Vitesse et accessibilité

- Lighthouse 95 ou plus sur mobile dans les quatre catégories.
- Images en AVIF ou WebP avec `width`/`height`, `srcset` pour le mobile, chargement différé sous le premier écran ; l'image d'en-tête préchargée.
- Jost en WOFF2, hébergée, réduite aux caractères latins, `font-display: swap`. Aucun script tiers, aucun traceur, aucun cookie.
- Contraste AA partout (déjà vérifié sur la palette), textes alternatifs sur les images, focus visible au clavier, zones à toucher de 44 px, `prefers-reduced-motion` respecté si une vidéo arrive.

## Mise en ligne

1. `firebase hosting:channel:deploy apercu` depuis `site/` (projet `calamity-cite`) : une adresse d'aperçu temporaire, rien ne change sur calamityapp.com. Je vérifie en largeur mobile et ordinateur, puis je t'envoie le lien.
2. Après ton accord seulement : `firebase deploy --only hosting`.
3. Dans l'appli, `PRIVACY_URL` pointe aujourd'hui vers `/confidentialite`. Pour la version anglaise, la faire pointer vers `/privacy` (ou selon la langue du téléphone). Ce sera un changement de l'appli, à faire à part.

## Points ouverts

- **GeoIP** : PostHog déduit le pays et la ville de l'adresse IP avant de la jeter. Le site ne dit rien sur la position, mais la politique doit le mentionner si on le garde, ou on le coupe dans PostHog.
- Le badge des maquettes est l'ancien PNG officiel ; prendre la version SVG à jour sur le Partner Marketing Hub de Google au moment de construire.
- Les images sont des rendus Godot de cités de démonstration. Il manque des captures de la vraie interface en anglais (après T1) et quelques plans de plus (ruine après une frappe, Bâtir, la fête du palier, le widget).
