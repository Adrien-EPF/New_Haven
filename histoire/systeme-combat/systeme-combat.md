# RPG – [No Name] – Système de combat

Décisions prises le 3 décembre 2026. Même convention que la bible : le repère ◆ signale une proposition de Claude pas encore validée ; tout le reste a été validé.

## 1. Principe

Un seul moteur de combat au tour par tour, sur grille, pour tous les modes. Le 4 contre 4 est le format de référence ; les autres (1v1, 2v2, 1v3, mêlée…) sont des réglages du même moteur. Développer un mode à fond améliore tous les autres et permet de recycler les animations.

## 2. Le terrain

- Grille de 3 lignes sur 8 colonnes.
- Un banc de chaque côté, hors de la grille, face à chaque ligne.
- 4 personnages sur le terrain par équipe. Le banc n'est pas limité : il contient tous les autres membres disponibles.
- Placement de départ (validé) : tout au fond, 3 personnages sur la colonne du bord et 1 juste devant. Le joueur choisit qui va où, par exemple le plus résistant devant.

## 3. Les stats

Chaque personnage a cinq stats, affichées en radar (pentagone) :

| Stat | Rôle |
|---|---|
| Attaque | Coefficient appliqué aux dégâts de ses attaques |
| Défense | Coefficient qui réduit les dégâts reçus |
| PV | Points de vie |
| Vitesse | Nombre de cases de déplacement par tour (uniquement le déplacement) |
| Énergie | Ce que la pierre peut puiser avant d'épuiser le personnage ; à zéro, il ne fait plus que des attaques classiques |

En combat, chaque personnage affiche une barre de PV et une barre d'énergie.

Dégâts : l'attaque et la défense sont des coefficients appliqués aux dégâts de base de l'attaque (division plutôt que soustraction, pour ne jamais tomber à zéro dégât). Formule validée après la première simulation, « attaque accentuée » : dégâts = base × 0,8 × (Attaque ÷ 5)^1,5 ÷ (Défense ÷ 5). PV en combat = 30 + 7 × stat PV. Détails dans `profils-equipe.md`.

Chaque personnage a son propre profil, même au sein d'un type de capacité. Exemple : Ezra a moins de portée et de vitesse que Sixtine, mais elle a moins de défense que lui.

Les combattants au corps à corps sont désavantagés par la règle du déplacement avant l'action ; leurs stats compensent.

Pas de mécanique d'éclat en combat : on ne casse ni n'arrache l'éclat d'un personnage, et Maewa n'a pas d'avantage de combat lié à la pierre.

## 4. Les attaques

- Deux catégories seulement : classiques et magiques. Jusqu'à 4 de chaque par personnage, soit 8 au maximum en fin de jeu.
- Au début, 1 ou 2 attaques par personnage ; les autres se débloquent au fil de l'histoire (par exemple la scène d'entraînement du chapitre 5).
- Chaque attaque a sa portée et ses dégâts de base, modifiés par la stat d'Attaque.
- Les attaques classiques ne coûtent rien ; les attaques magiques consomment de l'énergie.
- Une attaque défensive (esquive, parade, protection…) reste une attaque : elle peut être classique (gratuite) ou magique (payante), et prend un emplacement. Tout le monde n'en a pas.
- Une attaque défensive magique ne coûte rien si le personnage n'est pas ciblé avant son prochain tour (validé pour la Parade chargée de Maewa, le Voile de vent de Kaïo et le Bouclier de flammes de Sixtine ; ◆ à généraliser à toutes les défenses magiques).

### Trajectoires

| Type | Comportement |
|---|---|
| Direct | Le premier personnage touché prend tout et protège ceux qui sont derrière (exemple : la Rafale de Kaïo, visée droite) |
| Perçant | Traverse toute la ligne et touche tout le monde, mais s'arrête sur un mur : un bloc de glace de Jordan, ou Ezra en Forme de pierre (validé). Le mur arrête l'attaque et protège ceux qui sont derrière |
| En cloche | Passe au-dessus des bloqueurs : archers et autres tireurs. Rend forte l'association bloqueur + archer |

