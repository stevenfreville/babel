# La fiche du Play Store (lot 7)

Ce qu'on colle dans la Play Console. Trois versions du texte à choisir, puis les déclarations, qui ne changent pas.
Limites de Google : titre 30 caractères, description courte 80, description longue 4 000.

Titre : **Calamity : ta cité, ton temps** (29 caractères).

## Mise à jour du 14 décembre 2026 : à publier (pas encore dans la Play Console)

Les deux phrases de l'écran d'ouverture de l'appli, celles de Steven, deviennent la description courte.

Description courte (69 caractères)
```
Bloque tes applis pour bâtir ta cité. Le scroll provoque la calamité.
```

Description longue (2 778 caractères) : retirer la deuxième ligne, « Le focus bâtit ta cité. Le scroll la
détruit. ». La première ligne reste, le reste ne bouge pas. Google demande de ne pas répéter la courte dans la
longue, donc les deux phrases n'y sont pas reprises.

Le mot « focus » dans le reste de la longue attend la mise à jour de l'appli : la 1.0.0 en ligne dit encore
« focus ». Même chose côté anglais, voir `docs/marketing/play-store-listing.md`. Les images (bannière, légendes)
se refont avec les captures v2 (`docs/marketing/captures-v2.md`).

### La longue pour la 1.1.0 : proposée le 14 décembre, à valider par Steven, pas dans la Play Console

La 1.1.0 (envoyée pour examen le 14 décembre) dit « blocage » partout et n'a plus de durée à choisir. La longue
en ligne est donc fausse sur trois points : le mot « focus », « un focus de 25 min, 1 h ou 2 h », et la phrase qui
dévoile les embellissements jusqu'à l'étage 100 (contre la règle « teaser, pas spoiler » et contre le guide
d'écriture, qui ne veut pas de liste d'objets). Chaque fait relu dans `app/src/rules/defs.ts` et `app/src/i18n`.
Tout le reste est le texte en ligne, mot pour mot. 2957 caractères.

```
Calamity est un jeu de cité qui se joue en posant ton téléphone.

Choisis les applis qui te prennent trop de temps et ta limite du jour. Trois règles font le reste.

Le temps donne
Tes ateliers produisent du bois, de la brique et du marbre toute la journée, même appli fermée. Rien à récolter : ils gardent leur stock, et s'arrêtent quand il est plein.

Le blocage bâtit
Choisis quoi bâtir, puis touche « Bloquer mes applis ». C'est le chantier qui fixe la durée : 25 minutes pour une maison, une heure et demie pour une villa. Jusqu'à la fin, Calamity bloque les applis que tu as choisies et ton chantier avance : une maison, une villa, le prochain étage de ta tour. Si tu ouvres une appli bloquée, Calamity revient devant. Tu peux arrêter quand tu veux, les minutes déjà faites comptent.

Le scroll détruit
Le reste du temps, tes applis s'ouvrent normalement et comptent dans ta limite du jour. La Menace, de 0 à 100, montre où tu en es. À 75, un signe discret : une calamité se met en marche vers ta cité. Dix minutes au-delà de ta limite, elle frappe : pluie de feu, tempête de sable, séisme ou crue. Elle recommence toutes les 30 minutes, plus fort, et dès la troisième frappe la foudre emporte le dernier étage de ta tour. Touche « Bloquer 1 h » et elle fait demi-tour.

Pas de leçon de morale, et une mauvaise soirée n'est pas la fin : réparer ne coûte aucun matériau, seulement du temps de blocage, tes quatre premiers bâtiments ne tombent jamais, et la Menace repart de zéro à minuit. Si tu changes ta limite ou tes applis, ça compte à partir du lendemain.

La plupart des jours, tu ouvres Calamity une minute : tu choisis quoi bâtir et où, tu bloques tes applis, tu poses ton téléphone. Ton village devient un bourg, une ville, puis un empire, et la tour n'a pas de sommet. Plus elle monte, plus le rempart recule et plus la cité s'embellit. La suite, tu la découvres étage après étage. Un widget montre ta cité et sa Menace, et tu peux aussi mettre ta cité sur ton écran verrouillé.

Tes données
Pas de compte. Pas de publicité. Ta cité, les applis suivies et ton temps d'écran restent sur ton téléphone. Des statistiques anonymes (ce que tu fais dans le jeu, le modèle du téléphone, un identifiant tiré au hasard, les plantages) nous aident à améliorer le jeu. Coupe-les dans Réglages > Confidentialité et plus rien ne part de ton téléphone. Calamity n'utilise pas le service d'accessibilité.

Les autorisations, et pourquoi
Accès aux données d'utilisation : pour compter le temps passé sur tes applis et voir quand l'une s'ouvre pendant un blocage.
Affichage par-dessus les autres applis : pour te ramener à ta cité quand une appli bloquée s'ouvre.
Notifications : le compte à rebours du blocage, les chantiers finis et les calamités qui approchent. Tu peux couper ces deux dernières.
Fond d'écran : seulement si tu choisis de mettre ta cité sur l'écran verrouillé.

Pour Android uniquement, pour l'instant. Écris-nous : support@calamityapp.com
```

