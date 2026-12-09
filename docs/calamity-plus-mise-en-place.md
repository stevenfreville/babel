# Calamity+ : la mise en place (lot 7)

Le code est prêt (`app/src/plus.ts`, `app/src/ui/PlusSheet.tsx`). Il manque ce qui se fait à la main dans la Play Console et
dans RevenueCat, sur le compte d'Unfried. Rien ne presse : l'offre dort tant que les joyaux n'existent pas, seule la partie 1
(créer l'appli, envoyer le .aab) sert tout de suite, pour le test fermé. Les noms ci-dessous sont ceux que le code attend : à recopier tels quels.

## 1. Play Console : créer l'appli

1. Toutes les applis, « Créer une appli » : nom **Calamity**, langue Français, **Jeu**, **Gratuit**. Accepter les déclarations.
2. Tester, Test interne, « Créer une version ». Accepter la signature par Google Play (Play App Signing), puis envoyer :
   `C:\dev\calamity\android\app\build\outputs\bundle\release\app-release.aab`
3. Ajouter ton compte Google dans la liste des testeurs internes et ouvrir le lien d'inscription sur ton téléphone.

Il faut cette première version envoyée : Google ne laisse créer les achats qu'après.

## 2. Play Console : les trois offres

Monétiser, Produits.

**Abonnement** `calamity_plus` (nom affiché : Calamity+), avec deux forfaits de base :

| Forfait | Identifiant | Durée | Prix (France) | Offre |
| --- | --- | --- | --- | --- |
| Annuel | `annuel` | 1 an, renouvellement automatique | 29,99 € | `essai-7-jours` : nouveaux clients, 7 jours gratuits |
| Mensuel | `mensuel` | 1 mois, renouvellement automatique | 4,99 € | aucune |

Laisser Google convertir les prix des autres pays. Activer les deux forfaits et l'offre.

**Produit intégré** `calamity_plus_a_vie` (nom : Calamity+ à vie), 69,99 €, actif.

**Testeurs de licence** (Paramètres, Test de licence) : ajouter ton compte Google. Tes achats de test ne sont pas débités et
l'essai dure quelques minutes au lieu de 7 jours.

## 3. RevenueCat

1. Nouveau projet **Calamity**.
2. Ajouter une appli Play Store : paquet `app.calamity`. Pour les identifiants Google, le compte de service d'Unfried suffit :
   dans la Play Console, Utilisateurs et autorisations, lui donner accès à Calamity (voir les données financières, gérer les
   commandes et les abonnements). RevenueCat met parfois jusqu'à 36 h à valider ces identifiants.
3. Produits : importer `calamity_plus:annuel`, `calamity_plus:mensuel` et `calamity_plus_a_vie`.
4. Droit (entitlement) **`plus`**, rattaché aux trois produits.
5. Offering **`default`**, marquée « current », avec trois paquets : Annual (`calamity_plus:annuel`), Monthly
   (`calamity_plus:mensuel`), Lifetime (`calamity_plus_a_vie`).
6. Copier la clé publique Android (elle commence par `goog_`) dans `app/.env` :
   `EXPO_PUBLIC_REVENUECAT_ANDROID_KEY=goog_...`

## 4. Ensuite (moi)

- Monter `versionCode` à 2, refaire `node scripts/phone.mjs release` et l'envoyer en test interne.
- Une fois l'atelier à joyaux et la personnalisation faits : réveiller l'offre et l'essayer sur ton téléphone avec le compte
  testeur (l'essai, l'achat direct, l'achat à vie, « Restaurer mes achats », la résiliation depuis Réglages).
- Reste à faire : la notification 2 jours avant la fin de l'essai (le modèle économique la promet).

## Ce que fait le code

- Rien du jeu n'est bloqué (Steven, 9 décembre) : la Ville et l'Empire sont gratuits. Calamity+ ouvrira l'atelier à joyaux, et
  les joyaux paieront le style de la cité (tour, bâtiments, jardins, routes, remparts). Pas encore construit.
- En attendant, l'offre dort : `PLUS_FOR_SALE` est faux dans `app/src/plus.ts`. Pas de moment de vente, pas de ligne
  Calamity+ dans Réglages (sauf pour un abonné, avec « Résilier mon abonnement »).
- Une fois réveillée, l'écran s'ouvre de lui-même une fois à la première maison bâtie (l'annuel ou à vie, sans essai), une
  fois au seuil de la Ville (bilan, essai de 7 jours sur l'annuel, mensuel et à vie à côté), jamais dans la demi-heure d'une
  calamité, jamais pendant un focus, un seul par visite. Puis depuis Réglages.
- Panneau de test, onglet Appli : forcer Calamity+ ouvert ou fermé, revoir les moments de vente.

## Avant d’ouvrir l’offre : la permission d’achat

La 1.0 sort sans la permission `com.android.vending.BILLING` (choix de Steven, 9 décembre 2026) : elle est bloquée par `android.blockedPermissions` dans `app/app.json`. Le jour où Calamity+ ouvre, retirer cette ligne, sinon RevenueCat ne peut rien vendre.