Les murs (validé) : un mur a des PV et encaisse l'attaque qui l'arrête. Certaines attaques sont « brise-mur » et font plus de dégâts aux murs. ◆ Précisions : brise-mur ×2 contre les murs ; un bloc de glace a 30 PV ; un mur brisé arrête quand même l'attaque ce tour-là.

Le tir ami dépend des attaques : certaines touchent aussi les alliés.

### Effets de case

Les effets ne s'appliquent pas aux personnages, mais aux cases. Exemple : Sixtine brûle une case ; pendant 2 tours, toute personne qui y entre ou y finit son tour prend 4 dégâts fixes, alliés compris (validé).

Une case n'a qu'un seul effet à la fois : le dernier posé remplace le précédent (validé). Les blocs de glace et le griffon des Ailes protectrices sont des murs, pas des effets de case.

Deux exceptions, validées : la glace de Jordan peut figer un personnage, qui passe alors son prochain tour (ni déplacement ni action) ; le fil de Lily reste attaché à tout ennemi qu'elle a touché, et lui permet de le rejoindre plus tard (Fil-éclair).

Les effets de chaque personnage seront définis en rédigeant ses attaques. ◆ Premières pistes :

| Personnage | Effet ◆ |
|---|---|
| Sixtine | Case brûlée : 4 dégâts fixes à l'entrée et en fin de tour (validé) |
| Jordan | Case gelée : y entrer à pied coûte 2 cases de déplacement, un personnage poussé dessus glisse d'1 case de plus (validé). Bloc de glace : occupe une case, bloque le passage, les tirs directs et les tirs perçants (validé). Figé : exception à la règle, voir plus haut |
| Tess | Ronces : qui est dessus ne peut pas en sortir à son prochain tour (il peut attaquer), personne ne peut y entrer ; une poussée l'en sort (validé). Poison : 3 dégâts fixes en fin de tour, alliés compris (validé). Plantes médicinales : case qui soigne de 8 PV l'allié qui y finit son tour (validé) |
| Lily | Pas d'effet de case : son fil s'attache aux ennemis qu'elle touche (voir plus haut). Son Cercle de couteaux est une attaque différée, pas un piège |
| Ezra | Pas d'effet de case : sa Forme de pierre fait de lui un mur, et ses attaques magiques sont brise-mur |
| Mark | Pas d'effet de case : son griffon peut se poser comme mur mobile pour un tour (Ailes protectrices) |
| Kaïo | Pas d'effet de case : il pousse les ennemis d'une ou deux cases (par exemple dans le feu de Sixtine) |
| Feu + glace | ◆ Vapeur : case qui bloque les tirs, en cloche compris. À revoir : la règle « le dernier effet remplace le précédent » la contredit, sauf à en faire une exception |

### Équilibrage des attaques

Méthode retenue : A (une formule pour concevoir) puis C (des simulations pour vérifier et corriger). Chaque attaque doit avoir un intérêt : aucune ne doit faire moins bien qu'une autre du même personnage dans toutes les situations.

Méthode A, grille provisoire ◆ (la simulation ajustera les chiffres) :

- Valeur = dégâts de base × multiplicateur de portée × multiplicateur de cibles, plus les effets.
- Portée : case voisine ×1 ; 2 cases ×1,2 ; 3 cases ×1,35 ; 4 cases ×1,5 ; 5 cases ×1,6 ; toute la ligne ×1,8.
- Cibles : +0,25 par case touchée au-delà de la première. Si l'attaque touche aussi les alliés : ×0,8.
- Défense : chaque tranche de 10 % de dégâts évités vaut 2,5 points ; chaque tranche de 10 % de dégâts renvoyés vaut 1 point.
- Poussée (validé) : 2 points par case de poussée et par cible poussée. Une cible qui ne peut pas reculer reste sur place, sans dégâts en plus.
- Brûlure (validé) : 3 points par case brûlée et par tour de brûlure (4 dégâts fixes × 0,75, car on peut éviter la case).
- ◆ Déplacement en plus offert par une attaque : 2 points par case, comme la poussée.
- Gel (validé) : 2 points par case gelée et par tour.
- ◆ Figé : 15 points par cible. ◆ Bloc de glace : 6 points par bloc et par tour.
- Ronces (validé) : 4 points par case et par tour. Poison (validé) : 2,25 points par case et par tour.
- ◆ Soin : compté comme des dégâts ; une case de soin vaut soin × tours × 0,75.
- ◆ Brise-mur : 2 points.
- Coût en énergie = (valeur − 14) ÷ 5, arrondi. Une attaque classique doit valoir 14 points au maximum, puisqu'elle est gratuite.
- L'auteur peut fixer un coût différent de la formule ; la simulation dira si l'écart tient.

