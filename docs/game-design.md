# Calamités : document de conception

Version 0.12, 4 décembre 2026. C'est un brouillon de travail : tout est discutable, et les chiffres sont des valeurs de départ qu'on équilibrera en jouant.

> **Le concept a changé le 5 décembre 2026.** Babel devient un jeu pour réduire son temps d'écran : voir `concept-temps-ecran.md`. Ce document reste la référence pour la direction artistique et technique (section 26) et pour les idées reprises par le nouveau concept.

**Déjà validé**

- La tour de Babel, avec l'étage max comme score
- Le plaisir du jeu : bâtir un empire et faire monter la tour le plus haut possible
- Des parties sur plusieurs jours, puis la dispersion et l'Héritage
- Un jeu en plusieurs parties : au début, on ne tient pas longtemps. Chaque fin de partie rapporte une récompense, investie dans des bonus permanents qu'on améliore niveau par niveau, pour aller plus loin à la partie suivante
- Fin de partie : la tour s'effondre quand sa solidité tombe à zéro, ou le joueur disperse son peuple quand il veut
- Les reliques : un choix tous les 5 étages, plus du butin sur les calamités repoussées
- Chaque étage terminé récompense le joueur : un choix entre 3 bonus
- Plusieurs stratégies et plusieurs manières de progresser : le joueur décide à chaque partie ce qu'il veut faire, avec les bonus gagnés à chaque étage et la façon dont il construit sa cité
- Un présage 1 h avant chaque calamité
- Vue isométrique, pour voir la tour monter
- Un jeu aussi contemplatif : on regarde la cité se construire et ses habitants s'y déplacer (pilier 5)
- Simulation par les chiffres et mise en scène fidèle : tout ce qu'on voit à l'écran est vrai (section 5)
- Le choix central : former des bâtisseurs (la tour monte plus vite, le risque augmente) ou des prêtres (le risque baisse). Le joueur arbitre entre la vitesse de progression et le risque de calamité
- On forme vite des bâtisseurs et des prêtres peu efficaces. Améliorer le chantier et le temple permet d'en former de meilleurs, plus longs à former (section 9)
- Une maison détruite tue au hasard une partie de ses habitants, quel que soit leur métier
- Le risque de calamité ne dépend pas que de la hauteur : la gestion de la population et l'affectation des habitants le font aussi varier
- La prière : des habitants prient pour atténuer les calamités à venir, à l'avance et sans certitude, au détriment de la production et du chantier
- Chaque calamité vise des bâtiments, des habitants ou un métier, sur une zone précise ou de façon diffuse
- Améliorer les bâtiments d'un quartier le protège d'un type de calamité
- Le joueur agence ses bâtiments et ses décorations en motifs. Les décorations donnent des bonus de zone à certaines sortes d'habitants (section 14)
- Pas de confusion des langues ni de jauge de Discorde
- Base de la tour fixe (l'élargissement est mis de côté, section 25)
- Les civilisations jouables viendront plus tard (section 23)
- Une 3D stylisée vue de dessus, produite sans graphiste avec l'aide de l'IA, et un écran verrouillé animé sur Android (section 26)
- Deux rythmes, choisis à chaque nouvelle partie : la partie rapide (une journée de la cité en 16 minutes, le temps s'arrête quand on quitte) et la partie longue, en temps réel. La partie rapide sert d'abord à vérifier que le jeu est amusant (section 4)

## 1. Le pitch

Tu diriges un peuple installé dans la plaine de Shinéar, et ce peuple n'a qu'un rêve : bâtir une tour qui touche le ciel. Ta cité existe pour nourrir le chantier. Mais chaque étage attire un peu plus le malheur : épidémies, séismes, pluies de feu, orages. Et plus la tour monte, plus elle est fragile, jusqu'au jour où elle s'effondre.

Le plaisir du jeu, c'est de voir ta cité devenir un empire et ta tour monter plus haut qu'à la partie précédente. Ton choix de chaque jour : former des bâtisseurs pour monter vite, ou des prêtres pour éloigner le malheur. Et chaque étage terminé t'offre un bonus à choisir.

Une partie dure plusieurs jours. Quand la tour tombe, ton peuple se disperse sur la terre. Tu recommences ailleurs, avec ce que tu as appris.

## 2. Les piliers

Cinq idées qui guident toutes les décisions :

1. **L'ambition a un prix.** Monter vite attire le malheur. Le joueur choisit son rythme : plus de bâtisseurs pour pousser la tour, plus de prêtres pour la protéger.
2. **Chaque partie est unique.** La carte est générée et les reliques sont aléatoires. Deux parties ne se jouent jamais pareil.
3. **On joue en passant.** Quelques minutes, plusieurs fois par jour, suffisent. Une absence ne doit pas tout ruiner : la défense se prépare à l'avance, elle ne demande pas d'être là au bon moment.
4. **La chute fait partie du jeu.** Perdre n'est pas un échec, c'est la dispersion, et on revient plus fort.
5. **Une cité qu'on aime regarder.** On voit la cité se construire et ses habitants y vivre : ils vont au travail, portent les briques jusqu'au chantier, rentrent chez eux le soir. On peut ouvrir le jeu juste pour regarder la tour monter, ou pour embellir sa cité.

## 3. Les boucles de jeu

| Échelle | Ce que fait le joueur |
|---|---|
| Session (2 à 5 min) | Former des bâtisseurs ou des prêtres, construire, améliorer ou embellir un quartier, choisir ses bonus d'étage, réagir aux présages |
| Journée (3 à 6 sessions) | Monter quelques étages, encaisser 3 à 6 calamités, agrandir la cité |
| Partie (1 à 10 jours) | Pousser la tour le plus haut possible avant qu'elle s'effondre |
| Méta (des semaines) | Dépenser l'Héritage, débloquer des reliques et des améliorations, battre son record |

Au début, le joueur ne tient pas longtemps : après le prologue, sa première partie dure environ une journée et monte vers l'étage 25. Il découvre vite la dispersion. Les bonus permanents le font ensuite monter plus haut et tenir plus longtemps, jusqu'à des parties de 4 à 10 jours selon sa voie (section 19).

### Le prologue

Sans prologue, la première session ne montrerait presque rien de la boucle du jeu : les 2 premières heures sont calmes, et la première chute, avec le premier Héritage, arrive après 1,3 à 2,2 jours selon la voie. Or c'est dans ses premières minutes que le joueur décide s'il reviendra.

Le prologue raconte une première tour, plus ancienne, dont il ne reste que la légende. Il se joue en temps accéléré, en 15 à 20 minutes :

- le joueur construit, forme des apprentis et des novices (section 9) et choisit ses bonus d'étage ;
- il atteint un palier et choisit une relique ;
- il voit un présage, réagit, puis subit la calamité ;
- la chute est écrite d'avance : une prophétie annonce dès le départ le Grand Séisme qui abattra la tour ;
- il reçoit son premier Héritage, assez pour acheter un premier niveau de bonus permanent.

Puis sa première vraie partie commence, en temps réel, avec le choix de sa vocation (section 19). Le prologue n'en a pas. Ses valeurs sont réduites pour que tout tienne en 20 minutes.

## 4. Le temps et la simulation

- Le jeu tourne en temps réel, même appli fermée. À la réouverture, on simule le temps écoulé.
- Ordres de grandeur : une maison se construit en 1 minute. Un étage de la tour prend 10 minutes au début et plusieurs heures vers l'étage 50.
- **L'économie se calcule en débits** (briques par minute, malades par maison, étages par heure), pas habitant par habitant. Recalculer plusieurs jours d'absence prend donc un instant, même sur téléphone.
- Un mode « temps accéléré » (x10, x100) sert au développement et aux tests.

### Partie rapide et partie longue

Au début de chaque partie, le joueur choisit son rythme. Les règles sont les mêmes, seul le temps change.

- **Partie rapide** : tout va 90 fois plus vite, une journée de la cité passe en 16 minutes. Le temps s'arrête quand on quitte l'appli, et aussi pendant qu'on lit une carte de résultat ou qu'on choisit un bonus. Une partie dure de 25 à 50 minutes.
- **Partie longue** : le temps réel, même appli fermée, sur plusieurs jours.

Pourquoi : après le premier jeu jouable, on ne sentait pas si le jeu était amusant. Si la boucle est amusante en 30 minutes, on l'étire ensuite sur plusieurs jours. Si elle ne l'est pas, le format long ne la rendra pas amusante. La partie rapide prépare aussi le prologue.

Ce que dit la simulation (v0.12, `tools/audit-sim.gd`, joueur automatique présent à chaque présage, 12 cartes) :

| Façon de jouer (bâtisseurs / prêtres, voie) | Étage 20 | Premier séisme | Chute | Étage final |
|---|---|---|---|---|
| Pressé (25 % / 5 %, Bâtisseur) | 8 min | 6 min | 28 min | 32 |
| Artisan (15 % / 10 %, Artisan) | 9 min | 6 min | 39 min | 40 |
| Équilibré (15 % / 10 %, Maçon) | 10 min | 6 min | 47 min | 36 |
| Prudent (8 % / 20 %, Prêtre) | 14 min | 6 min | 47 min | 37 |

À surveiller : sans Héritage, seul l'étage final compte, et jouer prudent donne le meilleur record. Monter vite ne paiera qu'avec l'Héritage par partie (section 19).

## 5. La vie de la cité

La cité met en scène les chiffres de la simulation. Une règle stricte : **tout ce qu'on voit est vrai.** Chaque animation reflète l'état réel de la cité, même si chaque pas n'est pas simulé.

- Chaque habitant a une maison et un métier. On le voit aller au travail et rentrer chez lui.
- Les porteurs montent les briques et le bitume jusqu'au chantier. Leur nombre suit le débit réel : si les briques manquent, ils s'arrêtent.
- Les prêtres se rendent au temple.
- Chaque étage monte brique après brique.
- Sur téléphone, on affiche au plus 200 à 300 habitants. Au-delà, un habitant à l'écran en représente plusieurs.
- Les signaux de danger (feu, maladie, dégâts sur la tour) restent lisibles au premier coup d'œil, même dans une cité très animée.

**Pistes à valider**

- Un cycle jour/nuit calé sur l'heure réelle du joueur : le soir, les fenêtres s'allument et les rues se vident.
- Une tour en chantier vivant, avec rampe en spirale, échafaudages et grues à roue, dans l'esprit de la *Tour de Babel* de Bruegel. En montant, la caméra passe les oiseaux, puis les nuages.
- L'état de la cité se lit à l'écran : file d'attente au grenier pendant une famine, tissu sur la porte des maisons malades, ciel qui s'assombrit quand la Menace monte, colonne de fumée d'encens au-dessus du temple selon le nombre de prêtres.
- Au retour, l'absence rejouée en accéléré (10 à 20 secondes) avant le résumé chiffré.
- Toucher un habitant pour voir son nom, son métier et son histoire (« a survécu à 2 séismes »), et le suivre.
- Un mode contemplation : l'interface se masque et la caméra tourne lentement autour de la tour.
- Les ruines des tours précédentes, à leur hauteur, à l'horizon des parties suivantes.

## 6. La carte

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

Les gisements sont rares et placés au hasard, donc chaque carte pose un problème différent. Chaque carte garantit tout de même au moins 1 gisement de bitume dans la zone de départ et 3 en tout, sinon certaines parties seraient perdues d'avance.

## 7. Les habitants

- Au départ : 20 habitants, 5 maisons, 2 fermes, 2 briqueteries et un puits de bitume, près de la tour. Une cité de 10 habitants mettait des heures à démarrer.
- Une maison loge 5 habitants.
- La population gagne 1 habitant toutes les 5 minutes tant qu'il reste de la place et que la nourriture est en excédent.
- Chaque habitant mange en continu. Si la nourriture tombe à zéro, c'est la famine : des habitants partent chaque heure.
### Trois sortes d'habitants

| Sorte | Comment on l'obtient | Ce qu'elle fait |
|---|---|---|
| **Ouvriers** | Tous les habitants qui ne sont pas formés | Ils vont d'eux-mêmes dans les bâtiments (fermes, briqueteries, puits, défenses), selon des priorités que le joueur règle par métier |
| **Bâtisseurs** | Formés au chantier de la tour | Ils montent les étages |
| **Prêtres** | Formés au temple | Ils font baisser la Menace |

- Les ouvriers prennent les postes un par un, la nourriture d'abord : chaque bâtiment a un nombre entier d'ouvriers, et poser un nouvel atelier ne vide pas les fermes en silence.
- **Former** est le choix principal du jeu (section 11). La formation prend de 10 min à 3 h, selon le niveau du chantier ou du temple (section 9). Pendant sa formation, l'habitant ne travaille pas.
- Former des prêtres pendant un présage n'adoucit pas la calamité annoncée : sa force est fixée au début du présage (section 11). Il faut les avoir formés avant.
- On peut renvoyer un bâtisseur ou un prêtre parmi les ouvriers à tout moment, mais sa formation est perdue. Renvoyer annule d'abord la dernière formation lancée, pour réparer un « +5 » par erreur.
- Les ouvriers sans emploi sont des **manœuvres**. Dans les calculs, ils accélèrent un peu les chantiers. À l'écran, ce sont eux les porteurs qui font vivre la cité.
- Pas de micro-gestion habitant par habitant.

### Où vivent les habitants

- Chaque habitant loge au plus près de son travail. Les bâtisseurs vivent donc autour de la tour, là où frappent les séismes et les orages, et les prêtres autour du temple.
- **Une maison détruite tue au hasard une partie de ses habitants** : chacun a une chance sur deux de mourir, quel que soit son métier. Perdre des bâtisseurs ou des prêtres coûte cher, puisqu'il faut les reformer : 10 min pour un novice, 3 h pour un grand prêtre. Protéger leur quartier devient un vrai choix (section 13).
- **Entassement** : des maisons pleines collées les unes aux autres attirent la maladie (section 12). Serrer la population fait gagner de la place, mais augmente le risque.

## 8. Les ressources

| Ressource | Produite par | Sert à |
|---|---|---|
| Nourriture | Fermes, pêcheries | Nourrir et faire grandir la population |
| Briques | Briqueteries | Bâtiments, étages de la tour, réparations, améliorations |
| Bitume | Puits de bitume | Étages de la tour (c'est le mortier, comme dans la Genèse) |
| Cuivre | Mines | Paratonnerres, améliorations de bâtiments, bâtiments avancés |

Le stockage est limité par les greniers et les entrepôts. Ça borne ce qu'on accumule pendant une longue absence et ça donne une raison de revenir.

Autres bâtiments sans métier : maison, grenier, entrepôt.

## 9. Les métiers

Les métiers progressent de deux façons :

- Les métiers qu'on **forme** (bâtisseurs et prêtres) progressent quand on améliore leur bâtiment, le chantier ou le temple (ci-dessous).
- Les métiers qu'on **affecte** (tenus par les ouvriers) progressent par la **maîtrise** : plus un métier a de travailleurs et d'heures de pratique, plus il monte de niveau (1 à 5). Chaque niveau améliore son efficacité et débloque une défense.

Les métiers de défense ne sont pas disponibles d'office : il faut construire leur bâtiment.

| Métier | Bâtiment | Rôle | Exemple de déblocage |
|---|---|---|---|
| Fermier, pêcheur | Ferme, pêcherie | Nourriture | |
| Briquetier | Briqueterie | Briques | |
| Ouvrier du bitume | Puits de bitume | Bitume | |
| Mineur | Mine | Cuivre | |
| Bâtisseur (formé) | Chantier de la tour | Monte les étages. Leur nombre et leur niveau fixent la vitesse du chantier | Niveaux du chantier (ci-dessous) |
| Prêtre (formé) | Temple | Fait baisser la Menace | Niveaux du temple (ci-dessous) |
| Maçon | Loge des maçons | Répare la tour et les bâtiments | Niv. 3 : contreforts, la tour perd moins de solidité |
| Guérisseur | Maison des remèdes | Soigne et freine la maladie dans son rayon | Niv. 2 : quarantaine |
| Porteur d'eau | Citerne | Éteint les incendies dans son rayon | Niv. 2 : coupe-feu |
| Forgeron | Forge | Fabrique les paratonnerres | Niv. 3 : paratonnerre au sommet de la tour |
| Veilleur | Tour de guet | Allonge les présages, agit en ton absence | Niv. 2 : mobilisation automatique |

Les bâtisseurs et les prêtres sont formés par le joueur. Tous les autres métiers sont tenus par des ouvriers, affectés automatiquement.

Les guérisseurs, les maçons, les porteurs d'eau et les paratonnerres ne protègent que les cases proches de leur bâtiment. L'emplacement compte autant que le nombre.

### Les niveaux du chantier et du temple

Au départ, on forme vite des bâtisseurs et des prêtres peu efficaces. En améliorant le chantier ou le temple, on en forme de meilleurs, mais leur formation est plus longue.

| Niveau | Bâtisseur | Prêtre | Formation | Efficacité |
|---|---|---|---|---|
| 1 | Apprenti | Novice | 10 min | 0,5 |
| 2 | Bâtisseur | Prêtre | 1 h | 1 |
| 3 | Maître bâtisseur | Grand prêtre | 3 h | 1,5 |

- L'efficacité, c'est la vitesse d'un bâtisseur sur le chantier, ou ce que compte un prêtre dans la ferveur.
- **Un niveau de plus, c'est le même effet avec moins de monde.** L'élan compte les bâtisseurs, pas leur niveau : un maître bâtisseur fait le travail de 3 apprentis, pour 3 fois moins d'élan. Un grand prêtre compte comme 3 novices. Les habitants libérés retournent produire. Le plafond de 60 bâtisseurs sur le chantier compte lui aussi les têtes, pas les niveaux.
- **Nombreux ou précieux.** Perdre un novice coûte 10 min de formation, perdre un grand prêtre en coûte 3 h. Beaucoup de novices encaissent mieux les pertes, peu de grands prêtres libèrent du monde pour produire. Protéger le quartier du temple compte d'autant plus.
- Améliorer coûte des briques et du cuivre. Valeurs de départ : niveau 2, 250 briques et 25 cuivre ; niveau 3, 1 000 briques et 100 cuivre (il faut des entrepôts, et le jeu le dit).
- Les habitants déjà formés gardent leur niveau quand on améliore le bâtiment (question 13 de la section 21).
- Le prêtre de niveau 2 vaut celui des versions précédentes, mais il se forme en 1 h au lieu de 3 h. Ce délai de 3 h empêchait de former des prêtres en réaction à un présage. Ce rôle passe à la force fixée au début du présage et à l'intervalle tiré au hasard (section 11).

## 10. La tour

- Un étage coûte des briques et du bitume, puis il faut du temps pour le bâtir.
- Les matériaux sont consommés au fil de la construction, pas payés d'avance. Le stockage ne bloque donc jamais un étage, même très cher (l'étage 50 coûte 14 450 briques).
- **Le chantier laisse une réserve** : il ne prend que les briques au-delà du quart du stockage. Sans elle, le chantier vidait le stock, on ne pouvait plus bâtir ni renforcer, et un joueur qui formait des bâtisseurs restait bloqué.
- Valeurs de départ :
  - coût de l'étage n : 50 briques x 1,12^n et 20 bitume x 1,12^n
  - durée : 10 min x 1,12^n avec 10 bâtisseurs de niveau 2
  - **les premiers étages vont vite** : coût et durée multipliés par 0,2 + 0,8 x (n − 1) / 14, soit le quart à l'étage 2, puis le prix normal dès l'étage 15. Sans ça, le premier étage prenait 3 h
  - production : un ouvrier fait environ 20 briques ou 20 bitume par heure
- La vitesse est proportionnelle au nombre de bâtisseurs et à leur efficacité (section 9), jusqu'à 60 bâtisseurs sur le chantier. Deux fois plus de bâtisseurs, deux fois plus vite.
- **Le coût et la durée grossissent au même rythme** (x1,12 par étage). Chaque bâtisseur de niveau 2 consomme donc un débit constant de matériaux, environ 40 par heure, soit le travail de 2 ouvriers. C'est ce qui garde le nombre de bâtisseurs au cœur du jeu (voir la simulation, section 11).
- Trop de bâtisseurs pour ce que produit la cité : ils attendent les matériaux, et la Menace monte pour rien. L'écran Peuple doit le montrer (« 12 bâtisseurs attendent des briques »).
- Plus de bâtisseurs, c'est aussi plus d'élan, donc plus de Menace (section 11).
- Le joueur peut **suspendre le chantier** à tout moment pour consolider sa cité.
- Chaque étage terminé donne un **bonus d'étage** à choisir parmi 3 (section 18).
- Tous les 5 étages, on atteint un **palier**, avec un choix de relique (section 18).
- La hauteur est le score : le record d'une partie est l'étage le plus haut atteint.

Ce que la hauteur change :

- La **Menace** monte : les calamités sont plus fréquentes et plus fortes, donc chaque coup abîme davantage la tour.
- Les orages visent le sommet.

## 11. Bâtisseurs ou prêtres : la Menace

C'est le cœur des choix du joueur : il choisit entre la vitesse de progression et le risque de calamité. La **Menace** est un seul chiffre, affiché avec sa décomposition :

**Menace = hauteur + élan − ferveur + usure**

| Part | D'où elle vient | Valeur de départ |
|---|---|---|
| Hauteur | L'étage atteint | +1 par étage |
| Élan | Les bâtisseurs | +1 par % de la population formée en bâtisseurs, comptée sur au moins 50 habitants |
| Ferveur | Les prêtres | −1 par % de la population formée en prêtres, chacun comptant selon son niveau (section 9), comptée sur au moins 50 habitants, 25 au maximum |
| Usure | Le temps écoulé depuis le début de la partie | 10 x jours x (1 + jours) : 20 le 1er jour, 60 le 2e, 120 le 3e |

Exemple affiché : « Menace 57 = hauteur 30 + élan 15 − ferveur 8 + usure 20 ».

**Pourquoi « au moins 50 habitants ».** Sans ce plancher, 6 bâtisseurs dans un hameau de 10 habitants donnaient 60 d'élan, et un seul séisme abattait la moitié de la tour.

**L'usure accélère plus fort depuis la v0.12.** Avec 10 x jours x (1 + jours / 5), un bon joueur tenait 4 à 5 jours dès sa première partie, sans aucun bonus permanent. À revoir quand l'Héritage existera.

**Pourquoi l'usure.** Plus la tour reste debout, plus elle défie le ciel. Sans elle, les bonus permanents allongent les parties sans fin : en simulation, elles duraient 16 jours au bout de 3 mois de jeu. Elle **accélère** avec le temps : avec une usure fixe de +10 par jour, un joueur qui avait beaucoup investi dans la survie (voie du Maçon) tenait encore 18 à 25 jours. Avec l'usure accélérée, les parties restent sous 10 jours, et les bonus permanents servent surtout à monter plus haut (section 19).

- L'élan et la ferveur changent dès qu'un bâtisseur ou un prêtre est formé, renvoyé ou tué.
- **L'anticipation vient de la formation.** On ne sait pas quand viendra le prochain présage (ci-dessous), et former des prêtres pendant un présage ne sert à rien contre lui. On forme donc des prêtres avant de savoir ce qui va arriver, sans certitude que ce sera utile : c'est un pari. Les grands prêtres, avec 3 h de formation, sont le pari le plus lourd.
- La force d'une calamité est fixée au début de son présage.
- Une calamité qui tue des prêtres fait remonter la Menace : les suivantes seront plus dures. Protéger le quartier du temple compte.
- Les prêtres ne produisent rien et ne construisent pas. Le peuple se partage donc entre trois choses : produire, bâtir, prier.

**Ce que fait la Menace**

- Fréquence : intervalle = 8 h / (1 + Menace / 80), jamais moins de 2 h. Soit 3 calamités par jour à Menace 0, 5 à Menace 50, 6 à Menace 80. Avec un plancher à 3 h, la pression cessait de monter en fin de partie et la tour ne tombait plus.
- L'intervalle est tiré au hasard, à ± 30 % autour de cette valeur. Sinon, on saurait quand vient le prochain présage : un joueur présent changerait ses bâtisseurs en novices juste avant, puis les renverrait.
- Force : 0,3 + Menace / 20, soit x0,8 à Menace 10 et x2,8 à Menace 50. Avec l'ancienne formule (1 + Menace / 20), même une cité prudente perdait un tiers de sa tour à chaque séisme, et le choix entre bâtisseurs et prêtres ne changeait presque rien.
- Les 2 premières heures de chaque partie sont calmes.

### Ce que dit la simulation

Simulation de 10 jours avec les règles de cette version. Hypothèses en plus du document : la population atteint 250 habitants en un peu plus d'une journée, 25 % sont fermiers et 10 % tiennent les défenses.

| Façon de jouer (bâtisseurs / prêtres) | Jour 1 | Jour 2 | Jour 5 | Jour 10 | Calamités par jour |
|---|---|---|---|---|---|
| Ambitieux (30 % / 0 %) | étage 30, Menace 60 | 40, Menace 70 | 49, Menace 79 | 56, Menace 86 | 5,8 |
| Pressé (20 % / 5 %) | 31, Menace 46 | 41, Menace 56 | 51, Menace 66 | 57, Menace 72 | 5,3 |
| Équilibré (15 % / 10 %) | 29, Menace 34 | 39, Menace 44 | 49, Menace 54 | 55, Menace 60 | 4,8 |
| Prudent (8 % / 20 %) | 24, Menace 12 | 33, Menace 21 | 43, Menace 31 | 50, Menace 38 | 4,0 |

Ces Menaces ne comptent pas l'usure, ajoutée en v0.8. Les étages, eux, ne changent pas. Les tableaux de la section 17 utilisent encore l'usure fixe de la v0.8 (+10 par jour) : sur des parties de 1 à 4 jours, l'écart reste faible.

Ni ces simulations ni celles des sections 17, 18 et 19 ne comptent les niveaux du chantier et du temple (section 9), ni l'intervalle tiré au hasard : elles sont à refaire.

Ce qu'on en tire :

- **Le choix compte vraiment.** Chaque façon de jouer donne un compromis différent entre hauteur et risque. L'équilibré a 2 étages de moins que le pressé, avec 12 de Menace en moins. Le prudent a 7 étages de moins, avec 34 de Menace en moins.
- **Trop de bâtisseurs ne sert à rien.** L'ambitieux attend les matériaux en permanence : il ne monte pas plus vite que le pressé, mais avec une Menace bien plus haute.
- **Avec la v0.4, le choix ne comptait pas.** La durée des étages grossissait moins vite que leur coût (x1,08 contre x1,12). Le bitume devenait le seul frein 97 % du temps, et toutes les façons de jouer montaient à la même vitesse. Le prudent gagnait toujours : même hauteur, moins de risque. D'où la même croissance pour le coût et la durée (section 10).
- La solidité de la tour et la durée des parties sont simulées à la section 17.

## 12. Les calamités

Chaque calamité est annoncée par un **présage** (section 15). Elle vise une cible précise, et sa portée dépend de son type.

| Calamité | Ce qu'elle touche | Portée | Ce qui l'attire |
|---|---|---|---|
| **Maladie** | Les habitants | Diffuse : part d'une maison et se propage aux maisons voisines pendant plusieurs heures | L'entassement (maisons pleines collées) et la famine |
| **Pluie de feu** | Les bâtiments, et les habitants des maisons détruites | Zone précise (rayon 3), puis le feu se propage d'un bâtiment à l'autre | Les fours : briqueteries et forges |
| **Séisme** | Les bâtiments, la tour, et les habitants des maisons détruites | Zone précise et large (rayon 5). La tour perd d'autant plus de solidité que l'épicentre est proche | Creuser la terre : puits de bitume et mines |
| **Orage** | La tour et les points hauts | Précise : le sommet d'abord, puis les bâtiments les plus hauts. La tour perd de la solidité et des incendies démarrent | La hauteur de la tour |

**Le type et le lieu se lisent dans la cité.**

- Le type est tiré au sort selon ce que la cité attire. Chaque type a un poids de base de 1, puis :
  - pluie de feu : +0,1 par four ;
  - séisme : +0,15 par puits ou mine ;
  - maladie : + la part des maisons pleines (0 à 1), +1 en cas de famine ;
  - orage : + étage / 25.
- Le lieu suit la même logique : 7 fois sur 10, la calamité vise ce qui l'attire (le quartier des fours, les puits, les maisons les plus serrées). 3 fois sur 10, un endroit au hasard.
- Le joueur peut donc prévoir où le danger est le plus probable, sans jamais en être sûr.

**Calamité repoussée.** Si les dégâts restent sous un seuil (par exemple moins de 5 % des habitants et moins de 5 points de solidité perdus), la calamité est repoussée et peut donner du butin (section 18).

**Idées pour plus tard**

| Calamité | Ce qu'elle touche | Portée |
|---|---|---|
| Fièvre des rives | Un métier : ceux qui travaillent au fleuve (pêcheurs, porteurs d'eau, fermiers des rives) | Diffuse, le long du fleuve |
| Accident de chantier | Les bâtisseurs, d'autant plus qu'ils sont nombreux | La tour |
| Sauterelles | Les fermes | Diffuse sur les champs |
| Crue du fleuve | Les bâtiments au bord de l'eau | Zone le long du fleuve |

Et aussi : sécheresse, tempête de sable, vents qui font vaciller la tour.

## 13. Se protéger

Quatre façons de se protéger, qui se complètent :

| | Quand | Où | Comment |
|---|---|---|---|
| **Prier** | Avant | Partout | Les prêtres font baisser la Menace (section 11) |
| **Résister** | Avant | Un quartier | Améliorer les bâtiments contre un type de calamité |
| **Combattre** | Pendant | Un rayon | Porteurs d'eau, guérisseurs, paratonnerres |
| **Réparer** | Après | Un rayon | Les maçons réparent la tour et les bâtiments |

### Les améliorations de bâtiments

- Chaque bâtiment peut recevoir **une seule** protection. Il faut donc choisir, quartier par quartier, contre quoi se protéger.
- On peut l'appliquer à tout un quartier d'un geste.
- Elle coûte des briques et du cuivre, et elle se voit sur le bâtiment.

| Protection | Contre | Effet | Sur quels bâtiments |
|---|---|---|---|
| Briques cuites | Pluie de feu | Dégâts du feu −50 %, et le feu ne passe plus par ce bâtiment | Tous |
| Socle renforcé | Séisme | Dégâts du séisme −50 % | Tous |
| Cour aérée | Maladie | La maladie se transmet deux fois moins à partir de cette maison | Maisons |

L'orage, lui, se combat avec les paratonnerres.

Exemple : les fours attirent la pluie de feu, donc le quartier des briqueteries a intérêt à être en briques cuites. Les maisons serrées du centre attirent la maladie : on leur donne des cours aérées, ou on les espace. Les bâtisseurs logent autour de la tour, là où frappent séismes et orages : un socle renforcé sur leurs maisons protège le rythme du chantier.

## 14. Embellir la cité : décorations et ensembles

Le joueur dessine sa cité. La façon d'agencer les bâtiments et les décorations donne des bonus, et c'est aussi ce qui la rend belle à regarder (pilier 5). Les décorations s'inspirent de Babylone : la Porte d'Ishtar et ses briques émaillées bleues, la Voie processionnelle qui menait à la grande ziggourat, les taureaux ailés gardiens, les palmeraies.

Chaque décoration et chaque ensemble appartient à une voie (section 18) : bannières et Voie processionnelle pour le Bâtisseur, taureau ailé et Parvis du temple pour le Prêtre, stèle des maçons, fontaine et Îlot pour le Maçon, palmeraie, briques émaillées et Rue des fours pour l'Artisan. Un ensemble formé compte comme une carte de sa voie.

### Les décorations

- Une décoration occupe 1 case. Elle coûte des ressources et prend de la place à la cité.
- Elle donne un bonus, dans un rayon de 3 cases, à **une sorte d'habitants** : ceux qui vivent ou travaillent dans ce rayon.
- Comme chacun loge près de son travail (section 7), placer une décoration revient à choisir qui en profite : des bannières près de la tour aident les bâtisseurs, un taureau ailé près du temple aide les prêtres.
- Un habitant ne profite que d'une décoration de chaque sorte : on ne gagne rien à en entasser dix au même endroit.
- Pendant le placement, le rayon et les habitants concernés s'affichent.
- Les calamités abîment les décorations comme les bâtiments.
- **Elles servent aussi à espacer la cité.** Le feu ne passe pas par une décoration, et la maladie ne la traverse pas. Un jardin entre deux rangées de maisons fait coupe-feu : on espace la cité avec de la beauté plutôt qu'avec du vide.

| Décoration | Pour qui | Bonus dans le rayon | Coût |
|---|---|---|---|
| Bannières de chantier | Bâtisseurs | Vitesse +10 % | Briques |
| Taureau ailé | Prêtres | Chaque prêtre compte pour 1,2 dans la ferveur | Briques et cuivre |
| Jardin des scribes | Habitants en formation | Formation 25 % plus rapide | Briques et nourriture |
| Palmeraie | Fermiers | Production +10 % | Nourriture |
| Mur de briques émaillées | Briquetiers et forgerons | Production +10 % | Briques et bitume |
| Stèle des maçons | Maçons | Réparation +10 % | Briques et cuivre |
| Fontaine | Tous les habitants | La maladie se transmet deux fois moins | Briques et cuivre |

### Les ensembles

- Certains agencements forment un **ensemble**, reconnu automatiquement, qui donne un bonus en plus.
- Pendant le placement, un aperçu montre l'ensemble qu'on est en train de former. Une fois formé, il s'illumine.
- Les ensembles se découvrent en jouant, et un carnet les garde.
- Regrouper rapporte, mais un regroupement brûle ou tombe malade d'un bloc : c'est le dilemme « serré ou espacé » qui revient.

| Ensemble | Forme | Bonus |
|---|---|---|
| Rue des fours | Au moins 3 briqueteries alignées | Chacune +15 %. Mais une pluie de feu qui touche la rue les touche toutes |
| Îlot | 4 maisons autour d'un jardin ou d'une fontaine | +1 habitant par maison, et la maladie y entre deux fois moins |
| Voie processionnelle | Une ligne d'au moins 6 décorations qui mène à la tour | Tous les bâtisseurs +10 % de vitesse, où qu'ils logent |
| Parvis du temple | Le temple entouré de décorations sur ses 4 côtés | La ferveur peut monter jusqu'à 30 au lieu de 25 |

## 15. Les présages

- Chaque calamité est annoncée **1 heure avant** : son type, la zone visée et sa force estimée. Les tours de guet et certaines reliques allongent ce délai.
- Si le joueur est là, il peut :
  - **Mobiliser** : des habitants rejoignent le métier qui protège. La production baisse jusqu'au passage de la calamité.
  - **Évacuer** la zone : les habitants sont à l'abri, les bâtiments non.
  - **Renforcer** : 30 briques x la force, pour 25 % de dégâts en moins (40 % avant la v0.12, plus que la cible ci-dessous).
- S'il n'est pas là, les défenses agissent seules. À partir du niveau 2 des veilleurs, la mobilisation se fait automatiquement.
- Dans la version appli, une notification avec un bouton permet de réagir sans ouvrir le jeu : « Orage dans 1 h, fort. [Mobiliser] ».
- **Être là aide, mais la préparation compte plus.** Un joueur absent mais bien préparé doit s'en sortir à peu près aussi bien qu'un joueur présent mal préparé. Cible d'équilibrage : réagir en direct améliore le résultat de 25 % au plus.

## 16. L'absence et le retour

- Pendant l'absence, la production continue jusqu'au plafond de stockage, le chantier avance selon le nombre de bâtisseurs tant qu'il y a des matériaux, les formations se terminent, et les calamités frappent.
- **Les mêmes règles s'appliquent, que le joueur soit là ou non.** Pas de règle spéciale pour un présage « pas vu » : elle pousserait à ne pas ouvrir le jeu pendant un présage.
- **Filet de sécurité**, toujours actif : une calamité ne retire jamais plus de 25 points de solidité, ni plus de 15 % des habitants.
- Avant de partir, le joueur lance ses formations de bâtisseurs ou de prêtres. C'est sa décision pour la nuit : « je laisse monter la tour, ou je mets la cité en prière ? »
- Les bonus d'étage gagnés pendant l'absence s'accumulent. On les choisit au retour, et le chantier ne les attend pas.
- Au retour, un **résumé** qui explique ce qui a marché : « Pendant ton absence : 2 étages, 1 séisme repoussé (le socle renforcé du quartier des puits a tenu), 1 maladie (6 morts), solidité 82 sur 110 ». Puis le butin à ouvrir.
- Notifications (version appli) : présage, étage terminé, stockage plein, palier atteint.

## 17. La solidité de la tour

C'est la jauge qui décide de la fin de la partie.

- Elle se compte en points : **30 au départ**, et jusqu'à 150 avec le bonus permanent Fondations (section 19). C'est le premier levier pour tenir plus longtemps d'une partie à l'autre.
- Elle baisse quand une calamité touche la tour : surtout les séismes et les orages, parfois la pluie de feu. Plus la Menace est haute, plus chaque coup fait mal.
- Elle remonte grâce aux maçons, qui réparent en continu en consommant des briques, à l'action Renforcer et à certaines reliques.
- À 0, la tour **chancelle** : le chantier s'arrête. Si une autre calamité la touche avant qu'elle soit remontée à 15 points, elle s'effondre : c'est la **Dispersion** (section 19). Sinon, elle est sauvée. Le joueur qui revient a donc une chance de la sauver.

La tension vient de là : monter vite donne une tour haute mais fragile. Consolider (plus de maçons, de prêtres, de protections) ralentit le chantier mais permet de tenir plus longtemps.

### Valeurs de départ

| Calamité | Dégâts sur la tour, à force x1 | Ce qui protège la tour |
|---|---|---|
| Séisme | 12 points, réduits selon la distance à l'épicentre (de 20 à 100 % des dégâts) | Contreforts (maçons niv. 3) : −30 % |
| Orage | 8 points | Paratonnerre au sommet (forgerons niv. 3) : −50 % |
| Pluie de feu | 4 points, seulement si la zone touche la tour (3 fois sur 10) | Porteurs d'eau près de la tour |
| Maladie | Aucun | |

- Les dégâts sont multipliés par la force de la calamité (section 11), puis plafonnés à 25 points par coup (section 16).
- Réparation : 0,4 point par heure et par maçon, **2 points par heure au plus** (la place manque sur les échafaudages). Quand la tour chancelle, les maçons travaillent deux fois plus vite : on a une vraie chance de la sauver avant le séisme suivant.
- Avant la v0.12 : 0,06 point par heure et par maçon. Une loge rendait 1 point entre deux séismes, et aucune tour n'était jamais sauvée. Sans plafond, à l'inverse, une grande cité réparait tout entre deux séismes et la tour ne tombait plus.

### Ce que dit la simulation

Joueur absent (aucune réaction aux présages), sans reliques ni bonus d'étage. Paratonnerre au sommet dès le jour 1, contreforts dès le jour 2, 5 % de maçons. Mêmes hypothèses que la simulation de la section 11. 120 parties par ligne.

| Façon de jouer (bâtisseurs / prêtres) | Nouveau joueur : chute | Nouveau joueur : étage max | Bonus permanents au niveau 5 : chute | Niveau 5 : étage max | Niveau 5 : Héritage par jour |
|---|---|---|---|---|---|
| Ambitieux (30 % / 0 %) | jour 1,1 | 24 | jour 2,2 | 43 | 615 |
| Pressé (20 % / 5 %) | jour 1,2 | 28 | jour 2,8 | 47 | **735** |
| Équilibré (15 % / 10 %) | jour 1,3 | 30 | jour 3,7 | **48** | 595 |
| Prudent (8 % / 20 %) | jour 2,3 | **33** | jour 5,8 | 47 | 340 |

Ce qu'on en tire :

- **Au début, on ne tient pas longtemps** : un peu plus d'une journée, vers l'étage 25 à 30. Avec des bonus permanents au niveau 5, les parties durent 2 à 6 jours et montent vers l'étage 45.
- **Aucune façon de jouer ne gagne sur tout.** Le pressé gagne le plus d'Héritage par jour, l'équilibré fait le meilleur record une fois les bonus montés, et l'ambitieux n'est le meilleur nulle part. Le prudent fait le meilleur record au tout début, mais l'usure le rattrape ensuite.
- **Le hasard compte, sans tout décider.** Une même façon de jouer peut tomber deux fois plus tôt ou plus tard que la médiane.
- **Arrêter de bâtir ne mène nulle part.** Ça ne rapporte plus d'Héritage, qui dépend de l'étage max, et l'usure finit par faire tomber une tour immobile. Les fissures ne sont pas nécessaires (question 2 de la section 21).

## 18. Les bonus d'étage et les reliques

La progression récompense le joueur à deux rythmes : un petit bonus à chaque étage, une relique à chaque palier.

### Les voies

Pour que plusieurs stratégies existent vraiment, chaque bonus d'étage, chaque relique, chaque décoration et chaque ensemble appartient à une **voie**. Se concentrer sur une voie débloque des effets forts. Le joueur choisit sa voie au début de chaque partie, c'est sa vocation (section 19). Les cartes proposées et la façon dont il construit sa cité peuvent ensuite l'amener à en mêler deux.

| Voie | Son idée | Son profil (simulation ci-dessous) |
|---|---|---|
| **Bâtisseur** | Monter vite | Parties courtes, beaucoup d'Héritage par jour |
| **Artisan** | Produire plus, construire moins cher | Parties courtes, beaucoup d'Héritage par jour |
| **Prêtre** | Éloigner le malheur | Parties longues et régulières |
| **Maçon** | Encaisser | Parties longues, meilleur record, mais très variables |

**Les paliers de voie.** Avoir 5, 12 puis 20 cartes d'une même voie débloque ses effets :

| Voie | 5 cartes | 12 cartes | 20 cartes |
|---|---|---|---|
| Bâtisseur | Le chantier accueille 90 bâtisseurs au lieu de 60 | L'élan est divisé par deux | Étages 20 % plus rapides |
| Artisan | Production +15 % | Étages 20 % moins chers | Réparation +30 % (les matériaux en trop servent aux maçons) |
| Prêtre | Ferveur max +10 | Une calamité sur 4 est détournée et ne frappe pas | Chaque prêtre compte 1,5 fois, ferveur max encore +10 |
| Maçon | Une calamité ne retire jamais plus de 20 points à la tour | Réparation +20 % | Une fois par partie, la tour chancelle sans tomber : elle remonte à 30 points |

**Ce qui compte comme une carte**
- Chaque bonus d'étage choisi.
- Chaque **ensemble** formé dans la cité (section 14) : la Voie processionnelle compte pour le Bâtisseur, le Parvis du temple pour le Prêtre, la Rue des fours pour l'Artisan, l'Îlot pour le Maçon. La façon de construire sa cité nourrit donc sa voie.
- Aucun effet de voie ne touche l'usure : les parties restent bornées.

**Ce qui pousse à changer de voie d'une partie à l'autre**
- **Les cartes proposées** : à chaque étage, 3 cartes de 3 voies différentes, tirées au hasard.
- **La relique de départ** (1 parmi 3) et les reliques des paliers, qui appartiennent elles aussi à une voie.
- **La carte du monde** : beaucoup d'argile appelle l'Artisan, beaucoup de gisements de bitume le Bâtisseur, beaucoup de rocaille (cuivre pour les améliorations) le Maçon.

### Les bonus d'étage

- À chaque étage terminé, on choisit **1 carte parmi 3**, chacune d'une voie différente.
- Chaque carte a un **petit effet** : quelque chose de ponctuel, ou un bonus d'environ 1 %. La vraie puissance vient des paliers de voie. Sinon, les cartes s'empilent trop : en simulation, l'ancienne Humilité (Menace −2, cumulable sans limite) faisait durer les parties 15 jours.
- Ils durent jusqu'à la fin de la partie et ne prennent pas d'emplacement.
- Les premiers étages vont vite, donc les choix sont nombreux au début et plus rares ensuite, quand chaque étage prend des heures.

| Carte | Voie | Effet |
|---|---|---|
| Bras solides | Bâtisseur | Bâtisseurs +1 % de vitesse |
| Recrues | Bâtisseur | 3 ouvriers deviennent bâtisseurs tout de suite, au niveau du chantier |
| Mortier frais | Bâtisseur | L'étage en chantier coûte 30 % de moins |
| Fours chauds | Artisan | Production +1 % |
| Greniers pleins | Artisan | La nourriture remplit les greniers |
| Livraison | Artisan | Briques et bitume remplissent les entrepôts (remplace Don des artisans tant qu'il n'y a pas de décorations) |
| Vocations | Prêtre | 2 ouvriers deviennent prêtres tout de suite, au niveau du temple |
| Bénédiction | Prêtre | La prochaine calamité est 20 % moins forte |
| Humilité | Prêtre | Menace −1, dans la limite de la ferveur max |
| Maçonnerie | Maçon | Solidité de la tour +5 points |
| Pierre de taille | Maçon | Solidité max de la tour +1 point |

### Ce que dit la simulation

Joueur avec tous les bonus permanents au niveau 5, absent (aucune réaction aux présages). 150 parties par ligne. Les ensembles de la cité comptent pour 2 cartes de la voie suivie.

| Stratégie | Chute, en médiane | 1 partie sur 10 tombe avant / tient après | Étage max | Héritage par jour |
|---|---|---|---|---|
| Voie du Bâtisseur | jour 3,1 | jour 1,7 / jour 4,4 | 49 | **783** |
| Voie de l'Artisan | jour 3,3 | jour 2 / jour 5,2 | 49 | **783** |
| Voie du Prêtre | jour 7,8 | jour 5,7 / jour 10,1 | 53 | 511 |
| Voie du Maçon | jour 8,8 | jour 5,6 / jour 16,4 | **56** | 637 |
| Deux voies (Bâtisseur et Maçon) | jour 4,9 | jour 3,1 / jour 8 | 52 | 743 |
| Sans voie (cartes au hasard) | jour 4,1 | jour 2,1 / jour 6,5 | 50 | 723 |

Ce qu'on en tire :

- **Plusieurs stratégies tiennent la route**, chacune avec son profil : le Bâtisseur et l'Artisan pour l'Héritage rapide, le Maçon pour le record, le Prêtre pour la régularité. Mélanger deux voies donne un bon compromis.
- **Se concentrer paie** : jouer sans voie reste possible, mais n'est le meilleur nulle part.
- **Avec les bonus d'étage de la v0.8, ce n'était pas le cas.** Prendre un peu de tout donnait de loin le plus d'Héritage par jour (1 013), et l'Humilité cumulée faisait durer les parties 15 jours.
- **À surveiller** :
  - le Bâtisseur et l'Artisan ont presque le même profil, il faudra les différencier ;
  - le Prêtre gagne le moins d'Héritage par jour ;
  - le Maçon est très variable (de 5 à 16 jours).
  - Les ensembles, les décorations et les reliques ne sont simulés que de façon grossière.

### Les reliques

Comme le butin d'un hack'n'slash, elles changent les règles de la partie en cours. Elles disparaissent à la dispersion.

**Rareté** : commune (gris), rare (bleu), épique (violet), légendaire (or). Certaines sont **maudites** (rouge) : très puissantes, mais avec un revers.

**Comment on les obtient**

- **Paliers** : tous les 5 étages, on choisit 1 relique parmi 3.
- **Butin** : chaque calamité repoussée a une chance de donner une relique. Plus elle était forte, meilleure est la rareté.

**Emplacements limités** : 6 au départ, plus avec l'Héritage. Quand c'est plein, il faut en sacrifier une. C'est là que naissent les vrais choix de build.

#### Exemples

Chaque relique appartiendra à une voie : par exemple le Sceau de l'architecte au Bâtisseur, la Tablette des remèdes au Prêtre, les Fondations profondes au Maçon, les Fours jumeaux à l'Artisan.

| Relique | Rareté | Effet |
|---|---|---|
| Mortier de bitume pur | Commune | Étages : -15 % de bitume |
| Moules à briques | Commune | Briqueteries +20 % |
| Canaux d'irrigation | Commune | Fermes au bord du fleuve +30 % |
| Sandales du messager | Commune | Présages 30 min plus tôt |
| Jarres scellées | Commune | Stockage +50 % |
| Hymnes de Shinéar | Commune | Les prêtres se forment deux fois plus vite |
| Sceau de l'architecte | Rare | Bâtisseurs +25 % de vitesse |
| Chantier silencieux | Rare | L'élan est divisé par deux |
| Tablette des remèdes | Rare | Rayon des guérisseurs +2 cases |
| Fils de l'Euphrate | Rare | Porteurs d'eau deux fois plus efficaces à moins de 5 cases du fleuve |
| Chants de chantier | Rare | Chaque étage terminé rend 3 points de solidité |
| Fours jumeaux | Rare | Une Rue des fours se forme dès 2 briqueteries alignées |
| Fondations profondes | Épique | Les séismes abîment la tour deux fois moins |
| Cuivre de Magan | Épique | Rayon des paratonnerres doublé |
| Mortier vivant | Épique | La tour regagne 1 point de solidité par heure, même sans maçons |
| Autel du sommet | Épique | La ferveur peut monter jusqu'à 40 au lieu de 25 |
| Échafaudage céleste | Légendaire | Une fois par partie, la tour refuse de tomber : elle reste debout et regagne 30 points de solidité |
| Faisons-nous un nom | Légendaire | +50 % d'Héritage à la fin de la partie |
| Ziggourat d'or | Légendaire | Chaque palier rend toute la solidité |
| Jardins suspendus | Légendaire | Rayon des décorations doublé |
| Orgueil de Nimrod | Maudite | Étages 40 % moins chers, calamités 25 % plus fréquentes |
| Tour de pierre | Maudite | La tour perd deux fois moins de solidité, mais les étages coûtent 50 % de plus |
| Pacte du feu | Maudite | Immunisé à la pluie de feu, mais deux fois plus d'éclairs |
| Ventre affamé | Maudite | Population deux fois plus rapide, consommation +50 % |

**Exemple de combo** : Orgueil de Nimrod + Fondations profondes + Sceau de l'architecte. La tour monte très vite et encaisse les séismes, mais la cité vit sous une pluie de calamités.

## 19. La Dispersion et l'Héritage (bonus permanents)

**Quand ?** Quand la tour s'effondre, ou quand le joueur choisit de « disperser le peuple » parce qu'il sent qu'il ne montera plus. Si la population tombe à zéro, la tour est abandonnée et la partie s'arrête aussi.

**Ce qu'on gagne** : de l'**Héritage**, calculé sur l'étage le plus haut atteint, avec un petit bonus par calamité repoussée.

Formule de départ : **Héritage = 10 x 1,12^étage max**. Étage 15 : 55. Étage 30 : 300. Étage 40 : 930. Étage 50 : 2 890.

- Chaque étage rapporte 12 % de plus que le précédent, comme il demande 12 % de temps en plus. Chaque jour de plus dans une partie rapporte donc au moins autant que le précédent.
- Avec l'ancienne formule (étage max x (1 + étage max / 20)), disperser son peuple au bout d'un jour rapportait deux fois plus d'Héritage par jour que tenir 5 jours. Le jeu aurait poussé à recommencer chaque jour, à l'opposé des parties de plusieurs jours.
### Les bonus permanents

L'Héritage s'investit dans des bonus permanents, qu'on améliore niveau par niveau (de 1 à 10). Ils restent d'une partie à l'autre : c'est ce qui permet d'aller plus loin à chaque partie.

**Prix du niveau k** : 40 x 1,7^(k−1), soit 40, 68, 116, 197, 334, 568, 966, 1 640, 2 790 et 4 740. Un bonus au niveau 10 coûte environ 11 500 au total.

**Le tronc commun**, utile quelle que soit la voie :

| Bonus | Effet par niveau | Au niveau 10 |
|---|---|---|
| Fondations | Solidité de la tour +12 points | 150 points au lieu de 30 |
| Mortier sacré | Dégâts sur la tour −4 % | −40 % |

**Une branche par voie**, avec 3 bonus chacune : une tradition, un bonus principal, et sa propre façon de tenir, pour qu'aucune branche ne soit un piège.

| Voie | Tradition | Bonus principal | Sa façon de tenir |
|---|---|---|---|
| Bâtisseur | 1 carte Bâtisseur au départ tous les 2 niveaux | Bâtisseurs aguerris : vitesse du chantier +5 % | Échafaudages : chaque étage terminé rend 0,3 point de solidité |
| Artisan | 1 carte Artisan au départ tous les 2 niveaux | Artisans : production +5 % | Peuple nombreux : +10 habitants au départ, croissance +10 % |
| Prêtre | 1 carte Prêtre au départ tous les 2 niveaux | Prières anciennes : chaque prêtre compte 5 % de plus, ferveur max +2 | Présages : calamités 2 % moins fortes |
| Maçon | 1 carte Maçon au départ tous les 2 niveaux | Maçons des anciens : réparation +5 % | Pierre d'angle : une calamité retire au plus 0,5 point de moins (20 au niveau 10) |

Les effets indiqués sont par niveau.

**La vocation.** Au début de chaque partie, le joueur découvre la carte du monde, puis choisit la voie de son peuple. Seuls le tronc commun et la branche de cette voie s'appliquent pendant la partie. La relique de départ (1 parmi 3) est tirée dans cette voie. Les cartes d'étage peuvent ensuite l'amener à mêler deux voies.

Autres bonus permanents prévus, pas encore simulés :
- métiers qui démarrent à un niveau de maîtrise plus haut ;
- présages plus longs, mobilisation automatique, prêtres déjà formés au départ ;
- emplacements de reliques en plus, meilleures chances de rareté, relancer un choix de palier ;
- nouvelles reliques et nouvelles décorations.

### Ce que dit la simulation

Cinq manières de progresser sur 90 jours de jeu, 16 progressions simulées pour chacune. Le joueur suit sa voie à chaque partie, et achète d'abord les niveaux les moins chers du tronc commun et de sa branche. Il est absent (aucune réaction aux présages), et ses ensembles comptent pour 2 cartes de sa voie.

| Manière de progresser | Jour 7 | Jour 30 | Jour 90 | Record à 90 jours | Héritage par jour |
|---|---|---|---|---|---|
| Approfondir le Bâtisseur | étage 45, parties de 3 jours | 49 (3,9 j) | 51 (5,1 j) | 53 | 608 |
| Approfondir l'Artisan | 44 (3 j) | 48 (3,8 j) | 52 (5 j) | 52 | **646** |
| Approfondir le Prêtre | 46 (4,3 j) | 50 (5,7 j) | 52 (6,6 j) | 53 | 500 |
| Approfondir le Maçon | 48 (4,7 j) | 54 (8,9 j) | 54 (9,4 j) | **60** | 473 |
| Varier : une voie différente à chaque partie | 48 (5,2 j) | 48 (4,9 j) | 50 (6,7 j) | 56 | 480 |

Ce qu'on en tire :

- **Plusieurs manières de progresser tiennent la route, sans piège.** L'Artisan et le Bâtisseur rapportent le plus d'Héritage par jour, le Maçon fait le meilleur record avec de longues parties, et varier donne un bon record sans s'enfermer dans une voie.
- **La vocation est indispensable.** Sans elle, tous les bonus s'appliquaient à chaque partie. Tout acheter un peu dominait alors (834 d'Héritage par jour, record 62), car les prix qui montent vite rendent les premiers niveaux bon marché. Avec la vocation, se spécialiser devient rentable.
- **Au début, on ne tient pas longtemps** : la première partie dure 1,3 à 2,2 jours selon la voie, et monte vers l'étage 28 à 36.
- **L'usure doit accélérer** (section 11). Avec +10 de Menace par jour, le Maçon tenait des parties de 18 à 25 jours. Avec l'usure accélérée, toutes les parties restent sous 10 jours.
- **Le Prêtre ne doit pas trop prier.** Avec 20 % du peuple en prière, il gagnait seulement 380 d'Héritage par jour. Avec 14 %, il en gagne 500.
- **Les progrès ralentissent** après le premier mois : de 1 à 4 étages entre le jour 30 et le jour 90. Il faudra relancer l'intérêt à ce moment-là : nouveaux bonus, civilisations (section 23), lieux (section 24).

Ancienne version (v0.8), pour mémoire : 7 bonus sans branches. Répartir ses achats était la seule bonne manière de progresser, et miser d'abord sur la vitesse ou la prière bloquait le joueur vers l'étage 32 à 40 pendant des semaines.

**Début de partie** : nouvelle carte, choix de la vocation, puis d'une relique de départ parmi 3 dans cette voie.

## 20. Interface (portrait)

- **Écran principal** : la cité en vue isométrique, plein écran, avec la tour au centre. En haut : ressources, population, étage, solidité de la tour, Menace. En bas : Construire, Peuple, Tour, Reliques.
- **Peuple** : former des bâtisseurs ou des prêtres et améliorer le chantier ou le temple, avec la Menace et sa décomposition juste à côté, et les bâtisseurs qui attendent des matériaux. En dessous, les priorités par métier pour affiner.
- **Étage terminé** : 3 cartes de bonus. Pendant une absence, elles s'empilent et se choisissent au retour.
- **Présage** : un bandeau avec le compte à rebours et les 3 actions.
- **Résultat d'une calamité** : une carte qui reste jusqu'au toucher, avec ce qui est perdu, la solidité de la tour et un ou deux conseils (« Renforcer pendant le présage retire 25 % des dégâts »).
- **Ruines** : un bâtiment détruit laisse des ruines au sol. Les toucher propose de le rebâtir au même endroit. Bâtir par-dessus les déblaie.
- **Record** : l'étage le plus haut, gardé pour chaque rythme, affiché à la chute et dans le panneau Tour.
- **Palier** : 3 cartes de reliques aux couleurs de leur rareté.
- **Dispersion** : récap de la partie, Héritage gagné, puis l'écran des améliorations.

## 21. Questions ouvertes

Ma recommandation est entre parenthèses.

1. **4 ressources ou 3.** On pourrait supprimer le cuivre et faire les paratonnerres en bitume. *(Garder 4 : le cuivre sert maintenant aussi aux améliorations de bâtiments.)*
2. **Les fissures.** Un quart des dégâts subis par la tour abaisseraient pour de bon sa solidité maximale. Les maçons répareraient jusqu'à ce plafond, et seuls les paliers et quelques reliques le remonteraient. *(Non, d'après la simulation de la section 17 : les parties finissent seules pour qui continue de bâtir, et arrêter de bâtir ne rapporte plus d'Héritage.)*
3. **Disperser en bon ordre.** Une dispersion volontaire rapporterait un bonus d'Héritage égal au quart de la solidité restante, comptée en part du maximum : une tour à 80 % de son maximum rapporte +20 %. *(Oui : ça crée un vrai pari en fin de partie, un étage de plus ou partir pendant que la tour tient.)*
4. **Une première chute écrite d'avance.** Dans la première partie, une prophétie annoncerait dès le départ un Grand Séisme vers l'étage 15, prévu pour abattre la tour. *(Pas dans la première partie : avec une tour de 30 points au départ, elle tombe d'elle-même en un peu plus d'une journée, vers l'étage 25. Mais oui dans le prologue, qui doit tomber en 20 minutes : section 3.)*
5. **Le coût de la formation.** Former un bâtisseur ou un prêtre coûterait-il des ressources, en plus du temps ? *(Non pour commencer : le temps de formation et le travail perdu suffisent. À revoir si on forme trop facilement.)*
6. **Annoncer les prochaines calamités longtemps à l'avance.** *(Non : la prédiction vient de la lecture de la cité, et le présage d'une heure suffit.)*
7. **La maîtrise s'apprend surtout face aux calamités**, et monter de niveau coûte des outils en cuivre. *(À tester.)*
8. **Fuir ou combattre** : évacuer et mobiliser s'excluraient dans une même zone. *(Oui, mais après le prototype.)*
9. **Calamité repoussée** : trois résultats (repoussée, contenue, subie) au lieu d'un seuil à 5 %. *(Oui.)*
10. **Monétisation.** Jeu payant, pubs récompensées, cosmétiques ? *(À trancher plus tard, mais jamais de puissance à acheter.)*
11. **Classement et lieux.** Une tour de la semaine, la même carte pour tous, ne marche pas : une semaine dure à peu près une partie (section 25). Proposition : des lieux, chacun avec ses contraintes, sa carte renouvelée chaque mois et son classement (section 24). *(À voir. Plus tard, utile pour donner envie de revenir.)*
12. **Plusieurs manières de progresser entre les parties.** Aujourd'hui, répartir ses achats est la seule bonne façon de faire (section 19). Proposition : un tronc commun de bonus de survie (Fondations, Mortier, Maçons) et une branche de bonus par voie, qui la rend plus forte et débloque ses cartes et ses reliques. Le joueur choisit quelle voie approfondir, et chaque branche donne aussi un peu de survie à sa manière, pour qu'aucune ne soit un piège. *(Fait en v0.10 et simulé : tronc commun, une branche par voie, et la vocation choisie à chaque partie, section 19.)*
13. **Promouvoir les habitants déjà formés.** Quand on améliore le chantier ou le temple, les habitants déjà formés gardent-ils leur niveau, ou montent-ils avec le bâtiment ? *(Ils gardent leur niveau. Le joueur peut les promouvoir : ils repartent en formation pour la différence de temps, sans travailler. C'est lui qui choisit quand.)*
14. **Le format sur plusieurs jours plaira-t-il ?** Des jeux comparables marchent : The Tower (une tour qui encaisse jusqu'à tomber, puis des bonus permanents), les contrats de plusieurs jours d'Egg, Inc., les idle games à prestige. Mais chez eux, les longues parties viennent après des parties courtes. Le vrai risque est la première session, d'où le prologue (section 3) et les formations rapides du niveau 1 (section 9). *(À vérifier par le test en temps réel, section 22.)*

## 22. Premier prototype (quand on y sera)

- Carte 30x30 générée en vue isométrique, graphismes simples
- Des habitants qui marchent, des porteurs vers le chantier, un étage qui monte progressivement, pour tester le pilier 5
- 4 ressources, une dizaine de bâtiments, tous les métiers de la section 9
- Le prologue (section 3)
- La formation des bâtisseurs et des prêtres, avec les 3 niveaux du chantier et du temple, la Menace et sa décomposition
- Les maisons détruites qui tuent une partie de leurs habitants
- Les bonus d'étage et les 4 voies, avec leurs paliers
- 5 décorations et 3 ensembles
- Les 4 calamités avec ce qui les attire, et la solidité de la tour
- Les 3 améliorations de bâtiments
- Les présages et les 3 actions
- 15 reliques, paliers et butin
- Dispersion, Héritage, le tronc commun et les 4 branches de bonus permanents (section 19), la vocation
- Simulation de l'absence et mode temps accéléré
- Les notifications de présage et de tour qui chancelle : le format en dépend, son test aussi
- Pas encore : civilisations, lieux, autres notifications, sons, graphismes finaux, monétisation

### Tester le format

Les simulations valident l'équilibrage, pas l'envie de revenir. Il faut donc tester le format tôt, en temps réel (le temps accéléré seulement dans le prologue), avec 15 à 30 testeurs pendant 2 semaines. On mesure :

- combien reviennent le lendemain, et le lendemain de leur première chute ;
- combien de sessions ils font par jour, et combien de temps elles durent ;
- comment ils réagissent à une chute arrivée pendant leur sommeil.

Sans les notifications, ce test sous-estimerait les retours.

## 23. Plus tard : les civilisations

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

## 24. Plus tard : les lieux et le classement

Piste à valider (question 11 de la section 21).

Un lieu est une carte avec ses propres contraintes et son propre classement de l'étage max. On le choisit au début d'une partie, quand on veut : personne n'a besoin de commencer en même temps que les autres.

- Chaque lieu a son type de terrain et une contrainte, qui poussent vers une voie (section 18). Ça aide aussi à différencier le Bâtisseur et l'Artisan.
- Les lieux se débloquent avec l'Héritage : du contenu nouveau pour relancer l'intérêt vers le premier mois (section 19).
- Les lieux les plus durs rapportent plus d'Héritage.
- Les parties normales restent sur une carte au hasard.

| Lieu | Terrain | Contrainte | Voie favorisée |
|---|---|---|---|
| Marais de l'Euphrate | Beaucoup de fleuve et d'argile | Maladie 2 fois plus fréquente | Artisan |
| Sources de Hit | Beaucoup de gisements de bitume | Le feu se propage 2 fois plus vite | Bâtisseur |
| Monts du Zagros | Rocaille partout, peu de terres fertiles | Séismes 2 fois plus fréquents | Maçon |
| Désert de Syrie | Peu de fleuve | Présages de 30 min seulement | Prêtre : on n'a pas le temps de réagir, il faut prévenir |

Les sources de Hit, sur l'Euphrate, étaient célèbres pour leur bitume dans l'Antiquité.

**Une carte renouvelée chaque mois.** La carte d'un lieu est générée à partir d'une graine commune, la même pour tout le monde pendant un mois.

- Pourquoi pas une carte fixe : au bout de quelques semaines, les meilleurs joueurs partageraient leur plan de cité, et le classement récompenserait celui qui le copie le mieux. Et le pilier 2 veut une carte générée.
- Pourquoi un mois : on y fait 5 à 10 parties, donc une partie en cours ne gêne personne.

**Les ligues.** Un joueur qui a tous ses bonus permanents bat toujours un nouveau. Le classement se fait donc par ligue, selon le nombre de niveaux de bonus permanents achetés.

## 25. Idées mises de côté

- **La base qui s'élargit.** La base de la tour grandirait en montant (3x3, puis 5x5, 7x7...) et grignoterait la cité. Bonne idée pour la contrainte d'espace, mais trop complexe pour l'instant.
- **La confusion des langues.** En jauge de fin de partie ou en calamité ponctuelle : retirée.
- **Une protection spéciale pour les présages « pas vus ».** Remplacée par des règles identiques pour tous et un filet de sécurité (section 16).
- **Trois attitudes de la cité (Orgueil, Équilibre, Piété).** Remplacées par la formation des bâtisseurs et des prêtres.
- **Un dieu à prier par type de calamité.** Remplacé par une ferveur unique. La protection contre un type précis passe par les améliorations de bâtiments.
- **Un élan et une ferveur qui bougent lentement** (v0.4). Remplacés par le temps de formation, plus simple à comprendre : l'anticipation vient de là.
- **Une calamité qui fait retomber la ferveur de moitié** (v0.4). Trop punitif en simulation : avec 20 % de la population en prière, la ferveur restait autour de 10.
- **Des décorations sans bonus**, juste pour le plaisir de décorer. Pas pour l'instant : toutes les décorations donnent un bonus.
- **Un bonus pour chaque bâtiment collé à un bâtiment identique** (proposition de la v0.4). Remplacé par les ensembles, plus lisibles et plus variés.
- **Des bonus d'étage forts et cumulables sans limite, classés en vitesse, économie et sécurité** (v0.8). En simulation, prendre un peu de tout dominait, et l'Humilité cumulée cassait la durée des parties. Remplacés par les voies.
- **L'Héritage = étage max x (1 + étage max / 20)** (jusqu'à la v0.6). En simulation, il poussait à recommencer une partie chaque jour.
- **Une durée d'étage qui grossit moins vite que son coût** (v0.4). En simulation, les matériaux devenaient le seul frein et le nombre de bâtisseurs ne comptait plus.
- **Une tour de la semaine**, la même carte pour tous en même temps. Une semaine dure à peu près une partie : un joueur en pleine partie le lundi devrait abandonner sa tour ou rater la semaine. Remplacée par les lieux (section 24).
- **Une formation des prêtres plus longue qu'un présage (3 h), et la maîtrise pour les bâtisseurs et les prêtres.** Remplacées par les niveaux du chantier et du temple (section 9). La force fixée au début du présage et l'intervalle tiré au hasard gardent le pari de l'anticipation.

## 26. Direction artistique et technique

Choix du 4 décembre 2026.

**Le rendu : une 3D stylisée vue de dessus.** Ce qui rend le jeu beau, c'est surtout la lumière, les ombres, les particules et le passage du jour à la nuit. En 3D, le moteur s'en charge pour tous les éléments, et tout reste cohérent, même une pièce ajoutée plus tard. La 3D permet aussi la caméra qui tourne lentement autour de la tour (mode contemplation, section 5).

**La tour est ronde, avec une rampe en spirale** : la silhouette de Babel que tout le monde reconnaît, sur l'icône comme sur l'écran verrouillé. Chaque étage est un tambour un peu plus étroit que celui du dessous. La base est large (9,6 m) et le sommet est fin, 1,4 m quelle que soit la hauteur : à chaque nouvel étage, la pente se redresse un peu, pour qu'une tour très haute ait toujours un gros pied (choix du 8 décembre 2026, sommet affiné le 13 décembre). Le pied s'évase en plus, et cet évasement s'efface doucement sur une quinzaine d'étages : on voit le pied rétrécir même à 100 étages, sans cassure.

**Produire les visuels sans graphiste**

- Les bâtiments (maisons, temple, fours, grenier, tour) sont construits avec des formes simples directement dans le moteur, en suivant les planches de la bible. Une maison, c'est une dizaine de blocs et environ 200 triangles. Ses variantes (à étage, abîmée, améliorée) sont de simples réglages, et le code construit la tour étage par étage.
- L'IA 3D (Hunyuan3D, Tripo) et les kits payants (autour de 20 $) servent seulement pour ce qui est organique ou compliqué : habitants, palmiers, jarres, grue, lions de la frise. Testé le 4 décembre sur la maison : la forme est bonne, mais le modèle sort à 300 000 triangles et sans couleurs, donc inutilisable tel quel pour un bâtiment (`art/tests/maison-3d/`).
- Gemini produit les textures (briques émaillées, rosaces, bannières) et toute la 2D : interface, icônes, cartes de bonus, reliques, illustrations.
- Avant de produire quoi que ce soit, une bible visuelle de 10 à 15 images générées fixe la palette et l'ambiance.
- Le style (choisi le 4 décembre) : du low-poly minimaliste aux formes nettes, avec peu de détails, facile à afficher sur un téléphone, où la lumière et les ombres se lisent bien. La tour reste l'élément le plus riche. On y ajoute l'atmosphère d'un rendu peint : flou de profondeur façon maquette, brume vers l'horizon, halos autour des lumières, particules (poussière, braises, lucioles).
- Approximatif plutôt que précis : l'œil complète le reste. Dans la cité de l'appli, les bâtiments et la tour font de vraies ombres portées depuis le 9 décembre 2026 (référence `art/bible/04-minimal/heros-v2-jour.jpg`) : une image de la cité vue du soleil, refaite seulement quand la ville change ou que le soleil tourne (`game/scripts/kingdom/sun_map.gd`), pas les ombres de Godot. Le reste (habitants, palmiers lointains, pied des murs) garde des taches douces. Les formes sont arrondies et simplifiées. C'est plus joli, plus minimaliste et bien plus léger pour le téléphone.
- Les briques émaillées de Babylone (bleu lapis, or, terre cuite) : sobres dans la cité, riches sur la tour, le temple et l'interface, pour que le feu, la foudre et la maladie restent lisibles.
- Les images de la bible sont dans `art/bible/`, générées par `tools/gemini-image.mjs`. Les références du style minimaliste sont `04-minimal/heros-v3-jour.jpg`, `heros-v3-nuit.jpg`, `maison.jpg` et `habitants.jpg`. Les autres dossiers gardent les étapes de recherche.

**Le moteur : Godot 4, à confirmer par le prototype visuel.** Gratuit, natif sur Android et iOS. Unity reste la solution de repli si les performances ne suivent pas.

**L'écran verrouillé animé, sur Android seulement.** Le jeu sert aussi de fond d'écran animé : la tour et la cité y vivent, mises à jour en différé. Sur iPhone, aucune app ne peut changer le fond d'écran, donc le jeu y existe sans cette fonction.

**Le prototype visuel, commencé le 4 décembre.** La tour, 300 habitants, le jour et la nuit, des particules, sur un Android milieu de gamme. Il doit tenir au moins 30 images par seconde sans faire chauffer le téléphone. Il valide le moteur avant le premier prototype de jeu (section 22).
- Il est devenu le jeu, dans `game/` (Godot 4.7), avec le rendu Compatibilité : le seul qui permet le fond d'écran animé, et le plus léger sur les téléphones modestes. Le flou de maquette est fait maison, ce rendu n'en ayant pas.
- On le teste sur plusieurs téléphones, du haut de gamme aux plus modestes. Un bouton « Mesurer » et des interrupteurs (ombres, flou, lueur, habitants, résolution) montrent ce que coûte chaque effet.
- La démo visuelle reste dans `game/demo.tscn` pour les mesures de performance. Le jeu lui-même est `game/game.tscn` : la simulation dans `game/sim/` (sans affichage), l'écran dans `game/scripts/game/`.
