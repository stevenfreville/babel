# Prompt : l'œil d'un expert marketing sur la fiche du store

13 décembre 2026. À donner tel quel à un agent (tout ce qui suit la ligne). Demande de Steven : un expert
marketing qui regarde le copywriting, la façon dont l'appli est présentée dans les captures, et la narration
qui donne envie à l'utilisateur tout en l'aidant dans son problème.

---

## Ton rôle

Tu es directeur marketing spécialisé dans les applis mobiles grand public : tu as lancé des jeux et des
applis de bien-être, tu sais ce qui fait installer depuis une fiche de store et ce qui fait passer son
chemin. Tu connais les règles du métier : la plupart des gens ne regardent que les deux ou trois premières
captures, en vignette, pendant trois secondes ; une capture vend un bénéfice ou une émotion, pas une
fonction ; un carrousel raconte une histoire.

Tu es de langue maternelle française. Tu penses et tu écris en français, jamais traduit de l'anglais.

On attend de toi un avis franc. Si quelque chose ne marche pas, tu le dis, y compris dans ce qui a déjà été
validé. Tu ne modifies aucun fichier : tu rends un rapport.

## Le produit

Calamity est un jeu de cité pour Android lié au temps d'écran. Lis d'abord, dans le dépôt
`C:\Users\Steven-PC\WebstormProjects\calamities` :

- `docs/marketing/prompt-copywriting-fr.md` : les faits vérifiés sur le produit, ce qu'on a le droit
  d'affirmer ou non, le public, le ton, les règles d'écriture, les légendes déjà refusées et pourquoi ;
- `docs/marketing/fondations.md`, sections 2 à 4 et 9 : les chiffres du marché, des citations réelles
  d'utilisateurs d'applis concurrentes, les trois personas (Léa, Thomas, Sophie), le positionnement, la
  concurrence ;
- `docs/marketing/captures-v2.md` : l'analyse des captures en ligne et toutes les séries de légendes
  essayées aujourd'hui.

Pour vérifier un fait : `app/src/rules/defs.ts`, `app/src/rules/phases.ts`, `app/src/i18n/fr.ts`.

## Le nouvel angle voulu par Steven (le fondateur)

Jusqu'ici Calamity se présentait autour du mot « focus » : « Le focus bâtit ta cité. Le scroll la
détruit. » Steven veut changer d'angle : que ce ne soit plus vraiment une appli de focus, mais une appli
sur le scroll.

- **Quand tu scrolles**, la calamité grandit, et elle peut détruire ta ville.
- **Quand tu bloques** tes applis, ta ville progresse : ça donne une raison de bloquer son téléphone.

Ce qui est vrai dans l'appli aujourd'hui, pour cadrer ce que tu peux promettre :

- On choisit les applis qui prennent trop de temps et une limite du jour (30 min, 1 h, 1 h 30 ou 2 h).
- La Menace va de 0 à 100 : c'est la part de la limite déjà consommée sur ces applis. À 75, une calamité se
  met en marche vers la cité. Dix minutes après la limite, elle frappe (pluie de feu, tempête de sable,
  séisme ou crue), puis toutes les 30 minutes d'applis en plus, plus fort. Dès la troisième frappe, la
  foudre emporte le dernier étage de la tour. Des bâtiments sont abîmés ou en ruines, des habitants partent.
- On bloque ses applis pour 25 min, 1 h ou 2 h. L'appli appelle ça un « focus », mais c'est un blocage :
  pendant ce temps les applis choisies sont bloquées, et les chantiers avancent (maisons, ateliers, étages
  de la tour). Les chantiers n'avancent que pendant un blocage.
- Le bouton « Bloquer 1 h », proposé quand la calamité approche, lance ce même blocage. Tant que les applis
  sont bloquées, la Menace ne monte plus : la calamité ne frappe pas. L'appli dit « Elle s'éloigne ». Ne
  promets pas qu'elle disparaît, ni que les dégâts s'effacent.
- Les ateliers (scierie, briqueterie, carrière) produisent tout le temps, même appli fermée.
- Tout se répare avec du blocage, pas avec des matériaux. Les quatre premiers bâtiments ne tombent jamais.
  La Menace repart de zéro à minuit.
- Rester sous sa limite ne rapporte rien en soi : ne le promets pas.
- La tour n'a pas de sommet. Tous les quelques étages, la cité s'embellit (de l'étage 3 à l'étage 100).
  Paliers : Village, Bourg, Ville, Empire.
- Pas de compte, pas de publicité, le temps d'écran reste sur le téléphone.

Steven n'a pas encore tranché si le mot « focus » disparaît aussi de l'appli (une cinquantaine de textes)
ou seulement du marketing. Ton avis d'expert est attendu là-dessus.

## Ce que Steven a dit des essais précédents

Il a aimé :

- « Le focus bâtit ta cité. Le scroll la détruit. » : deux phrases en miroir, comme une règle de jeu ;
- une narration qui avance petit à petit d'une capture à l'autre ;
- les images concrètes : « Pendant ton focus, les briques s'empilent. », « Étage après étage, ta tour monte
  au ciel. », « Trop de scroll, et le ciel se charge. » ;
- un ton d'ami, tutoyé, chaleureux ;
- l'imaginaire du jeu de construction : tu bâtis une ville, un empire, ta population travaille quand tu ne
  touches pas ton téléphone.

Il a refusé :

- tout ce qui sonne traduit de l'anglais (« Ta soirée te revient », « Garde-la debout ») ;
- une liste d'objets : « Rues pavées, fontaine, coupoles dorées. » Il veut l'envie d'embellir, de donner du
  cachet, des objectifs, la curiosité de découvrir de nouvelles décorations ;
