# Test 6 : stats lissées et Vitesse arrondie à l'inférieur

Décidé le 16 décembre 2026 après la campagne 6 (test 5). Valeurs **à tester** : rien n'est reporté dans `jeu/donnees/combat/` ni dans `histoire/systeme-combat/profils-equipe.md` avant les résultats.

## Objectif

Au test 5, l'écart entre membres s'est creusé en 4 contre 4 : Jordan 63,6 %, Maewa 59,1 %, Mark 58,1 % en haut ; Lily 42,9 %, Tess 39,8 %, Sixtine 39,0 % en bas. Seuls Kaïo (51,6 %) et Ezra (46,0 %) sont entre 45 et 55 %. Les profils extrêmes (Défense 2 ou 3, PV 4) sont punis, et l'Attaque fait toujours perdre (37,5 %).

Le test 6 **lisse les stats** en gardant le style de chacun (décision de l'auteur) : les fragiles gagnent de la Défense et des PV, les plus forts perdent un peu de Vitesse, de PV ou d'Énergie. Les cases de déplacement sont désormais arrondies **à l'inférieur**, ce qui sert de nerf discret ; toutes les Vitesses sont paires, donc aucun point n'est perdu.

## Point de départ

Les données du test 5 (`donnees-test-5/`) : mêmes règles (Défense ^0,9, énergie × 2,5 arrondie au-dessus), mêmes attaques (Fire Kick compris), même nerf d'Ezra, et **les mêmes neuf IA tirées au hasard** pour chaque camp. Seules les stats et l'arrondi des déplacements changent : l'écart entre les campagnes 6 et 7 mesure donc ces changements seuls.

## Changements (données)

Déjà appliqués dans `outils/simulateur-combat/donnees-test-6/` (copie de `donnees-test-5/` ; diffèrent : `regles.json` et les 8 fichiers de `personnages/`). Chaque membre garde 30 points.

| Membre | Attaque | Défense | PV | Vitesse | Énergie | Cases (test 5 → test 6) | Réserve | PV en combat |
|---|---|---|---|---|---|---|---|---|
| Maewa | 7 | 5 | 6 | 7 → **6** | 5 → **6** | 4 → 3 | 13 → 15 | 72 |
| Kaïo | 5 | 8 | 5 | 9 → **8** | 3 → **4** | 5 → 4 | 8 → 10 | 65 |
| Sixtine | 8 | 2 → **4** | 6 → **5** | 5 → **4** | 9 | 3 → 2 | 23 | 72 → 65 |
| Jordan | 3 → **4** | 9 → **8** | 7 | 3 → **4** | 8 → **7** | 2 → 2 | 20 → 18 | 79 |
| Tess | 9 → **7** | 3 → **5** | 4 → **5** | 6 → **4** | 8 → **9** | 3 → 2 | 20 → 23 | 58 → 65 |
| Lily | 9 → **8** | 3 → **4** | 4 → **5** | 8 | 6 → **5** | 4 → 4 | 15 → 13 | 58 → 65 |
| Ezra | 7 | 9 → **8** | 9 → **8** | 3 → **4** | 2 → **3** | 2 → 2 | 5 → 8 | 93 → 86 |
| Mark | 5 | 7 | 6 → **5** | 5 → **6** | 7 | 3 → 3 | 18 | 72 → 65 |

Règle : `regles.json`, nouvelle clé `"deplacement_arrondi": "bas"` (cases = Vitesse ÷ 2, arrondi à l'inférieur).

## Code à modifier avant de lancer

1. **Arrondi des déplacements** (`simulateur/moteur.py`, vers la ligne 40, aujourd'hui `-(-s["vitesse"] // regles["deplacement_diviseur"])`, soit un arrondi au-dessus) : `//` (inférieur) si `deplacement_arrondi == "bas"`, arrondi au-dessus sinon. Sans la clé, les anciennes campagnes redonnent les mêmes combats.
2. Vérifier qu'aucun autre calcul ne refait la conversion Vitesse → cases (IA, placement, initiative « meilleure Vitesse globale »). L'initiative reste calculée sur la **stat** Vitesse, pas sur les cases.
3. **Tests** dans `tests/` : Vitesse 9 → 4 cases, 8 → 4, 7 → 3, 4 → 2 avec `"bas"` ; inchangé sans la clé ; les 8 fiches de `donnees-test-6` totalisent bien 30 points.

## Lancer

```
python simuler.py --donnees donnees-test-6 --ia-reference protectrice-mixte,protectrice-legere,prudent,abri,recul,protectrice-recul,protectrice-cible,protectrice,escorte --campagne campagne-7
```

Même graine que d'habitude (20261203).

## Ce qu'on regarde

- **4 contre 4 avant tout** : les 8 membres entre 45 et 55 %, avec l'IA de référence et avec l'IA protectrice. Jordan sous 58 % au moins ; Sixtine, Tess et Lily au-dessus de 45 %.
- **Stats dominantes** : Défense, PV, Attaque et Énergie plus proches de 50 %.
- **Vitesse** : la moitié de l'équipe passe à 2 cases (Sixtine, Tess, Jordan, Ezra). Durée des combats, combats bloqués, avantage de commencer.
- **Sixtine** : son Fire Kick se donne au corps à corps ; avec 2 cases, est-il encore joué ? Si elle reste en bas, piste notée par l'auteur pour plus tard : Vitesse 6 (3 cases) en prenant 2 points d'Énergie (8/4/5/6/7). Même piste possible pour Tess (7/5/5/6/7).
- **Jordan** : s'il reste au-dessus de 58 %, prochain levier : PV 7 → 6.
- **Duels** : seulement pour repérer un problème grave (au-dessus de 90 % ou sous 10 %).
- **Victoires par IA** : un membre qui dépendrait d'une IA.

## Repères de `profils-equipe.md` qui ne tiennent plus (à décider après le test)

- Maewa n'a plus de « léger penchant Vitesse » : sa Vitesse (6) égale ses PV et son Énergie.
- Kaïo n'est plus le seul plus rapide : il est à égalité avec Lily (8).
- Ezra n'est plus plus lent que Sixtine (4 tous les deux), et Tess n'a plus plus d'Attaque que Sixtine (7 contre 8).
