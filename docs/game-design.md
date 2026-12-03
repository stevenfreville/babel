# Calamités : document de conception

Version 0.1, 3 décembre 2026. C'est un brouillon de travail : tout est discutable, et les chiffres sont des valeurs de départ qu'on équilibrera en jouant.

## 1. Le pitch

Tu diriges un peuple installé dans la plaine de Shinéar, et ce peuple n'a qu'un rêve : bâtir une tour qui touche le ciel. Ta cité existe pour nourrir le chantier. Mais chaque étage attire un peu plus le malheur : épidémies, séismes, pluies de feu, orages. Et plus la tour monte, plus ton peuple se divise, jusqu'au jour où plus personne ne se comprend.

Une partie dure plusieurs jours. Quand elle se termine, ton peuple se disperse sur la terre. Tu recommences ailleurs, avec ce que tu as appris.

## 2. Les piliers

Quatre idées qui guident toutes les décisions :

1. **L'ambition a un prix.** Chaque étage rend la suite plus dangereuse. Le joueur choisit son rythme : pousser la tour ou consolider la cité.
2. **Chaque partie est unique.** La carte est générée, les reliques sont aléatoires et on change de peuple de départ. Deux parties ne se jouent jamais pareil.
3. **On joue en passant.** Quelques minutes, plusieurs fois par jour, suffisent. Une absence ne doit pas tout ruiner.
4. **La chute fait partie du jeu.** Perdre n'est pas un échec, c'est la dispersion, et on revient plus fort.

## 3. Les boucles de jeu

| Échelle | Ce que fait le joueur |
|---|---|
| Session (2 à 5 min) | Construire, réaffecter les habitants, lancer l'étage suivant, réagir aux présages, choisir une relique |
| Journée (3 à 6 sessions) | Monter quelques étages, encaisser 2 à 5 calamités, agrandir la cité |
| Partie (1 à 10 jours) | Pousser la tour le plus haut possible avant la Dispersion |
| Méta (des semaines) | Dépenser l'Héritage, débloquer peuples et reliques, battre son record |

La première partie dure environ une journée, pour découvrir vite la dispersion. Ensuite, 3 à 10 jours selon le niveau du joueur.

## 4. Le temps

- Le jeu tourne en temps réel, même appli fermée. À la réouverture, on simule le temps écoulé.
- Ordres de grandeur : une maison se construit en 1 minute. Un étage de la tour prend 10 minutes au début et plusieurs heures vers l'étage 50.
- Un mode « temps accéléré » (x10, x100) sert au développement et aux tests. Il ne sera pas dans le jeu final.

## 5. La carte

- Grille de **30x30 cases**, générée au hasard à chaque partie.
- Au départ, seule une zone de 12x12 autour de la tour est ouverte. Le reste se débloque par parcelles de 6x6, contre de la nourriture et des briques, de plus en plus cher.
- On zoome et on se déplace au doigt.

### Terrains

| Terrain | Effet |
|---|---|
| Plaine | Terrain normal |
| Fleuve | On ne construit pas dessus. Rives fertiles : fermes +50 %. Les porteurs d'eau y puisent |
| Argile | Briqueteries +50 % |
| Gisement de bitume | Seul endroit où poser un puits de bitume. En nombre limité |
| Rocaille | Seul endroit où poser une mine de cuivre. Il faut la dégager pour construire autre chose |

Les gisements sont rares et placés au hasard, donc chaque carte pose un problème différent.

### La tour mange la cité

La base de la tour s'élargit en montant :

| Étages | Base |
|---|---|
| 1 à 10 | 3x3 |
| 11 à 25 | 5x5 |
| 26 à 50 | 7x7 |
| 51 et plus | 9x9 |

Pour passer un palier, il faut libérer les cases autour de la base, donc démolir ce qui s'y trouve. Plus la tour monte, moins il reste de place pour la cité.

## 6. Les habitants

- Une maison loge 5 habitants.
- La population gagne 1 habitant toutes les 5 minutes tant qu'il reste de la place et que la nourriture est en excédent.
- Chaque habitant mange en continu. Si la nourriture tombe à zéro, c'est la famine : des habitants partent chaque heure et la Discorde monte.
- Les habitants sans emploi sont des **manœuvres**. Ils transportent les matériaux et accélèrent un peu les chantiers, rien de plus.
- L'affectation aux métiers est automatique, selon des priorités que le joueur règle par métier. Pas de micro-gestion habitant par habitant.

