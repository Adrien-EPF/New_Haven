# Simulateur de combat

Méthode C de `histoire/systeme-combat/systeme-combat.md` : fait jouer des milliers de combats entre IA pour repérer les gros déséquilibres. Il ne remplace pas les tests en jeu. Python 3 (testé avec 3.14), aucune dépendance. ⚠️ Les données contiennent les attaques des personnages (spoilers légers).

## Lancer

Depuis `outils/simulateur-combat/` :

```
python simuler.py                        campagne complète (environ 1 h 30 sur 8 cœurs), graine 20261203
python simuler.py --graine 42            autre graine
python simuler.py --echelle 0.02         mode rapide (6 min), rangé dans resultats/essai/
python simuler.py --campagne campagne-3  nom du dossier (défaut : le numéro suivant)
python simuler.py --comparer             refait seulement resultats/comparaison.csv
python simuler.py --debut                attaques de départ seulement
python simuler.py --donnees DOSSIER --sortie DOSSIER   tester une copie modifiée des données
python simuler.py --ia-reference tacticienne           autre IA pour les séries de base (défaut : glouton)
python simuler.py --ia-reference prudent,abri,recul    plusieurs : chaque camp en tire une à chaque combat
python -m unittest discover -s tests -t . -p "test*.py"   tests des règles
python exporter_parite.py                combats de référence pour les tests du jeu Godot (jeu/tests/)
```

Même graine, mêmes données, même code : mêmes résultats. Tout va dans `resultats/`, ignoré par git, **un dossier par campagne** :

- `campagne-1/` : première campagne (PV × 10, base × Attaque ÷ Défense, départ 2 + 2). Le code actuel, avec ces anciens réglages, redonne les mêmes combats.
- `campagne-2/` : règles validées le 3 décembre 2026.
- `comparaison.csv` : une ligne par mesure, une colonne par campagne (victoires et part des dégâts par personnage, avantage du premier joueur, durée médiane). `ecart` : les deux dernières campagnes.

Une campagne existante n'est jamais remplacée sans `--ecraser`. Chaque dossier contient `rapport.html`, un CSV par tableau, `combats.csv` (un combat par ligne), `journaux/` (quelques combats racontés, dont les bloqués), et à partir de la campagne 2 une copie des données et réglages utilisés.

## Où changer quoi

| Quoi | Où |
|---|---|
| Stats, attaques, dégâts, portées, durées | `jeu/donnees/combat/personnages/*.json` |
| PV (`pv_base`, `pv_par_point`) et dégâts (`degats_coefficient`, `degats_reference`, `degats_exposant_attaque`, `degats_exposant_defense` : 1 si absent) | `jeu/donnees/combat/regles.json` |
| Réserve d'énergie (`energie_par_point` ; `energie_arrondi` : `"haut"`, `"bas"`, ou absent) | `jeu/donnees/combat/regles.json` |
| Cases de déplacement (`deplacement_diviseur` ; `deplacement_arrondi` : `"bas"`, ou au-dessus si absent) | `jeu/donnees/combat/regles.json` |
| Esquive (`esquive_par_point_vitesse`, `esquive_rembourse_magie` ; aucune si absents) ; champ `esquivable` d'une attaque pour forcer son classement | `regles.json`, `personnages/*.json` |
| Effets de case, objets, formation de départ, autres règles | `jeu/donnees/combat/*.json` |
| Placements, rôles (bloqueurs, fragiles), poids de chaque IA | `reglages.json` |
| Taille des campagnes, arrêt de sécurité, seuils d'alerte | `reglages.json` |

Dans les données, `provisoire` liste les champs ◆. Une attaque à plusieurs visées (Rafale) a une liste `visees`. `genre` choisit la mécanique (frappe, posture, couverture, murs, deplacement, case, attente, differee, fil) ; une mécanique nouvelle demande du code dans `simulateur/moteur.py`, une valeur jamais.

`effets[].ou` : `cible` (chaque case touchée), `centre` (première seulement), `croix` (la case et ses 4 voisines).

## Les joueurs simulés

