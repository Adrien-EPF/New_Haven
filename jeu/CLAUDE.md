# Jeu Godot : règles de travail

S'ajoutent aux règles du `CLAUDE.md` racine (dépôt public, aucun sprite commité). Décidées avec l'auteur le 14 décembre 2026.

## Cadre

- Godot 4.8 standard, rendu Compatibility. L'exécutable est hors du dépôt : `../../Godot/Godot_v4.8-stable_win64.exe/Godot_v4.8-stable_win64_console.exe` (noté `godot` plus bas).
- GDScript avec **types obligatoires** (une déclaration sans type est une erreur du projet).
- Noms en français sans accents, comme dans les JSON (`degats`, `portee`). Exception à la règle des tirets : scripts, scènes et sprites du jeu en `snake_case` ; les JSON gardent leurs tirets.
- 640 × 360, agrandi par facteurs entiers. Toujours passer par les actions nommées du projet (`valider`, `annuler`…).
- **Tout se joue au clavier seul** ; la souris marche aussi partout, la manette viendra plus tard. Une touche garde le même rôle dans tout le jeu : ZQSD ou flèches pour se diriger, Entrée pour confirmer, Espace pour revenir d'une étape, Échap pour la pause. En combat : Tab (suivant), R (attendre), F (zone de danger), E maintenu (accélérer).
- Tour d'un personnage : sa case (la sienne pour rester), puis l'action, puis la cible. Tout s'annule jusqu'à la confirmation de l'action, qui finit son tour.
- Aucune extension Godot sans l'accord de l'auteur.

## Qui fait quoi

Claude fait tout ; l'auteur teste et commente, et ajuste dans l'éditeur si ses retours ne suffisent pas. Donc :

- de vraies scènes `.tscn`, pas une interface fabriquée par le code ;
- les réglages visuels et de rythme en `@export` ;
- relire une scène juste avant de la modifier, pour garder les changements de l'auteur.

## Combat

- `scripts/combat/regles/` : les règles, sans aucun affichage. `scripts/combat/ia/` : l'IA. `scripts/combat/affichage/` : l'écran, qui ne décide d'aucune règle.
- **Aucun chiffre d'équilibrage dans le code** : tout vient de `donnees/combat/*.json`, partagés avec le simulateur. Seules les valeurs validées vont là, pas celles des tests en cours (`donnees-test-N`).
- Les interprétations ◆ du simulateur (`outils/simulateur-combat/README.md`) sont reprises telles quelles.
- **Contradiction entre documents, données et simulateur, ou règle manquante : demander à l'auteur**, ne pas trancher.
- Placement, dans tous les formats : le joueur choisit chaque personnage dans la liste et le pose, puis l'adversaire pose les siens (sans tenir compte du placement du joueur), puis le combat commence. « Recommencer » propose de garder la formation précédente.
- Une attaque dont la mécanique n'est pas portée est refusée au chargement (`variante_attaque.gd`). Pas encore porté : le banc libre du 4 contre 4.
- `scenes/combat/combat_8_contre_8.tscn` (F6) : combat fictif, l'équipe d'élite contre elle-même, pour tester le système. Hérite de `combat.tscn` ; format « 8-contre-8 » de `formats.json` : grille 3 × 8, 5 combattants, 3 remplaçants face aux lignes (`banc_par_ligne`). Les adversaires sont des pions (`icone_perso.gd`).

## Cartes

