# Babel contre le temps d'écran : document de conception

Version 0.1, 7 décembre 2026. Nouveau concept, décidé le 5 décembre 2026. Il remplace celui des Calamités (`game-design.md`, v0.12), qui reste la référence pour la direction artistique, la technique et les idées qu'on reprend (section 13). C'est un brouillon de travail : les chiffres sont des valeurs de départ qu'on équilibrera en jouant.

**Déjà validé**

- Un jeu pour réduire son temps d'écran : la cité se construit toute seule tant qu'on n'ouvre pas les apps qu'on a choisi de bloquer
- Le temps passé sur ces apps arrête le chantier. Au-delà d'un seuil, il fissure ce qui est en construction
- Plus un élément est grand et beau, plus il est exigeant et fragile
- Des constructions qu'on termine, pour un vrai sentiment d'accomplissement et de progression
- Un terrain vide au départ : le joueur pose les éléments qu'il veut, et ils se débloquent un par un
- L'écran de tentation, au cœur de la première version : quand on ouvre une app bloquée, le jeu demande quoi faire. Il vise les longues sessions de scroll et les ouvertures répétées
- Une app simple
- Bâtir Babel à plusieurs : oui, mais pas dans la première version (section 11)

## 1. Le pitch

Tu bâtis ta cité sur une plaine vide, élément par élément : un palmier, une maison, un temple, et un jour la tour de Babel. Elle se construit toute seule pendant que tu vis ta vie. Il suffit de ne pas ouvrir les apps que tu as choisi de bloquer.

Quand tu scrolles, les ouvriers posent leurs outils et bavardent : c'est la confusion des langues, la vraie raison pour laquelle Babel n'a jamais été finie. Trop de scroll, et ce qui est en chantier se fissure.

Chaque fois que tu touches Instagram, ta cité apparaît d'abord, et tu choisis : y retourner, ou y aller 5 minutes. Plus tu avances, plus les éléments sont beaux et exigeants. Arriver à Babel, c'est avoir vraiment repris ton temps.

## 2. Les piliers

1. **Le jeu se joue en posant le téléphone.** Il demande très peu de temps d'écran : une minute le soir pour choisir la suite. On le regarde surtout sur le fond d'écran.
2. **Agir au moment de la tentation, pas après coup.** Le moment qui compte, c'est la seconde où on touche l'icône d'Instagram.
3. **Chaque construction est un vrai effort.** La progression dans le jeu suit le progrès réel : atteindre Babel, c'est avoir vraiment réduit son temps d'écran.
4. **Ce qui est acquis reste acquis.** Un mauvais samedi ne doit jamais coûter un mois. Seul le comportement fait tomber une construction, jamais le jeu lui-même.
5. **Une cité qu'on aime regarder, et tout ce qu'on voit est vrai.** Quand tu scrolles, les ouvriers s'arrêtent pour de vrai. Quand tu poses le téléphone, ils reprennent.

## 3. La boucle

1. **Au départ, un terrain vide mais vivant** : le fleuve, des palmiers, une famille sous une tente. Vide ne veut pas dire triste.
2. **Le joueur choisit un élément dans son catalogue et le pose où il veut.** L'élément apparaît en transparence : on voit dès le départ à quoi il ressemblera.
3. **Le temps loin des apps le construit**, brique par brique. La silhouette en transparence se remplit : c'est la barre de progression.
4. **Une fois terminé, l'élément est au joueur pour toujours**, et il ouvre de nouveaux éléments dans le catalogue.
5. **Il choisit le suivant.**

Des buts à toutes les échelles :

| Échelle | Ce qu'on accomplit |
|---|---|
| Dans la journée | On voit le chantier avancer sur le fond d'écran, et s'arrêter quand on scrolle |
| Chaque soir | Le bilan : ce qui a avancé, les tentations repoussées |
| Quelques heures à quelques jours | Un élément terminé |
| Quelques semaines | Une nouvelle époque (section 6) |
| Des mois | Babel, et la cité qu'on voulait |

Le premier élément, un palmier, se termine en une heure : la première victoire arrive dès le premier jour.

## 4. Les apps bloquées et le compteur du jour