- **Glouton** : note chaque case et chaque action, joue la meilleure, sans anticiper. Il remplace un personnage blessé, épuisé ou mal placé par le profil de banc le plus proche en stats.
- **Spammeur** : une attaque offensive par personnage ; faute d'énergie, ses classiques.
- **Ne change jamais**, **change trop** (40 % de chance de sortir dès qu'il peut atteindre le bord), **varie** (jamais deux fois de suite la même attaque), **prudent**, **fonceur** (ni défense ni remplacement), **hasard**.

### IA protectrices (campagne 2)

Toutes partent de la gloutonne, avec des poids en plus (`reglages.json`, `profils`). Aucune valeur n'est propre à un personnage, seuls les rôles le sont.

| IA | Comportement |
|---|---|
| **protectrice** | Les bloqueurs (Ezra, Jordan, Kaïo) se placent entre l'ennemi et les fragiles. Les fragiles (Tess, Sixtine, Lily) cherchent une case derrière un allié et hors de portée au tour suivant. Murs et Couverture comptent plus devant un fragile (c'est ainsi que Mark protège, avec ses Ailes) |
| **protectrice-legere** | Pareil, à moitié |
| **protectrice-cible** | Protectrice, et concentre ses coups sur le fragile adverse le plus exposé |
| **protectrice-recul** | Protectrice, et reste à la plus grande distance d'où elle peut tirer |
| **protectrice-mixte** | Les deux |
| **escorte** / **abri** | Une seule moitié de la protectrice : les bloqueurs, ou les fragiles |
| **cible** / **recul** | La gloutonne, avec seulement la concentration ou le recul |

« Hors de portée » est calculé exactement (déplacements, trajectoires, murs et alliés qui arrêtent les tirs), pour un ennemi qui agirait seul : une poussée adverse suivie d'un tir n'est pas prévue.

Les poids sont des choix de départ. Un réglage rapide (14 variantes, 400 combats chacune contre la gloutonne, graine à part) n'a montré aucune différence au-delà du bruit (± 5 points), donc rien n'a été retenu « au meilleur score ».

### IA tacticienne (test 4)

La gloutonne avec des défenses notées sur ce qu'elles arrêtent vraiment (`"tactique": true` dans `reglages.json`) :

- **Murs et Ailes protectrices** : dégâts des tirs en ligne (directs ou perçants) que le mur empêcherait au prochain tour adverse, calculés exactement (déplacements, trajectoires), meilleure menace par allié, plafonnés aux PV du mur, × 1,5 pour un mur de 2 tours ; petit bonus si le mur allonge le chemin d'un ennemi au contact vers un fragile.
- **Forme de pierre** : sa réduction et le mur qu'Ezra fait contre les tirs perçants, × `duree_forme` ; il n'en sort qu'après 2 tours sans menace sur lui ni sur un allié derrière lui.
- **Couverture** : menace maximale sur le voisin le plus menacé, moins les dégâts que Jordan prendrait.
- Pas de lassitude sur la défense quand un fragile est menacé (`lassitude_defense`).