## 7. Les ressources

| Ressource | Produite par | Sert à |
|---|---|---|
| Nourriture | Fermes, pêcheries | Nourrir et faire grandir la population, organiser des fêtes |
| Briques | Briqueteries | Bâtiments, étages de la tour |
| Bitume | Puits de bitume | Étages de la tour (c'est le mortier, comme dans la Genèse) |
| Cuivre | Mines | Paratonnerres, outils, bâtiments avancés |

Le stockage est limité par les greniers et les entrepôts. Ça borne ce qu'on accumule pendant une longue absence et ça donne une raison de revenir.

Autres bâtiments sans métier : maison, grenier, entrepôt, place des fêtes.

## 8. Les métiers

Les métiers de défense ne sont pas disponibles d'office. Il faut construire leur bâtiment, puis ils progressent grâce à la **maîtrise** : plus un métier a de travailleurs et d'heures de pratique, plus il monte de niveau (1 à 5). Chaque niveau améliore son efficacité et débloque une défense.

| Métier | Bâtiment | Rôle | Exemple de déblocage |
|---|---|---|---|
| Fermier, pêcheur | Ferme, pêcherie | Nourriture | |
| Briquetier | Briqueterie | Briques | |
| Ouvrier du bitume | Puits de bitume | Bitume | |
| Mineur | Mine | Cuivre | |
| Bâtisseur | Chantier de la tour | Monte les étages | Niv. 3 : échafaudages, étages 20 % plus rapides |
| Guérisseur | Maison des remèdes | Soigne et freine la maladie dans son rayon | Niv. 2 : quarantaine |
| Maçon | Loge des maçons | Renforce les bâtiments et répare après un séisme | Niv. 3 : contreforts sur la tour |
| Porteur d'eau | Citerne | Éteint les incendies dans son rayon | Niv. 2 : coupe-feu |
| Forgeron | Forge | Fabrique les paratonnerres | Niv. 3 : paratonnerre au sommet de la tour |
| Scribe | École des scribes | Freine la Discorde | Niv. 4 : écriture commune |
| Veilleur | Tour de guet | Allonge les présages, agit en ton absence | Niv. 2 : mobilisation automatique |

Les guérisseurs, les maçons, les porteurs d'eau et les paratonnerres ne protègent que les cases proches de leur bâtiment. L'emplacement compte autant que le nombre.

## 9. La tour

- Un étage coûte des briques et du bitume, puis il faut du temps pour le bâtir. Les bâtisseurs accélèrent le chantier.
- Valeurs de départ :
  - coût de l'étage n : 50 briques x 1,12^n et 20 bitume x 1,12^n
  - durée : 10 min x 1,08^n avec 10 bâtisseurs, soit environ 4 jours cumulés pour atteindre l'étage 50
- Le joueur peut **suspendre le chantier** à tout moment pour consolider sa cité.
- Tous les 5 étages, on atteint un **palier**, avec un choix de relique (section 13).
- La hauteur est le score. Le record d'une partie est l'étage le plus haut atteint, même si des étages tombent ensuite.

Ce que la hauteur change :

- La **Menace** monte : calamités plus fréquentes et plus fortes.
- La **Discorde** monte plus vite.
- Les éclairs visent le sommet, et les séismes peuvent faire tomber les derniers étages.

## 10. Les calamités

Chaque calamité est annoncée par un **présage** (section 11). Elle frappe une zone de la carte, pas toute la cité.

| Calamité | Ce qu'elle fait | Ce qui protège |
|---|---|---|
| **Maladie** | Part d'une maison et se propage aux maisons voisines pendant plusieurs heures. Tue des habitants | Guérisseurs à proximité, quarantaine, maisons espacées |
| **Séisme** | Épicentre au hasard. Abîme ou détruit les bâtiments du rayon. Peut faire tomber les derniers étages de la tour | Maçons, contreforts |
| **Pluie de feu** | Des boules de feu tombent sur une zone. Le feu se propage d'un bâtiment à l'autre | Porteurs d'eau, citernes, espaces vides entre les bâtiments |
| **Orage** | Les éclairs frappent les points les plus hauts, à commencer par le sommet de la tour. Ils allument des incendies | Paratonnerres |

**Fréquence et force.** Au début, environ une calamité toutes les 8 heures. Vers l'étage 50, une toutes les 2 heures, et bien plus forte. Les 2 premières heures de chaque partie sont calmes.

**Calamité repoussée.** Si les dégâts restent sous un seuil (par exemple moins de 5 % des habitants et aucun étage perdu), la calamité est repoussée et peut donner du butin (section 13). Une calamité qui passe ajoute de la Discorde.

**Idées pour plus tard :** crue du fleuve, sécheresse, nuée de sauterelles, tempête de sable, vents qui font vaciller la tour.

## 11. Les présages (la défense mixte)

Avec des parties sur plusieurs jours, une alerte de 20 secondes n'a plus de sens. On la remplace par les présages :

- Chaque calamité est annoncée **1 heure avant** : son type, la zone visée et sa force estimée. Les tours de guet et certaines reliques allongent ce délai.
- Pendant le présage, le joueur peut :
  - **Mobiliser** : des habitants rejoignent le métier qui protège. La production baisse jusqu'au passage de la calamité.
  - **Évacuer** la zone : les habitants sont à l'abri, les bâtiments non.
  - **Renforcer** : dépenser des ressources pour un bonus de défense temporaire.
- Si le joueur ne fait rien, les défenses agissent seules.

**Protection d'absence.** Un présage que le joueur n'a pas vu ne peut pas tuer plus de 10 % des habitants, ni faire tomber plus d'un étage. Les veilleurs et l'Héritage automatisent les réactions au fil du temps. Dans la version appli, une notification annonce chaque présage.

## 12. La Discorde (la confusion des langues)

C'est la calamité propre à Babel, et c'est elle qui met fin à la partie.

- C'est une jauge de 0 à 100 %. Elle monte en continu, d'autant plus vite que la tour est haute.
- Elle monte aussi à chaque calamité qui passe, en cas de famine et en cas de surpopulation.
- Les scribes la freinent. Les fêtes, qui coûtent de la nourriture, la font baisser d'un coup.
- Effets par paliers :
  - 25 % : production -10 %
  - 50 % : au hasard, des bâtiments cessent de travailler pendant quelques heures
  - 75 % : les bâtisseurs ne se comprennent plus, le chantier ralentit de moitié
  - 100 % : **la Dispersion**, fin de la partie

Au début, les scribes suffisent à tenir la jauge. En montant, la Discorde finit toujours par gagner. La vraie question est : jusqu'où montes-tu avant ?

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
| Chants de chantier | Rare | Chaque étage terminé fait baisser la Discorde de 2 % |
| Fours jumeaux | Rare | Chaque briqueterie collée à une autre : +15 % |
| Fondations profondes | Épique | Un séisme fait tomber 1 étage au maximum |
| Cuivre de Magan | Épique | Rayon des paratonnerres doublé |
| Langue des marchands | Épique | La Discorde monte 30 % moins vite |
| Échafaudage céleste | Légendaire | Les séismes ne font plus tomber d'étages |
| Faisons-nous un nom | Légendaire | +50 % d'Héritage à la fin de la partie |
| Ziggourat d'or | Légendaire | La base de la tour ne s'élargit plus |
| Orgueil de Nimrod | Maudite | Étages 40 % moins chers, calamités 25 % plus fréquentes |
| Peuple têtu | Maudite | Discorde deux fois plus lente, production -20 % |
| Pacte du feu | Maudite | Immunisé à la pluie de feu, mais deux fois plus d'éclairs |
| Ventre affamé | Maudite | Population deux fois plus rapide, consommation +50 % |

**Exemple de combo** : Orgueil de Nimrod + Fondations profondes + Sceau de l'architecte. La tour monte très vite et encaisse les séismes, mais la cité vit sous une pluie de calamités.

## 14. La Dispersion et l'Héritage (bonus permanents)

**Quand ?** Quand la Discorde atteint 100 %, quand la population tombe à zéro, ou quand le joueur choisit de « disperser le peuple » parce qu'il sent qu'il ne montera plus.

**Ce qu'on gagne** : de l'**Héritage**, calculé sur l'étage le plus haut atteint, avec un petit bonus par calamité repoussée.

Formule de départ : Héritage = étage max x (1 + étage max / 20). Étage 10 : 15. Étage 30 : 75. Étage 50 : 175.

**Ce qu'on achète** (pour toujours) :

| Branche | Exemples |
|---|---|
| Fondation | Plus d'habitants et de ressources au départ, zone de départ plus grande |
| Savoir | Métiers qui démarrent à un niveau de maîtrise plus haut |
| Vigilance | Présages plus longs, mobilisation automatique, protection d'absence renforcée |
| Reliques | Emplacements en plus, meilleures chances de rareté, relancer un choix de palier, nouvelles reliques dans le tirage |
| Peuples | Nouveaux peuples de départ |

### Les peuples (les « classes »)

Au début de chaque partie, on choisit un peuple, comme on choisit une classe dans un hack'n'slash.

| Peuple | Force | Faiblesse |
|---|---|---|
| Akkadiens (de base) | Équilibrés | Aucune |
| Sumériens | Discorde -25 % | Moins d'habitants au départ |
| Amorrites | Population +30 % | Maîtrise plus lente |
| Élamites | Plus de gisements de bitume sur la carte | Séismes plus forts |

**Début de partie** : nouvelle carte, choix du peuple, puis choix d'une relique de départ parmi 3.

## 15. Absence et retour

- Pendant l'absence, la production continue jusqu'au plafond de stockage, le chantier avance tant qu'il y a des matériaux, et les calamités frappent avec la protection d'absence.
- Au retour, un **résumé** : « Pendant ton absence : 2 étages, 1 séisme repoussé, 1 maladie (6 morts) ». Puis le butin à ouvrir.
- Notifications (version appli) : présage, étage terminé, stockage plein, palier atteint.

## 16. Interface (portrait)

- **Écran principal** : la carte en plein écran. En haut : ressources, population, étage, jauge de Discorde. En bas : Construire, Peuple, Tour, Reliques.
- **Présage** : un bandeau avec le compte à rebours et les 3 actions.
- **Palier** : 3 cartes de reliques aux couleurs de leur rareté.
- **Dispersion** : récap de la partie, Héritage gagné, puis l'écran des améliorations.

## 17. Questions ouvertes

Ma recommandation est entre parenthèses.

1. **Vue de la carte.** Vue de dessus (simple, mais on ne voit pas la tour monter) ou isométrique (la tour s'élève au-dessus de la cité, plus beau mais plus de travail). *(Isométrique : voir la tour grandir, c'est le cœur du jeu.)*
2. **La Discorde comme fin de partie.** *(Oui : chaque partie a un vrai arc, et ça colle au mythe.)*
3. **La base qui s'élargit.** Elle rend l'espace de plus en plus précieux, mais oblige à démolir. *(Oui, c'est notre contrainte d'espace la plus originale.)*
4. **4 ressources ou 3.** On pourrait supprimer le cuivre et faire les paratonnerres en bitume. *(Garder 4 : les mines sur rocaille ajoutent un choix de placement.)*
5. **Protection d'absence à 10 %.** Trop punitif, pas assez ? *(Partir sur 10 % et ajuster en jouant.)*
6. **Monétisation.** Jeu payant, pubs récompensées, cosmétiques ? *(À trancher plus tard, mais jamais de puissance à acheter.)*
7. **Classement mondial** de l'étage max. *(Plus tard, utile pour donner envie de revenir.)*

## 18. Premier prototype (quand on y sera)

- Carte 30x30 générée, graphismes simples
- 4 ressources, une douzaine de bâtiments, tous les métiers de la section 8
- Les 4 calamités et la Discorde, avec présages et les 3 actions
- 15 reliques, paliers et butin
- Dispersion, Héritage, 6 améliorations permanentes, 2 peuples
- Simulation de l'absence et mode temps accéléré
- Pas encore : notifications, sons, graphismes finaux, monétisation