À envoyer une fois l'examen de la 1.1.0 passé : avant, tout envoi relance l'examen.

## La fiche française en ligne (10 décembre 2026)

Titre et description courte de la version A ci-dessous ; description longue traduite de la fiche anglaise retenue
(`docs/marketing/play-store-listing.md`, version A), avec les mots de l'appli. 2 824 caractères.
Images : `art/store/final/fr/`. Catégorie choisie depuis : Productivité.

```
Calamity est un jeu de cité qui se joue en posant ton téléphone.
Le focus bâtit ta cité. Le scroll la détruit.

Choisis les applis qui te prennent trop de temps et ta limite du jour. Trois règles font le reste.

Le temps donne
Tes ateliers produisent du bois, de la brique et du marbre toute la journée, même appli fermée. Rien à récolter.

Le focus bâtit
Lance un focus de 25 min, 1 h ou 2 h. Jusqu'à la fin, Calamity bloque les applis que tu as choisies et ton chantier avance : une maison, une villa, le prochain étage de ta tour. Si tu ouvres une appli bloquée, Calamity revient devant. Tu peux arrêter quand tu veux, les minutes déjà faites comptent.

Le scroll détruit
Hors focus, tes applis s'ouvrent normalement et comptent dans ta limite du jour. La Menace, de 0 à 100, montre où tu en es. À 75, un signe discret : une calamité se met en marche vers ta cité. Dix minutes au-delà de ta limite, elle frappe : pluie de feu, tempête de sable, séisme ou crue. Elle recommence toutes les 30 minutes, plus fort, et dès la troisième frappe la foudre emporte le dernier étage de ta tour. Touche « Bloquer 1 h » et elle fait demi-tour.

Pas de leçon de morale, et une mauvaise soirée n'est pas la fin : réparer coûte du focus, pas des matériaux, tes quatre premiers bâtiments ne tombent jamais, et la Menace repart de zéro à minuit. Si tu changes ta limite ou tes applis, ça compte à partir du lendemain.

La plupart des jours, tu ouvres Calamity une minute : tu choisis quoi bâtir et où, tu lances un focus, tu poses ton téléphone. Ton village devient un bourg, une ville, puis un empire, et la tour n'a pas de sommet. Plus elle monte, plus la cité s'embellit : des bordures de pierre, des rues pavées, une fontaine, des coupoles dorées à l'étage 100. Un widget montre ta cité et sa Menace, et tu peux aussi mettre ta cité sur ton écran verrouillé.

Tes données
Pas de compte. Pas de publicité. Ta cité, les applis suivies et ton temps d'écran restent sur ton téléphone. Des statistiques anonymes (ce que tu fais dans le jeu, le modèle du téléphone, un identifiant tiré au hasard, les plantages) nous aident à améliorer le jeu. Coupe-les dans Réglages > Confidentialité et plus rien ne part de ton téléphone. Calamity n'utilise pas le service d'accessibilité.

Les autorisations, et pourquoi
Accès aux données d'utilisation : pour compter le temps passé sur tes applis et voir quand l'une s'ouvre pendant un focus.
Affichage par-dessus les autres applis : pour te ramener à ta cité quand une appli bloquée s'ouvre.
Notifications : le compte à rebours du focus, les chantiers finis et les calamités qui approchent. Tu peux couper ces deux dernières.
Fond d'écran : seulement si tu choisis de mettre ta cité sur l'écran verrouillé.

Pour Android uniquement, pour l'instant. Écris-nous : support@calamityapp.com
```

## Le texte : trois versions

### A. Le jeu d'abord

Courte : *Ta cité monte quand tu lâches ton téléphone. Le scroll la détruit.*

> Calamity est un jeu de cité qui se joue en posant ton téléphone.
>
> Le temps donne : ta cité produit des matériaux, même appli fermée.
> Le focus bâtit : lance un chantier, tes applis choisies se bloquent, et un étage de ta tour monte pendant ce temps.
> Le scroll détruit : passe ta limite du jour sur ces applis, et une calamité marche vers ta cité.
>
> Tu choisis les applis qui te prennent trop de temps et ta limite. Calamity compte le reste. Plus tu tiens, plus ta tour grandit. Si tu craques, tu répares, et tu repars.
>
> Ta cité reste sur ton téléphone : pas de compte, pas de publicité.

### B. Le problème d'abord

Courte : *Trop de temps sur ton téléphone ? Bâtis une cité à la place.*

