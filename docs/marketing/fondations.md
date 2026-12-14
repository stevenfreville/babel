# Fondations de la sortie en anglais (T0)

9 décembre 2026. La base commune de T1 à T8 : à qui on parle, ce qu'on dit, avec quels mots, sur quelles recherches. Notes en français, tout ce qui sera publié est en anglais américain. Chaque chiffre externe a son lien ; les estimations sont marquées « estimation ».

## 1. L'appli en cinq lignes (vérifiées dans le code)

1. Calamity est un jeu de cité pour Android qui se joue en posant son téléphone : on choisit les applis qui prennent trop de temps et une limite du jour (30 min, 1 h, 1 h 30 ou 2 h ; `kingdom/settings.ts`).
2. **Le temps donne** : scierie, briqueterie et carrière produisent du bois, des briques et du marbre, même appli fermée. Depuis le 14 décembre, les ateliers stockent : chacun garde 200 bois, 100 briques ou 100 marbre (`STORE`, `rules/defs.ts`) et s'arrête quand il est plein. Il n'y a toujours rien à ramasser : un stock plein ne se vide qu'en lançant un chantier. Ne plus écrire « no cap » ni « pas de plafond ».
3. **Le focus bâtit** : un focus de 25 min, 1 h ou 2 h bloque les applis choisies (Calamity revient devant si on en ouvre une) et fait avancer les chantiers : bâtiments, améliorations, étages de la tour.
4. **Le scroll détruit** : la Menace va de 0 à 100 (la part de la limite déjà utilisée) ; une calamité approche à 75, frappe 10 min après la limite, puis toutes les 30 min plus fort, et dès le niveau 3 la tour perd son dernier étage. On répare avec du focus seulement, les quatre bâtiments du départ ne tombent jamais, et « Bloquer 1 h » l'éloigne.
5. Paliers Village, Bourg, Ville, Empire ; cité sur l'écran verrouillé (si on l'allume) et en widget. Pas de compte, pas de pub, le temps d'écran ne quitte pas le téléphone, les statistiques anonymes se coupent dans Confidentialité, aucune autorisation d'accessibilité.

À ne jamais écrire nulle part : Calamity+, un prix, « gratuit pour toujours » (`docs/pret-a-sortir.md`, modèle en attente). On peut écrire « free, no ads » : c'est vrai aujourd'hui.

## 2. Le public anglophone

### Les chiffres (chaque nombre avec sa source)

