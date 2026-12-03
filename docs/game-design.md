# Calamités : document de conception

Version 0.3, 3 décembre 2026. C'est un brouillon de travail : tout est discutable, et les chiffres sont des valeurs de départ qu'on équilibrera en jouant.

**Déjà validé**

- La tour de Babel, avec l'étage max comme score
- Des parties sur plusieurs jours, puis la dispersion et l'Héritage
- Fin de partie : la tour s'effondre quand sa solidité tombe à zéro, ou le joueur disperse son peuple quand il veut
- Les reliques : un choix tous les 5 étages, plus du butin sur les calamités repoussées
- Un présage 1 h avant chaque calamité
- Vue isométrique, pour voir la tour monter
- Pas de confusion des langues ni de jauge de Discorde
- Base de la tour fixe (l'élargissement est mis de côté, section 20)
- Les civilisations jouables viendront plus tard (section 19)

## 1. Le pitch

Tu diriges un peuple installé dans la plaine de Shinéar, et ce peuple n'a qu'un rêve : bâtir une tour qui touche le ciel. Ta cité existe pour nourrir le chantier. Mais chaque étage attire un peu plus le malheur : épidémies, séismes, pluies de feu, orages. Et plus la tour monte, plus elle est fragile, jusqu'au jour où elle s'effondre.

Une partie dure plusieurs jours. Quand la tour tombe, ton peuple se disperse sur la terre. Tu recommences ailleurs, avec ce que tu as appris.

## 2. Les piliers

Quatre idées qui guident toutes les décisions :

1. **L'ambition a un prix.** Chaque étage rend la suite plus dangereuse. Le joueur choisit son rythme : pousser la tour ou consolider la cité.
2. **Chaque partie est unique.** La carte est générée et les reliques sont aléatoires. Deux parties ne se jouent jamais pareil.
3. **On joue en passant.** Quelques minutes, plusieurs fois par jour, suffisent. Une absence ne doit pas tout ruiner.
4. **La chute fait partie du jeu.** Perdre n'est pas un échec, c'est la dispersion, et on revient plus fort.

## 3. Les boucles de jeu

| Échelle | Ce que fait le joueur |
|---|---|
| Session (2 à 5 min) | Construire, réaffecter les habitants, lancer l'étage suivant, réagir aux présages, choisir une relique |
| Journée (3 à 6 sessions) | Monter quelques étages, encaisser 2 à 5 calamités, agrandir la cité |
| Partie (1 à 10 jours) | Pousser la tour le plus haut possible avant qu'elle s'effondre |
| Méta (des semaines) | Dépenser l'Héritage, débloquer des reliques et des améliorations, battre son record |

La première partie dure environ une journée, pour découvrir vite la dispersion. Ensuite, 3 à 10 jours selon le niveau du joueur.

## 4. Le temps

- Le jeu tourne en temps réel, même appli fermée. À la réouverture, on simule le temps écoulé.
- Ordres de grandeur : une maison se construit en 1 minute. Un étage de la tour prend 10 minutes au début et plusieurs heures vers l'étage 50.
- Un mode « temps accéléré » (x10, x100) sert au développement et aux tests. Il ne sera pas dans le jeu final.

## 5. La carte

- Grille de **30x30 cases** en vue isométrique, générée au hasard à chaque partie.
- La tour occupe une base fixe de 3x3 au centre, et elle s'élève au-dessus de la cité à chaque étage.
- Au départ, seule une zone de 12x12 autour de la tour est ouverte. Le reste se débloque par parcelles de 6x6, contre de la nourriture et des briques, de plus en plus cher.
- On zoome et on se déplace au doigt. La caméra peut remonter le long de la tour.

### Terrains

| Terrain | Effet |
|---|---|
| Plaine | Terrain normal |
| Fleuve | On ne construit pas dessus. Rives fertiles : fermes +50 %. Les porteurs d'eau y puisent |
| Argile | Briqueteries +50 % |
| Gisement de bitume | Seul endroit où poser un puits de bitume. En nombre limité |
| Rocaille | Seul endroit où poser une mine de cuivre. Il faut la dégager pour construire autre chose |

Les gisements sont rares et placés au hasard, donc chaque carte pose un problème différent.

## 6. Les habitants

- Une maison loge 5 habitants.
- La population gagne 1 habitant toutes les 5 minutes tant qu'il reste de la place et que la nourriture est en excédent.
- Chaque habitant mange en continu. Si la nourriture tombe à zéro, c'est la famine : des habitants partent chaque heure.
- Les habitants sans emploi sont des **manœuvres**. Ils transportent les matériaux et accélèrent un peu les chantiers, rien de plus.
- L'affectation aux métiers est automatique, selon des priorités que le joueur règle par métier. Pas de micro-gestion habitant par habitant.

## 7. Les ressources

| Ressource | Produite par | Sert à |
|---|---|---|
| Nourriture | Fermes, pêcheries | Nourrir et faire grandir la population |
| Briques | Briqueteries | Bâtiments, étages de la tour, réparations |
| Bitume | Puits de bitume | Étages de la tour (c'est le mortier, comme dans la Genèse) |
| Cuivre | Mines | Paratonnerres, outils, bâtiments avancés |

Le stockage est limité par les greniers et les entrepôts. Ça borne ce qu'on accumule pendant une longue absence et ça donne une raison de revenir.

Autres bâtiments sans métier : maison, grenier, entrepôt.

## 8. Les métiers

Les métiers de défense ne sont pas disponibles d'office. Il faut construire leur bâtiment, puis ils progressent grâce à la **maîtrise** : plus un métier a de travailleurs et d'heures de pratique, plus il monte de niveau (1 à 5). Chaque niveau améliore son efficacité et débloque une défense.

| Métier | Bâtiment | Rôle | Exemple de déblocage |
|---|---|---|---|
| Fermier, pêcheur | Ferme, pêcherie | Nourriture | |
| Briquetier | Briqueterie | Briques | |
| Ouvrier du bitume | Puits de bitume | Bitume | |
| Mineur | Mine | Cuivre | |
| Bâtisseur | Chantier de la tour | Monte les étages | Niv. 3 : échafaudages, étages 20 % plus rapides |
| Maçon | Loge des maçons | Répare la tour et les bâtiments, les renforce contre les séismes | Niv. 3 : contreforts, la tour perd moins de solidité |
| Guérisseur | Maison des remèdes | Soigne et freine la maladie dans son rayon | Niv. 2 : quarantaine |
| Porteur d'eau | Citerne | Éteint les incendies dans son rayon | Niv. 2 : coupe-feu |
| Forgeron | Forge | Fabrique les paratonnerres | Niv. 3 : paratonnerre au sommet de la tour |
| Veilleur | Tour de guet | Allonge les présages, agit en ton absence | Niv. 2 : mobilisation automatique |

Les guérisseurs, les maçons, les porteurs d'eau et les paratonnerres ne protègent que les cases proches de leur bâtiment. L'emplacement compte autant que le nombre.

## 9. La tour

- Un étage coûte des briques et du bitume, puis il faut du temps pour le bâtir. Les bâtisseurs accélèrent le chantier.
- Valeurs de départ :
  - coût de l'étage n : 50 briques x 1,12^n et 20 bitume x 1,12^n
  - durée : 10 min x 1,08^n avec 10 bâtisseurs, soit environ 4 jours cumulés pour atteindre l'étage 50
- Le joueur peut **suspendre le chantier** à tout moment pour consolider sa cité.
- Tous les 5 étages, on atteint un **palier**, avec un choix de relique (section 13).
- La hauteur est le score : le record d'une partie est l'étage le plus haut atteint.

Ce que la hauteur change :

- La **Menace** monte : les calamités sont plus fréquentes et plus fortes.
- Chaque coup reçu abîme davantage la tour (section 12).
- Les éclairs visent le sommet.

## 10. Les calamités

Chaque calamité est annoncée par un **présage** (section 11). Elle frappe une zone de la carte, pas toute la cité. Chacune a sa cible principale.

| Calamité | Cible | Ce qu'elle fait | Ce qui protège |
|---|---|---|---|
| **Maladie** | Les habitants | Part d'une maison et se propage aux maisons voisines pendant plusieurs heures | Guérisseurs à proximité, quarantaine, maisons espacées |
| **Pluie de feu** | Les bâtiments | Des boules de feu tombent sur une zone. Le feu se propage d'un bâtiment à l'autre | Porteurs d'eau, citernes, espaces vides entre les bâtiments |
| **Séisme** | Les bâtiments et la tour | Abîme ou détruit les bâtiments du rayon. Fait perdre beaucoup de solidité à la tour | Maçons, contreforts |
| **Orage** | La tour | Les éclairs frappent les points les plus hauts, à commencer par le sommet. La tour perd de la solidité et des incendies démarrent | Paratonnerres |

**Fréquence et force.** Au début, environ une calamité toutes les 8 heures. Vers l'étage 50, une toutes les 2 heures, et bien plus forte. Les 2 premières heures de chaque partie sont calmes.

**Calamité repoussée.** Si les dégâts restent sous un seuil (par exemple moins de 5 % des habitants et moins de 5 % de solidité perdue), la calamité est repoussée et peut donner du butin (section 13).

**Idées pour plus tard :** crue du fleuve, sécheresse, nuée de sauterelles, tempête de sable, vents qui font vaciller la tour.

## 11. Les présages (la défense mixte)

- Chaque calamité est annoncée **1 heure avant** : son type, la zone visée et sa force estimée. Les tours de guet et certaines reliques allongent ce délai.
- Pendant le présage, le joueur peut :
  - **Mobiliser** : des habitants rejoignent le métier qui protège. La production baisse jusqu'au passage de la calamité.
  - **Évacuer** la zone : les habitants sont à l'abri, les bâtiments non.
  - **Renforcer** : dépenser des ressources pour un bonus de défense temporaire.
- Si le joueur ne fait rien, les défenses agissent seules.

**Protection d'absence.** Un présage que le joueur n'a pas vu ne peut pas tuer plus de 10 % des habitants ni faire perdre plus de 10 % de solidité. Surtout, il ne peut jamais faire tomber la tour : la solidité ne descend pas sous 5 %. Les veilleurs et l'Héritage automatisent les réactions au fil du temps. Dans la version appli, une notification annonce chaque présage.

## 12. La solidité de la tour

C'est la jauge qui décide de la fin de la partie.

- Elle va de 0 à 100 %.
- Elle baisse quand une calamité touche la tour : surtout les séismes et les orages, parfois la pluie de feu. Plus la tour est haute, plus chaque coup fait mal.
- Elle remonte grâce aux maçons, qui réparent en continu en consommant des briques, à l'action Renforcer et à certaines reliques.
- À 0 %, la tour s'effondre : c'est la **Dispersion** (section 14).

La tension vient de là : monter vite donne une tour haute mais fragile. Consolider (plus de maçons, de paratonnerres, de défenses) ralentit le chantier mais permet de tenir plus longtemps.

## 13. Les reliques (bonus aléatoires)

Comme le butin d'un hack'n'slash, elles changent les règles de la partie en cours. Elles disparaissent à la dispersion.

**Rareté** : commune (gris), rare (bleu), épique (violet), légendaire (or). Certaines sont **maudites** (rouge) : très puissantes, mais avec un revers.

**Comment on les obtient**

- **Paliers** : tous les 5 étages, on choisit 1 relique parmi 3.
- **Butin** : chaque calamité repoussée a une chance de donner une relique. Plus elle était forte, meilleure est la rareté.

**Emplacements limités** : 6 au départ, plus avec l'Héritage. Quand c'est plein, il faut en sacrifier une. C'est là que naissent les vrais choix de build.

### Exemples

| Relique | Rareté | Effet |
|---|---|---|
| Mortier de bitume pur | Commune | Étages : -15 % de bitume |
| Moules à briques | Commune | Briqueteries +20 % |
| Canaux d'irrigation | Commune | Fermes au bord du fleuve +30 % |
| Sandales du messager | Commune | Présages 30 min plus tôt |
| Jarres scellées | Commune | Stockage +50 % |
| Sceau de l'architecte | Rare | Bâtisseurs +25 % de vitesse |
| Tablette des remèdes | Rare | Rayon des guérisseurs +2 cases |
| Fils de l'Euphrate | Rare | Porteurs d'eau deux fois plus efficaces à moins de 5 cases du fleuve |
| Chants de chantier | Rare | Chaque étage terminé rend 3 % de solidité |
| Fours jumeaux | Rare | Chaque briqueterie collée à une autre : +15 % |
| Fondations profondes | Épique | Les séismes abîment la tour deux fois moins |
| Cuivre de Magan | Épique | Rayon des paratonnerres doublé |
| Mortier vivant | Épique | La tour regagne 1 % de solidité par heure, même sans maçons |
| Échafaudage céleste | Légendaire | Une fois par partie, la tour refuse de tomber : elle reste debout et regagne 30 % de solidité |
| Faisons-nous un nom | Légendaire | +50 % d'Héritage à la fin de la partie |
| Ziggourat d'or | Légendaire | Chaque palier rend toute la solidité |
| Orgueil de Nimrod | Maudite | Étages 40 % moins chers, calamités 25 % plus fréquentes |
| Tour de pierre | Maudite | La tour perd deux fois moins de solidité, mais les étages coûtent 50 % de plus |
| Pacte du feu | Maudite | Immunisé à la pluie de feu, mais deux fois plus d'éclairs |
| Ventre affamé | Maudite | Population deux fois plus rapide, consommation +50 % |

**Exemple de combo** : Orgueil de Nimrod + Fondations profondes + Sceau de l'architecte. La tour monte très vite et encaisse les séismes, mais la cité vit sous une pluie de calamités.

## 14. La Dispersion et l'Héritage (bonus permanents)

**Quand ?** Quand la tour s'effondre, ou quand le joueur choisit de « disperser le peuple » parce qu'il sent qu'il ne montera plus. Si la population tombe à zéro, la tour est abandonnée et la partie s'arrête aussi.

**Ce qu'on gagne** : de l'**Héritage**, calculé sur l'étage le plus haut atteint, avec un petit bonus par calamité repoussée.

Formule de départ : Héritage = étage max x (1 + étage max / 20). Étage 10 : 15. Étage 30 : 75. Étage 50 : 175.

**Ce qu'on achète** (pour toujours) :

| Branche | Exemples |
|---|---|
| Fondation | Plus d'habitants et de ressources au départ, zone de départ plus grande |
| Savoir | Métiers qui démarrent à un niveau de maîtrise plus haut |
| Vigilance | Présages plus longs, mobilisation automatique, protection d'absence renforcée |
| Reliques | Emplacements en plus, meilleures chances de rareté, relancer un choix de palier, nouvelles reliques dans le tirage |

**Début de partie** : nouvelle carte, puis choix d'une relique de départ parmi 3.

## 15. Absence et retour

- Pendant l'absence, la production continue jusqu'au plafond de stockage, le chantier avance tant qu'il y a des matériaux, et les calamités frappent avec la protection d'absence.
- Au retour, un **résumé** : « Pendant ton absence : 2 étages, 1 séisme repoussé, 1 maladie (6 morts), solidité 82 % ». Puis le butin à ouvrir.
- Notifications (version appli) : présage, étage terminé, stockage plein, palier atteint.

## 16. Interface (portrait)

- **Écran principal** : la cité en vue isométrique, plein écran, avec la tour au centre. En haut : ressources, population, étage, solidité de la tour. En bas : Construire, Peuple, Tour, Reliques.
- **Présage** : un bandeau avec le compte à rebours et les 3 actions.
- **Palier** : 3 cartes de reliques aux couleurs de leur rareté.
- **Dispersion** : récap de la partie, Héritage gagné, puis l'écran des améliorations.

## 17. Questions ouvertes

Ma recommandation est entre parenthèses.

1. **4 ressources ou 3.** On pourrait supprimer le cuivre et faire les paratonnerres en bitume. *(Garder 4 : les mines sur rocaille ajoutent un choix de placement.)*
2. **Protection d'absence à 10 %**, avec un plancher de solidité à 5 %. Trop punitif, pas assez ? *(Partir là-dessus et ajuster en jouant.)*
3. **Monétisation.** Jeu payant, pubs récompensées, cosmétiques ? *(À trancher plus tard, mais jamais de puissance à acheter.)*
4. **Classement mondial** de l'étage max. *(Plus tard, utile pour donner envie de revenir.)*

## 18. Premier prototype (quand on y sera)

- Carte 30x30 générée en vue isométrique, graphismes simples
- 4 ressources, une dizaine de bâtiments, tous les métiers de la section 8
- Les 4 calamités et la solidité de la tour, avec présages et les 3 actions
- 15 reliques, paliers et butin
- Dispersion, Héritage, 6 améliorations permanentes
- Simulation de l'absence et mode temps accéléré
- Pas encore : civilisations, notifications, sons, graphismes finaux, monétisation

## 19. Plus tard : les civilisations

Dans un second temps, on choisira une civilisation au début de chaque partie, comme une classe dans un hack'n'slash. Chacune bâtit sa propre tour, avec ses bâtiments, son style et une force et une faiblesse. Elle se débloque avec l'Héritage.

Babel reste la civilisation de base. Pistes pour les autres :

| Civilisation | Sa tour | Idée de force |
|---|---|---|
| Babyloniens (de base) | La tour de Babel | Équilibrés |
| Aztèques | Une pyramide, comme celle de Cholula (sa légende raconte un géant qui voulait atteindre le ciel, et des dieux qui l'ont arrêté par le feu) | Résistent mieux à la pluie de feu |
| Romains | Une colonne monumentale | Aqueducs : porteurs d'eau très efficaces |
| Arabes | Un minaret en spirale, comme celui de Samarra | Savants : les métiers progressent plus vite |
| Chinois | Une pagode | Les pagodes encaissent les séismes |
| Égyptiens | Un obélisque | Bâtisseurs plus rapides |

Chaque force devra venir avec une faiblesse, pour que le choix compte.

## 20. Idées mises de côté

- **La base qui s'élargit.** La base de la tour grandirait en montant (3x3, puis 5x5, 7x7...) et grignoterait la cité. Bonne idée pour la contrainte d'espace, mais trop complexe pour l'instant.
- **La confusion des langues.** En jauge de fin de partie ou en calamité ponctuelle : retirée.
