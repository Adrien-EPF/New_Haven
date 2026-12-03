# RPG – [No Name] – Profils de combat de l'équipe d'élite

Version du 3 décembre 2026. Les points forts de chaque membre et les attaques de Maewa sont validés ; les valeurs chiffrées des stats, les règles de conversion et les attaques des autres membres restent ◆ (propositions de Claude, à confirmer et à ajuster aux tests). Règles générales et grille d'équilibrage : voir `systeme-combat.md`.

## Points forts (validés)

Chaque membre a 2 ou 3 points forts, ou un profil complet.

| Membre | Points forts |
|---|---|
| Maewa | Complète, avec un léger penchant Attaque et Vitesse |
| Kaïo | Vitesse et Défense (sa capoeira lui permet d'esquiver et de se protéger) |
| Sixtine | Attaque et Énergie, puis PV en troisième |
| Jordan | Défense et Énergie, puis PV en troisième |
| Tess | Attaque (sa précision) et Énergie |
| Lily | Attaque et Vitesse |
| Ezra | Défense, PV et Attaque |
| Mark | Complet, avec un léger penchant Défense et Énergie |

Même total de points pour tout le monde : un membre qui n'a que 2 points forts les a plus marqués. À surveiller aux tests : si la Vitesse se révèle trop forte en jeu, Kaïo et Lily seront avantagés.

## Règles de conversion ◆

- Chaque stat est notée de 1 à 10, 30 points au total par membre.
- PV en combat = stat PV × 10.
- Réserve d'énergie = stat Énergie × 2.
- Cases de déplacement = Vitesse ÷ 2, arrondi au-dessus. Si la Vitesse est trop forte, on change cette conversion plutôt que les stats.
- Dégâts = dégâts de base de l'attaque × Attaque de l'attaquant ÷ Défense de la cible.

## Stats ◆

| Membre | Attaque | Défense | PV | Vitesse (cases) | Énergie (réserve) |
|---|---|---|---|---|---|
| Maewa | 7 | 5 | 6 (60) | 7 (4) | 5 (10) |
| Kaïo | 5 | 8 | 5 (50) | 9 (5) | 3 (6) |
| Sixtine | 8 | 2 | 6 (60) | 5 (3) | 9 (18) |
| Jordan | 3 | 9 | 7 (70) | 3 (2) | 8 (16) |
| Tess | 9 | 3 | 4 (40) | 6 (3) | 8 (16) |
| Lily | 9 | 3 | 4 (40) | 8 (4) | 6 (12) |
| Ezra | 7 | 9 | 9 (90) | 3 (2) | 2 (4) |
| Mark | 5 | 7 | 6 (60) | 5 (3) | 7 (14) |

Repères : Kaïo est le plus rapide, Lily juste derrière. Tess a un peu plus d'Attaque que Sixtine, Sixtine un peu plus d'Énergie et de PV que Tess. Ezra reste plus lent que Sixtine.

## Maewa (attaques validées)

Au départ du jeu : Coup de lance et Décharge. Les autres se débloquent au fil de l'histoire. Un emplacement magique reste libre.

| Attaque | Type | Zone | Dégâts de base | Coût | Valeur (méthode A) |
|---|---|---|---|---|---|
| Coup de lance | Classique | En ligne, 2 cases, direct | 11 | 0 | 13,2 |
| Fauchage | Classique | Les 3 cases de la colonne devant elle | 9 | 0 | 13,5 |
| Toupie | Classique | En croix : les 4 cases autour d'elle (devant, derrière, au-dessus, en dessous) | 8 | 0 | 14 |
| Parade | Classique défensive | Elle-même, jusqu'à son prochain tour | −50 % de dégâts reçus | 0 | 12,5 |
| Décharge | Magique | En ligne, 3 cases, perçant | 15 | 3 | 30,4 |
| Surcharge | Magique | Case voisine | 50 | 7 | 50 |
| Parade chargée | Magique défensive | Elle-même, jusqu'à son prochain tour | −50 % de dégâts reçus, renvoie 100 % des dégâts au corps à corps | 3, rien si elle n'est pas ciblée | 22,5 |

Notes :

- Le Fauchage frappe plus fort que la Toupie sur la colonne devant elle et touche aussi les diagonales avant ; la Toupie couvre l'arrière et les côtés. Aucune des deux ne rend l'autre inutile.
- Réserve de 10 : une Surcharge (7) ne laisse qu'une Décharge (3). Chaque combat oblige à choisir.
- Parade chargée : la formule donne un coût de 2 ; l'auteur a fixé 3, compensé par le remboursement si Maewa n'est pas ciblée. À vérifier en simulation.

## Attaques de départ des autres membres ◆

Provisoires : chaque membre aura sa liste complète choisie par QCM, comme Maewa.

**Kaïo**
- Balayage (classique) : case voisine.
- Rafale (magique, 2 énergie) : en ligne, 3 cases, pousse la cible de 2 cases.
- Une esquive (défensive) serait un des premiers déblocages, pour coller à son profil.

**Sixtine**
- Frappe (classique) : case voisine.
- Ligne de feu (magique, 3 énergie) : en ligne, 4 cases, direct ; brûle la case de la cible pendant 2 tours.

**Jordan**
- Charge d'épaule (classique) : case voisine.
- Mur de glace (magique défensive, 2 énergie) : crée un bloc de glace sur une case, qui arrête les tirs directs.

**Tess**
- Tir (classique) : en cloche, de 2 à 5 cases (pas à bout portant).
- Flèche médicinale (magique, 3 énergie) : la case visée soigne pendant 2 tours l'allié qui s'y trouve.

**Lily**
- Lancer (classique) : en ligne, 3 cases, direct.
- Fil de retour (magique, 2 énergie) : le couteau part et revient en touchant tout ce qui se trouve sur son trajet, 3 cases.

**Ezra**
- Coup de poing (classique) : case voisine, gros dégâts.
- Corps de pierre (magique défensive, 2 énergie) : dégâts reçus très réduits jusqu'à son prochain tour.

**Mark**
- Coup d'arme (classique) : case voisine. Son arme reste à définir.
- Griffon (magique) : charge sur toute la ligne, perçant, très gros dégâts. Avec la grille de la méthode A, il vaut bien plus que les 6 d'énergie prévus au départ : à revoir au QCM de Mark.

## Deux bloqueurs, deux styles

- Jordan protège avec sa magie : mur de glace, réserve d'énergie, presque pas d'attaque.
- Ezra protège avec son corps : lent, presque sans énergie, mais il frappe fort.

## Complémentarités visées

- Ezra ou Jordan devant, Tess, Lily ou Sixtine derrière : les bloqueurs protègent les fragiles.
- Kaïo pousse, Sixtine et Lily punissent.
- Les jumeaux ensemble : le feu attaque, la glace protège.
- Mark garde un coup décisif, à placer quand l'ennemi est aligné.

## Questions ouvertes

- L'arme de Mark.
- Kaïo : nommer ses attaques comme des mouvements de capoeira serait un indice de plus sur ses origines.
