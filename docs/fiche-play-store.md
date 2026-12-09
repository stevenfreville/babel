# La fiche du Play Store (lot 7)

Ce qu'on colle dans la Play Console. Trois versions du texte à choisir, puis les déclarations, qui ne changent pas.
Limites de Google : titre 30 caractères, description courte 80, description longue 4 000.

Titre : **Calamity : ta cité, ton temps** (29 caractères).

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

- Catégorie : Jeux, Simulation (le jeu est le produit ; « Productivité » cacherait le jeu). À revoir si les recherches « temps d'écran » comptent plus.
- Public : 13 ans et plus. Pas destiné aux enfants (la politique le dit).
- Classification : questionnaire IARC, pas de violence réaliste, pas d'achat pour l'instant.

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

Huit au plus, 1080 × 1920 minimum. Prises sur le téléphone de test, cité de démonstration (pas celle de Steven) :

1. La cité au matin, la tour à plusieurs étages : « Ta cité monte quand tu lâches ton téléphone. »
2. Un focus en cours : « Le focus bâtit. »
3. Le présage et la Menace qui monte : « Le scroll détruit. »
4. Une calamité qui frappe : « Trop de scroll, et elle arrive. »
5. Bâtir : « Améliore ta cité. »
6. L'écran verrouillé et le widget : « Ta cité, même téléphone fermé. »
