# Test 4 : IA tacticienne et buffs des fragiles

Décidé le 4 décembre 2026 après le test 3 (campagne 3). Deux changements, mesurés séparément :

1. **Une nouvelle IA, « tacticienne »**, qui sait défendre : murs, Forme de pierre, Couverture et Ailes protectrices. La gloutonne ne les joue presque jamais, ce qui pénalise sans doute les fragiles (Tess, Lily, Sixtine), jamais couverts.
2. **Des buffs légers pour Tess, Lily et Sixtine**, et un léger nerf du Fil de retour.

Valeurs **à tester**, comme pour le test 3 : rien n'est reporté dans `jeu/donnees/combat/` ni dans `histoire/systeme-combat/profils-equipe.md` avant les résultats.

## 1. Pourquoi la gloutonne ne défend pas

Lu dans `simulateur/ia.py` :

- **Un seul coup d'avance.** Une frappe est notée sur ses dégâts, plus `prime_ko` (25) si elle met KO. Une défense est notée sur des dégâts évités réduits par `part_visee` (0,45), son coût compte × `prix_energie` (1,2), et la **lassitude** (`evaluer`, vers la ligne 354) multiplie le poids `defense` par 0,75 à chaque tour sans attaque. Frapper gagne presque toujours.
- **Murs notés au forfait** (`_valeur_mur`, vers la ligne 689) : 4 points par paire allié–ennemi sur la même ligne (1,5 sur une ligne voisine), allié au plus à 2 cases derrière le mur, sans regarder les dégâts que le mur arrêterait. `mur_fragile` vaut 0 hors des IA protectrices. Une frappe vaut 10 à 30 points : Mur de glace, Rempart de glace et Ailes protectrices ne passent presque jamais.
- **Forme de pierre notée sur un seul tour** (`_actions_de_case`, posture `durable`) : seule la réduction de dégâts d'Ezra compte, pas le mur qu'il fait pour ses alliés derrière lui. Et `quitter-posture` reçoit +4 dès qu'aucun ennemi n'est à 4 cases ou moins : Ezra sort aussitôt, alors qu'entrer et sortir coûtent chacun une action.
- **Couverture** de Jordan notée sur la menace moyenne (`part_visee`) et multipliée par 0,7.

Usages en campagne 3 (4 contre 4, IA gloutonne) : Forme de pierre 3,6 %, Mur de glace 4,5 %, Rempart de glace 0,7 %, Ailes protectrices 0,8 %, Couverture 12,7 %.

## 2. L'IA tacticienne (code)

