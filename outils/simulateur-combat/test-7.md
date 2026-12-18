# Test 7 : esquive liée à la Vitesse, Jordan et Ezra ajustés

Décidé le 17 décembre 2026 après la campagne 7 (test 6). Valeurs **à tester** : rien n'est reporté dans `jeu/donnees/combat/`, `histoire/systeme-combat/systeme-combat.md` ni `profils-equipe.md` avant les résultats.

## Pourquoi

Campagne 7, 4 contre 4 : la **Vitesse est devenue la stat la plus faible** (le camp qui en a le plus ne gagne que 40,5 % des combats, 37,3 % en duel) ; les PV dominent (58,2 %). Les deux plus rapides sont en bas : Kaïo 38,3 % (51,6 % au test 5), Lily 43,1 % et 8,1 % en duel (sous le seuil de 10 %). Jordan reste trop fort (66,3 %). Sixtine (50,4 %) et Tess (46,1 %) sont remontées grâce au lissage.

Le test 7 donne une seconde utilité à la Vitesse, **l'esquive**, qui fait aussi compter les points impairs (qui ne donnent pas de case depuis l'arrondi à l'inférieur). Il affaiblit Jordan et Ezra.

Note pour plus tard (pas dans ce test) : l'équipe la plus rapide joue en premier et ne gagne plus que 43 % de ses combats. Avec des déplacements courts, avancer en premier expose au premier gros coup : la règle d'initiative pénalise aussi la Vitesse. À regarder si l'esquive ne suffit pas.

## Point de départ

Les données du test 6 (`donnees-test-6/`) : mêmes règles (Défense ^0,9, énergie × 2,5 arrondie au-dessus, déplacements arrondis à l'inférieur), mêmes stats sauf Jordan et Ezra, mêmes attaques, et **les mêmes neuf IA tirées au hasard**.

## Changements

Déjà appliqués dans `outils/simulateur-combat/donnees-test-7/` (copie de `donnees-test-6/` ; diffèrent : `regles.json`, `personnages/jordan.json`, `personnages/ezra.json`). Chaque membre garde 30 points.

### Stats

| Membre | Attaque | Défense | PV | Vitesse | Énergie | PV en combat | Réserve |
|---|---|---|---|---|---|---|---|
| Jordan | 4 | 8 | 7 → **6** | 4 | 7 → **8** | 79 → 72 | 18 → 20 |
| Ezra | 7 | 8 | 8 → **7** | 4 | 3 → **4** | 86 → 79 | 8 → 10 |

Les autres ne changent pas : Maewa 7/5/6/6/6, Kaïo 5/8/5/8/4, Sixtine 8/4/5/4/9, Tess 7/5/5/4/9, Lily 8/4/5/8/5, Mark 5/7/5/6/7.

### Esquive (règle nouvelle, `regles.json`)

- `"esquive_par_point_vitesse": 0.02` : chance d'esquive = 2 % × Vitesse. Une esquive fait **rater** l'attaque entièrement (pas de dégâts réduits : décision de l'auteur).

| Membre | Maewa | Kaïo | Sixtine | Jordan | Tess | Lily | Ezra | Mark |
|---|---|---|---|---|---|---|---|---|
| Vitesse | 6 | 8 | 4 | 4 | 4 | 8 | 4 | 6 |
| Esquive | 12 % | 16 % | 8 % | 8 % | 8 % | 16 % | 8 % | 12 % |

- `"esquive_rembourse_magie": true` : une attaque **magique** esquivée ne coûte pas d'énergie (décision de l'auteur). Une attaque à plusieurs coups n'est remboursée que si tous ses coups ratent.

**Ce qui peut être esquivé : les attaques qui visent une seule cible.** Ce qui ne peut pas l'être : les attaques qui touchent une ligne entière (décision de l'auteur) et, par cohérence, les zones (colonne, croix, explosion) et les effets de case (brûlure, poison, gel, ronces déjà posées, soin).