Avec plusieurs IA de référence, le tirage vient de la graine du combat (reproductible, mêmes équipes qu'avec une seule IA), `personnages-par-ia.csv` et `personnages-par-ia-duels.csv` donnent les victoires selon l'IA du camp, et la colonne `camp_teste` de `combats.csv` dit quel camp joue le profil scripté ou le spammeur.

`--ia-reference` remplace la gloutonne dans les séries `equipes`, `profils`, `duels`, `duels-profils` et `duels-spam` (les profils scriptés partent toujours de la gloutonne), et l'IA choisie est écrite dans le `reglages.json` de la campagne. Elle défend nettement plus, mais perd environ 60 % de ses combats contre la gloutonne (essai de 400 combats, données du test 3) : défendre coûte un tour qu'une IA sans anticipation ne regagne pas.

### Placements comparés

Dans la formation validée (3 au bord, 1 devant), selon qui va devant : **resistant-devant** (défaut : PV × Défense, ligne au hasard, le plus fragile juste derrière), **resistant-milieu** et **resistant-bord** (même choix, ligne imposée), **rapide-devant**, **frappeur-devant**, **fragile-devant** (témoin), **hasard**. Hors de la règle, pour comparer : **hors-regle-2-2** (campagne 1), **hors-regle-1-3** (3 devant, 1 au bord), **hors-regle-avance** (même forme, une colonne plus loin).

### Séries de la campagne

`equipes` (toutes les compositions, gloutonne : comparable à la campagne 1), `equipes-bis` (les mêmes, IA protectrice des deux côtés), `profils`, `duels`, `duels-profils`, `duels-spam` (inchangées), `tournoi-ia` et `tournoi-placements` (toutes les paires, équipes au hasard, rejouées en échangeant les camps), `initiative-miroir` et `initiative-divers` (premier **imposé**, une fois chaque camp : avantage pur de commencer, par IA et par placement).

## Limites connues

- Pas encore faits : l'IA qui anticipe plusieurs coups (prévue plus tard) ; les **prédateurs**, car les fiches ne donnent ni stats ni attaques pour eux, et la créature 2 × 2 cases ; la mêlée à 6, la mort et l'abandon.
- L'anticipation des IA protectrices se limite à la menace du prochain tour adverse, et aucune IA ne prépare de combo.
- Dans `comparaison.csv`, les règles **et** le placement changent entre les campagnes 1 et 2 : l'écart mesure les deux à la fois. Pour isoler un changement, lancer une campagne avec `--donnees`.
- L'IA gloutonne ne prépare pas de combo entre deux personnages et n'anticipe pas la riposte. Les attaques de soutien, de placement et de mur sont donc sous-évaluées : une alerte « rare » dessus ne prouve rien.
- Les poids de l'IA (`reglages.json`) sont communs à tous les personnages, mais ils influencent les usages.
- Les taux par personnage en 4 contre 4 suivent la composition de départ ; les remplacements brouillent un peu la mesure.
- Les duels sont presque déterministes (départ fixe, IA sans hasard notable) : les 0 % ou 100 % de la matrice mesurent un seul scénario rejoué, et les marges « ± 95 % » des duels sont trop optimistes.

## Règles interprétées ◆ (à valider)

Chaque ligne est un choix du simulateur là où les fiches sont muettes ou ambiguës. « Réglable » : une valeur JSON suffit.

### Terrain, déploiement, tours

1. **Déploiement** (formation validée : 3 au bord, 1 juste devant ; `formats.json`). ◆ Les 3 du bord occupent chacun une ligne. ◆ Le placement par défaut de l'IA : le plus résistant est celui qui a le plus grand PV × Défense, sur une ligne au hasard, avec le plus fragile juste derrière. ◆ Les deux équipes se placent sans voir le placement adverse. Duel : ligne du milieu, chacun à son bord (inchangé).
2. ◆ **Vitesse globale** : somme des Vitesses des personnages sur le terrain. Égalité : tirage au sort. Le simulateur peut imposer le premier (équipe qui surprend).
3. ◆ **Orientation libre** : une attaque en ligne ou « devant » peut viser le camp adverse ou son propre camp. Réglable (`orientation_libre`).
4. ◆ « **Case voisine** » : les 4 cases en croix, pas les diagonales. « En ligne » : toujours le long de la ligne, jamais de la colonne.
5. ◆ Les distances (portée en cloche, murs, Envol, Cercle) comptent une diagonale pour 2, comme le déplacement.
6. ◆ « **Toute la ligne** » : de l'attaquant jusqu'au bord, dans un seul sens.
7. ◆ « Les 3 cases de la **colonne** » : toute la colonne, même si l'attaquant est sur une ligne du bord.
8. ◆ On **traverse ses alliés** sans pouvoir s'y arrêter. Une diagonale peut passer entre deux cases bloquées. Un KO n'occupe plus sa case.
9. Un camp est battu quand tous ses personnages sur le terrain sont KO **et** que son banc est vide (validé ; sans banc, rien ne change). ◆ Il est aussi battu si plus personne n'est debout au début de son tour et qu'aucun remplaçant ne peut entrer, parce que les cases du bord sont bloquées.
10. ◆ Les combats sans camp debout (renvoi mutuel) sont nuls. 200 tours = « bloqué », une protection et non une règle.

### Dégâts

11. Formule « attaque accentuée » et PV = 30 + 7 × stat (validés). ◆ Tout se multiplie puis s'**arrondit au plus proche**, minimum 1 par coup. Réglable (`degats_minimum`).
12. ◆ **Se préparer** : −7,5 % (milieu de la fourchette 5 à 10 %). Réglable.
13. ◆ Les **dégâts fixes** (feu, poison) ignorent toute défense. Ils ne comptent ni comme « viser » ni comme « toucher ».
14. ◆ Les réductions se multiplient (Forme de pierre et Se préparer : 0,5 × 0,925).

### Esquive (test 7, seulement avec ses clés dans `regles.json`)

Règle et classement des attaques : `test-7.md`. Précisions validées par l'auteur le 17 décembre 2026 :

- **Voile de vent** : une magie arrêtée par le Voile n'est pas remboursée, seule l'esquive naturelle rembourse.
- **Couverture** : c'est le personnage qui couvre qui tente l'esquive, avec sa propre Vitesse.
- Une esquive n'annule pas les mouvements de l'attaquant (élan, charge, repli, Fil-éclair), et la cible compte quand même comme visée (pas de remboursement de sa Parade chargée).
- Le Cercle de couteaux n'est remboursé qu'au moment où les couteaux tombent.

### Trajectoires, tir ami, murs

15. ◆ Sans mention « alliés compris », une attaque **passe à travers les alliés** sans les toucher, tir direct compris. Réglable (`allies_bloquent_tirs_directs`).
16. ◆ **Défense d'un mur** : 5. ◆ L'attaque accentuée vaut aussi contre les murs (base 10, Attaque 5 : 8 au lieu de 10), dont les 30 PV n'ont pas changé : les murs tiennent donc un peu mieux face aux petites Attaques. Réglable (`mur_defense`).
17. ◆ Un mur **allié** arrête aussi nos tirs, et un bloc de glace encaisse alors le coup. Ezra en pierre arrête le tir d'un allié sans être blessé, sauf attaque « alliés compris ».
18. ◆ Les attaques de zone (Toupie, colonnes…) abîment les murs ennemis dans la zone ; elles ne sont pas arrêtées par eux. La **Boule de feu** arrêtée par un mur l'abîme et n'explose pas ; son explosion touche aussi Sixtine si elle est à côté.
19. ◆ La Boule de feu et la Charge de pierre s'arrêtent aussi sur le premier **allié** rencontré (la Boule explose, la Charge est impossible).
20. ◆ **« Son mur a ses propres PV (90) »** : la fiche dit encore 90, alors qu'Ezra a maintenant 93 PV. ◆ Le simulateur comprend que ce sont les PV d'Ezra, pas une réserve en plus. Brise-mur ×2 et −50 % s'annulent donc contre lui.
21. ◆ Rempart de glace : une colonne à 3 cases de Jordan au plus ; les cases occupées n'ont pas de bloc. Un bloc peut être posé sur une case à effet.
22. ◆ **Fournaise** : brûle les cases des personnages touchés (comme le calcul de sa valeur : 3 cases), pas toute la ligne.
23. ◆ **Rafale latérale** et **Fil de retour** : ennemis seulement (leur valeur n'a pas le ×0,8), arrêtés par un mur. La Rafale latérale pousse au choix vers le haut ou le bas (sinon l'exemple A vers B de la fiche est impossible).
24. ◆ Flèche empoisonnée : 6 dégâts sur la cible seule, les 4 cases autour sont seulement empoisonnées.
25. ◆ Les attaques en cloche offensives visent un ennemi, pas une case vide.

### Poussées et déplacements

26. ◆ Pousser : à l'opposé de l'attaquant, ou dans le sens du tir. Si une seule case est libre sur deux, la cible recule d'une. Plusieurs cibles : la plus lointaine d'abord.
27. ◆ On ne peut pas être poussé **dans des ronces** (« personne ne peut y entrer ») ni dans un mur.
28. ◆ **Glissade** : +1 case à chaque case gelée traversée ; elle s'enchaîne. Le Harpon fait glisser aussi ; Vent porteur, Envol et le recul de Lily non.
29. ◆ Case gelée en diagonale : 3 cases de déplacement (2 + 1).
30. ◆ Un déplacement forcé déclenche feu et Tir de couverture. Envol ne touche que la case d'arrivée ; Vent porteur les touche toutes, en ligne ou en colonne.
31. ◆ Vent porteur et Envol atteignent un allié **n'importe où** sur la grille et le sortent des ronces.
32. ◆ « Avance d'1 case de plus » : facultatif, dans les 4 directions, pas sur une case gelée. Autorisé en Forme de pierre, comme la Charge de pierre.
33. ◆ Coup et repli : recul à l'opposé de la cible ; si la case est prise, Lily reste.

### Effets et états

34. ◆ **« 2 tours »** : l'effet disparaît au début du 2ᵉ tour suivant de l'équipe qui l'a posé ; il couvre donc 2 tours adverses. Pareil pour les blocs de glace. Le soin sert 2 fois si l'allié joue après Tess, sinon 1 fois.
35. ◆ « Finit son tour » : fin du tour **du personnage**, pas de l'équipe.
36. ◆ **Ronces** : retiennent la cible pendant son prochain tour seulement, puis elle peut sortir ; la case reste interdite 2 tours. Si l'effet est remplacé, elle est libre. Pas de remplacement depuis une case de ronces.
37. ◆ Flèche empoisonnée (ou tout effet) esquivée par le Voile : rien n'est posé.
38. ◆ **Figé** : le tour perdu commence et finit quand même (défenses qui tombent, remboursement, poison, Cercle qui s'abat). Figé deux fois = un seul tour perdu. Ses défenses déjà prises et sa Couverture restent actives.

### Défenses

39. ◆ **Remboursement** : seulement Parade chargée, Voile de vent et Bouclier de flammes (les trois validées). Généraliser = ajouter `rembourse_si_non_cible` dans le JSON. L'énergie est payée, puis rendue au début du tour suivant. « Ciblé » = pris dans une attaque, même de zone, même esquivée, même alliée.
40. ◆ **Renvoi** : calculé sur les dégâts réellement subis (après réduction), sans Attaque ni Défense. Au corps à corps : champ `corps_a_corps` (cases voisines, croix, Fauchage, Charge de pierre, Fil-éclair ; ni Coup de lance, ni Séisme).
41. ◆ **Voile de vent** : annule une attaque entière (deux coups, poussée, gel, fil compris), y compris alliée.
42. ◆ **Couverture** : toutes les attaques ennemies contre les voisins (en croix) de Jordan, sans limite de nombre, zones comprises ; il peut prendre plusieurs fois la même zone. L'allié couvert n'est ni « touché » ni « ciblé », et Jordan subit aussi poussée et gel.
43. ◆ Forme de pierre : reste possible à pousser. Sortir du terrain l'annule.
44. ◆ Ailes protectrices : tombent au début du tour de Mark (ou de son équipe s'il est KO ou sorti).

### Attaques en attente

45. ◆ **Tir de couverture** : n'importe quelle ligne, portée illimitée, un seul tir ; déclenché par toute entrée ou déplacement, même forcé ou par remplacement, avant que l'action du personnage ait lieu. Le tir part de la colonne de Mark dans la ligne visée : un mur l'arrête, un ennemi sur le trajet le prend.
46. ◆ **Cercle de couteaux** : « touchée » = par une attaque ennemie (pas par le feu, le poison ou un renvoi, ni si Jordan prend le coup). Annulé si la cible est sortie ou si Lily est KO. Il peut être esquivé, paré ou couvert. Portée vérifiée au lancer seulement.
47. ◆ **Fils** : un fil par ennemi touché par n'importe quelle attaque de Lily, gardé même après un passage au banc.
48. ◆ **Fil-éclair** : case voisine libre choisie seule (sans feu si possible). Les effets d'entrée et le Tir de couverture s'appliquent à l'aller et au retour. Compte comme corps à corps.

### Objets

49. ◆ **Valeurs inventées** : Potion de soin +20 PV, Potion d'énergie +5. 3 objets par **équipe**, au choix, sur soi ou un allié voisin. Réglable (`objets.json`).

### Remplacement

50. Format « 8 contre 8 » (`banc_par_ligne`) : 5 combattants, 3 remplaçants, un face à chaque ligne. On ne peut sortir que pour celui qui est face à sa ligne, et il prend la place (validé). ◆ Le remplaçant garde PV, énergie et fils ; celui qui sort perd ses postures. Celui qui entre subit l'effet d'entrée de la case.

    **Renforts** (`combattants_minimum` : 3, tous les formats avec banc, validé). Au début du tour d'une équipe qui a moins de 3 combattants debout, un remplaçant choisi entre par la case du bord de sa ligne (en 4 contre 4, le banc est libre : n'importe quelle ligne) et peut jouer dès ce tour. On recommence jusqu'à 3 combattants, ou jusqu'à un banc vide. ◆ Si sa case du bord est prise (personnage, mur, ronces), il ne peut pas entrer ; on réessaie au tour suivant. ◆ L'IA fait entrer le plus résistant (PV restants × Défense). ◆ Une IA sans ennemi debout se prépare sur place. Les campagnes et tests jusqu'au test 5 ont été joués **avant** cette règle.

### IA protectrices et placement (campagne 2)

51. ◆ **Rôles** : bloqueurs Ezra, Jordan, Kaïo ; fragiles Tess, Sixtine, Lily ; Maewa n'a pas de rôle, et Mark protège seulement avec ses Ailes, sans se placer lui-même devant. Réglable (`roles`).
52. ◆ « **Derrière un allié** » : le premier personnage vers l'ennemi, sur la même ligne, est un allié.
53. ◆ « **Entre l'ennemi et les fragiles** » : devant le fragile, de préférence sur sa ligne et près de lui, avec au moins un ennemi plus loin. Une ligne déjà gardée par un autre bloqueur compte moins.
54. ◆ « **Atteindre au tour suivant** » : pouvoir y faire des dégâts, pas seulement y marcher. Les attaques trop chères pour l'ennemi ne comptent pas ; le Cercle de couteaux compte pour 60 %.
55. ◆ « **Le plus exposé** » : dégâts possibles de notre équipe ÷ PV restants, × 0,6 si un allié est devant lui.
56. ◆ **Lassitude** : un personnage qui n'attaque pas pendant plusieurs tours se protège de moins en moins, pour éviter que deux équipes prudentes s'attendent sans fin.
