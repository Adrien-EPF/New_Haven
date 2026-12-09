# Test 5 : Attaque et Énergie renforcées, Ezra affaibli

Décidé le 6 décembre 2026 après le test 4 (campagnes 4 et 5). Valeurs **à tester** : rien n'est reporté dans `jeu/donnees/combat/` ni dans `histoire/systeme-combat/` avant les résultats.

## Objectif

Le 4 contre 4 est le cœur du jeu : c'est sur lui qu'on juge l'équilibre. Les duels (1 contre 1) n'auront lieu qu'avec Maewa ; on les garde pour repérer les problèmes graves (Ezra à 99,5 % de duels gagnés).

Dans toutes les campagnes, la Défense et les PV font gagner, l'Attaque et l'Énergie font perdre (au test 4b, 4 contre 4 : Défense 61 %, PV 54 %, Attaque 39 %, Énergie 43 % de victoires pour le camp qui en a le plus). Le test 5 rééquilibre les stats par les règles, pour viser les 8 membres entre 45 et 55 % en 4 contre 4, et affaiblit Ezra.

## Point de départ

Les données du test 4b (`donnees-test-4/`, avec les buffs de Tess, Lily et Sixtine). Pour l'IA, **une seule campagne où chaque camp de chaque combat tire au hasard une des neuf IA au-dessus de 52 % au tournoi des IA du test 4b** (décision de l'auteur) : protectrice mixte (55,8 %), protectrice légère (55,7 %), prudente (55,6 %), abri (55,2 %), recul (54,5 %), protectrice recul (53,9 %), protectrice cible (53,4 %), protectrice (53,0 %), escorte (52,8 %). La gloutonne (51,9 %), la cible, la tacticienne et le fonceur restent hors du tirage. Les résultats sont lus comme une **moyenne sur ces neuf IA**.

Pourquoi un mélange : les meilleures IA donnent une meilleure idée de la vraie force d'un personnage, et un personnage peut être faible avec une IA et fort avec une autre. Mélanger neuf IA différentes, toutes de bon niveau, donne une vraie diversité de styles et une moyenne plus robuste qu'une seule IA. En contrôle secondaire, le rapport donne aussi les victoires par personnage **selon l'IA de son camp** (voir le point 4 du code).

Attention : la campagne 5 jouait avec la tacticienne, la campagne 6 jouera avec ce mélange. L'écart 5 → 6 mesure donc les changements de règles **et** le changement d'IA. Si un écart doit être isolé, relancer la même chose avec `--ia-reference tacticienne`.

## Changements (données)

Déjà appliqués dans `outils/simulateur-combat/donnees-test-5/` (copie de `donnees-test-4/`, seuls `regles.json` et `personnages/ezra.json` diffèrent).

| Quoi | Où | Test 4b | Test 5 | Pourquoi |
|---|---|---|---|---|
| Défense moins forte | `regles.json`, nouvelle clé `degats_exposant_defense` | 1 (dégâts ÷ (Défense ÷ 5)) | 0,9 (dégâts ÷ (Défense ÷ 5)^0,9) | La Défense fait gagner, l'Attaque perdre. Défense 9 : dégâts reçus 56 % → 59 % ; Défense 3 : 167 % → 158 % |
| Réserve d'énergie | `regles.json`, `energie_par_point` | 2 | 2,5 | L'Énergie fait perdre |
| Arrondi de la réserve | `regles.json`, nouvelle clé `energie_arrondi` | – | `"haut"` | Pas de demi-points : Ezra 5, Kaïo 8, Maewa 13, Lily 15, Mark 18, Tess et Jordan 20, Sixtine 23 |
| Ezra, Coup de poing | dégâts de base | 11 | 10 | Encore 42 % de ses attaques |
| Ezra, Forme de pierre | `posture.reduction` | 0,5 | 0,4 | Sa posture le protège moins |

## Code à modifier avant de lancer

1. **Exposant de Défense** (`simulateur/moteur.py`, `Perso.__init__`, vers la ligne 34) : `self.resistance = (s["defense"] / ref) ** regles.get("degats_exposant_defense", 1)`. Avec la clé absente, les anciennes campagnes redonnent les mêmes combats. `ia.py` divise déjà par `p.resistance` : rien à y changer, mais vérifier qu'aucun autre calcul n'utilise `defense / 5` directement (par exemple `mur_defense` des murs, à traiter de la même façon).
2. **Arrondi de l'énergie** (`moteur.py`, vers la ligne 36) : `nrj = s["energie"] * regles["energie_par_point"]`, puis `math.ceil` si `energie_arrondi == "haut"`, `math.floor` si `"bas"`, inchangé sinon. Garder un entier.
3. **Plusieurs IA de référence tirées au hasard.** `--ia-reference` accepte une liste séparée par des virgules : `--ia-reference protectrice-mixte,protectrice-legere,prudent,abri,recul,protectrice-recul,protectrice-cible,protectrice,escorte`. Pour chaque combat des séries qui utilisent l'IA de référence (`equipes`, `profils`, `duels`, `duels-profils`, `duels-spam`), chaque camp tire une IA de la liste, avec le générateur de la graine du combat (reproductible). Écrire l'IA tirée dans `combats.csv` (colonnes `profil_0` et `profil_1`, comme aujourd'hui) et la liste dans le `reglages.json` de la campagne. Pour les profils scriptés et le spam (« comparé à l'IA de référence »), l'adversaire est tiré de la même façon ; le dire dans le rapport.
4. **Victoires par IA.** Dans le rapport et un CSV `personnages-par-ia.csv` : pour chaque personnage, victoires en 4 contre 4 selon l'IA tirée pour son camp (colonnes : personnage, ia, victoires, marge, combats). Même chose pour les duels. Rien à relancer : `combats.csv` garde déjà `profil_0` et `profil_1`.
5. **Tests** dans `tests/` : un personnage de Défense 9 prend bien `(9/5)^0,9` fois moins de dégâts ; la réserve d'Ezra vaut 5 et celle de Sixtine 23 ; avec une liste d'IA, les deux camps tirent bien parmi elles et la même graine redonne les mêmes combats ; avec les données du test 4 et `--ia-reference tacticienne`, la campagne 5 redonne les mêmes combats.

## Lancer

```
python simuler.py --donnees donnees-test-5 --ia-reference protectrice-mixte,protectrice-legere,prudent,abri,recul,protectrice-recul,protectrice-cible,protectrice,escorte --campagne campagne-6
```

Même graine que d'habitude (20261203).

## Ce qu'on regarde

- **4 contre 4 avant tout** : les 8 membres entre 45 et 55 % de victoires (IA de référence et IA protectrice). Au test 4b : Kaïo 59,7 %, Jordan 57,4 %, Mark 55,6 %, Maewa 55,4 %, Ezra 50,6 %, Lily 45,6 %, Tess 37,9 %, Sixtine 37,8 %.
- **Stats dominantes** : l'écart entre Défense et Attaque, et entre PV et Énergie, se resserre-t-il vers 50 % ?
- **Ezra** : en duel nettement sous 90 % (99,5 % au test 4b), sans tomber sous 45 % en 4 contre 4. Usage de la Forme de pierre et du Coup de poing.
- **Énergie** : les magies chères (Fournaise, Blizzard, Charge du griffon, Surcharge, Cercle de couteaux) plus jouées ou trop jouées ? Alertes « trop rentable ».
- **Duels** : seulement pour repérer un problème grave (un personnage au-dessus de 90 % ou sous 10 %).
- Durée des combats (la Défense moins forte devrait les raccourcir) et avantage de commencer.
