# Charte d'interface

Choisie par l'auteur le 1er janvier 2027, après un essai de trois directions. Pour la voir : `scenes/interface/vitrine_interface.tscn` (F6), touches 1 à 6.

**L'idée** : l'interface est un objet fabriqué à New Haven. Acier bleuté, laiton riveté, plaques gravées ; la Lumérite y brille comme dans le monde.

## Règles

1. **Laiton partout** : dialogues, rue, menus, combat. Thème `scenes/interface/theme_laiton.tres`.
2. **Le papier est réservé aux écrits que Maewa trouve** (journaux, lettres, carnets, avis). Jamais dans un menu. Thème `scenes/interface/theme_ecrits.tres`.
3. **Le violet est réservé à la Lumérite** : énergie, coût d'un pouvoir, pierre du curseur. Une pierre vidée est grise. Dans les décors, la couleur de la pierre est `VilleAtelier.C_LUMERITE`, jamais réécrite ailleurs.
4. Aucune couleur, police ou marge réglée dans un écran : tout vient du thème. Un besoin nouveau devient une variation du thème, et s'ajoute à la vitrine.
5. Toute information donnée par une couleur l'est aussi autrement (chiffre, forme, texte).

## Polices

| Usage | Police | Taille |
|---|---|---|
| Tout le texte du jeu : dialogues, boutons, noms, titres | `gravure_19` | 19 |
| Petites indications, chiffres, bulles des passants | `imprimerie_10` | 10 |
| Écrits : titre de journal | `journal_43` | 43 |
| Écrits : gros titre, chapeau, texte | `imprimerie_gras_18`, `imprimerie_gras_14`, `imprimerie_12` | 18, 14, 12 |
| Écrits à la main | `imprimerie_italique_12` | 12 |

Le nombre du nom est la seule taille nette (ou ses multiples). Accents français, « » et œ compris ; pas de flèches ni de symboles : les dessiner.

## Couleurs

| Nom | Code | Usage |
|---|---|---|
| Acier | `27324c` | fond des cadres |
| Nuit | `15171f` | contours, fond des jauges |
| Laiton | `b98d48` | bords, plaques, filets |
| Reflet | `f4d995` | titres, arête éclairée du laiton |
| Crème | `f4ecd8` | texte |
| Choix | `41547e` | élément choisi |
| Santé / Danger | `6fbf8f` / `e0603f` | PV ; danger sous 30 % |
| Lumérite / Pierre grise | `9a5cf0` / `77757c` | énergie pleine / vidée |
| Éteint | `7f8496` | action impossible |
| Bulle | `f3ead4` | bulle des passants |

## Composants

Variations à choisir dans « Theme Type Variation » :

| Variation | Emploi |
|---|---|
| `Grand` | boîte de dialogue, menu, liste d'actions |
| `Plaque` + `Nom` | nom de qui parle, lieu, tour en cours |
| `Vignette` | portrait |
| `Ligne` | fiche courte (équipe en combat) |
| `Invite` | geste possible, bourse |
| `Bulle` + `BulleTexte` | passants |
| `EnTete`, `Titre`, `Petit`, `Tampon`, `Filet` | textes et séparations |
| `Grand`, `EnTete`, `Une`, `Titre` (écrits) | page de journal |
| `Feuille` + `Plume` (écrits) | page écrite à la main |

Scripts, dans `scripts/interface/` : `cadre_interface.gd` (les cadres, dessinés au pixel), `jauge_interface.gd` (PV, cristaux, crans), `curseur_interface.gd` (la pierre sertie).

## Dialogues

- **Scène d'histoire** : boîte en bas, portrait à gauche, nom gravé sur une plaque à cheval sur le bord. Trois lignes au plus. Les choix s'ouvrent au-dessus, à droite.
- **Passant** : bulle discrète au-dessus de la tête, deux lignes courtes, sans portrait. Elle ne bloque pas Maewa.
- Boîte : `scenes/interface/boite_dialogue.tscn` (la même partout). Bulle : `scenes/interface/bulle_passant.tscn`, remplie par le champ `bulle` d'un `VillePnj`.
- Le geste possible (« Entrée · Parler : … ») s'affiche sous les pieds de Maewa, pour ne pas toucher les bulles.
- Le texte s'écrit peu à peu ; Entrée l'affiche en entier, puis passe à la suite.

## Menus

- Liste à gauche, contenu à droite, rappel des touches en bas à droite.
- Le curseur et le fond du choix vont toujours ensemble.
- Une action impossible reste visible, éteinte, avec ses pierres grises.

## Reste à faire ◆

- Relier le combat, la pause et l'invite de la cour de la caserne : ils utilisent encore l'ancien thème (`theme.tres`).
- Écran titre, sauvegarde, objets, plan, carnet, réglages.
- Lecture d'un écrit trouvé, sons, animations d'ouverture.
- Les textes de la vitrine sont des exemples provisoires.