**États-Unis**, [Pew Research Center, 1er septembre 2026](https://www.pewresearch.org/short-reads/2026/09/01/about-half-of-americans-say-they-spend-too-much-time-on-their-smartphone-and-some-are-trying-to-cut-back/) (9 750 adultes, du 26 mai au 1er juin 2026, relu le 9 décembre) :
- 53 % disent passer trop de temps sur leur smartphone : 70 % des 18-29 ans, 64 % des 30-49 ans, 49 % des 50-64 ans.
- 45 % ont essayé de réduire dans l'année, 62 % parmi ceux qui trouvent qu'ils en font trop. Parmi ceux qui ont essayé, 25 % y sont très bien arrivés, 52 % un peu, 23 % pas vraiment.
- 26 % sont dessus « almost constantly » (42 % des 18-29 ans).
- 41 % disent que le téléphone nuit à leur sommeil, 62 % des moins de 30 ans. Il nuit à leur productivité pour 43 % des 30-49 ans.

**Le soir et le lit** :
- [AASM, 23 février 2026](https://aasm.org/americans-are-doomscrolling-at-bedtime-prioritizing-screen-time-over-sleep/) (2 007 adultes) : 50 % utilisent un écran au lit tous les jours.
- [YouGov, 15 décembre 2025](https://yougov.com/en-us/articles/53735-for-many-americans-their-smartphone-is-the-last-thing-they-see-at-night-and-the-first-thing-they-see-in-the-morning) : 43 % des Américains, 61 % des moins de 30 ans, utilisent toujours ou souvent leur téléphone dans les 10 minutes avant de s'endormir.

**Royaume-Uni, Canada, Australie** (sources secondaires quand le site officiel a refusé nos outils : à relire avant de citer en public)
- Royaume-Uni, Ofcom, *Online Nation 2025* : 4 h 30 en ligne par jour en moyenne, 6 h 20 chez les 18-24 ans, 77 % du temps en ligne sur mobile ([résumé Mediaworks](https://www.mediaworks.co.uk/insights/top-10-takeaways-ofcom-report-2025), [page Ofcom](https://www.ofcom.org.uk/media-use-and-attitudes/online-habits/from-apps-to-ai-search-how-the-uk-goes-online-in-2025)). Ofcom, *Adults' Media Use and Attitudes 2026* : 67 % disent passer parfois trop de temps sur leurs écrans, 40 % presque tous les jours ([IBC, 7 avril 2026](https://www.ibc.org/distribution-consumption/news/ai-use-rivals-social-media-activity-in-uk-adults-ofcom-finds/23138) ; The Register formule le chiffre autrement, vérifier dans le PDF d'Ofcom).
- Canada, Statistique Canada : en 2020, 43 % des Canadiens regardaient leur téléphone au moins toutes les 30 minutes, 71 % des 15-24 ans ([The Daily, 22 juin 2021](https://www150.statcan.gc.ca/n1/daily-quotidien/210622/dq210622b-eng.htm), page lue). En 2022, 22 % ont fait une pause ou réduit parce qu'ils s'en servaient trop, 36 % des 15-24 ans ([Statistique Canada, 16 janvier 2024](https://www150.statcan.gc.ca/n1/pub/22-20-0001/222000012024001-eng.htm), lu dans des extraits de recherche seulement).
- Australie : aucun chiffre officiel « trop de temps » trouvé (ACMA, eSafety). [Deloitte, 3 novembre 2025](https://www.deloitte.com/au/en/about/press-room/paying-more-scrolling-less-031125.html) : 5 h 20 de réseaux sociaux par semaine en moyenne, en baisse de 16 %.

**La part d'Android** ([StatCounter](https://gs.statcounter.com/os-market-share/mobile/united-states-of-america), novembre 2026 ; part du trafic web mobile, pas des appareils) : États-Unis 43 %, [Royaume-Uni](https://gs.statcounter.com/os-market-share/mobile/united-kingdom) 49 %, [Canada](https://gs.statcounter.com/os-market-share/mobile/canada) 35 %, [Australie](https://gs.statcounter.com/os-market-share/mobile/australia) 39 %. Pour une appli Android seulement, le Royaume-Uni pèse plus que sa taille : à viser tôt.

### Les voix réelles

Reddit n'a pas pu servir : nos outils de recherche et de lecture refusent reddit.com, et on n'a pas voulu passer par des sites miroirs. Les citations viennent donc des avis de l'App Store (États-Unis, Royaume-Uni, Canada, Australie), de Google Play et de Hacker News. L'agent a lu 11 916 avis de l'App Store dans le flux public d'Apple et 82 avis de Google Play (une page Play n'en montre que quelques-uns, et ils tournent). J'ai revérifié 10 des citations dans les données brutes et une sur Hacker News : toutes mot pour mot. Les avis de l'App Store se retrouvent en cherchant le nom et la date sur la page liée.

| # | Citation, mot pour mot | Qui, où, quand | Ce que ça dit | Persona |
| --- | --- | --- | --- | --- |
| 1 | "I've tried Apple's screen time limits and other app blockers in the past, but those are useless. I end up hitting '15 more minutes' more times than I can count. There's zero accountability." | Mr. Nesor, avis de BePresent, [App Store US](https://apps.apple.com/us/app/id1644737181?see-all=reviews), 1er juin 2026, 5 étoiles | Le minuteur qu'on repousse d'un geste | Thomas |
| 2 | "When I delete apps in order to try to limit screen time, I very quickly redownload, sometimes as soon as the next day." | Trapqueen1748, avis de Freedom, [App Store US](https://apps.apple.com/us/app/id1269788228?see-all=reviews), 25 janvier 2024 | Supprimer l'appli ne tient pas | Léa |
| 3 | "Turning my phone on grayscale did nothing for me." | Hbviews, avis de ClearSpace, [App Store US](https://apps.apple.com/us/app/id1572515807?see-all=reviews), 28 septembre 2023 | Les astuces seules ne tiennent pas | Léa |
| 4 | "Time limits never worked for me. I'd always ask for five more minutes." | ronnieboy493, [Hacker News](https://news.ycombinator.com/item?id=43646598), 10 avril 2025 | Idem | Thomas |
| 5 | "for years I tried to say tonight I will have a phone free night but every night without fail I would scroll." | « Phone Addict recovery », avis de Brick, [App Store GB](https://apps.apple.com/gb/app/id6448794069?see-all=reviews), 23 juillet 2026 | Le soir, la bonne résolution cède | Thomas |
| 6 | "As someone who doomscrolls in bed endlessly into the night..." | kwkddd, avis de ClearSpace, [App Store US](https://apps.apple.com/us/app/id1572515807?see-all=reviews), 20 mars 2023 | Le lit, la nuit | Léa |
| 7 | "So many times after I was doom scrolling I felt like I wasted hours of my day." | Lloydiely, avis de one sec, [App Store CA](https://apps.apple.com/ca/app/id1532875441?see-all=reviews), 28 novembre 2025 | Les heures perdues | Léa |
| 8 | "Effective at first, but too easy for a dopamine-addicted brain to get around." | Daniel Beach, avis de minimalist phone, [Google Play](https://play.google.com/store/apps/details?id=com.qqlabs.minimalistlauncher&hl=en&gl=US), 7 décembre 2026, 3 étoiles | Trop facile à contourner | Thomas |
| 9 | "Being super strict on yourself when trying to break a habit or reduce use is likely to result in giving up. My point: Uninstalled." | Elyse Galloway, avis de Stay Focused, [Google Play](https://play.google.com/store/apps/details?id=com.stayfocused&hl=en&gl=US), 6 juin 2022, 1 étoile | Trop strict, désinstallé | Thomas |
| 10 | "I downloaded a screen time app for focus, not an app to drop a shame-filled blurb in my notifs at-random because I've been on twitter for 15 minutes. Ew." | brightblueorb, avis d'Opal, [App Store US](https://apps.apple.com/us/app/id1497465230?see-all=reviews), 20 octobre 2026, 2 étoiles | La honte en notification | Sophie |
| 11 | "Loads of other time control apps have a paywall or overbearing accountability that degrade you for using distracting apps" | DanDragon101, avis de ScreenZen, [App Store AU](https://apps.apple.com/au/app/id1541027222?see-all=reviews), 18 juillet 2026, 5 étoiles | Paywall et morale, les deux rejets | Les trois |
| 12 | "imagine my surprise when a glorified screentime limit app goes through the trouble of making you set up before hitting you with the "start free 3 day trial, then $5/month" like seriously?" | cxnn1e44, avis de BePresent, [App Store US](https://apps.apple.com/us/app/id1644737181?see-all=reviews), 6 novembre 2026, 1 étoile | La surprise du prix | Léa |
| 13 | "I am motivated by incentives, not punishments! I love that by not touching my phone, I am gaining socks." | Reebusameebus, avis de Focus Friend, [App Store US](https://apps.apple.com/us/app/id6742278016?see-all=reviews), 15 octobre 2026, 5 étoiles | La récompense d'abord | Thomas |
| 14 | "Please make it so you can add rooms/build a house/community it would be so much fun" (titre de l'avis : "I WANT TO BUILD A HOUSE") | Lu90862, avis de Focus Friend, [App Store AU](https://apps.apple.com/au/app/id6742278016?see-all=reviews), 19 août 2025, 5 étoiles | L'envie de bâtir | Léa, Thomas |
| 15 | "the actual novelty wears off very quickly when you have nothing left to work towards." | Reviewerofthisapp., avis de Focus Friend, [App Store GB](https://apps.apple.com/gb/app/id6742278016?see-all=reviews), 4 septembre 2025, 3 étoiles | La nouveauté s'use | Thomas |
| 16 | "As a freelancer - It's so easy to be working on something and then pickup the phone for what you think is a second and then you're mindlessly looking at things." | Half_Asian_Sensation, avis de Focus Friend, [App Store US](https://apps.apple.com/us/app/id6742278016?see-all=reviews), 7 septembre 2025 | Le travail coupé | Sophie |

Deux voix contraires, à garder en tête :
- "I want to be able to fail!! let me feel some shame for failing!! the shame is working!! ((healthy shame, i must add !))" (cowboinary, avis de ScreenZen, [App Store AU](https://apps.apple.com/au/app/id1541027222?see-all=reviews), 16 juin 2025). Certains veulent un enjeu : la calamité en est un, sans sermon.
- "I love that they created it as a tool to curb screen time, rather than a gamified maximalist app (like Opal)." (paul_is_freezing, avis de Freedom, [App Store CA](https://apps.apple.com/ca/app/id1269788228?see-all=reviews), 30 janvier 2026). Une partie du public ne veut pas de jeu : ce n'est pas notre cible, et la fiche doit le montrer assez tôt pour qu'ils passent leur chemin.

Ce qui manque : aucune citation de Reddit ; aucun avis ne compare le prix à Netflix (le plus proche compare Opal à HBO : "Is there seriously no better way to do this for $100 a year? That's what I pay for HBO", Ambersphinx, [App Store US](https://apps.apple.com/us/app/id1497465230?see-all=reviews), 23 mai 2026) ; aucune plainte propre à Android sur le bouton « ignorer » de Digital Wellbeing ; Pew 2026 ne publie pas de verbatims.

### Leurs mots

Part des 11 916 avis de l'App Store qui emploient le mot (avis d'applis de focus et de blocage, donc des mots plutôt tournés vers la solution) :

| Mot | Part | Pour nous |
| --- | --- | --- |
| screen time | 19,6 % | Le mot de tout le monde. À employer. |
| scroll, scrolling | 14,3 % | Le verbe du problème. Notre mot (« Scrolling destroys »). |
| distracted, distractions | 8,6 % | Le mot de Sophie. |
| productive, productivity | 8,4 % | Idem. |
| addicted, addiction | 7,9 % | Naturel quand on le dit de soi, moralisateur quand une marque le dit. Pas notre voix. |
| doomscrolling | 5,7 % | Naturel, un peu moqueur, passé dans la langue (l'AASM l'emploie). Bon pour Léa et les articles. |
| habit | 5,4 % | Neutre, sans jugement. Bon pour nos textes. |
| ADHD | 3,7 % | Les gens le disent d'eux-mêmes. Un vrai public, mais on ne s'en réclame pas. |
| mindless, mindlessly scrolling | 3,2 % | Naturel. |
| « 15 more minutes », « five more minutes », « ignore » | | Les mots exacts de l'échec seul. Une accroche toute trouvée. |
| streak | 2,3 % | Mot de jeu familier (Duolingo). |
| time back, life back, mornings back | 2,1 % | Comment ils disent le bénéfice. Fort, et plus juste que « reclaim ». |
| intentional, mindful | 2,0 %, 1,7 % | Vocabulaire bien-être un peu « appli ». À éviter. |
| dopamine, brain rot, lock in, touch grass | rares | Argot des plus jeunes, bon pour les réseaux (T7), trop blagueur pour la fiche. |
| digital detox, digital wellbeing | 5 et 4 avis | Presque personne ne le dit : ça sonne brochure ou menu de réglages. Seulement pour la recherche. |

### Léa, Thomas et Sophie, en version anglophone

Des personnes inventées, comme dans `docs/temps-ecran.md` ; les chiffres d'âge viennent de Pew, les mots des citations ci-dessus.

**Léa, 21 ans, étudiante** (université publique américaine, ou au Royaume-Uni où Android pèse presque la moitié)
- Journée : TikTok au réveil, Reels entre les cours, YouTube Shorts en mangeant, et le lit où « juste une vidéo » finit à 1 h. Comme 62 % des moins de 30 ans, elle trouve que son téléphone nuit à son sommeil (Pew).
- Applis qui lui mangent du temps : TikTok, Instagram, YouTube, Snapchat.
- Déjà essayé : supprimer TikTok avant les partiels et le réinstaller le lendemain (citation 2), le noir et blanc (citation 3), les minuteurs d'Android.
- Ce qui la ferait installer : une vidéo de la cité qui se fait frapper, vue sur TikTok ou chez une amie ; gratuit, sans prix surprise après la mise en place (citation 12).
- Ce qui la ferait partir : un paywall, une première semaine dans les ruines (le socle l'en protège déjà), un ton de prof.
- Ses mots : doomscrolling, wasted hours, brain rot, lock in.

**Thomas, 34 ans, salarié** (bureau, trajets, Android)
- Journée : Reddit et YouTube dans le train, le canapé le soir avec Instagram et les vidéos, et deux soirs par semaine au-delà de ce qu'il voudrait. Il joue à des jeux mobiles.
- Déjà essayé : les minuteurs qu'il repousse (« 15 more minutes », citations 1 et 4), les soirées sans téléphone promises (citation 5), un bloqueur trop strict désinstallé (citation 9) ou trop facile à contourner (citation 8).
- Ce qui le ferait installer : le jeu. Il est « motivated by incentives » (citation 13), il veut bâtir (citation 14). Une recherche « screen time game » ou un post qui montre la tour.
- Ce qui le ferait partir : la nouveauté qui s'use (citation 15). D'où les paliers, la tour sans limite et les embellissements tous les quelques étages (`EMBELLISH`, du 3e au 100e) à montrer dans la fiche.
- Ses mots : screen time, five more minutes, self control, streak.

**Sophie, 41 ans, indépendante** (graphiste ou consultante, travaille de chez elle)
- Journée : des blocs de travail le matin et l'après-midi, cassés par « juste un coup d'œil » aux mails, aux infos, à Instagram (citation 16). Pour 43 % des 30-49 ans, le téléphone nuit à leur productivité (Pew).
- Déjà essayé : Forest, Freedom, le mode Focus d'Android, des bloqueurs qui coupaient aussi son travail.
- Ce qui la ferait installer : des focus de 25 min, 1 h ou 2 h qui bloquent vraiment ; une interface calme et adulte ; aucune donnée qui sort.
- Ce qui la ferait partir : la honte en notification (citation 10), un look enfantin, un prix d'abonnement de streaming pour un minuteur.
- Ses mots : distracted, productive, deep work, time back.

### Ce que ces voix changent pour le message

- **L'échec qui revient, c'est le bouton « encore 15 minutes ».** Calamity ne propose pas de bouton à ignorer : passé la limite, la calamité vient, et elle se voit. C'est l'accroche de l'article 4 et un bon angle de fiche.
- **La honte et la surprise du prix sont les deux rejets.** Pas un mot qui culpabilise, et « free, no ads » dit tôt et clairement.
- **On mène avec la récompense, pas avec la punition.** La plupart veulent gagner quelque chose (citation 13) ; quelques-uns veulent un vrai enjeu (la voix contraire). D'où l'ordre du slogan : d'abord « Focus builds your city », ensuite « Scrolling destroys it ».
- **« Je veux bâtir une maison » existe mot pour mot chez les utilisateurs d'une appli concurrente** (citation 14). C'est exactement ce que fait Calamity.
- **« Qu'il me récompense sans que je doive reprendre mon téléphone »** (Han_______, avis de Focus Friend, [App Store GB](https://apps.apple.com/gb/app/id6742278016?see-all=reviews), 17 août 2025 : "Wish it would automatically reward me for not being on my phone without having to pick it up to set a goal though") : c'est « Time pays », la cité qui produit appli fermée.

## 3. Le positionnement

**Pour qui** : des adultes (18 à 45 ans surtout) qui trouvent qu'ils scrollent plus qu'ils ne voudraient, qui ont déjà essayé de réduire seuls (minuteurs d'Android, appli supprimée puis réinstallée) et qui en ont assez des applis qui les sermonnent.

**Le besoin** : une raison de lâcher le téléphone qui tienne au moment de la tentation, sans se sentir jugé. Il est massif et mal servi : 53 % des adultes américains trouvent qu'ils passent trop de temps sur leur téléphone, 62 % d'entre eux ont essayé de réduire dans l'année, et seul un quart de ceux qui ont essayé y est vraiment arrivé ([Pew, 2026](https://www.pewresearch.org/short-reads/2026/09/01/about-half-of-americans-say-they-spend-too-much-time-on-their-smartphone-and-some-are-trying-to-cut-back/)).

**La différence** : une cité qu'on bâtit soi-même, case par case, et qu'on a envie de protéger. Le scroll n'y produit pas un graphique rouge mais une calamité qu'on voit arriver, et on répare. Pas de morale : une règle de jeu. On n'est pas les premiers à faire un jeu du temps d'écran (Forest, et surtout Island, section 9) : la différence est la cité à soi, la calamité visible et le sérieux sur les données, jamais « le premier ».

**La preuve** : ce que l'appli fait vraiment. Les applis choisies se bloquent pendant un focus et la tour monte ; une calamité marche vers la cité quand la Menace passe 75 et frappe après la limite ; tout se répare avec du focus ; aucun compte, aucune pub, le temps d'écran reste sur le téléphone.

En une phrase (interne, pas un slogan) :

> For people who scroll more than they want to and are tired of apps that lecture them, Calamity is a city builder for Android where focus builds your city and scrolling past your limit sends a calamity its way, so you get a city worth protecting instead of a chart that judges you.

## 4. Le message

> **Mise à jour du 13 décembre 2026.** Steven a changé d'angle : Calamity se présente comme une appli contre
> le scroll, où l'on bâtit en bloquant ses applis, et le mot « focus » est retiré de l'appli (« blocage »,
> *blocking*) et du marketing. Les phrases de cette section qui disent *focus* (la phrase de positionnement, la
> signature A, les trois règles) sont à réécrire avec la fiche et le site. Pourquoi : section 7, « Focus ou
> blocage », et `avis-expert-store.md`.
>
> **Mise à jour du 14 décembre 2026.** La signature, ce sont maintenant les deux phrases de Steven : **Block your
> apps to build your city.** puis **Scrolling summons the calamity.** (« Bloque tes applis pour bâtir ta cité. »,
> « Le scroll provoque la calamité. »). La première dit le concept, la seconde ne s'explique pas, exprès : elle
> donne envie d'en savoir plus. Elles sont dans l'appli, en haut de l'accueil du site et en description courte de
> la fiche (site et fiche prêts dans le dépôt, à mettre en ligne). Les slogans A, B et C ci-dessous sont l'histoire.

### Trois slogans

| | Slogan | L'angle | Ce qu'il fait bien | Sa limite |
| --- | --- | --- | --- | --- |
| A | **Focus builds your city. Scrolling destroys it.** | La règle du jeu | C'est mot pour mot le premier écran de l'appli (« Le focus bâtit ta cité. Le scroll la détruit. »), donc la promesse est exactement ce qu'on trouve en ouvrant. Explique la boucle et le risque en sept mots. | Le mot « destroys » est fort ; à équilibrer par un ton doux autour. |
| B | **The city builder you play by putting your phone down.** | Le paradoxe | Dit tout de suite que c'est un jeu, et le détour. Accroche une personne qui aime les jeux (Thomas). | Ne dit pas ce qui arrive quand on scrolle ; plus long (10 mots). |
| C | **Scroll less. Save your city.** | Ce qu'on protège | Court, mémorisable, marche en bannière et en fin de vidéo. | « Scroll less » est un ordre : ça frôle le sermon qu'on veut éviter, et « save your city » ne dit pas que c'est toi qui la bâtis. |

**Mon choix : A**, avec B comme phrase d'appui (sous-titre du site, description de la vidéo). A est déjà dans l'appli, ce qui fait « vrai studio » : la fiche, le site et l'écran d'ouverture disent la même chose. Il pose aussi la règle du jeu sans juger personne : ce n'est pas « tu scrolles trop », c'est « voilà ce qui se passe quand ». Pour T1 : garder exactement ces mots sur l'écran d'ouverture anglais.

### Les trois règles, en anglais

Elles reviennent partout (appli, fiche, site, vidéo) : **Time pays. Focus builds. Scrolling destroys.**

- « Time gives » sonne inachevé en anglais (gives what?). « Time pays » est idiomatique (comme « patience pays ») et dit le revenu passif.
- « Scrolling », pas « Scroll » : en anglais « the scroll » est un rouleau de parchemin.
- Les lignes de « How it works » : *Your city earns, even with the app closed.* / *A build moves forward while your apps are blocked.* / *Go past your limit and a calamity comes your way.*

### Trois piliers et leurs preuves

| Pilier (en anglais, pour T2 à T8) | Les preuves, toutes vérifiables dans l'appli |
| --- | --- |
| **1. A city you build by putting your phone down.** You pick what to build and where. It only goes up while you focus. | Bâtir : on choisit le bâtiment et la case (placement libre, déplacement gratuit). Le chantier n'avance que pendant un focus de 25 min, 1 h ou 2 h, applis choisies bloquées. Ressources produites même appli fermée, rien à ramasser. Tour sans limite de hauteur, cité sur l'écran verrouillé et en widget. |
| **2. Scrolling has a cost you can see, not a lecture.** | La Menace de 0 à 100 dans la pilule du haut. À 75, une notification silencieuse ; à la limite, une calamité approche ; 10 min après, elle frappe (pluie de feu, tempête de sable, séisme ou crue), puis toutes les 30 min plus fort, et la foudre vise la tour. Aucune phrase qui culpabilise, aucun graphique : une scène rejouée et une carte (« 2 buildings in ruins »). Et on repart : réparer ne coûte que du focus, les bâtiments du départ ne tombent jamais, « Block 1 hr » l'éloigne. |
| **3. Honest by design.** No account. No ads. Your screen time stays on your phone. | Pas de compte, pas de pub, pas d'identifiant publicitaire. Le temps par appli est lu dans le journal d'Android et ne part pas. Les statistiques anonymes (événements de jeu, modèle du téléphone, identifiant tiré au hasard) se coupent dans Settings > Privacy, et alors plus rien ne part. Pas d'autorisation d'accessibilité. Une limite ou une liste d'applis changée ne compte qu'à partir du lendemain, pour qu'on ne la remonte pas en plein scroll. |

### Les objections, et des réponses honnêtes (base de la FAQ de T4)

**"Isn't this just another app blocker?"**
Not really. Calamity only blocks your apps during a focus you start yourself, for 25 minutes, 1 hour or 2 hours. The rest of the time your apps open normally and simply count toward your daily limit. What changes is what happens after: a city you built, and a calamity if you go past your limit. If you want apps locked all day no matter what, a strict blocker will suit you better, and that's fine.

**"What happens to my data?"**
Your city, the apps you track and your screen time stay on your phone. Calamity reads time per app from Android's usage access, on the device, and never sends it. There's no account and no ads. By default, anonymous stats go out (what you do in the game, your phone model, a random ID, crash reports, never the names of your apps). You can turn them off in Settings > Privacy, and then nothing leaves your phone.

**"Is it free?"**
Calamity is free on Google Play, with no ads, and everything in the app is open. (Note pour Steven : ne pas écrire « forever » tant que le modèle n'est pas tranché ; si Calamity+ arrive, cette réponse change.)

**"A game to keep me on my phone? Really?"**
It's made for short visits. Your city earns on its own with the app closed, and there's nothing to collect. The only way to build is a focus, and during a focus your apps are blocked. Most days you open it for a minute, pick what to build, and put the phone down.

**"What if I mess up?"** (ajoutée : c'est la peur de Léa)
A calamity damages buildings, and the worst can put some in ruins or knock the top floor off your tower. Nothing is lost for good. Repairs cost focus, not materials, and your first four buildings can never fall. Tomorrow the Threat starts again from zero.

**"Can't I just raise my limit?"** (ajoutée)
You can, but the change only counts from tomorrow. Same for the apps you track. That way you can't move the goalposts in the middle of a scroll.

**"iPhone?"**
Android only for now.

## 5. Le glossaire français-anglais

Fait en lisant les textes visibles de l'appli, pas les docs : `app/src/ui/*.tsx`, `app/src/ui/words.ts`, `app/src/app/index.tsx`, `app/src/rules/defs.ts`, les notifications et le widget en Kotlin (`app/modules/calamity-guard/.../Storm.kt`, `FocusGuardService.kt`, `CityWidget.kt`, `res/values/calamity_widget.xml`). Relevé automatique : environ 370 morceaux de texte côté appli et une trentaine côté Kotlin, beaucoup étant des fragments de phrases (T1 fera le compte exact). La cité Godot (`game/scripts/kingdom/`) n'écrit aucun mot : seulement des nombres (l'étiquette au sablier). `game/scripts/game/game_ui.gd` est l'ancien jeu, en pause, hors glossaire. `DevMenu` et `KitGallery` sont des outils de test, hors glossaire.

Règle : un seul mot anglais par terme, partout (appli, fiche, site, articles, vidéo). « Tu » devient « you ». Anglais américain (color, center, -ize).

### Le jeu

| Français | English | Pourquoi |
| --- | --- | --- |
| Calamity | Calamity | Le nom ne se traduit pas. |
| cité | **city** | Le genre s'appelle « city builder » et c'est ce que les gens cherchent. Conflit avec le palier « Ville » : voir la note sous les paliers. |
| royaume (mot interne, jamais affiché) | n'apparaît pas | « Kingdom » ferait penser au concurrent Focus Kingdom. |
| tour | **tower** | |
| étage | **floor** | « Story » (US) et « storey » (UK) s'écrivent différemment ; « level » est pris par les niveaux de calamité. |
| chantier | **build** (nom) | Court, naturel en jeu (« 3 builds queued »). « Construction » est trop long pour les boutons. L'état « En chantier » se dit *Under construction*. |
| file (de chantiers) | **queue** | « File pleine » : *Queue full*. Compris aux États-Unis comme ailleurs (Netflix queue). |
| blocage (ex « focus », retiré le 13 décembre 2026) | **blocking** | Le verbe d'abord : *Block my apps*, *while your apps are blocked*. Le nom quand il le faut : *25 min of blocking*, *Blocking done*. Jamais *a block* (ça se lit comme une brique), jamais *focus*. Pourquoi : section 7, « Focus ou blocage ». |
| bâtir (bouton Bâtir) | **Build** | Le verbe et le nom « build » se répondent : le bouton *Build* ouvre la liste des *builds*. |
| améliorer, amélioration | **upgrade** | Le mot des jeux. |
| réparer | **repair** | |
| relever (une ruine), reconstruire | **rebuild** | Deux mots en français, un seul en anglais : c'est la même action. |
| déplacer | **move** | |
| poser (ici) | **place** | *Place here*. |
| case | **tile** | Le mot des jeux en grille. *Tap an empty tile*. |
| zone où l'on bâtit | **build area** | |
| fleuve | **river** | |
| sable | **sand** | |
| habitants | **residents** | Naturel dans un compteur (*252/500 residents*, *+5 residents*). « Inhabitants » est lourd, « people » flou dans un compteur, « citizens » sonne trop « ville moderne » pour un village. |
| ressources, matériaux | **materials** | L'appli dit « matériaux ». |
| ateliers (bâtiments qui produisent) | **workshops** | *Your workshops make them*. |
| bois | **wood** | Indénombrable : *40 wood*. |
| brique, briques | **brick, bricks** | Dénombrable : *30 bricks*. |
| marbre | **marble** | Indénombrable : *60 marble*. |
| joyaux (dormant) | **jewels** | Pas « gems » : dans les jeux mobiles, les gems sont la monnaie qu'on achète. Les joyaux se gagnent avec un bâtiment et ne font que décorer. |
| palier | **tier** | Le mot d'Anno et des city builders pour les étapes de population. « Level » est pris, « stage » est vague. |
| Menace | **Threat** | Une jauge de 0 à 100 se lit tout de suite comme un *threat level*. En anglais, « menace » sonne comique (Dennis the Menace) ou juridique. *Threat 42/100*. |
| calamité | **calamity** | Le nom de l'appli. *A calamity is coming.* Jamais le nom précis avant la frappe (règle de `docs/calamites.md`). |
| présage (mot interne, la phase de la limite atteinte) | **omen** | N'est pas affiché ; sert dans les docs, la vidéo, les articles. |
| frappe | **strike** | *Yesterday, 3 strikes*. |
| ruines, en ruines | **ruins, in ruins** | |
| solidité | **durability** | *Durability 2/3*. « Health » ferait penser à la santé de l'utilisateur, dans une appli de temps d'écran. |
| socle (interne) | **starter buildings** | Pas affiché ; utile pour la FAQ (« your first four buildings can never fall »). |
| limite du jour | **daily limit** | |
| applis suivies, suivie | **tracked apps, tracked** | Le mot standard des applis de temps d'écran. *Tracked from tomorrow*. |
| applis bloquées, bloquer | **blocked, block** | |
| absence (« Pendant ton absence ») | **While you were away** | |
| récap (de la cité) | **summary** | |
| sablier (icône du temps de focus) | **hourglass** | Pour les docs et légendes. |

### Bâtiments

| Français | English | Pourquoi |
| --- | --- | --- |
| Maison | **House** | |
| Scierie | **Sawmill** | |
| Briqueterie | **Brickyard** | Le mot américain ; « brickworks » est britannique. Le bâtiment a sa cour de briques qui sèchent, « yard » colle. |
| Jardin | **Garden** | |
| Maison de brique | **Brick house** | |
| Villa | **Villa** | |
| Carrière de marbre | **Marble quarry** | |
| Palais de marbre | **Marble palace** | |
| Étage n | **Floor n** | |
| L'atelier à joyaux (dormant) | **Jewel workshop** | |

### Paliers

| Français | English |
| --- | --- |
| Village | **Village** |
| Bourg | **Town** |
| Ville | **City** |
| Empire | **Empire** |
| Nouveau palier | **New tier** |
| Le départ | **Start** |

Note pour T1 : « Ta cité devient une Ville » donnerait « Your city becomes a City ». Écrire le passage avec le palier d'avant : *Your village is now a town.* / *Your town is now a city.* / *Your city is now an empire.* Partout ailleurs, « your city ».

### Embellissements (`EMBELLISH`, affichés dans Bâtir à côté des étages)

| Français | English |
| --- | --- |
| rempart (le mur de la cité) | **wall** |
| Bordures de pierre | Stone borders |
| Fanions sur le rempart | Pennants on the wall |
| Rues pavées | Cobbled streets |
| Fontaine sur la place | Fountain in the square |
| Braseros dans les rues | Braziers in the streets |
| Rempart de pierre | Stone wall |
| Avenues et cyprès | Cypress avenues |
| Bannières sur la tour | Banners on the tower |
| Place de marbre | Marble square |
| Coupoles dorées | Golden domes |

### Calamités

| Français | English | Pourquoi |
| --- | --- | --- |
| La pluie de feu | **Rain of fire** | Biblique comme Babel ; « Fire rain » sonne traduit. |
| La tempête de sable | **Sandstorm** | |
| Le séisme | **Earthquake** | |
| La crue | **Flood** | |
| La foudre (frappe la tour) | **Lightning** | *Lightning strikes your tower.* |
| Une calamité approche | **A calamity is coming** | |
| La calamité rôde | **The calamity lingers** | « Rôder » n'a pas d'équivalent court ; « lingers » dit qu'elle est encore là ce soir. |
| Elle s'éloigne | **It turns away** | Dans le bouton « Bloquer 1 h » : *Block 1 hr · It turns away*. |
| Ta cité a tenu bon | **Your city held strong** | |
| Quelque chose se lève à l'horizon | **Something stirs on the horizon** | |

### États d'un bâtiment

| Français | English |
| --- | --- |
| En bon état | **Intact** |
| Abîmé, abîmée | **Damaged** |
| Très abîmé | **Badly damaged** |
| En ruines | **In ruins** |
| En chantier | **Under construction** |
| En réparation | **Being repaired** |
| se relève | **being rebuilt** |
| est debout (bâtiment fini) | **is built** (*Your house is built*) |

### Boutons et actions

| Français | English |
| --- | --- |
| Commencer | **Get started** |
| Continuer | **Continue** |
| C'est fait | **Done** |
| Bloquer mes applis (dessous : Ton chantier avance) | **Block my apps** (*Your build moves forward*) |
| Reprendre | **Resume** |
| Arrêter le chantier | **Stop building** |
| Retour | **Back** |
| Fermer | **Close** |
| Plus tard | **Later** |
| Passer | **Skip** |
| Bloquer 1 h | **Block 1 hr** |
| Reconstruire | **Rebuild** |
| Voir ma cité | **See my city** |
| Recentrer sur la tour | **Back to the tower** |
| Poser ici | **Place here** |
| Autoriser / Accordée | **Allow / Allowed** |
| Envoyer | **Send** |
| Tout lire | **Read the full policy** |
| Tes applis se bloquent | **Blocks your apps** |

### Écrans, réglages, autorisations

Pour les autorisations, reprendre les mots exacts des réglages d'Android en anglais, pour que la personne reconnaisse l'écran où on l'envoie.

| Français | English | Pourquoi |
| --- | --- | --- |
| Réglages | **Settings** | |
| Mes applis | **My apps** | |
| Limite du jour | **Daily limit** | |
| Autorisations | **Permissions** | Le mot d'Android. |
| Accès à l'usage | **Usage access** | Nom exact du réglage Android. |
| Par-dessus les applis | **Display over other apps** | Nom exact du réglage Android. |
| Notifications | **Notifications** | |
| Écran verrouillé | **Lock screen** | |
| Widget | **widget** | |
| Comment ça marche | **How it works** | |
| Ton avis | **Feedback** | *Send feedback*. Ta note : *Your rating*. |
| Confidentialité | **Privacy** | |
| Statistiques anonymes | **Anonymous stats** | Pas « usage stats », qui se confondrait avec l'accès à l'usage. |
| Reste sur ton téléphone | **Stays on your phone** | |
| Paliers (le panneau) | **Tiers** | |
| Durée du blocage | **Block for** | |

### Notifications et widget (Kotlin)

| Français | English |
| --- | --- |
| Canal « Les calamités » | **Calamities** |
| Canal « Les signes » | **Signs** |
| Canal « Blocage en cours » / « Blocage fini » | **Blocking in progress** / **Blocking done** |
| Chantier en cours | **Build in progress** |
| Ton blocage est fini · Tes applis sont rouvertes. | **Blocking is over · Your apps are unblocked.** |
| Une calamité frappe ta cité | **A calamity strikes your city** |
| La calamité frappe encore / frappe ta tour | **The calamity strikes again / strikes your tower** |
| Lâche tes applis | **Step away from your apps** (« Drop your apps » sonne mal) |
| Widget : Ta cité / Ouvre Calamity pour voir ta cité ici | **Your city / Open Calamity to see your city here** |

### Phrases fixes, à reprendre telles quelles partout

- Premier écran de l'appli, vu une fois à l'installation (14 décembre 2026, version courte choisie par Steven) : « Bloque tes applis pour bâtir. », **Block your apps to build.** puis « Le scroll provoque la calamité. », **Scrolling summons the calamity.** « Ta cité » est retiré ici seulement : elle est à l'écran, juste derrière. Sur le site et la fiche, la phrase reste entière : « Bloque tes applis pour bâtir ta cité. », **Block your apps to build your city.** Avant le 13 décembre : *Focus builds your city. Scrolling destroys it.*
- Les trois règles : « Le temps donne. Le blocage bâtit. Le scroll détruit. », **Time pays. Blocking builds. Scrolling destroys.**
- Écran de blocage (« Instagram attendra · Elle rouvre à 14 h 45 ») : **Instagram can wait. It opens again at 2:45 PM.**
- Limite (premier lancement) : **Your daily limit** · *How much app time you give yourself each day.* · *Past it, a calamity comes your way.*

### Formats (pour T1)

- Durées : le style d'Android en anglais, *25 min*, *1 hr*, *1 hr 30 min* ; *1h 30m* seulement là où la place manque. Jamais « 1 h ».
- Heures : selon le téléphone (*2:45 PM* aux États-Unis, *14:45* au Royaume-Uni), via `expo-localization`.
- Nombres : point décimal (*+1.5/hr*), pas de virgule.
- Pluriels : *1 floor / 2 floors*, *1 resident / 2 residents*, *1 strike / 3 strikes*.
- Majuscules : en début de bouton seulement (*Block my apps*, pas *Block My Apps*), comme Android.
- Dates relatives (carte de calamité) : *Today*, *Yesterday*, *3 days ago*.
- « Gratuit, rien ne se perd » (déplacer un bâtiment) : *Free. Nothing is lost.* Ce panneau ne doit pas apparaître dans les captures du store (pas de « free » dans les captures, socle).

### Calamity+ (dormant, invisible aujourd'hui)

Les textes existent (`PlusSheet.tsx`, une ligne de Réglages). T1 peut les traduire pour que le code soit complet, mais rien n'en sort ailleurs. Abonnement : *subscription* ; essai : *free trial* ; restaurer mes achats : *Restore purchases* ; résilier : *Cancel subscription* ; continuer gratuitement : *Continue for free* ; le cachet de ta cité : *your city's style*.

### Mots à ne pas employer pour parler de l'utilisateur

« Addiction », « addicted », « detox » : ce sont des mots de recherche (sections 7 et 8), pas notre voix. Dans nos textes, on parle de *scrolling*, *habit*, *time on your phone*. « Digital detox » peut paraître une fois dans la description longue du store, pour la recherche, jamais pour décrire la personne. Pas de diagnostic, pas de promesse de santé.

## 6. Le ton, en pratique

Le socle des briefs vaut en entier. Ce qui s'y ajoute, pour tout texte publié :

- **On parle d'un jeu, pas d'un problème.** On décrit ce que fait la cité, pas ce que fait la personne de travers. Oui : *A calamity comes your way.* Non : *You've been scrolling too much.*
- **Des faits vérifiables plutôt que des adjectifs.** *25 min, 1 hr or 2 hr* plutôt que *flexible sessions* ; *no account, no ads* plutôt que *privacy-first*.
- **Phrases courtes, verbes concrets.** Build, block, strike, repair, rebuild.
- **Un peu de malice, jamais de peur.** La calamité est un personnage de jeu (*It turns away.*), pas une menace sur la santé.
- **Interdits** (socle) : tiret cadratin ; unlock, elevate, seamless, journey, empower, game-changer, dive in, delve, harness, revolutionize, « in today's fast-paced world », « it's not just X, it's Y » ; rafales d'emojis ou de points d'exclamation ; MAJUSCULES. On ajoute : « reclaim your time », « take back control », « mindful », « science-backed », « dopamine » en argument, « #1 », « in half », un nombre d'utilisateurs : ce que toute la catégorie emploie (section 9).
- **Relire à voix haute** : si ça sonne comme une pub, réécrire.

## 7. Les mots-clés du Play Store

**Comment c'est mesuré** (9 décembre, par un agent de recherche, données brutes dans `C:\Users\Steven-PC\AppData\Local\Temp\claude\s\814774549718\scratchpad\dl\`, dossier temporaire)
- La saisie semi-automatique de Google (web, États-Unis) sur 102 requêtes de départ, plus l'alphabet derrière les 9 principales (environ 330 appels). « AC #n sous X » : la requête arrive en n-ième position des suggestions quand on tape X, un signal de popularité relatif. « Écho » : Google ne propose que la requête elle-même.
- Les résultats de recherche du Play Store américain (déconnecté) pour 107 requêtes, et environ 500 fiches lues pour le nombre d'avis, les téléchargements et la catégorie.
- La saisie semi-automatique du Play Store lui-même n'est pas joignable de l'extérieur, Google Trends a refusé (erreur 429), et aucun volume publié n'existe pour ces requêtes sur Play. **Aucun volume n'est donc mesuré** : la colonne « estimation » combine la position dans les suggestions, le nombre de suggestions et le nombre de titres qui visent la requête.
- Contrôle au Royaume-Uni sur 8 requêtes principales : mêmes trois premiers, même répartition. Canada et Australie pas vérifiés.
- Pas vérifié : la recherche du nom « Calamity » sur Play (homonymes). À faire à la main par Steven avant de figer le titre.

**Concurrence** : les 10 premiers résultats, en gros (100 k avis et plus), moyens (10 k à 100 k) et petits (moins de 10 k).

| # | Requête | Intention | Signal (estimation) | Concurrence : gros/moyens/petits ; les trois premiers | Pour nous |
| --- | --- | --- | --- | --- | --- |
| 1 | screen time | suivre et limiter | terme de tête, 508 suggestions ; 19 titres sur 20 l'ont (haute) | 1/6/3 ; StayFree, ScreenZen, Screen Time Parental Control | forte : indispensable dans le titre |
| 2 | screen time app | trouver une appli | AC #2 sous « screen time a » (haute) | 1/6/3 ; StayFree, Opal, ScreenZen | forte, couverte par le titre |
| 3 | screen time control | contrôler | « …control app » AC #1 sous « screen time control » (moyenne à haute) | 3/5/2 ; ScreenZen, StayFree, Opal | forte |
| 4 | screen time limit | limite du jour | AC #1 sous « screen time l » (moyenne à haute) | 1/6/3 ; Opal, StayFree, ScreenZen | forte : c'est notre réglage central |
| 5 | limit screen time | idem | AC #2 (moyenne) | 1/6/3 ; StayFree, Opal, ScreenZen | forte |
| 6 | reduce screen time (app) | le résultat voulu | écho ; « …app » AC #2 (moyenne) | 1/5/4 ; StayFree, Opal, ScreenZen | forte |
| 7 | screen time blocker | bloquer | AC #4 sous « screen time b » (moyenne) | 3/5/2 ; ScreenZen, StayFree, AppBlock | forte |
| 8 | screen time app blocker | bloquer | AC #1 sous « screen time app b » (basse à moyenne) | 4/5/1 ; StayFree, AppBlock, Stay Focused | forte |
| 9 | screen time tracker | statistiques | AC #7 sous « screen time t » (moyenne) | 1/5/4 ; StayFree, YourHour, ScreenZen | moyenne : on suit, mais ce n'est pas l'accroche |
| 10 | screen time widget | widget | AC #1 sous « screen time w » (basse à moyenne) | 1/6/3 ; Screen Time Widget, Opal, StayFree | moyenne : on a un vrai widget |
| 11 | screen time app for adults | pas pour les enfants | AC #4 sous « screen time app a » (basse) | 2/6/2 ; StayFree, YourHour, App Pause | moyenne : nous distingue du contrôle parental |
| 12 | screen time game | jeu | écho, suggestions web hors sujet (basse) | 1/5/4 ; **aucun jeu dans les 10 premiers** | très forte, petit volume |
| 13 | gamified screen time | jeu | 5 suggestions seulement (basse) | 1/4/5 ; YourHour, Habitica, LifeUp | très forte, petit volume |
| 14 | screen time app game | jeu | AC #3 sous « screen time app g » (basse) | 1/5/4 ; Opal, ActionDash, YourHour | très forte, petit volume |
| 15 | digital wellbeing | l'outil de Google | écho (moyenne) | 2/6/2 ; Digital Wellbeing de Google, ActionDash, StayFree | moyenne : surtout de la navigation |
| 16 | app usage / phone usage tracker | statistiques | écho ; AC #4 sous « phone usage » | 2/5/3 ; App Usage, My Data Manager, StayFree | faible |
| 17 | app timer / app limits | limites par appli | « app limits » AC #1 (web : réglages iPhone et Samsung) | 2 à 5 gros ; Opal, StayFree, Untap | moyenne |
| 18 | app blocker | bloquer | terme de tête, 148 suggestions ; 9 titres sur 20 (haute) | 3/5/2 ; AppBlock, Stay Focused, ScreenZen | forte, mais tenue par des gros |
| 19 | block apps | bloquer | AC #2 (moyenne à haute) | 4/4/2 ; Block, AppBlock, AppLock Pro | forte |
| 20 | social media blocker | réseaux sociaux | « …app » AC #2 (moyenne) | 2/4/4 ; AppBlock, Stay Focused, Freedom | forte |
| 21 | block distracting apps | bloquer | absente des suggestions (basse) | 2/5/3 | moyenne : formule pour la description |
| 22 | stop scrolling (app) | arrêter de scroller | écho, 180 suggestions ; 7 titres sur 20 (moyenne) | 1/1/8 ; ScrollGuard, NoScroll, BrainPal | forte : terrain faible, colle à « Scrolling destroys » |
| 23 | doomscrolling / stop doomscrolling | idem | écho ; Play ne sort que 10 résultats (basse) | 0/0/10 ; StopSocial, Doomless, Unscroll | moyenne à forte : aucun gros |
| 24 | reels / shorts / instagram blocker | cacher les vidéos courtes dans l'appli | écho | 0 à 3 gros ; NoScroll, ScrollGuard | faible : on ne bloque pas un fil dans une appli |
| 25 | tiktok blocker | idem | écho | TikTok lui-même apparaît | faible |
| 26 | digital detox (app) | détox | 251 suggestions ; Play ne sort que 14 résultats (moyenne à haute) | 0/2/8 ; Digital Detox: Focus & Live, ZenMoo | forte : aucune appli à 100 k avis ne la tient |
| 27 | phone addiction (app) | addiction | écho (moyenne) | 2/3/5 ; blockit, minimalist phone, StayFree | moyenne : le mot n'est pas notre voix |
| 28 | phone detox | détox | écho (basse à moyenne) | 0/2/8 | moyenne |
| 29 | dopamine detox | habitudes | écho ; 18 titres sur 20 | 0/0/10 | faible : saturé, intention plus large |
| 30 | quit social media | arrêter | écho | 1/2/7 ; StopSocial, Quitzilla | faible à moyenne |
| 31 | focus app | concentration | terme de tête, 179 suggestions (haute) | 5/4/1 ; Focus Friend, Forest, Focus To-Do | moyenne : gros, tenu par Forest |
| 32 | focus timer (app) | session de focus | 139 suggestions ; « …app » AC #2 ; 7 titres sur 20 (moyenne à haute) | 3/4/3 ; Focus To-Do, Forest, Exocus | forte : le focus est notre boucle |
| 33 | pomodoro / pomodoro timer | minuteur | AC #1 et #3 sous « pomodoro » ; 20 titres sur 20 | 2/2/6 ; Pomodoro Timer, Focus To-Do, Goodtime | faible à moyenne : saturé |
| 34 | study timer | étudiants | écho ; 9 titres sur 20 | 5/2/3 ; YPT, Focus To-Do | faible |
| 35 | stay focused | navigation (deux applis portent ce nom) | absente des suggestions | 5/3/2 | faible |
| 36 | focus timer game / gamified focus timer | focus en jeu | AC #1 sous « focus timer g » (basse à moyenne) | 0/5/5 ; Exocus, My Little Pomodoro (Simulation), Focustown | très forte : c'est notre promesse |
| 37 | focus app game | focus en jeu | AC #2 sous « focus app g » (basse) | 1/2/7 ; Habitica, Exocus, Focus Friend | forte, petit volume |
| 38 | pomodoro game | minuteur en jeu | écho | 1/2/7 ; My Little Pomodoro, Focus Quest | moyenne |
| 39 | digital detox game | détox en jeu | AC #3 sous « digital detox g » (basse) | 0/1/9 ; Digital Detox: Focus & Live, emberglow (17 avis) | forte, presque vide, petit volume |
| 40 | habit tracker game | habitudes en jeu | écho | 0/2/8 ; Habitica, Habit Hunter | faible à moyenne |
| 41 | productivity game | tâches en jeu | écho | 3/3/4 ; Habitica, LifeUp | faible à moyenne |
| 42 | app blocker game | ambigu | écho ; suggestions de jeux de blocs (Block Blast) | 6/3/1 ; jeux de puzzle | faible : confusion |
| 43 | city builder **[jeu]** | jouer à un city builder | AC #2 (PS5, Switch, Steam) | 5/2/3 ; TheoTown, Pocket City 2, SimCity BuildIt | faible : géants, intention de pur jeu |
| 44 | cozy city builder **[jeu]** | jeu doux | écho ; 5 titres sur 20 | 2/0/8 ; Cozy City Builder, Cozy Town | moyenne, description longue seulement |
| 45 | cozy game **[jeu]** | jeu doux | écho | 1/2/7 ; Cats&Soup, Idle Ghost Hotel | faible à moyenne |
| 46 | idle city builder **[jeu]** | tycoon | écho ; 8 titres sur 20 | 0/4/6 | faible : on n'est pas un jeu idle |
| 47 | tower builder **[jeu]** | jeu d'empilement | écho ; 14 titres sur 20 | 0/0/10, jeux d'arcade | faible |
| 48 | kids screen time / parental control **[parental]** | surveiller un enfant | « screen time app for kids » AC #7 sous « screen time app » | 4/6/0 ; Family Link, Kids360, Qustodio | faible : mauvaise cible |
| 49 | screen time to cash **[mauvaise intention]** | gagner de l'argent | AC #4 sous « screen time » | Screen Time Money, Cash Hours | faible : éviter « earn », « reward » |

**Ce que ça dit**
- Les deux termes de tête sont « screen time » et « app blocker ». Chacun est tenu par quelques applis à des dizaines ou centaines de milliers d'avis. Une appli neuve, sans avis, ne passera pas devant elles avant longtemps (estimation, d'après la taille des premiers).
- La traîne « jeu » est presque vide : pour « screen time game », « gamified screen time », « focus timer game » et « digital detox game », aucune appli de temps d'écran en forme de jeu n'est dans les 10 premiers. Le volume y est probablement petit (estimation), mais c'est là qu'on peut être premier tout de suite.
- Catégorie : sur toutes les requêtes de temps d'écran, de blocage, de détox et de focus, 8 à 10 des 10 premiers sont en **Productivité**. La catégorie Simulation n'apparaît que sur des requêtes de jeu. Mais My Little Pomodoro, en Jeux > Simulation, est n° 1 sur « pomodoro game » et n° 2 sur « focus timer game » : un jeu peut gagner la traîne « jeu », aucun ne gagne les termes de tête.
- Les plus proches en concept, tous petits : Zen Forest: Focus City (50+ téléchargements, « Build a living isometric city every session »), Journey: Screen Time Control (2,7 k avis), emberglow (17 avis), et Island (section 9).
- Les titres des concurrents suivent « Marque + séparateur + mots-clés » et remplissent 28 à 30 caractères : *StayFree - Screen Time* (22), *ScreenZen・Screen Time Control* (29), *Opal Screen Time Limit & Timer* (30), *AppBlock - Block Apps & Sites* (29), *Forest: Stay Focused* (20), *one sec | app blocker, focus* (28), *NoScroll: Block Reels & Shorts* (30), *Exocus: Gamified Focus Timer* (28), *My Little Pomodoro: Focus Time* (30).

### Les 10 retenus et leur place

Google Play lit le titre, la description courte et la description longue (pas de champ de mots-clés). La politique interdit les listes de mots-clés et les répétitions : chaque terme dans une vraie phrase, 3 à 5 fois au plus dans la longue (brief T2).

| Mot-clé | Où | Pourquoi |
| --- | --- | --- |
| screen time | Titre | Terme de tête : sans lui, on est invisible. |
| screen time game (et gamified) | Titre | La traîne où personne n'est, et le mot qui dit le détour en un coup d'œil. |
| block apps / app blocker | Description courte | Deuxième terme de tête ; trop tenu pour le titre, mais il doit être là. |
| reduce screen time | Description courte | Ce que la personne tape quand elle veut le résultat. |
| focus timer | Description courte (« focus »), en entier dans la longue | Notre boucle ; terrain mixte. |
| screen time limit / daily limit | Longue | Notre réglage central, AC #1 sous « screen time l ». |
| stop scrolling / doomscrolling | Longue | Au plus un gros dans les 10 premiers ; répond à « Scrolling destroys ». |
| digital detox | Longue | Fort intérêt, aucune appli à 100 k avis en tête. Une fois, pour la recherche, jamais pour décrire la personne. |
| cozy city builder | Longue | Petit terrain ; amène des joueurs qui aiment le style. Secondaire. |
| screen time widget | Longue | Une vraie fonction, peu de concurrents qui la nomment. |

En réserve : social media blocker, screen time app for adults, focus timer game.

Ce qui en découle pour T2 (le titre final est son choix, en trois versions) : **Calamity: Screen Time Game** (26 caractères) plutôt que *Calamity: Screen Time Blocker* (29), que proposait l'agent. « Blocker » vise un terme plus cherché, mais on n'y passera pas devant AppBlock ou ScreenZen avant d'avoir des milliers d'avis, et il nous range parmi les bloqueurs, exactement l'objection qu'on veut éviter. « Game » nous rend premier tout de suite sur une traîne vide, et dit le détour à côté de titres qui disent tous *Control*, *Limit* ou *Blocker*. Description courte possible, à 80 caractères pile (proposée par l'agent, à retravailler par T2) : *Block apps and reduce screen time. Focus to build your city, or a calamity hits.*

### Focus ou blocage : ce que les gens cherchent (13 décembre)

Question de Steven : cherche-t-on plutôt une appli pour bloquer ses applis, ou une appli de focus ? Mesuré le
13 décembre 2026 sur la recherche Google (web), 12 derniers mois.

**Comment c'est mesuré**
- Keyword Planner (compte Google Ads sans campagne, donc des fourchettes) : 77 mots-clés, États-Unis puis
  France. Données brutes : `docs/marketing/donnees/keyword-planner-2026-12-13.csv`.
- Google Trends, expressions exactes entre guillemets, additionnées par famille avec « + ». C'est un indice
  relatif : il se compare à l'intérieur d'une ligne du tableau, pas d'un pays à l'autre.
- Ce n'est pas la recherche du Play Store : Google ne publie aucun volume pour elle.

| Famille (expressions exactes) | États-Unis | France | Monde |
| --- | --- | --- | --- |
| Bloquer : "app blocker" + "block apps" + "social media blocker" ; « bloquer application » + « bloquer une application » + « bloqueur application » | 35 | 4,1 | 8,6 (avec "block instagram" et "block tiktok") |
| Focus : "focus app" + "focus timer" + "concentration app" ; « application concentration » + « application focus » + « appli concentration » | 13 | 0,1 (1,0 pour les termes anglais) | 6,9 (avec "study timer") |
| Pomodoro : "pomodoro timer" + "pomodoro app" ; + « minuteur pomodoro » | 55 | 47,6 | pas mesuré |
| "doomscrolling" | 51 | 22,5 (autre comparaison) | 11,1 |

- **États-Unis, terme à terme** : "app blocker" 50, "stop scrolling" 45, "screen time app" 41, "focus app" 35,
  "focus timer" 19.
- **États-Unis sur 5 ans** (moyenne par année, de 2022 à 2026) : "app blocker" 4, 4, 7, 18, 28 ; "focus app"
  10, 10, 10, 16, 20 ; "screen time app" 4, 6, 6, 11, 23 ; "stop scrolling" 14, 19, 21, 18, 26 ; "focus timer"
  1, 2, 4, 6, 11. Le blocage a été multiplié par 7, le focus par 2, et il est passé devant il y a deux ans.
- **Fourchettes mensuelles, États-Unis** : "screen time" et "doomscrolling" 10 k à 100 k ; "app blocker",
  "focus app", "focus timer", "screen time app", "stop scrolling" 1 k à 10 k chacun ; "pomodoro timer" 10 k à
  100 k ; "brick phone" (le bloqueur physique) et "minimalist phone" 10 k à 100 k.
- **Fourchettes mensuelles, France** : « temps d'écran » 10 k à 100 k ; « bloqueur d'application », « bloquer
  une application », « arrêter de scroller », « application temps d'écran » 100 à 1 k chacun ; « application
  focus », « application concentration », « application pour se concentrer » 10 à 100 chacun.

**Ce que ça dit**
- On cherche plus à bloquer qu'à se concentrer : environ 2,7 fois plus aux États-Unis, environ 4 fois plus en
  France, et l'écart se creuse. En français, « focus » et « concentration » ne ramènent presque personne.
- Le plus gros mot reste « temps d'écran » / "screen time", gonflé par les réglages de l'iPhone. Il garde sa
  place dans le titre.
- Le problème se dit avec le mot « scroll » : "doomscrolling" est dans la tranche du dessus, "stop scrolling"
  au niveau de "app blocker".
- Le gros volume du monde « focus », c'est le pomodoro : des étudiants qui veulent un minuteur de travail.
  Autre besoin, pas notre cible.
- Limites : « bloquer une application » compte aussi des parents et du pare-feu, "screen time" des réglages de
  téléphone ; l'écart réel en faveur du blocage est donc un peu plus faible que le chiffre brut.

**Le besoin, d'après deux sondages lus à la source**
- [Pew Research](https://www.pewresearch.org/short-reads/2026/09/01/about-half-of-americans-say-they-spend-too-much-time-on-their-smartphone/),
  9 750 adultes américains, 26 mai au 1er juin 2026 : 53 % disent passer trop de temps sur leur téléphone
  (70 % des 18-29 ans, 64 % des 30-49 ans). 45 % ont essayé de réduire dans l'année (58 % des 18-49 ans).
  Parmi eux, 25 % disent avoir très bien réussi, 52 % à peu près, 23 % pas vraiment.
- [Ipsos bva et CESI](https://www.ipsos.com/fr-fr/node/1066371), 1 000 Français de 18 à 75 ans, 9 au 12 janvier
  2026 : 64 % se disent prêts à une pause numérique, d'abord sur les réseaux sociaux (73 % d'entre eux). 29 %
  le feraient sans outil, 16 % avec un limiteur strict de temps d'écran.

**Conséquence** : l'angle « bloquer ses applis contre le scroll » colle à ce que les gens tapent. « Focus »
sort du marketing ; en description courte, "Block apps" et "screen time" restent, "Focus to build" est à
réécrire.

## 8. Les articles : 25 idées, 10 retenues

**Comment c'est mesuré**
- Signal de volume : la saisie semi-automatique de Google aux États-Unis (`suggestqueries.google.com`, relevée le 9 décembre). « AC : oui » veut dire que la requête est proposée telle quelle ; les variantes disent ce que les gens ajoutent.
- Volumes chiffrés : seulement ceux publiés par Semrush sur ses pages publiques (États-Unis, octobre 2026), qui sont eux-mêmes des estimations de Semrush : « best app blockers » 22 200 par mois, « appblock » 2 400 ([Semrush, appblock.app](https://www.semrush.com/website/appblock.app/overview/)) ; « opal app » 5 400, « opal screen time » 320 ([Semrush, opal.so](https://www.semrush.com/website/opal.so/overview/)) ; « how do you block apps on an iphone » 3 600 ([Semrush, freedom.to](https://www.semrush.com/website/freedom.to/overview/)). Tout le reste : volume inconnu.
- Google Trends a refusé (erreur 429) : pas de tendance.
- Première page : l'outil de recherche web (États-Unis), proche de Google sans être identique. Il montre rarement Reddit, alors que « reddit » est proposé en complément de presque toutes ces requêtes : dans le vrai Google, Reddit est probablement en première page presque partout.
- Difficulté : une estimation à partir de qui occupe la première page. Sites médicaux et grands médias, sujet santé (YMYL) : haute. Forums, pages de vendeurs, articles datés : basse.

### Les 25 idées

| # | Requête visée | Intention, étape | Signal | Qui est en première page | Difficulté | Pourquoi Calamity est légitime |
| --- | --- | --- | --- | --- | --- | --- |
| P1 | why can't i stop scrolling | info, problème | AC : oui (+ « on my phone », « at night », « reddit ») | calm.com, psychologytoday.com, mindful.org, blog de freedom.to, deakin.edu.au | moyenne | On conçoit des boucles de récompense : on peut expliquer de l'intérieur (récompenses variables, pas de point d'arrêt) |
| P2 | what is doomscrolling | info, problème | AC : oui, 10 variantes | Wikipedia, WebMD, Mayo Clinic Press, Cleveland Clinic, Healthline | haute (définition, YMYL) | faible : rien à ajouter |
| P3 | how much screen time is too much for adults | info, problème | AC : oui (+ « per day », « young adults ») | time.com, blog de Superhuman, scripps.org, goodrx.com, freedom.to | moyenne à haute (YMYL) | moyenne : il n'existe pas de norme officielle pour les adultes ; on peut le dire et montrer comment lire ses chiffres sur Android |
| P4 | average screen time for adults | info, problème | AC : oui, 10 variantes | demandsage, bankmycell, backlinko, comparitech | haute (sites de statistiques très liés) | faible |
| P5 | am i addicted to my phone | info, problème | AC : oui (+ « quiz », « test ») | helpguide.org, Mount Sinai, Fortune, Fox News | haute (YMYL, addiction) | faible : on ne diagnostique pas |
| P6 | why is my screen time so high (android) | dépannage, problème | AC : oui, 10 variantes surtout iPhone | discussions.apple.com, communauté Samsung, androidauthority.com, medium.com | **basse** : aucune bonne page Android | forte : on lit nous-mêmes les statistiques d'usage d'Android |
| P7 | revenge bedtime procrastination | info, problème | AC : oui (+ « how to fix », « meaning ») | sleepfoundation.org, Cleveland Clinic, Harvard Health, NPR | haute | moyenne (à fondre dans M2) |
| P8 | what is brain rot | info, problème | AC : oui, mais variantes de mèmes et de jeux | builtin, Healthline, WebMD, Wikipedia | haute, intention décalée | faible |
| M1 | how to stop doomscrolling | how-to, méthode | AC : oui, 10 variantes (« at night », « adhd ») | TechCrunch, Fast Company, Cleveland Clinic, Scientific American, calm.com | moyenne à haute | forte |
| M2 | how to stop scrolling in bed | how-to, méthode | AC : « in bed », « at night », « before bed reddit » | dépêche AP reprise partout, Fast Company, NPR, Tom's Guide | moyenne : personne ne possède le sujet | forte : le soir est le moment des calamités |
| M3 | how to reduce screen time on android | how-to, méthode | AC : « how to reduce screen time » 10 variantes | Engadget, Android Authority, Which?, Consumer Reports | moyenne à haute (presse tech) | forte |
| M4 | how to set app limits on android | how-to, méthode | AC : oui (+ « samsung ») | support.google.com (Digital Wellbeing, Family Link), Tom's Guide, aura.com | moyenne : la page d'aide de Google est n° 1 | forte : presque tous les guides parlent de contrôle parental, pas d'un adulte qui se limite lui-même |
| M5 | how to block apps on android at certain times | how-to, méthode | AC : oui, 10 variantes ; le jumeau iPhone fait 3 600 par mois (Semrush) | androidauthority, airdroid, appblock.app, aura | moyenne (pages de vendeurs) | forte : expliquer les autorisations (accès à l'usage, accessibilité) en clair |
| M6 | app limits not working / screen time app that actually works | info, méthode | AC : « digital wellbeing not working », « screen time app that actually works » | itechguides, habitdoom.com (vendeur), forum MacRumors, 9to5google | **basse** | très forte : un minuteur qu'on ignore en un geste contre une conséquence qu'on voit |
| M7 | does grayscale reduce screen time | info, méthode | AC : oui (+ « reddit ») ; « grayscale phone » 10 variantes | Healthline, revues (Sage, Springer), dépôt de l'UvA, Well+Good | **basse à moyenne** | moyenne à forte : trois études réelles à réunir |
| M8 | dopamine detox | info, méthode | AC : oui, 10 variantes | Cleveland Clinic, time.com, calm.com, Australian Psychological Society | haute, science douteuse | faible |
| M9 | pomodoro timer app android that blocks apps | how-to, méthode | AC : « pomodoro timer app android », « focus timer app android » | presque que des fiches App Store, aucune page Android | moyenne | forte : un focus de 25 min bâtit un étage |
| C1 | best screen time app for android | comparatif | AC : oui ; « best app blockers » 22 200 par mois (Semrush) | digitaltrends, famisafe, airdroid, Android Authority, Tom's Guide | moyenne à haute | forte, en disant qu'on est l'éditeur d'une des applis |
| C2 | app blocker android free | comparatif | AC : oui (+ « reddit », « open source ») | dev.to (autopromo), airdroid, habitdoom, famisafe | basse à moyenne (pages minces) | forte |
| C3 | forest app alternatives android | comparatif | AC : oui (+ « reddit », « free », « android ») | alternativeto.net, un billet dev.to | **basse** | très forte : on est une alternative de jeu |
| C4 | opal for android / opal alternative | comparatif | AC : « opal for android » en tête ; « opal app » 5 400 par mois (Semrush) | dev.to, alternativeto, pages de concurrents, [l'aide d'Opal](https://help.opalapp.com/v3/introducing-opal-for-android) | **basse** | forte : Opal dit lui-même que la version Android n'a pas toutes les fonctions de l'iPhone |
| C5 | screenzen vs one sec | comparatif | AC : « screenzen vs » donne 8 suites (opal, one sec, appblock, bepresent…) | similarweb, avis WhistleOut, pages de vendeurs | basse | forte |
| C6 | gamified screen time apps | comparatif | AC : oui, sans variantes : petit volume (estimation, d'après la saisie semi-automatique) | Fast Company (Island), fiches App Store, TechCrunch | basse | la plus forte |
| C7 | digital wellbeing alternative android | comparatif | AC : oui (+ « samsung », « open source ») | alternativeto, gottabemobile, 9to5google 2019, phonearena 2018 | **basse** (pages de 2018-2019) | forte |
| C8 | best app blocker for adhd | comparatif | AC : oui (+ « best screen time app for adhd ») | dev.to, fiche Focus Bear, pages de vendeurs, freedom.to | basse en apparence, mais YMYL (TDAH) | moyenne : on n'est pas une appli pour le TDAH |

### Les 10 retenues

Trois pour le problème, quatre pour les méthodes, trois comparatifs et guides. Choisies sur trois critères : difficulté basse ou moyenne, angle Android que les autres n'ont pas, sujet où un petit studio qui fait un jeu sur l'écran a un vrai regard. Titres de travail : 60 caractères au plus.

| Étape | # | Titre de travail | Requête principale | Pourquoi celle-là |
| --- | --- | --- | --- | --- |
| Problème | 1 (P1) | Why You Can't Stop Scrolling, From People Who Design Games | why can't i stop scrolling | Notre regard le plus fort : on sait comment marche une boucle de récompense parce qu'on en construit une |
| Problème | 2 (P6) | Why Is My Screen Time So High on Android? | why is my screen time so high android | Difficulté basse, aucune bonne page Android, et on lit ces chiffres tous les jours dans le code |
| Problème | 3 (P3) | How Much Screen Time Is Too Much for Adults? | how much screen time is too much for adults | Grosse demande ; Pew 2026 tout frais ; dire honnêtement qu'il n'y a pas de seuil officiel |
| Méthode | 4 (M6) | Why App Limits Don't Work, and What Works Instead | screen time app that actually works | Difficulté basse, et c'est la thèse de Calamity (un minuteur s'ignore, une conséquence se voit) |
| Méthode | 5 (M2) | How to Stop Scrolling in Bed: An Android Plan | how to stop scrolling in bed | Le soir est le moment où l'on craque ; y fondre « revenge bedtime procrastination » |
| Méthode | 6 (M5) | How to Block Apps on Android at Certain Times | how to block apps on android | Guide pratique très cherché ; y fondre les limites par appli de Digital Wellbeing (M4) |
| Méthode | 7 (M7) | Does Grayscale Reduce Screen Time? What Studies Show | does grayscale reduce screen time | Trois études réelles, concurrence faible, aucun conflit avec notre produit |
| Comparatif | 8 (C1) | Screen Time Apps for Android, Tested and Compared | best screen time app for android | La page qui convertit ; on dit qu'on fait Calamity, et quand une autre appli convient mieux |
| Comparatif | 9 (C3 + C6) | Forest Alternatives for Android That Feel Like Games | forest app alternatives android | Difficulté basse, et c'est notre famille d'applis |
| Comparatif | 10 (C4 + C5) | Opal on Android: What Works and the Alternatives | opal for android | Requête de marque forte, pages actuelles minces ; y mettre la comparaison ScreenZen et one sec |

En réserve : C7 (Digital Wellbeing face aux applis, pages de 2019 à remplacer), M9 (pomodoro sur Android), C5 seul.

Note sur « Tested » (article 8) : à n'écrire que si T5 installe vraiment chaque appli sur un téléphone Android ; sinon, « Compared ».

Note sur « best » : la requête C1 contient « best », mais le titre ne le dit pas. Le socle interdit « best » pour parler de nous ; dans un comparatif, on évite aussi de l'écrire pour ne pas sembler se classer premier.

Note sur le titre 1 : « From People Who Design Games » n'est vrai que si l'article parle de la conception de Calamity. À garder seulement si Steven est d'accord pour signer ainsi (« The Calamity team at Unfried »).

### Santé (YMYL) : P1, P3, M2, M7 et tout ce qui touche au sommeil ou à l'humeur

- Citer des études publiées et Pew, et dire quand une étude ne montre qu'un lien, pas une cause.
- Ne rien diagnostiquer : l'« addiction au téléphone » n'est pas un diagnostic officiel.
- Une ligne : si ça pèse sur ton sommeil, ton travail ou ton humeur, parles-en à un professionnel.
- Une date de relecture sur chaque article. Jamais « Calamity soigne » quoi que ce soit.

### Les sources que plusieurs articles peuvent citer (liens ouverts le 9 décembre)

1. [Pew Research Center, 1er septembre 2026](https://www.pewresearch.org/short-reads/2026/09/01/about-half-of-americans-say-they-spend-too-much-time-on-their-smartphone-and-some-are-trying-to-cut-back/) : 9 750 adultes américains, du 26 mai au 1er juin 2026. 53 % disent passer trop de temps sur leur smartphone (70 % des 18-29 ans, 64 % des 30-49 ans) ; 45 % ont essayé de réduire dans l'année (62 % chez ceux qui trouvent qu'ils en font trop) ; parmi eux, 25 % y sont très bien arrivés, 52 % un peu, 23 % pas vraiment ; 41 % disent que le téléphone nuit à leur sommeil (62 % des moins de 30 ans).
2. [Grüning et al., PNAS 2023](https://pmc.ncbi.nlm.nih.gov/articles/PMC9974409/) : one sec, 280 personnes sur 6 semaines, 57 % de tentatives d'ouverture en moins. Un des auteurs est le fondateur de one sec : le dire.
3. [Haliburton et al., CHI 2024](https://www.medien.ifi.lmu.de/pubdb/publications/pub/haliburton2024chi/haliburton2024chi.pdf) : 1 039 utilisateurs de one sec ; les tentatives baissent puis se stabilisent après une vingtaine de jours. Même lien d'intérêt.
4. [Lu et al., InteractOut, CHI 2024](https://arxiv.org/abs/2401.16668) : sur Android, 42 personnes sur 5 semaines ; une friction douce fait mieux qu'un verrou minuté (15,6 % d'usage en moins, mieux accepté).
5. [Castelo et al., PNAS Nexus 2025](https://academic.oup.com/pnasnexus/article/4/2/pgaf017/8016017) : essai randomisé, 467 personnes privées d'internet mobile 2 semaines ; 91 % vont mieux sur au moins un critère (attention, santé mentale, bien-être).
6. [Dekker et Baumgartner, 2024](https://pure.uva.nl/ws/files/227312734/Is_life_brighter_when_your_phone_is_not.pdf) : le noir et blanc fait gagner environ 20 min par jour, sans changer le nombre de déverrouillages.
7. [Hjetland et al., Frontiers in Psychiatry 2025](https://www.frontiersin.org/journals/psychiatry/articles/10.3389/fpsyt.2025.1548273/full) : environ 45 000 étudiants ; chaque heure d'écran au lit en plus va avec 59 % de risque en plus de symptômes d'insomnie et 24 min de sommeil en moins. Lien, pas cause.
8. [Lieder et al., JMIR Serious Games 2024](https://pmc.ncbi.nlm.nih.gov/articles/PMC10998180/) : des points de jeu augmentent les jours où l'on fait l'effort (14,7 contre 11,6), sans renforcer l'habitude elle-même. C'est la limite honnête de notre approche, à dire dans l'article 9.
9. [9to5Google, février 2026](https://9to5google.com/2026/02/20/google-has-ignored-androids-digital-wellbeing-tools-for-years-so-whats-next/) : les minuteurs de Digital Wellbeing sont un « speed bump » qu'on contourne en deux gestes. [9to5Google, mai 2026](https://9to5google.com/2026/05/12/android-digital-wellbeing-pause-point-upgrade/) : Pause Point, une pause d'une dizaine de secondes avant les applis choisies, déployée en 2026.

Sauf Pew et le Pause Point de 9to5Google (relus par moi), ces résumés viennent de l'agent de recherche ; le PDF de la CHI 2024 n'a été lu que par son résumé. T5 relira chaque source avant de la citer.

## 9. La concurrence, comme preuve de marché

Relevé le 9 décembre 2026 sur les fiches Google Play américaines (`hl=en&gl=US`), lues dans les données de la page ; les descriptions courtes de 80 caractères ne s'affichent pas sur le web, elles viennent de ces données. Captures téléchargées et légendes relevées à l'œil : `C:\Users\Steven-PC\AppData\Local\Temp\claude\s\814774549718\scratchpad\competitors\` (dossier temporaire, à recopier dans `art/` si on veut les garder). Jomo n'est pas sur Google Play (recherches « jomo » et « jomo screen time » vides) : fiche App Store américaine.

| Appli | Titre (caractères) | Description courte | Note, téléchargements | Ton | Promesse, leurs mots |
| --- | --- | --- | --- | --- | --- |
| [Opal](https://play.google.com/store/apps/details?id=com.withopal.opal&hl=en&gl=US) | Opal Screen Time Limit & Timer (30) | Block distracting Apps, stop scrolling, focus better. Control to stay focus | 4,6 (13,2 k avis), 1 M+ | Tech bien-être haut de gamme, logos de presse | "Cut Your Screen Time in Half and Reclaim Your Life" |
| [one sec](https://play.google.com/store/apps/details?id=wtf.riedel.onesec&hl=en&gl=US) | one sec \| app blocker, focus (28) | Screen Time, ADHD, Limit Social Media, Restrictions, Mental Health, Distractions | 4,8 (46,7 k), 1 M+ | Scientifique, « indie » | "57% fewer app openings", étude avec le Max-Planck |
| [Forest](https://play.google.com/store/apps/details?id=cc.forestapp&hl=en&gl=US) | Forest: Stay Focused (20) | Pomodoro study timer to beat phone addiction, manage ADHD & stay focused. | 4,3 (815 k), 50 M+, contient des pubs | Mignon, l'arbre qui meurt | "Make Focus Addictive" |
| [Island](https://play.google.com/store/apps/details?id=com.appsidekit.island&hl=en&gl=US) | Island: Screen Time + Focus (27) | Reduce screen time, set app limits, grow your island, focus better | 4,4 (52 avis), 1 k+, sortie le 19 août 2026 | Joueur, « sans nous faire la morale » | "your farm prospers", "without the nagging" |
| [Finch](https://play.google.com/store/apps/details?id=com.finch.finch&hl=en&gl=US) | Finch: Self-Care Pet (20) | Mood journal, habits, self-care tracker, self-love | 4,9 (648 k), 10 M+ | Doux, soutien | "Take care of your pet by taking care of yourself!" |
| [BePresent](https://play.google.com/store/apps/details?id=com.bepresent.android&hl=en&gl=US) | BePresent (9) | Block apps, focus & rewards | 4,8 (43 k), 100 k+ | Battage, preuves sociales | "reclaim 15 hrs every week", "#1 Screen Time app" |
| [Jomo](https://apps.apple.com/us/app/id1609960918) (iPhone seulement) | Jomo - App Blocker & Focus (26) | (sous-titre) Screen Time Control & Limits | 4,8 (2,6 k notes US) | Joyeux, mode strict | "Cut bad screen time", "-50% in the first week" |
| [ScreenZen](https://play.google.com/store/apps/details?id=com.screenzen&hl=en&gl=US) | ScreenZen・Screen Time Control (29) | Delay opening, interrupt scrolling, block apps and websites, reduce screen time. | 4,8 (37,7 k), 1 M+ | Fonctionnel | "Regain your freedom." |
| [StayFree](https://play.google.com/store/apps/details?id=com.burockgames.timeclocker&hl=en&gl=US) | StayFree - Screen Time (22) | Block distracting apps and sites. Increase productivity and stay focused! | 4,5 (284 k), 10 M+ | Données, vendeur | "Maximize Life, Minimize Screen Time!" |

Légendes des captures, pour voir le registre : Opal *"Opal blocks distractions for you."*, *"Locks the apps you keep opening."* (avec « Past you was right. ») ; one sec *"Rewire your brain to hate scrolling."*, *"Doomscroll emergency brake"* ; Forest *"Make Focus Addictive"*, *"Block Apps, Scroll Less"* ; Island *"take control of your screen time without the nagging"*, *"When you stay within your limits, your farm prospers"* ; BePresent *"reclaim 15 hrs every week"*, *"loved by millions"* ; ScreenZen *"Most customizable app blocker"*.

**Ce qui revient partout**
- Les logos d'Instagram et TikTok dans les captures (8 sur 9) et un écran « X is blocked » (5 sur 9).
- De gros chiffres de temps gagné : « in half » ou 50 % (Opal, one sec, Jomo), « six years of life » (Opal), « 15 hrs every week » (BePresent).
- La preuve sociale : « #1 » ou « highest rated » (Opal, BePresent, StayFree), nombres d'utilisateurs, lauriers de notes, logos de presse, témoignages nommés.
- La science et le TDAH (one sec, Forest, BePresent : « science-backed »), le mot « addiction », parfois retourné en argument (« Make Focus Addictive », « addicted to staying OFF your phone »).
- Des mots d'alarme : « Doomscrolling Alert! », « emergency brake », « No Reels for you! ».
- Le paragraphe sur l'API d'accessibilité, dans toutes les fiches Android qui bloquent.
- Des palettes bleues et violettes, un cadre de téléphone partout, souvent une mascotte.
- Tous gratuits avec achats intégrés ; seul Forest affiche des pubs.

**Ce que personne ne dit, et qu'on peut tenir**
- **Aucune cité, aucune tour.** Le mot « city » n'apparaît dans aucune description. Les mondes de jeu sont un arbre (Forest), une ferme sur une île (Island), un animal (Finch).
- **« No account » et « no ads » ne sont mis en avant par personne** : StayFree les glisse dans une liste. **« Your screen time stays on your phone »** n'est dans aucun titre, aucune description courte, aucune légende. one sec le dit dans sa description (« All data remains offline and on-device ») et sa section « Sécurité des données » le confirme (aucune donnée collectée) : c'est la seule. Opal l'écrit dans sa description, mais sa section « Sécurité des données » dit le contraire (partage de la localisation, données non chiffrées) : un rappel qu'il faut que notre fiche et notre formulaire disent exactement la même chose.
- **Pas d'accessibilité** : Calamity bloque sans l'API d'accessibilité (accès à l'usage et affichage par-dessus), donc sans le paragraphe que tout le monde doit afficher.
- **Pas de culpabilité** : seuls Island (« without the nagging ») et Finch s'en approchent ; les écrans de blocage des autres grondent.

**À savoir : Island est le plus proche.** Selon sa fiche Play (relevée le 9 décembre), rester sous sa limite augmente la production de sa ferme, dépasser amène des tempêtes « that can wreak havoc on your island », et un focus bloque les applis pendant une partie de pêche. [TechCrunch](https://techcrunch.com/2026/11/16/island-is-a-new-screen-time-app-that-turns-staying-off-your-phone-into-a-game/) le décrit au contraire comme une appli qui ne bloque pas, annonce 49 % de rétention à 30 jours (chiffres de l'éditeur, premiers tests) et un abonnement à 39,99 $ par an pour les limites par appli. Island est petit sur Android (1 k+ téléchargements, 52 avis), tourné vers les amis (classements, îles liées) et soutenu par Y Combinator. Conséquences pour nous :
- La phrase de `docs/temps-ecran.md` (« aucune n'utilise des catastrophes pour punir le scroll ») n'est plus vraie. Ne jamais écrire « the first » ni « the only ».
- Notre différence tient à ce qu'Island n'a pas : **une cité qu'on bâtit soi-même** (on choisit quoi et où, la tour monte étage par étage), **la calamité qu'on voit marcher vers la cité** avant qu'elle frappe, et **le sérieux sur les données** (pas de compte, pas de pub, rien qui sort sur le temps d'écran, pas d'accessibilité). Island est social, Calamity est à soi.
- Ce qui nous distinguerait sur le store : un monde de jeu chaud (désert, tour ocre, nuit dorée) dans une catégorie bleue et violette ; des captures sans logos d'Instagram ni écran qui gronde ; des faits vérifiables à la place des « #1 » et des « 6 years of life » ; la confidentialité dite en clair dès la description courte.

## 10. Les choix de Steven

**1. Le slogan** (section 4)
- A. *Focus builds your city. Scrolling destroys it.* La règle du jeu, mot pour mot l'écran d'ouverture.
- B. *The city builder you play by putting your phone down.* Le paradoxe, pour les joueurs.
- C. *Scroll less. Save your city.* Court, mais sonne comme un ordre.

**Ma recommandation : A**, avec B comme phrase d'appui. La fiche, le site et le premier écran disent la même chose, et la règle ne juge personne.

**2. Les 10 sujets d'articles** (section 8)
1. Why You Can't Stop Scrolling, From People Who Design Games
2. Why Is My Screen Time So High on Android?
3. How Much Screen Time Is Too Much for Adults?
4. Why App Limits Don't Work, and What Works Instead
5. How to Stop Scrolling in Bed: An Android Plan
6. How to Block Apps on Android at Certain Times
7. Does Grayscale Reduce Screen Time? What Studies Show
8. Screen Time Apps for Android, Tested and Compared
9. Forest Alternatives for Android That Feel Like Games
10. Opal on Android: What Works and the Alternatives

**Ma recommandation : ces 10.** Trois sur le problème, quatre sur les méthodes, trois comparatifs, presque tous en difficulté basse ou moyenne, avec un angle Android que la première page n'a pas. Commencer par 4, 2 et 9 : difficulté basse et c'est là que Calamity a le plus à dire.

**3. La catégorie du store** (pas demandé par le brief, mais le titre en dépend ; section 7)
- Productivité : là où sont 8 à 10 des 10 premiers sur toutes les requêtes de temps d'écran, et là où Forest et Island se rangent.
- Jeux > Simulation (le choix de la fiche française) : dit que c'est un jeu, mais on y croise des joueurs qui ne veulent pas qu'on leur bloque quoi que ce soit, et aucun jeu n'y gagne les termes de tête.

**Ma recommandation : Productivité**, avec « Game » dans le titre (*Calamity: Screen Time Game*). Le jeu se voit dans le titre et les captures ; la catégorie, elle, nous met là où cherchent les gens qui ont le besoin. La fiche française disait déjà « à revoir si les recherches temps d'écran comptent plus » : elles comptent plus.

**4. À vérifier à la main avant de figer le titre** : chercher « Calamity » sur Google Play (homonymes, jeux du même nom). Non fait ici pour ne pas envoyer le nom du projet à un service extérieur.

### Ce que Steven a choisi (9 décembre 2026)

- **Slogan : B**, *The city builder you play by putting your phone down.* C'est la phrase de tête de la fiche, du site, de la vidéo et des posts. La règle *Focus builds your city. Scrolling destroys it.* reste la traduction de l'écran d'ouverture de l'appli et peut servir de phrase d'appui.
- **Catégorie : Productivité**, titre de travail *Calamity: Screen Time Game* (à confirmer après la recherche du nom sur Google Play).
- **Articles : les 10 proposés**, en commençant par 4, 2 et 9.
