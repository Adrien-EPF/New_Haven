# Test 3 : rééquilibrage des attaques

Décidé le 4 décembre 2026 après la campagne 2. Les valeurs ci-dessous sont **à tester** : elles ne remplacent pas encore les données validées de `jeu/donnees/combat/` ni `histoire/systeme-combat/profils-equipe.md`. On les reporte là-bas seulement si la campagne 3 donne raison.

## Données

Les modifications sont déjà appliquées dans une copie : `outils/simulateur-combat/donnees-test-3/` (copie complète de `jeu/donnees/combat/`, seuls 7 fichiers de personnages diffèrent). Les règles (`regles.json`), les effets, les objets et `reglages.json` sont inchangés. Le champ `valeur_methode_a` n'a pas été recalculé.

| Personnage | Attaque | Champ | Campagne 2 | Test 3 | Pourquoi |
|---|---|---|---|---|---|
| Tess | Flèche de ronces | dégâts de base | 8 | 7 | Dominante (72 % de ses attaques, spam +22 % en duel) : nerf très léger |
| Tess | Tir tendu | dégâts de base | 9 | 10 | Rare (2,7 %) |
| Tess | Tir tendu | portée | 4 | 5 | Rare (2,7 %) |
| Tess | Flèche empoisonnée | coût | 4 | 3 | Presque jamais jouée (0,4 %), 3 dégâts par point d'énergie. Zone inchangée (croix de 5 cases) |
| Ezra | Coup de poing | dégâts de base | 14 | 11 | Dominant (59 %), et Ezra gagne presque tous ses duels |
| Ezra | Écrasement | dégâts de base | 8 | 9 | Garder un choix face au Coup de poing |
| Ezra | Séisme | coût | 1 | 2 | Trop rentable (18,7 dégâts par point d'énergie) |
| Ezra | Charge de pierre | dégâts de base | 20 | 23 | Rare (1,3 %), battue par le Poing de granit au même prix |
| Mark | Tir de fusil | dégâts de base | 7 | 9 | Le tireur jouait au corps à corps |
| Mark | Baïonnette | dégâts de base | 14 | 11 | 45 % de ses attaques en 4 contre 4, 93 % en duel |
| Mark | Charge du griffon | dégâts de base | 20 | 24 | Peu rentable (3,9 dégâts par point d'énergie) |
| Mark | Tir de couverture | dégâts de base | 10 | 12 | 1 dégât par usage en moyenne |
| Lily | Fil de retour | dégâts de base (× 2 coups) | 7 | 6 | Trop rentable (18,3 dégâts par point d'énergie) |
| Lily | Cercle de couteaux | coût | 5 | 3 | Annulé près de 3 fois sur 4 : coût bas car risqué |
| Kaïo | Martelim | dégâts de base | 14 | 13 | Spam +18 % en duel, Kaïo meilleur en 4 contre 4 |
| Sixtine | Poings ardents | coût | 3 | 4 | 88 % de ses attaques en duel |
| Sixtine | Boule de feu | coût | 3 | 2 | Rare (3,4 %), battue par les Poings ardents |
| Jordan | Blizzard | `fige` | `true` (1 tour) | `2` (2 tours) | Rentabilité trop faible au coût de 9, gardé tel quel |
| Jordan | Rempart de glace | coût | 4 | 3 | Rare (0,4 %) |

Pas de changement pour : Maewa, le Poing de glace de Jordan (figé 1 tour), les coûts de Mark (Envol, Ailes protectrices).

## Code à modifier avant de lancer

Le Blizzard fige **2 tours**. Aujourd'hui `fige` est un booléen dans `simulateur/moteur.py` : avec `"fige": 2` sans modification, le simulateur figerait 1 tour sans rien signaler. À faire :

1. `fige` devient un nombre de tours à passer. Dans la frappe (vers la ligne 417) : `cible.fige = max(int(cible.fige), int(v["fige"]))`, où `true` vaut 1. Ne compter `figes` que si la cible n'était pas déjà figée, comme aujourd'hui.
2. Dans `jouer_camp` (vers la ligne 737) : `p.fige -= 1` au lieu de `p.fige = False`.
3. Le KO remet `fige` à 0 (aujourd'hui `False`, équivalent).
4. Les tests `if p.fige` restent valides. Dans `ia.py`, `prime_fige` peut être multipliée par le nombre de tours (ligne 501) ; ce n'est pas obligatoire, mais le dire dans le rapport.
5. Ajouter un test dans `tests/` : un ennemi touché par le Blizzard passe deux tours, puis rejoue. Vérifier que les autres tests passent toujours.
6. Vérifier que `"fige": true` (Poing de glace) fige toujours 1 tour, et qu'avec les données de `jeu/donnees/combat/` la campagne 2 redonne les mêmes combats.

## Lancer la campagne

```
python simuler.py --donnees donnees-test-3 --campagne campagne-3
```

Même graine que la campagne 2 (par défaut 20261203). `comparaison.csv` comparera alors les campagnes 2 et 3 : contrairement à l'écart entre 1 et 2, cet écart ne mesure que les changements d'attaques (et le figé 2 tours), puisque règles, placement et IA sont identiques.

## Ce qu'on regarde

Objectifs de l'auteur :

- **Jordan** : personnage d'équipe, bon en 4 contre 4 avec l'IA protectrice. Il doit rester faible en duel, mais moins qu'aujourd'hui (14 % en campagne 2) : un entre-deux.
- **Ezra** : rester bon en 4 contre 4, perdre beaucoup plus de duels (99 % en campagne 2).
- **Tess** : faible en duel, c'est logique, mais au-dessus de 50 % en 4 contre 4 (37 % avec l'IA gloutonne, 44 % avec la protectrice en campagne 2).

Et pour les attaques :

- Flèche de ronces sous 60 % des attaques de Tess, Tir tendu et Flèche empoisonnée au-dessus de 5 %.
- Coup de poing d'Ezra sous 50 %, Baïonnette de Mark loin derrière le Tir de fusil en 4 contre 4.
- Fil de retour et Séisme sortis de « trop rentable ». Charge du griffon sortie de « peu rentable ».
- Cercle de couteaux : vérifier qu'à coût 3 il ne devient pas dominant (déjà 42 % à coût 5).
- Blizzard : utilisation et effet sur la victoire avec le figé 2 tours, en 4 contre 4 et en duel.
- Les alertes « abus possible » du spam (Martelim, Flèche de ronces, Fil-éclair).

Rappel : l'IA gloutonne ne prépare pas de combos. Une alerte « rare » sur une attaque de soutien ou de mur ne prouve rien.