Nouveau profil `tacticienne` dans `reglages.json`, qui part de la gloutonne. Comme pour les IA protectrices, aucune valeur propre à un personnage : seuls les rôles (`roles`) comptent. Pas de recherche de la riposte adverse pour ce test (décision de l'auteur : trop lent).

1. **Murs notés sur les dégâts arrêtés.** Pour une case de mur `c`, pour chaque allié `q` et chaque ennemi `e` : si une attaque directe ou perçante de `e` (pas en cloche) peut atteindre `q` au prochain tour en passant par `c`, ajouter les dégâts qu'elle ferait (`table` de `_menaces`, divisée par `q.resistance`), × 60 / `q.pvmax`, × (1 + `mur_fragile`) si `q` est fragile. Garder la meilleure menace par allié (un ennemi ne frappe qu'une fois), plafonner aux PV du mur. Ajouter un petit bonus si `c` coupe le chemin le plus court d'un ennemi au corps à corps vers un fragile. Réutiliser le calcul exact de portée de l'IA « abri » (`_carte_menace`, `_portee_exacte`). Durée : × 1,5 pour un mur de 2 tours (blocs de glace), × 1 pour les Ailes (jusqu'au prochain tour de Mark).
2. **Forme de pierre notée sur sa durée.** Note = (réduction × dégâts attendus sur Ezra + valeur de mur, calculée comme au point 1, pour les alliés derrière lui sur sa ligne) × `duree_forme` (3 tours). Ne proposer `quitter-posture` que si aucun ennemi n'a pu atteindre Ezra ni un allié derrière lui depuis 2 tours (compteur sur le personnage).
3. **Couverture (Jordan).** Note = dégâts attendus sur l'allié voisin le plus menacé, avec la menace maximale (`maxi` de `_menace`) et non `part_visee`, × 60 / `pvmax`, × (1 + `mur_fragile`) si fragile, moins les dégâts que Jordan prendrait à sa place. Retirer le facteur 0,7.
4. **Ailes protectrices (Mark)** : notées comme un mur (point 1), sur une case devant l'allié le plus menacé.
5. **Pas de lassitude sur la défense** quand un allié fragile est menacé au prochain tour : la lassitude ne réduit alors que `danger`.
6. Poids de départ du profil : `{"mur_fragile": 1.0, "duree_forme": 3, "lassitude_defense": false}`. Les régler sur un essai rapide (`--echelle 0.02`), sans viser « le meilleur score » : l'objectif est une IA qui défend de façon crédible.

**Choisir l'IA de référence.** Aujourd'hui `"glouton"` est écrit en dur dans `simulateur/campagne.py` (séries `equipes`, `profils`, `duels`, `duels-profils`, `duels-spam`) et dans `simulateur/analyse.py` (lignes 148 et 159 : profils et spam comparés à la gloutonne). Ajouter une option `--ia-reference` (défaut `glouton`) qui remplace la gloutonne partout où elle sert de référence, et l'écrire dans `reglages.json` copié dans le dossier de la campagne. Adapter les textes du rapport (« IA gloutonne ») au nom de l'IA de référence. Ajouter `tacticienne` à `ia_tournoi` et à `ia_placements`.

**Tests à ajouter dans `tests/`** (et vérifier que les autres passent toujours) :
- Tess derrière Jordan sur la même ligne, un tireur ennemi en ligne droite : Jordan pose un Mur de glace devant Tess.
- Ezra devant Sixtine, ennemis à portée d'une attaque perçante : Ezra passe en pierre, et y reste au tour suivant si la menace dure.
- Tess menacée au corps à corps à côté de Jordan : Jordan choisit la Couverture.
- Mark à 3 cases de Lily menacée par un tir direct : Mark pose les Ailes protectrices devant elle.
- Avec `--ia-reference glouton` et les données de la campagne 3, la campagne 3 redonne les mêmes combats.

**Vérifier avant la vraie campagne**, sur un essai rapide : les défenses sont jouées nettement plus qu'en campagne 3 (Forme de pierre, murs et Ailes au-dessus de 5 %), et la tacticienne ne perd pas contre la gloutonne dans le tournoi des IA. Si elle perd, le dire dans le rapport plutôt que de gonfler ses poids.

## 3. Buffs (données)

Déjà appliqués dans `outils/simulateur-combat/donnees-test-4/` (copie de `donnees-test-3/`, seuls `effets.json`, `tess.json`, `lily.json` et `sixtine.json` diffèrent).

| Personnage | Attaque | Champ | Test 3 | Test 4 | Pourquoi |
|---|---|---|---|---|---|
| Tess | Flèche empoisonnée | poison (`effets.json`, `degats_fin_tour`) | 3 | 4 | Encore presque jamais jouée (3,1 %). Le poison n'est posé que par Tess |
| Tess | Coup d'arc | dégâts de base | 10 | 11 | L'aider au contact et en duel |
| Lily | Éventail | dégâts de base | 7 | 9 | Peu jouée (4,3 %) |
| Lily | Coup et repli | dégâts de base | 10 | 12 | Frapper puis se mettre à l'abri |
| Lily | Harpon | dégâts de base | 10 | 12 | Peu joué (5,5 %) |
| Lily | Fil de retour | dégâts de base (× 2 coups) | 6 | 5 | Toujours trop rentable (16,1 dégâts par point d'énergie) |
| Sixtine | Boule de feu | dégâts de base | 10 | 12 | Peu jouée (5,2 %) |
| Sixtine | Élan | dégâts de base | 10 | 12 | Peu joué (2,5 %), compense sa lenteur |

La Flèche de ronces, le Cercle de couteaux et le Fil-éclair ne changent pas.

## 4. Lancer

Deux campagnes, même graine (20261203), pour séparer l'effet de l'IA de celui des buffs. Les noms doivent finir par un nombre : `comparaison.csv` range les campagnes par ce nombre.

```
python simuler.py --donnees donnees-test-3 --ia-reference tacticienne --campagne campagne-4
python simuler.py --donnees donnees-test-4 --ia-reference tacticienne --campagne campagne-5
```

- **Campagne 4 (test 4a)** : données du test 3, nouvelle IA. Écart avec la campagne 3 = effet de l'IA seule.
- **Campagne 5 (test 4b)** : buffs en plus. Écart avec la campagne 4 = effet des buffs seuls. C'est l'écart que `comparaison.csv` affiche à la fin.

## 5. Ce qu'on regarde

- Usage des défenses avec la tacticienne : Forme de pierre, Mur et Rempart de glace, Ailes protectrices, Couverture.
- Tess, Lily et Sixtine en 4 contre 4 : remontent-elles quand on les protège (campagne 4), puis avec les buffs (campagne 5) ? Objectif : Tess au-dessus de 50 %.
- Jordan, devenu le meilleur en 4 contre 4 au test 3 (63 %) : bloqueur encore plus utile avec une IA qui protège, à surveiller.
- Ezra en duel (99,8 % au test 3) et Jordan en duel (17 %) : la nouvelle IA change peu les duels, les attaques et les stats restent le levier.
- Stats dominantes : la Défense gagne-t-elle toujours autant quand l'IA protège ?
- Attaques spammées et oubliées, et les alertes du rapport.