Méthode C, le simulateur :

- Il reprend toutes les règles de ce document et fait jouer des milliers de combats.
- Joueurs simulés : une IA qui joue bien, une IA qui calcule quelques coups d'avance (pour repérer les abus qu'un joueur malin trouverait), et des profils scriptés : le spammeur (toujours la même attaque), celui qui ne change jamais de personnage, celui qui change trop, celui qui varie à chaque tour, le prudent, le fonceur, le joueur au hasard.
- Combats : toutes les compositions d'équipe en 4 contre 4, contre les prédateurs (meute, charge, grosse bête), duels en 3 × 5.
- Mesures : taux d'utilisation de chaque attaque, dégâts par point d'énergie, contribution aux victoires, victoires par personnage et par duo, durée des combats, liste des attaques à ajuster.
- IA protectrices (demandées après la première simulation) : les bloqueurs se placent entre l'ennemi et les fragiles, et les fragiles restent derrière un allié, hors de portée au tour suivant. On garde aussi l'IA gloutonne pour comparer, et on teste plusieurs comportements.
- Remplacements des IA : logiques. Un personnage à bout de forces ou mal placé est remplacé par un membre du banc au profil proche (validé).
- Limite : les simulations repèrent les gros déséquilibres, elles ne remplacent pas les tests en jeu.

## 5. Les tours

- Chaque équipe joue tous ses personnages, puis l'équipe adverse joue. Le joueur choisit l'ordre de ses 4 personnages.
- Qui commence : l'équipe qui surprend l'autre (engager un prédateur par surprise en expédition, par exemple). Sans surprise, l'équipe avec la meilleure Vitesse globale.
- En 1 contre 1, le plus rapide frappe en premier.

### Le tour d'un personnage

Un déplacement, puis une action (le déplacement vient toujours avant). Un pas en diagonale coûte 2 cases de déplacement (validé). L'action peut être :

- une attaque classique ou magique, offensive ou défensive ;
- utiliser un objet ;
- se préparer, quand le personnage n'a rien d'autre à faire : les dégâts reçus sont réduits d'environ 5 à 10 % jusqu'à son prochain tour. Accessible à tous, sans prendre d'emplacement d'attaque.

## 6. Le remplacement

- Pour sortir, un personnage doit revenir à pied jusqu'au bord de la grille, face au banc. Atteindre le bord coûte le déplacement, sortir coûte l'action.
- Le remplaçant entre par la case où l'autre est sorti, et ne joue qu'au tour suivant.
- Changer de personnage coûte donc un tour complet.
- Le banc ne rend ni PV ni énergie : changer de personnage sert à protéger un combattant ou à adapter l'équipe, pas à se soigner.
- Un personnage KO ne revient pas. Il n'est remplacé que si son équipe a moins de 3 combattants debout : au début du tour de l'équipe, un remplaçant choisi entre par la case du bord face à sa ligne, et peut jouer dès ce tour. Cela se répète jusqu'à 3 combattants, tant qu'il reste des remplaçants (validé).
- Une équipe est battue quand tous ses combattants sont KO et que son banc est vide (validé).

## 7. Récupération

- Des objets rendent des PV ou de l'énergie. Utiliser un objet coûte l'action du tour.
- 3 objets par combat (validé).
- Un coéquipier soigneur peut aussi remplir ce rôle (Tess et ses plantes médicinales).

## 8. Le blocage