> Tu ouvres une appli pour une minute et tu en sors une heure plus tard. Calamity transforme ce temps-là en jeu.
>
> Choisis les applis qui te prennent trop de temps et ta limite du jour. Tant que tu restes en dessous, ta cité prospère. Lance un focus : ces applis se bloquent, et un chantier avance pendant que tu fais autre chose. Dépasse ta limite : une calamité approche et frappe ta cité.
>
> Pas de leçon de morale, pas de graphique qui culpabilise. Juste une cité qui monte quand tu poses ton téléphone, et que tu as envie de protéger.
>
> Sans compte et sans publicité. Ton temps d'écran ne quitte pas ton téléphone.

### C. Court, comme l'appli

Courte : *Moins d'écran, une plus haute tour.*

> Une cité dans le désert. Une tour à bâtir, étage par étage.
>
> Le temps donne. Le focus bâtit. Le scroll détruit.
>
> Choisis tes applis et ta limite. Pose ton téléphone pour bâtir. Scrolle trop, et une calamité frappe.
>
> Sans compte. Sans publicité.

**Mon choix : A.** Le jeu passe devant, c'est ce qui distingue Calamity des applis de temps d'écran qui sermonnent ; les trois règles sont celles de l'appli (« Comment ça marche »), donc la fiche promet exactement ce qu'on trouve en ouvrant. B parle mieux à quelqu'un qui cherche « temps d'écran » mais ressemble à toutes les autres. C est joli mais n'explique pas assez pour quelqu'un qui ne connaît rien.

Pas un mot sur Calamity+ tant que le paiement n'est pas branché.

## Catégorie et public

- Catégorie : Productivité (choix de Steven, 9 décembre 2026).
- Public : 13 ans et plus. Pas destiné aux enfants (la politique le dit).
- Classification IARC (envoyée le 10 décembre 2026) : violence implicite, éléments effrayants rares, pas d'achat. PEGI 7, ESRB 10+, USK 6, Indonésie 15+.

## Les déclarations

- **Politique de confidentialité** : https://calamityapp.com/confidentialite (source : `site/public/confidentialite.html`).
- **Site web** : https://calamityapp.com
- **Contact** : support@calamityapp.com (redirigé vers la boîte Gmail d'Unfried), éditeur « Unfried » (choix de Steven).
- **Accès aux données d'utilisation** (`PACKAGE_USAGE_STATS`) : cœur de l'appli, compter le temps sur les applis choisies et savoir quand l'une s'ouvre pendant un focus. Montrer l'écran qui l'explique avant d'envoyer vers les réglages d'Android.
- **Service au premier plan, usage spécial** (`FOREGROUND_SERVICE_SPECIAL_USE`) : le blocage du focus lancé par l'utilisateur, jusqu'à la fin qu'il a choisie. Google demande une vidéo : lancer un focus, ouvrir une appli bloquée, l'écran de Calamity revient.
- **Affichage par-dessus les autres applis** (`SYSTEM_ALERT_WINDOW`) : ramener l'écran de blocage pendant un focus.
- **Fond d'écran** (`SET_WALLPAPER`) : seulement si l'utilisateur l'allume dans Réglages.
- Pas d'accessibilité : Calamity n'en demande pas (l'ancienne ligne du plan qui en parlait ne vaut plus).

### Sécurité des données (formulaire)

| Donnée | Collectée | Partagée | Pourquoi | Facultatif |
| --- | --- | --- | --- | --- |
| Interactions dans l'appli | oui | non | statistiques | oui (Confidentialité) |
| Journaux de plantage, diagnostics | oui | non | stabilité | oui (Confidentialité) |
| Identifiants de l'appareil (identifiant tiré au hasard) | oui | non | statistiques | oui |
| Messages de l'utilisateur (« Ton avis ») | oui | non | retours | oui, envoyé à la main |
| Temps d'écran, applis installées | **non**, restent sur le téléphone | | | |

Chiffrées en transit : oui. Suppression : pas de compte, donc rien à demander ; couper les statistiques arrête tout envoi.

## Les captures

En ligne le 10 décembre 2026, dans cet ordre (`art/store/final/fr/`, refaites par `python art/store/final/gen.py fr`),
cité de démonstration sur l'émulateur et rendus Godot, jamais la cité de Steven :

1. « Pose ton téléphone. Bâtis. »
2. « Le focus bâtit ta cité. »
3. « Une calamité approche. »
4. « Passé ta limite, elle frappe. »
5. « Tu répares, et tu repars. »
6. « Choisis quoi bâtir, et où. »
7. « Du village à l'empire. »
8. « Ta cité, sans ouvrir l'appli. »

Bannière : « Le jeu de cité qui se joue en posant ton téléphone. »

La version envoyée : 1.0.0 (code 1), compilée depuis le commit efcc170, `release/1.0.0/calamity-1.0.0-d.aab`.
