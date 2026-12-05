# Audit de jouabilité : Calamités

4 décembre 2026. Version auditée : le premier jeu jouable (commit f58404c), plus les retouches d'interface en cours, comparé au document de conception v0.11.

**Méthode.** Lecture complète de la simulation et de l'interface. Puis 48 parties jouées sur la vraie simulation par un joueur automatique, sur 12 cartes différentes et avec deux profils (`tools/audit-sim.gd`, relançable après chaque réglage). Enfin les captures du mode test pour juger l'écran.

- **Assidu** : passe tous les quarts d'heure de 8 h à 23 h, garde 20 % de bâtisseurs et 10 % de prêtres.
- **Expert** : bâtit l'économie d'abord, ne forme des bâtisseurs que si les briques suivent, suspend le chantier pour pouvoir renforcer.

## En bref

L'accroche est forte et l'image est déjà belle. Mais la version actuelle ne fait pas encore vivre la boucle du document : **une partie, c'est trois séismes, et les choix du joueur ne changent presque rien à l'issue**. Le rythme est aussi 4 à 5 fois plus lent que prévu. Avant d'ajouter du contenu, il faut régler les chiffres : ce sont de petites retouches dans `defs.gd` et `sim.gd`, et l'outil d'audit permet de vérifier chaque réglage en une minute.

## Ce que disent les parties simulées

| | Assidu | Expert | Ce que vise le document |
|---|---|---|---|
| Étage 2 terminé | 3,3 h | 4,7 h | un étage en 10 min au début |
| Population à 6 h | 15 | 54 | 250 en un peu plus d'un jour |
| Premier séisme | 9,5 h | 9,5 h | |
| Dégâts du premier séisme | 16 points sur 30 | 10 points sur 30 | |
| Chute de la tour | 22 h, étage 6 | 1,3 jour, étage 7 | environ 1 jour, étage 25 à 30 |
| Tours sauvées après avoir chancelé | 0 sur 24 | 0 sur 24 | « le joueur a une chance de la sauver » |
| Calamités repoussées | 0 | 0 | |
| Gain à réagir aux présages | +0,4 h de vie | rien | jusqu'à 25 % |
| Briques en stock au moment du présage | 19 | 16 | Renforcer en coûte 36 à 115 |

## Ce qui marche déjà

- **L'identité visuelle.** La tour en spirale est belle et se reconnaît tout de suite. Le flou de maquette, la poussière et les porteurs qui suivent le vrai débit donnent une cité vivante.
- **Le cercle rouge du présage** au sol se lit au premier coup d'œil.
- **La Menace en icônes** dans le panneau Peuple : l'équation centrale du jeu est visible.
- **Une simulation séparée de l'écran**, déterministe, avec rattrapage de l'absence. C'est une base saine, et c'est elle qui a permis cet audit.
- **Un document de conception rare** : équilibré par simulation, avec les décisions et leurs raisons.

## Les problèmes, du plus grave au moins grave

### 1. La tour tombe au 3e ou 4e séisme, quoi qu'on fasse (bloquant)

- Un séisme retire 10 à 16 points sur 30, même quand la Menace est basse : la force ne descend jamais sous 1, et même loin de la tour un séisme garde 20 % de ses dégâts.
- Les maçons ne servent à rien en début de partie. Une loge (3 maçons) rend 0,18 point par heure, soit 1 point entre deux séismes. Remonter de 0 à 15 prend 80 h, alors que le séisme suivant arrive 6 h plus tard. Aucune tour n'a été sauvée.
- Conséquence : le choix bâtisseurs ou prêtres décale la chute de quelques heures, sans changer l'étage atteint. Le joueur ne sent pas que ses décisions comptent.

Pistes :
- **A. Réparer à l'échelle du début** : un maçon rend 0,5 point par heure au lieu de 0,06. Simple, et les maçons deviennent un vrai choix.
- **B. Des dégâts qui suivent vraiment la Menace** : force = Menace / 20, avec un plancher bas (0,3). Un joueur prudent encaisse de petits coups.
- **C. Une réparation d'urgence** payée en briques quand la tour chancelle.

