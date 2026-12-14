# Refaire les visuels (site, store, partage)

Tout ce qui montre la cité hors de l'appli sort d'ici : les images du site, les captures et la bannière du store,
les images de partage. Quand les modèles ou les règles changent, on relance les commandes, les cadrages restent.

Le dossier de travail est hors du dépôt (`RENDUS_DIR`, par défaut le scratchpad de la session) : une **copie** de
`game/`, les cités, les vues. On ne touche jamais à `game/`.

## 1. La copie du jeu

```
robocopy game <RENDUS_DIR>\g\game /MIR
python tools/rendus/patch_kvues.py <RENDUS_DIR>/g/game
```

`patch_kvues.py` ajoute l'option `--kvues=<json>` (caméra libre, heure, menace, frappe) à la copie. Il refuse
d'écrire ailleurs que dans une copie.

## 2. Les cités

Des cités jouées par le robot sur les vraies règles, pas dessinées à la main :

```
cd app
CITES_DAYS=3,10,30,120 CITES_SAVES=1 WRITE_CITIES=<RENDUS_DIR>/cites npx vitest run src/city/__tests__/cites.test.ts
python ../tools/rendus/cites.py
```

`cites.py` en tire cinq cités nommées : `debut` (3 étages), `rise` (8 étages), `jour` et `nuit` (30 jours),
`haut` (120 jours, on n'en montre que le sommet). Les `.save.json` servent à l'émulateur.

## 3. Les rendus

```
python tools/rendus/site.py     # les 6 images du site + le fond de partage, rangés dans site/src/img
python site/build.py --og       # le site en local et les images de partage
python tools/rendus/store.py    # les 3 rendus des captures + la bannière, rangés dans art/store/v2/src
```

Tout est rendu en 2x puis réduit. `site.py` affiche la position du sommet de la tour (`proj`) : si elle change,
reporter `--tx` / `--ty` dans `site/src/css/home.css`.

## 4. Les écrans de l'appli (émulateur)

L'AVD `Calamity_test` avec le development build, lancé sans fenêtre et avec **4 Go** (`-memory 4096`, sinon il
s'étouffe). Metro doit tourner (port 8081). Toujours `adb -s emulator-5554` : le Pixel peut être branché.

```
python tools/rendus/ecrans.py fr     # lancer, tour, blocage, presage, matin
python tools/rendus/ecrans.py en
```

- La cité : `EMU_OUT/kingdom.json` (un `.save.json` de l'étape 2), remise à l'heure à chaque lancement. Le pack de
  la cité : `app/godot-export/dev-main.pck`, à pousser dans `files/` quand le jeu a changé (`emu.put`).
- Autorisations de l'appli à donner une fois : accès à l'usage, superposition, notifications.
- `matin` prend une rafale : garder la vue où les flammes sont là et les boutons aussi, la copier en `<langue>-matin.png`.
- Écran verrouillé : option « Écran verrouillé » de l'appli, puis veille et réveil (`input keyevent 223` puis `224`),
  petite horloge (`settings put secure lockscreen_use_double_line_clock 0`). La date suit la langue du téléphone.
- Widget : Outils de test > Appli > 2×2, l'image est dans `cache/widget-preview.png`.
- Les touches sont à l'aveugle (positions d'un écran 1080 x 2400). Si une ligne s'ajoute dans les Réglages, regarder
  les vignettes `.jpg` et corriger `ecrans.py`.

## 5. Le montage du store et la page de relecture

```
python art/store/v2/gen.py sources   # 8 captures + bannière, fr/ et en/
python art/store/v2/page.py          # revue/index.html, à publier en page privée
```

Rien de tout ça ne met en ligne : le site attend `firebase deploy`, la fiche attend la Play Console, et les deux
attendent l'accord de Steven.