- Direction retenue pour le moment (15 décembre 2026) : décor 3D basse résolution, personnages en sprites 2D, caméra plongeante, façon Inazuma Eleven DS. Base graphique : pack Kenney `retro-textures-fantasy` (CC0).
- Réglages de référence (validés sur la petite ville le 18 décembre 2026, caméra ajustée sur Deepwell le 1er janvier 2027), valeurs par défaut de `ville_lieu.gd` et `ville_zone.gd` : caméra plongée 37 et distance 6,6 dehors, 50 et 6,5 à l'intérieur ; marche 2,3, course 4,2. Pas de halo ni d'effacement des bâtiments : derrière le décor, Maewa apparaît en transparence (sprite `Fantome`). Une scène ou une zone ne s'en écarte que si l'auteur le demande.
- Les essais sont dans `scenes/essais/` (à lancer avec F6). Ils dépendent de `assets/essai_3d/`, non publié, et ne sont reliés à aucune scène du jeu. Touches de caméra C et V : provisoires.
- `scenes/essais/ville/ville.tscn` (F6) : essai de grande ville, hors histoire, d'après la carte provisoire de l'auteur : Highcrown, ses intérieurs, l'arène (lance le combat de base), les Lisières, hors les murs. Scripts dans `scripts/essais/ville/`, discussions et boutiques dans `donnees/dialogues/essai-ville.json`. Les PNJ viennent de `assets/carte/pnj/` (copie en minuscules de `conception/personnages/pnj/*/*_8dir.png`, 8 directions de 48 × 64, sans marche).
- `scenes/essais/deepwell/` (F6 sur `bidonville.tscn`) : carte du début du chapitre 1, sans scène ni combat, d'après `histoire/cartes/deepwell-bidonville-plan-paint.png`. Trois lieux reliés par des portes : le bidonville (cabanes `deepwell_cabane.gd`, portes tournées vers le chemin le plus proche), la Grand-Rue de Deepwell (la rue des Mineurs est barrée) et la gare. Décors propres à Deepwell dans `deepwell_decor.gd`, textes dans `donnees/dialogues/deepwell.json`. Textures de tôle, de planches, de terre et de tuiles bleues : copies recolorées du pack Kenney, dans `assets/essai_3d/retro_textures/`. Bidonville : tout le sol où l'on marche est un seul contour, `Sols/Chemins` (`deepwell_chemin.gd`, bordure et murs invisibles) ; rangées de cabanes le long (`Cabanes`), toits sans accès derrière (`CabanesDecor`), clôtures basses au sud (`Bords`), PNJ dans `Habitants`, dans les trois lieux. Pas de Navaru au bidonville (décision de l'auteur, 1er janvier 2027) : la cour du plan qui leur était réservée est devenue une cour manéva ◆. Grand-Rue : chaussée au milieu (z de -1,25 à 1,25), trottoirs de part et d'autre, aucun habitant à pied sur la chaussée ; les calèches (`Attelages`, `deepwell_attelage.gd`) suivent un circuit en boucle, à gauche, et s'arrêtent devant Maewa. Chevaux : `ville_animal.gd` (sprite 8 directions, `assets/carte/animaux/`, ordre des PNJ), réutilisable pour les autres animaux. Calèche : `ville_caleche.gd`, en 3D (le vivant est en sprite, les objets et véhicules en 3D), roues qui tournent selon la distance parcourue, `cocher` pour mettre un conducteur (provisoire : un PNJ coupé aux jambes, `coupe`) ; sans la planche, cheval en boîtes. Après un changement : `tests/acces_carte.tscn -- <scène>` vérifie que tout s'atteint à pied. La caméra se tient au sud de Maewa : ne rien poser de haut juste au sud d'un endroit où elle marche (d'où les jardinets au sud de la Grand-Rue et la gare orientée nord-sud).
- **Créer un asset (objet 3D ou sprite) : suivre `methode-assets.md`**, méthode validée par l'auteur le 1er janvier 2027.
- Objets 3D du décor : ils se modèlent avec `ville_atelier.gd` (pièces aux arêtes cassées, tubes, cordes, toiles, tas, cailloux, et objets tout faits : roue, pelle, seau, caisse, tonneau…), au niveau de détail de la calèche ; pas de simple boîte unie pour un objet vu de près. Une seule matière pour tous, dont les textures en pixels sont calculées au lancement par `ville_grains.gd` (aucune image à fournir). Le champ `contenu` change le chargement : charrette (`sable`, `charbon`, `minerai`, `sacs`, `foin`, `malles`), wagonnet (`rails` : posé sur un bout de voie ; `voie` : sur une voie de la gare). Dans un bâtiment, passer par `VilleAtelier.neuf(...)`, qui a son propre hasard et ne change pas les tirages existants.
- `scenes/essais/petite_ville/petite_ville.tscn` (F6) : petite ville de test (Grand-Rue, trois commerces avec intérieur, petit parc) où ont été choisis les réglages de référence. Réutilise les scripts et discussions de l'essai de ville.

## Interface (en essai, janvier 2027)

- Intention de l'auteur : une interface qui reprend les codes de New Haven, comme Zelda Ocarina of Time avec son univers. Boîte en bas pour les dialogues, bulle discrète pour les passants.
- `scenes/essais/interface/essai_interface.tscn` (F6) : trois directions à choisir (laiton, papier, Lumérite), un thème chacune. Rien n'est encore relié aux vrais écrans ; la charte s'écrira après son choix.
- Cadres dessinés au pixel, sans image : `cadre_interface.gd` (un StyleBox, réglable dans les thèmes), `jauge_interface.gd`, `curseur_interface.gd`.
- Violet : réservé à la Lumérite. Pierre vidée : grise.
- Polices dans `polices/` (libres, licences à côté). Le nombre du nom est la taille nette : n'utiliser que celle-là ou ses multiples. Conversion : `outils/polices/bdf_vers_ttf.py`.

## Sprites, sons, histoire

- Copier les sprites validés de `conception/` vers `assets/`, sans jamais modifier l'original. Combat : `assets/combat/<id>/<attaque>.png`, en bande de frames 96 × 96 tournées vers la droite (une attaque qui déborde : frames carrées de la hauteur de la bande, par exemple 128 × 128, pieds à 16 px du bas, voir `Planches.animations`) ; `fixe.png` s'il n'y a pas d'animation.
- Le jeu doit se lancer **sans** `assets/` : passer par `Planches`, jamais de lien direct vers `assets/` dans une scène.
- Éléments manquants : formes simples dessinées par Godot. Ne rien générer ni télécharger sans demander.
- Un dialogue écrit par Claude est provisoire (◆) jusqu'à validation de l'auteur.

## Vérifier avant de dire « terminé »

Depuis la racine du dépôt :

```
godot --headless --path jeu --import                                    aucune erreur
godot --headless --path jeu --script res://tests/lancer_tests.gd        règles, et parité avec le simulateur
godot --path jeu res://tests/parcours.tscn -- <dossier de captures>     joue la scène dans une fenêtre
godot --path jeu res://tests/parcours_8_contre_8.tscn -- <dossier>      joue le 8 contre 8 en entier (2 à 3 min)
```

- Regarder les captures (dossier temporaire, jamais dans le dépôt).
- Règles, données ou IA modifiées : mettre d'abord à jour le simulateur, puis `python exporter_parite.py` dans `outils/simulateur-combat/`.
- IA modifiée : `tests/tournoi_ia.gd` dit si elle joue mieux.
- Dire ce qui n'a pas été vérifié. « Terminé » veut dire validé par Claude, **puis** par l'auteur.

## Git

- Travailler sur une branche `jeu/<sujet>`, commiter et pousser librement ; fusionner dans `main` **après validation de l'auteur**.
- Ne jamais réécrire un historique déjà poussé.
- Commiter les fichiers `.uid` créés par Godot.