- On ne traverse pas une case occupée par un ennemi.
- Bloquer est voulu, mais risqué : il faut 3 personnages capables de tenir une colonne, se poster au milieu expose, et bloquer laisse l'adversaire revenir au banc gratuitement.
- Contres naturels : une attaque perçante ou de zone en colonne touche tout le mur de personnages ; une attaque en cloche passe au-dessus. Un vrai mur (bloc de glace, Ezra en pierre) arrête en revanche les attaques perçantes.

## 9. KO, mort, abandon et défaite

- Pas de limite de tours pour l'instant (validé).
- Par défaut, un personnage à 0 PV est KO (à terre), pas mort.
- Le joueur peut choisir de tuer, au colisée ou contre des prédateurs par exemple. Ce choix fait bouger l'opinion publique.
- L'opinion publique bouge avec les choix (tuer, épargner), pas avec une jauge de foule.
- Les morts imposées par l'histoire restent des scènes.
- L'abandon est une action. Au colisée, il coûte la bourse et la moitié des victoires, comme dans les règles de l'arène. Il est impossible dans un combat obligatoire.
- Un adversaire peut abandonner : le joueur l'accepte, ou frappe quand même, ce qui est le seul crime de l'arène (« frapper après la cloche »). ◆ Conséquence à définir : chute de l'opinion publique ou disqualification.
- Une défaite coûte une poignée de pièces à Maewa, pas un game over : le joueur n'a pas de raison de recharger sa partie.

## 10. Les formats

Chaque format est un réglage du moteur : taille de la grille, nombre de combattants par camp, nombre de camps, banc ou non, objets ou non.

| Format | Réglages |
|---|---|
| 4 contre 4 (expéditions, missions) | Grille 3 × 8, banc, objets |
| Duel du colisée | Grille 3 × 5, pas de banc, objets autorisés ; le plus rapide joue en premier |
| Équipes du colisée (21/12) | 3 contre 3, le format du premier combat de Maewa (chapitre 1). ◆ Grille 3 × 8, pas de banc, objets autorisés |
| ◆ Mêlée du colisée | Grille 3 × 8, 6 combattants, chacun pour soi ; l'IA se bat aussi entre elle |
| Chasse | Une créature qui occupe 2 × 2 cases, avec ses propres schémas d'attaque |
| 1v3, 2v2… | Combinaisons libres du même moteur |

## 11. Les alliés contrôlés par l'IA

- Chapitre 5 : Kaïo est un allié contrôlé par l'IA, pas par le joueur. Le joueur le voit se placer mal ou viser la mauvaise cible : c'est ainsi que se montre son sabotage.
- Chapitre 8 : Maewa seule contre les contrebandiers est un vrai combat qu'on perd forcément. Ensuite, contre la créature marine, ses ravisseurs se battent à ses côtés, contrôlés par l'IA.

## 12. Les ennemis

- Prédateurs, trois comportements pour commencer (d'autres viendront) : la meute (plusieurs petits qui encerclent), la charge (attaque en ligne perçante, brise-mur : ◆ ×2 contre les murs, pour casser les blocs de glace et les murs de bloqueurs), la grosse bête (2 × 2 cases, pour la Chasse). Les prédateurs domptés de Karrow utilisent les mêmes, mieux coordonnés.
- Mercenaires : les mêmes types de personnages que l'équipe, avec des objets.
- Margot ne combat pas : elle gère la politique. Ce sont ses généraux qui se battent.
- Le champion (recruté par Karrow) : l'ombre couvre des cases et le cache tant qu'il est dedans ; son chien invoqué frappe une fois puis disparaît.
- Rékaï : ses doubles occupent des cases et disparaissent au premier contact, en laissant une case de brouillard qui bloque les tirs. Chaque double lui coûte de l'énergie. Rien ne permet de repérer le vrai par la pierre.

## 13. Écartés

- Relations qui jouent en combat (réactions automatiques, couverture) : un joueur aurait trop facilement de bonnes relations avec l'équipe. À la place, ◆ de petits dialogues entre coéquipiers pendant les combats, pour le ton.
- Soigneur de loge au rang Laiton.
- Toute mécanique d'éclat en combat (casse, immunité de Maewa, lecture de l'énergie ennemie).