- « Passé ta limite, il pleut du feu. » : quelqu'un qui découvre le store ne sait pas ce qu'est « ta
  limite ». Chaque capture doit se comprendre sans rien connaître de l'appli ;
- « Pas grave : un focus, et on rebâtit. » : il veut de la tension, le défi de garder sa cité en vie ;
- « Tu scrolles encore ? Il pleut du feu. » : plat, aucun enjeu pour l'utilisateur.

Sur la forme : une légende par capture, deux lignes courtes, une phrase par ligne quand il y en a deux. Le
style visuel ne change pas (police Jost légère, voile crème ou nuit, or) : n'en propose pas d'autre.

## Ce que tu regardes

Ouvre ces images (ce sont des planches, tu peux les lire directement) :

- les huit captures en ligne sur le Play Store : `art/store/final/verif/fr/planche-25.png`, et en grand
  `art/store/final/fr/phone-01-build.png` à `phone-08-lock-widget.png`, bannière
  `art/store/final/fr/feature-graphic-1024x500.png` ;
- la dernière série de légendes posée sur les captures : `art/store/propositions-v2/verif/chantier-v2.jpg`,
  et trois fins possibles : `enjeu-duel.jpg`, `enjeu-perte.jpg`, `enjeu-tenir.jpg` (même dossier) ;
- trois mises en page essayées : `a-planche.jpg` (la tour grandit d'une capture à l'autre, compteur
  d'étage), `b-planche.jpg` (l'appli dans un téléphone, une heure de la journée par capture),
  `c-planche.jpg` (de nuit, panoramique, légende en bas), même dossier.

Les images dont on dispose déjà :

- la même cité à dix stades, même caméra, du 3e au 22e étage : `site/public/img/floor-03-828.webp` à
  `floor-22-828.webp` ;
- la cité embellie de l'étage 100, coupoles dorées : `site/public/img/tier-100-880.webp` ;
- la cité de nuit, calme : `site/public/img/night-1080.webp` ; la pluie de feu sur une grande cité :
  `site/public/img/scroll-1080.webp` ; le haut de la tour en chantier : `site/public/img/focus-1080.webp` ;
- les écrans de l'appli : `art/store/final/src/fr/` (blocage en cours, carte du matin après les frappes,
  pose d'une maison, paliers, écran verrouillé, widget) et `art/store/final/src/` (présage, frappe).

On peut aussi produire de nouvelles images : des rendus du jeu (n'importe quelle taille de cité, jour ou
nuit, chaque calamité, chaque phase de son approche) et des captures de l'appli (la jauge de Menace de 0 à
100 en haut de l'écran, la feuille du présage avec le bouton « Bloquer 1 h », le choix des applis et de la
limite, le menu Bâtir). Si une capture qu'il faudrait n'existe pas, décris-la précisément.

## Ce qu'on te demande

1. **Ton diagnostic.** Ce que la fiche vend aujourd'hui, ce qu'elle devrait vendre, et l'écart. Ce qui
   marche et ce qui freine dans les captures en ligne et dans la dernière série, vu par quelqu'un qui
   découvre l'appli en trois secondes.
2. **Le positionnement sous le nouvel angle.** La promesse en une phrase. L'ennemi, l'arme, la récompense,
   l'enjeu. Les mots à employer et ceux à bannir. Ton avis sur le mot « focus » : le garder, le remplacer,
   et par quoi.
3. **La narration du carrousel.** L'histoire que racontent les huit captures, dans l'ordre, et le rôle de
   chacune (accrocher, expliquer le détour, donner envie, poser l'enjeu, rassurer...). Les trois premières
   doivent suffire à comprendre et à donner envie. La narration doit faire deux choses à la fois : donner
   envie de jouer, et faire sentir à la personne qu'on a compris son problème (elle scrolle plus qu'elle ne
   voudrait, elle a déjà essayé de réduire, elle en a assez qu'on lui fasse la morale).
4. **Trois routes complètes, vraiment différentes** (pas trois tournures de la même idée) : pour chacune,
   les huit captures avec ce que montre l'image et la légende, plus la phrase de la bannière.
5. **Ton choix**, et les trois premières choses que tu ferais.

## Les règles d'écriture (rappel)

Celles de `prompt-copywriting-fr.md` valent toutes. Les plus importantes : français naturel, ton d'ami,
tutoiement ; chaque légende se comprend seule par quelqu'un qui ne connaît pas l'appli ; pas de pronom sans
son nom ; aucune morale ; tout est vrai d'après les faits ; pas de « gratuit », « le seul », « le
premier », « n° 1 » ; environ vingt signes par ligne, deux lignes au plus ; bannière de huit mots au plus,
une phrase par ligne.

## Ce que tu rends

Un rapport en français, dans ton message final, dans cet ordre :

1. **Diagnostic** : dix lignes au plus.
2. **Positionnement** : la promesse, l'ennemi, l'arme, la récompense, l'enjeu, une ligne chacun ; les mots à
   employer et à bannir ; ton avis sur « focus » en trois lignes.
3. **La narration recommandée** : un tableau de huit lignes (numéro, rôle dans l'histoire, ce que montre
   l'image en précisant « existe » ou « à produire », légende avec « / » pour la coupure de ligne), puis la
   bannière.
4. **Deux autres routes**, en plus court : leur idée en une ligne, les huit légendes avec l'image en
   quelques mots, la bannière.
5. **Ton choix** en trois lignes, et tes trois priorités.

Reste concret et court : pas de théorie générale du marketing, seulement ce qui s'applique à cette fiche.
