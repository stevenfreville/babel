# Visuels du store, version finale (direction A « Plein cadre »)

À envoyer tels quels dans la Play Console, dans cet ordre. Légendes mot pour mot de
`docs/marketing/play-store-listing.md` (section 4). Tout est en 24 bits sans transparence, aux tailles exactes.

| Fichier | Légende | Source |
|---|---|---|
| `icon-512x512.png` | | `app/assets/icon.png` (1024) réduit à 512, PNG 32 bits, 115 Ko. Passe les règles de Play, dessin inchangé. |
| `feature-graphic-1024x500.png` | The city builder you play by putting your phone down. | Rendu Godot large d'une cité simulée (`wide-p030`), accroche B. Centre calme pour le bouton lecture. |
| `phone-01-build.png` | Put your phone down. Build. | Rendu Godot, cité simulée `lea-proche-j030`, le matin. |
| `phone-02-focus.png` | Focus builds. Your apps wait. | Émulateur : focus en cours sur l'étage 11, « 3 apps blocked ». |
| `phone-03-calamity-coming.png` | A calamity is coming. | Rendu Godot `--kphases`, même cité que la 1, phase présage. |
| `phone-04-strike.png` | Past your limit, it strikes. | Rendu Godot `--kstrikes`, pluie de feu de nuit, même cité. |
| `phone-05-repair.png` | Repair with focus. Go again. | Émulateur : carte du matin après trois frappes, bouton « Rebuild ». |
| `phone-06-place.png` | Pick what goes where. | Émulateur, de nuit : une maison posée sur une case libre. |
| `phone-07-tiers.png` | From village to empire. | Émulateur : le chemin des paliers, de Village à Empire. |
| `phone-08-lock-widget.png` | Check it without opening it. | Émulateur : l'écran verrouillé avec la cité en fond, et le widget 4 × 2 découpé dans l'écran d'accueil. |

Les écrans viennent de l'émulateur (AVD Medium_Phone_API_36.1), appli en anglais, cité de démonstration
montée avec les outils de test. Ni ta cité ni le Pixel. Aucun écran n'est retouché : chaque capture
1080 × 2400 est vue par une fenêtre de 1920 lignes, le voile de la légende couvre le haut (la barre d'état
et les chiffres du haut).

Deux choix à connaître :

- **La 3 est un rendu, pas l'écran du présage.** Dans l'appli, la feuille crème du présage pâlit la masse
  sombre et la légende répète son titre. Le rendu montre mieux le moment. L'écran réel (Menace 100,
  « Block 1 hr ») est dans `art/i18n/en/social/omen.png`.
- **La 8 assemble deux vraies captures** côte à côte sur un fond crème : l'écran verrouillé sans sa barre
  d'état (le nom de l'opérateur) et le widget seul (sans les icônes des autres applis autour).

Refaire : `python art/store/final/gen.py` (les sources sont dans `src/`, les gabarits dans `html/`,
les vignettes à 25 % dans `verif/`).
