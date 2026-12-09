# Calamity, film de 30 s (script C « Étage par étage »)

## Les fichiers

| Fichier | Format | Durée | Pour |
| --- | --- | --- | --- |
| `calamity-30s-16x9.mp4` | 1920x1080, 30 i/s | 30 s | Play Store (vidéo de la fiche) et YouTube, avant la sortie |
| `calamity-30s-9x16.mp4` | 1080x1920, 30 i/s | 30 s | Réseaux (Shorts, Reels, TikTok), avant la sortie |
| `calamity-30s-16x9-badge.mp4` | 1920x1080 | 30 s | Le jour de la sortie : badge officiel « Get it on Google Play » à la place de « Coming soon to Google Play » |
| `calamity-30s-9x16-badge.mp4` | 1080x1920 | 30 s | Pareil, en vertical |

**État au 9 décembre 2026, 22 h** : seuls les deux fichiers 16:9 sont rendus. Les rendus 9:16 ont été coupés deux fois, la machine manquant de mémoire. Les 16:9 datent d'avant la dernière retouche du début (un léger trait vertical à gauche pendant la première seconde, corrigé dans le projet). Pour tout refaire :

```
python art/video/film/build.py wide
python art/video/film/build.py tall --low-memory
```

Texte à l'écran, sans voix : « This tower grows while your phone is down. », « Start a focus. Your apps wait. », le compteur 0 · 4 · 14 · 29 · 45 floors et « From village to empire. », « Scroll past your limit », « and a calamity comes your way. », « Repair with focus. Go again. », puis la fin (icône, CALAMITY, « The city builder you play by putting your phone down. », Google Play, calamityapp.com).

## La musique

Ces fichiers sont montés sur la piste PROVISOIRE « Desert City » (Kevin MacLeod, incompetech.com, CC BY 4.0), qui sert de calage. « Sanctum » (Scott Buckley, CC BY 4.0) n'était pas encore dans `art/video/music/`.

Pour passer à « Sanctum » : poser le fichier en `art/video/music/sanctum.mp3`, puis `python art/video/film/build.py` (la ligne `MUSIC` de `build.py` pointe déjà dessus ; `MUSIC_START` choisit où le film commence dans la piste). Le montage tombe aujourd'hui sur des coupes fixes (3,2 / 8 / 14,5 / 17,6 / 21 / 25 s) : avec la vraie piste, caler ces coupes sur ses temps forts avant le rendu définitif. Crédit pour la description YouTube : `art/video/scripts.md`, section « Le film final ».

## Ce qu'il y a dedans

- Les vrais écrans de l'appli en anglais (focus lancé, minuteur, « 3 apps blocked », Menace 75 puis 100, présage « Block 1 hr », matin après la pluie de feu, REBUILD) : enregistrés sur l'émulateur (AVD Medium_Phone_API_36.1), cité de démonstration montée avec les outils de test, jamais la cité de Steven. Les enregistrements bruts (compressés) sont dans `art/video/footage/`. Le cercle blanc sur START FOCUS et REBUILD est ajouté au montage (l'émulateur ne montre pas les touchers).
- Les plans animés de la cité (la tour de 45 étages, la montée de 0 à 45, la calamité qui marche, la pluie de feu de nuit, la foudre qui fait tomber le dernier étage) : Godot en Movie Maker, dans une copie de `game/` hors du dépôt, sur la cité simulée `thomas-proche` (jours 1, 7, 30, 90, 365).

## Refaire

- `art/video/film/prep.py` : coupe les plans dans les deux projets (sources dans le scratchpad de la session, chemins en tête du script).
- `art/video/film/build.py` : écrit `film/wide/index.html` et `film/tall/index.html` depuis `film/src/index.template.html`, pose la musique et rend les quatre fichiers ici. Modifier le gabarit, pas les `index.html`.

## À la sortie

1. Remplacer les versions « Coming soon » par les versions `-badge` (ou rendre de nouveau : `build.py` les fait toutes les deux).
2. Mettre « Sanctum » (voir plus haut) et coller son crédit dans la description YouTube.
3. Vérifier que les chiffres de l'appli à l'écran (45 étages, Menace, minuteur) collent toujours à la version publiée.