- **Le joueur choisit ses apps bloquées** à l'installation : Instagram, TikTok, YouTube, etc.
- **Le point de départ.** Sur Android, le jeu lit l'historique d'utilisation et connaît tout de suite le temps passé par jour sur ces apps. Sur iPhone, il observe la première semaine (3 h par jour par défaut d'ici là). Ce point de départ fixe les seuils (section 6).
- **Un seul compteur par jour**, comparé au seuil de l'élément en construction. Toutes les minutes ne pèsent pas pareil :

| Ce que tu fais | Ce qui est compté |
|---|---|
| Une minute sur une app bloquée | 1 minute |
| Chaque ouverture, même si tu refermes aussitôt | 1 minute de plus |
| Chaque minute au-delà de 10 min d'affilée | Le double |

Un joueur qui va sur Instagram 3 fois 5 min s'en sort bien. Une heure de scroll d'affilée ou 40 ouvertures rapides font vite déborder le compteur. Deux règles faciles à retenir : « ouvrir, ça coûte » et « rester longtemps, ça coûte double ».

- La journée se compte de 4 h à 4 h, pour que la soirée reste dans la même journée.
- **Sous le seuil, le chantier ralentit seulement.** Atteindre son seuil fait perdre un tiers de la journée de chantier. Chaque minute comptée retarde donc le chantier de 8 h divisées par le seuil : environ 3 min pour un seuil de 2 h 30, 11 min pour un seuil de 45 min.
- **Au-dessus du seuil, chaque minute comptée fissure l'élément en construction** (section 7). Plus l'élément est grand, plus elle le fissure.

## 5. L'écran de tentation

C'est le cœur de la première version. On passe d'un geste automatique à une décision : le joueur voit ce qu'il risque au moment précis où il choisit, au lieu de le découvrir le soir.

1. Tu touches Instagram. Avant que l'app s'ouvre, ta cité s'affiche, avec le chantier en cours et ton compteur du jour : « Porte d'Ishtar : plus que 2 h de chantier. »
2. Deux boutons : **Retourner à ma cité** ou **J'y vais 5 min**.
3. Au bout de 5 min, un rappel : « Tes 5 min sont passées », avec **Fermer** et **Encore 5 min**.
4. Si tu retournes à ta cité, c'est une **tentation repoussée** : un ouvrier reprend le travail sous tes yeux, et elle compte dans le bilan du soir.

**Les ouvertures répétées.** Plus tu rouvres souvent, plus il faut attendre avant de pouvoir entrer. Dans la même heure : la 1re ouverture, les boutons sont là tout de suite ; la 2e, après 3 s ; la 3e, après 10 s ; ensuite, après 20 s. On n'interdit rien, on casse l'automatisme.

**Le temps choisi.** « J'y vais 5 min », c'est du temps choisi plutôt que subi. Le jeu n'apprend pas seulement à se priver de son téléphone, il apprend à s'en servir sans le subir.

**Ce que rapporte une tentation repoussée.** 10 minutes de chantier gagnées, une fois par heure au plus. Sans cette limite, on ouvrirait Instagram exprès pour gagner la récompense.

**Selon le téléphone.** Sur Android, le rappel s'affiche par-dessus Instagram. Sur iPhone, une app ne peut pas faire ça, mais l'écran de blocage revient de lui-même au bout des 5 min. Le résultat est le même des deux côtés (section 10).

## 6. Le catalogue : un chemin vers moins d'écran

Le catalogue est rangé en **époques**. Chacune a un seuil plus bas que la précédente, calculé à partir du point de départ du joueur (section 4).

| Époque | Seuil | Exemple avec un point de départ de 3 h par jour | Éléments | Temps de chantier d'un élément |
|---|---|---|---|---|
| 1. Le campement | 85 % du point de départ | 2 h 30 | Tentes, palmiers, puits | 1 à 6 h |
| 2. Le village | 65 % | 2 h | Maisons, champs, four | 1 à 2 jours |
| 3. La ville | 50 % | 1 h 30 | Temple, marché, porte | 3 à 7 jours |
| 4. Les merveilles | 25 % | 45 min | Porte d'Ishtar, jardins suspendus, tour de Babel | 2 à 5 semaines |

- Le seuil ne descend jamais sous 20 min par jour.
- On passe à l'époque suivante après avoir terminé 5 éléments de l'époque en cours. Débloquer une époque, c'est donc avoir tenu la précédente.
- **Une tour a besoin d'un peuple.** Babel ne se lance qu'avec une vraie cité autour.
- Atteindre Babel prouve qu'on est passé de 3 h à 45 min par jour : la progression dans le jeu suit le vrai progrès.

**Le mode plan**

- On pose les éléments sur la carte en transparence, là où on veut.
- **Un seul chantier à la fois** : un seul but, un seul seuil (celui de l'élément en cours), une seule silhouette à regarder se remplir.
- Une file d'attente permet de prévoir les éléments suivants sans rouvrir l'app.
- On tient à ce qu'on a dessiné soi-même. On a donc moins envie de le voir se fissurer pour 20 minutes de TikTok.

**Les ensembles.** Le jeu reconnaît certains agencements : 4 maisons autour d'une fontaine, une allée qui mène à la tour. Ils débloquent des éléments rares, sans bonus chiffré. On récompense ceux qui aiment composer leur décor, sans leur demander plus de temps d'écran.

## 7. La solidité et la chute

- **L'élément en construction a une solidité.** Les minutes au-dessus du seuil la font baisser.
- **À zéro, il chancelle.** Le joueur a 24 h sous son seuil pour le sauver. Sinon, il s'effondre.
- **Un petit élément effondré laisse des ruines.** Le plan reste, et le chantier peut reprendre.
- **Les merveilles ont un palier tous les 5 étages.** Si la tour s'effondre, elle retombe au dernier palier, jamais jusqu'au sol. La fragilité reste, mais un mauvais samedi ne coûte pas un mois.
- **Un élément terminé ne peut plus tomber.** La cité devient l'étagère des trophées du joueur.
- **Pas d'usure.** Dans les Calamités, la tour finissait toujours par tomber, et c'était voulu. Ici, un joueur qui tient son seuil doit pouvoir terminer ce qu'il a commencé.

## 8. Marquer les moments

- **Une inauguration** quand un élément se termine : les habitants se rassemblent. Pour une merveille, le chantier est rejoué en accéléré, de la première brique à la dernière.
- **Une carte souvenir avec les vrais chiffres** : « Tour de Babel : 34 jours, 52 h de moins qu'avant sur ces apps ». La réussite dans le jeu s'appuie sur la réussite réelle.
- **Le bilan du soir** : ce qui a avancé, les tentations repoussées, le compteur du jour.
- **Chaque maison terminée accueille ses habitants.** On les voit vivre : aller aux champs, au puits, au temple. Le chemin se voit bien : un désert au premier jour, une ville animée un mois plus tard.

## 9. L'écran

- **Le fond d'écran animé, sur Android.** C'est le cœur du jeu : à chaque déverrouillage, tu vois ta cité, et ses fissures, avant d'ouvrir Instagram.
- **Sur iPhone**, les widgets de l'écran verrouillé le remplacent.
- **Écran principal** : la cité en plein écran. En haut, le compteur du jour (« 38 min sur 45 ») et le chantier en cours. En bas : Plan (le catalogue et la file d'attente) et Bilan.
- **Le joueur ne voit que trois choses en dehors de sa cité** : l'écran de tentation, le rappel et le compteur. Tout le reste se règle dans les coulisses.

## 10. Technique

- **Android d'abord.** La permission « Accès aux données d'utilisation », que le joueur accorde dans les réglages, donne le temps passé par app et l'app ouverte. L'écran de tentation et le rappel demandent la permission d'afficher par-dessus les autres apps. Il suffit d'un plugin Kotlin pour Godot. Ça va aussi avec le fond d'écran animé, déjà testé.
- **iPhone ensuite.** L'API Screen Time d'Apple permet de choisir les apps, de personnaliser l'écran de blocage (avec une image de la cité) et de débloquer une app pour 5 min. Mais les données restent dans des extensions à part, il faut une autorisation spéciale d'Apple, et ces extensions s'écrivent en Swift, à côté de Godot. C'est faisable (Opal le fait), mais nettement plus lourd.
- **Ce qu'on garde du jeu actuel** (`game/`) : la grille, la pose de bâtiments et la vérification de la place (`game/sim/world_map.gd`), les habitants, les ruines, le rendu, le jour et la nuit, le fond d'écran.
- **Ce qu'on retire** : la Menace, les calamités, les présages, la formation des bâtisseurs et des prêtres.
- **Ce qu'on ajoute** : le mode plan, le chantier par élément, le compteur du jour, l'écran de tentation.

## 11. Plus tard : bâtir à plusieurs

Dans le mythe, Babel est un projet collectif : « Allons, bâtissons-nous une ville et une tour » (Genèse 11). Pas dans la première version.

- **Une cité commune pour 2 à 6 personnes** : un couple, une coloc, une famille, des amis. Chacun construit son quartier avec son propre temps, et la merveille du centre ne monte qu'avec le temps de tous.
- **Une pression sociale douce.** On voit le chantier des autres avancer, jamais leurs minutes sur Instagram, et il n'y a pas de classement.
- **En famille, parents et enfants jouent dans la même équipe.** On sort du contrôle parental, où l'adulte surveille l'enfant.
- **Le jeu se répand tout seul** : on joue avec ses proches, donc on les invite.
- Il faudra des comptes et un serveur. D'ici là, **la cité est découpée en quartiers dès la première version**, pour que ce soit facile à ajouter.

## 12. Première version

- Android seulement
- Le choix des apps bloquées et le point de départ lu dans l'historique
- Le compteur du jour et ses trois règles (section 4)
- L'écran de tentation, le rappel des 5 min, les ouvertures répétées
- Le terrain vide, le mode plan, la file d'attente
- Les 4 époques, avec une quinzaine d'éléments en tout
- La solidité, l'élément qui chancelle, les ruines, les paliers des merveilles
- L'inauguration, la carte souvenir, le bilan du soir
- Le fond d'écran animé
- Pas encore : l'iPhone, bâtir à plusieurs, les ensembles, la monétisation

### Tester

On mesure, sur 15 à 30 testeurs pendant 3 semaines :

- le temps passé sur les apps bloquées, avant et après ;
- combien de fois l'écran de tentation renvoie vers la cité ;
- combien gardent l'app, et combien coupent la permission ;
- comment ils vivent une construction qui chancelle ou s'effondre.

## 13. Ce qu'on reprend des Calamités, ce qu'on met de côté

**Repris** : la tour ronde à rampe en spirale, la cité vivante et la règle « tout ce qu'on voit est vrai », la solidité et la tour qui chancelle, les ruines, les ensembles (sans bonus chiffrés), toute la direction artistique et technique (section 26 de `game-design.md`), Godot, le fond d'écran animé.

**Mis de côté** : la Menace, les calamités et les présages, les bâtisseurs et les prêtres, les voies, les reliques, les cartes d'étage, l'Héritage, l'usure, et les parties qui finissent toujours par une chute. Un jeu qu'on ouvre 6 fois par jour pour gérer ses prêtres contredirait le but.

## 14. Questions ouvertes

Ma recommandation est entre parenthèses.

1. **Le scroll au lit.** Les minutes après 23 h compteraient double. *(Oui, à tester : le soir et le réveil sont les moments où on scrolle le plus sans le vouloir.)*
2. **Changer la liste des apps bloquées en cours de route.** *(Oui, mais le changement ne compte qu'à partir du lendemain, sinon on retire Instagram juste avant de l'ouvrir.)*
3. **Couper la permission.** *(Le chantier s'arrête. Sur Android, à vérifier : l'historique pourrait se relire à la réactivation, et couper la permission ne cacherait rien.)*
4. **Les sites web**, quand on contourne l'app en passant par le navigateur. *(Sur iPhone, Screen Time bloque aussi des sites. Sur Android, c'est plus difficile : à voir après la première version.)*
5. **Le jeu lui-même compte-t-il comme temps d'écran ?** *(Non, mais il est pensé pour des visites d'une minute.)*
6. **Le centre de la carte.** Le terrain s'ouvrirait du centre vers le bord, époque après époque, et on lirait son parcours dans sa ville comme les cernes d'un arbre. *(À tester : ça va contre la liberté de placement.)*
7. **Monétisation.** *(Jamais de publicité : une pub, c'est du temps d'écran. Payant ou abonnement, à trancher plus tard.)*
