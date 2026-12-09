# Le site de Calamity

L'accueil et la politique de confidentialité (lot 7 de `docs/pret-a-sortir.md`), servis par Firebase Hosting sur https://calamityapp.com (domaine chez OVH)
sur le projet `calamity-cite` (celui de Crashlytics). Le lien de la politique va dans la fiche du Play Store.

- `public/index.html` : l'accueil, la nuit et la tour dorée de l'écran de chargement.
- `public/confidentialite.html` : la politique, tenue d'après ce que l'appli envoie vraiment
  (`app/src/stats.ts`). À changer avec elle. `/privacy` y renvoie.
- Polices : Jost, servie par le site lui-même (aucun appel à Google Fonts).

Mettre en ligne : `firebase deploy --only hosting` depuis ce dossier.