| Esquivable (une cible) | Pas esquivable (ligne, zone) |
|---|---|
| Toutes les frappes « case voisine » : Coup de poing, Bousculade, Poing de granit, Charge d'épaule, Plaquage, Poing de glace, Rastelha, Martelim, Lame, Coup et repli, Surcharge, Baïonnette, Frappe, Élan, Fire Kick, Coup d'arc | Lignes perçantes : Blizzard, Ouragan, Fil de retour, Décharge, Charge du griffon, Fournaise |
| Tirs directs (premier touché) : Harpon, Coup de lance, Tir de fusil, Tir tendu, Tir de couverture, Rafale visée droite | Colonnes : Séisme, Éventail, Fauchage ; Rafale visée latérale (3 cases) |
| Charge de pierre (premier percuté) | Croix et autour : Écrasement, Toupie, Volteira, Meia-lumba |
| Tirs en cloche sur une cible : Tir en cloche, Flèche de ronces | Explosion : Boule de feu ; zone : Flèche empoisonnée (croix empoisonnée) |
| Cercle de couteaux (jet d'esquive quand les couteaux tombent), Fil-éclair | Les murs, Couverture et soins ne sont pas des attaques |

Précisions :
- Une attaque esquivée n'a **aucun effet** : ni dégâts, ni case posée (ronces de la Flèche de ronces, brûlure du Fire Kick, gel et figé du Poing de glace), ni poussée, ni fil de Lily.
- Pas d'esquive pour un personnage **figé**, ni pour Ezra en **Forme de pierre** (il est un mur). Un personnage retenu par des ronces peut esquiver.
- Le **Voile de vent** de Kaïo reste une esquive sûre de la première attaque ; il ne s'additionne pas à l'esquive naturelle (s'il est actif, l'attaque rate de toute façon).
- Les tirs alliés (attaques qui touchent aussi les alliés) suivent les mêmes règles.

## Code à modifier avant de lancer

1. **Classer les attaques** : ajouter dans `simulateur/` une fonction `esquivable(variante)` qui suit le tableau ci-dessus (forme `voisine`, `charge`, ligne `direct` sans `explosion`, `cloche` sans effet en croix, genres `differee`, `fil`, `attente` → oui ; trajectoire `percant`, formes `colonne`, `croix`, `avant-arriere`, `avant-cotes`, `ligne-voisine`, `explosion`, effet `croix` → non). Permettre de forcer le choix dans les données avec un champ `"esquivable": true/false` sur l'attaque. Écrire dans le rapport la liste obtenue, pour vérifier qu'elle colle au tableau.
2. **Moteur** (`moteur.py`) : avant d'appliquer un coup esquivable à une cible ennemie, tirer l'esquive (`regles["esquive_par_point_vitesse"] × vitesse`, 0 sans la clé) avec le générateur du combat (reproductible). Esquive : rien n'est appliqué. Compter `esquives_naturelles` par attaque et par personnage. Remboursement de l'énergie d'une magie dont tous les coups ont été esquivés, si `esquive_rembourse_magie`. Sans les clés, les anciennes campagnes redonnent les mêmes combats.
3. **IA** (`ia.py`) : la valeur d'une attaque esquivable sur une cible = valeur × (1 − esquive de la cible) ; pour une magie remboursable, le coût attendu = coût × (1 − esquive). Les menaces (`_menaces`, `_carte_menace`) tiennent compte de l'esquive de l'allié menacé.
4. **Rapport** : taux d'esquive réel par personnage, attaques les plus esquivées, énergie remboursée.
5. **Tests** dans `tests/` : un coup de case voisine sur Kaïo rate environ 16 % du temps sur un grand nombre de tirages ; la Fournaise ne rate jamais ; une Flèche de ronces esquivée ne pose pas de ronces ; une magie esquivée ne coûte pas d'énergie ; Ezra en pierre et un personnage figé n'esquivent pas ; sans les clés, la campagne 7 redonne les mêmes combats.

## Lancer

```
python simuler.py --donnees donnees-test-7 --ia-reference protectrice-mixte,protectrice-legere,prudent,abri,recul,protectrice-recul,protectrice-cible,protectrice,escorte --campagne campagne-8
```

Même graine que d'habitude (20261203).

## Ce qu'on regarde

- **4 contre 4 avant tout** : les 8 membres entre 45 et 55 % (IA de référence et IA protectrice). Kaïo et Lily remontent-ils ? Jordan descend-il sous 58 % ?
- **Stats dominantes** : la Vitesse remonte-t-elle vers 50 % ? Les PV restent-ils dominants ?
- **Esquive** : taux réels par personnage, attaques les plus esquivées, énergie remboursée. Les attaques non esquivables (lignes, zones) deviennent-elles plus jouées ?
- **Duels** : seulement pour repérer un problème grave (au-dessus de 90 % ou sous 10 %). Lily était à 8,1 %, Maewa à 100 %.
- Durée des combats, combats bloqués, avantage de commencer.

## Pour le test suivant (décision de l'auteur)

Si un personnage reste trop fort, on jouera sur les **points impairs de Vitesse**. Avec l'arrondi à l'inférieur, un point impair ne donne pas de case mais 2 % d'esquive : monter une Vitesse paire d'un point (8 → 9) ajoute 2 % d'esquive sans case, et la redescendre (9 → 8) ne retire que l'esquive. Attention : baisser une Vitesse paire (8 → 7) fait perdre une case.