Recommandation : A et B ensemble. Le document supposait 250 habitants et 12 maçons ; la partie réelle n'y arrive jamais.

### 2. Le rythme est 4 à 5 fois trop lent (bloquant)

- Fin du premier jour : étage 5 à 7, au lieu de 25 à 30.
- Les causes : 10 habitants au départ, des apprentis à 0,5 d'efficacité, une croissance freinée par la nourriture et les briques. Le document comptait sur 250 habitants et des bâtisseurs de niveau 2.
- Les bonus d'étage, quand ils arriveront, tomberaient toutes les 2 à 3 h au lieu de « nombreux au début ».

Pistes :
- **A. Un départ plus riche** : 25 habitants, 2 briqueteries, un puits déjà posé.
- **B. Des premiers étages bon marché** : les 10 premiers coûtent et durent beaucoup moins, puis la courbe normale reprend.

Recommandation : les deux, puis viser avec l'outil d'audit l'étage 20 en fin de premier jour pour le profil assidu.

### 3. Le chantier vide la réserve de briques (majeur)

- La tour puise en continu dans le même stock que la construction. Dès qu'on forme des bâtisseurs, les briques restent proches de zéro.
- Le joueur qui suit le conseil du jeu (« Formez des bâtisseurs ») se bloque : le profil assidu est resté à 15 habitants pendant 6 h, faute de briques pour une maison ou une ferme. Rien à l'écran n'explique pourquoi.
- C'est aussi pour ça que Renforcer est presque toujours hors de prix (19 briques en stock pour un coût de 36 à 115).

Recommandation : le chantier ne prend que ce qui dépasse une petite réserve (par exemple 60 briques et 30 de bitume). Invisible pour le joueur, et ça débloque à la fois la construction et le présage.

### 4. L'élan explose quand la cité est petite (majeur)

- L'élan compte la part de la population en bâtisseurs. Avec 6 bâtisseurs pour 10 habitants, l'élan vaut 60 : Menace 51, force x3,8, et un seul séisme retire 25 points (vu dans les captures).
- Les novices comptent 0,5 : il faut 2 novices pour compenser 1 apprenti. Prier ne sert presque à rien au début.

Recommandation : calculer l'élan et la ferveur sur au moins 50 habitants (diviser par le plus grand des deux, la population ou 50). Les toutes petites cités ne s'affolent plus, et rien ne change ensuite.

### 5. Les présages ne posent pas de vrai choix (majeur)

- **Évacuer** est gratuit, à part une heure de travail perdue dans la zone : on le fait toujours.
- **Renforcer** retire 40 % des dégâts pour 30 briques x force : quand on peut payer, on le fait toujours. Ça dépasse aussi la cible du document (être là n'aide que de 25 % au plus).
- Sans notification, un présage d'une heure est rarement vu par un joueur qui passe 4 fois par jour.

Pistes : rendre Évacuer et Renforcer exclusifs dans une même zone (la question 8 du document), ramener Renforcer à 25 %, et brancher la notification de présage avant le test de 2 semaines.

### 6. Aucune récompense, aucune trace (majeur, connu)

- Pas encore de bonus d'étage, de reliques, de voies ni d'Héritage. À la chute, « Nouvelle partie » efface tout, même l'étage atteint.
- **Gain rapide** : garder le record (l'étage max) et l'afficher à la chute et dans le panneau Tour : « Record : étage 7 ». Une heure de travail, et le but « battre son record » existe dès maintenant.
- Ensuite, les 3 cartes à chaque étage sont la boucle de récompense la moins chère à ajouter.

### 7. La première session ne montre rien (majeur, connu)

- Les 10 premières minutes : quelques maisons, 2 habitants de plus. Premier étage après 3 à 5 h, premier séisme après 9,5 h. Le titre promet des calamités.
- Le prologue du document règle ça, mais il n'existe pas encore. Sans lui, le test en temps réel mesurera surtout l'ennui du début.
- En attendant : un premier présage faible et loin de la tour, 20 minutes après le début de la toute première partie, pour montrer la boucle.

### 8. Lisibilité et interface (moyen)

Les zones à toucher et le bouton fermer sont en cours de reprise, je ne les ai pas réévalués.

- **La deuxième ligne du haut est cryptique** : « 1 · 0 % », un bouclier « 30 » sans maximum, un œil « 1 ». Un nouveau joueur ne sait pas ce qu'il regarde. Écrire « 30/30 » et donner un mot à la Menace (Calme, Inquiète, Furieuse) aiderait.
- **Le résultat d'un séisme passe dans une pastille qui s'efface en 3 secondes.** C'est le moment le plus fort du jeu. Il mérite une carte qui reste jusqu'au toucher : ce qui est perdu, pourquoi, et ce qui aurait protégé.
- **Les bâtiments détruits disparaissent sans trace.** Après une absence, on ne sait pas ce qui manque. Des ruines au sol, avec « Rebâtir » en un toucher, rendraient la calamité visible et utile.
- **« 0,4 ouvrier sur 3 »** dans la bulle : les ouvriers se répartissent également entre tous les postes, donc chaque bâtiment est à moitié vide. Poser une loge retire des fermiers sans le dire, et peut lancer une famine. Mieux : remplir les bâtiments un par un, la nourriture d'abord, et marquer d'une icône ceux qui manquent de bras.
- **Sur téléphone, un toucher pose et paie le bâtiment tout de suite**, sans aperçu (le curseur ne suit que la souris sur ordinateur). Une erreur coûte des briques, et Démolir ne rembourse rien. Mieux : un premier toucher montre le bâtiment en transparence, un second confirme. Rembourser aussi tant qu'il est en construction.
- **Bug du « −1 » après un « +5 » par erreur** : Renvoyer retire d'abord les bâtisseurs déjà formés, et laisse les nouveaux en formation. Il faut annuler les formations en cours en premier.
- **Améliorer le chantier ou le temple** demande 300 puis 1 500 briques, plus que le stockage de départ, et il faut que le chantier arrête de tout consommer. Le jeu devrait dire « il te faut un entrepôt ».
- **Le bouton de vitesse x1, x10, x100 est visible du joueur.** À cacher hors du mode test, sinon il faussera le test en temps réel.
- **Le résumé d'absence liste chaque événement.** Après une nuit, ça fait une longue liste. Mieux : les totaux, puis les 3 faits marquants.

### 9. Solidité technique (moyen)

- **La sauvegarde écrase directement l'ancienne.** Si le téléphone coupe pendant l'écriture, le fichier est abîmé et le jeu repart sur une nouvelle partie sans prévenir. Sur des parties de plusieurs jours, c'est la pire perte possible. Il faut écrire dans un fichier temporaire, puis le renommer, et garder une copie de secours.
- Avancer l'horloge du téléphone fait avancer la cité. Sans importance tant qu'il n'y a pas de classement.
- Petits défauts : un habitant en formation tué dans sa maison n'est pas retiré, et la famine ne touche pas les habitants en formation.

## Dans quel ordre

1. **Régler les chiffres** (problèmes 1 à 4), puis relancer `tools/audit-sim.gd`. Cibles : étage 20 ou plus en fin de premier jour pour l'assidu, au moins une tour sur trois sauvée après avoir chancelé, et un écart d'au moins 30 % entre un joueur prudent et un joueur pressé.
2. **Les gains rapides** : le record, la carte de résultat du séisme, les ruines, le bug du « −1 », la sauvegarde sûre.
3. **Les 3 cartes à chaque étage**, première vraie récompense.
4. **Les notifications et le prologue**, avant le test de 2 semaines.
5. **L'Héritage et la dispersion**, pour donner une raison de rejouer.
