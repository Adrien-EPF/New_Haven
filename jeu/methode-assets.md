# Créer un asset de carte : la méthode

Validée par l'auteur sur Deepwell le 1er janvier 2027. À suivre pour tous les lieux suivants.

## 1. Sprite ou 3D ?

| Quoi | Comment | Qui |
|---|---|---|
| Êtres vivants (PNJ, animaux) | Sprite 2D, 8 directions | L'auteur sur Retro Diffusion, prompt préparé par Claude |
| Objets, meubles, véhicules, bâtiments | 3D basse résolution, modelée par le code | Claude |

Un objet qui a du volume paraît plat en sprite dès que la caméra tourne : il se fait en 3D. Les besoins se notent par chapitre dans `conception/assets-a-creer.md` (local).

## 2. Objet en 3D

1. **Chercher l'existant** : `ville_accessoire.gd` (mobilier de toutes les villes), `deepwell_decor.gd` (mine, bidonville, gare), et les objets tout faits de `ville_atelier.gd` (roue, pelle, pioche, seau, sac, tonneau, caisse, lampe, bouteille…). Souvent, un nouveau `contenu` suffit.
2. **Penser l'objet comme un artisan** : de quoi est-il fait, comment tient-il debout, à quoi sert-il, qu'a-t-on laissé dessus ?
3. **Le modeler avec l'atelier** `_a` : une fonction `_<type>()` dans le fichier qui convient, et son nom dans la liste des types. +Z est l'avant, y = 0 le sol ; renseigner `_emprise` (place au sol qui bloque le passage).
4. **Le photographier** (partie 4), corriger, recommencer jusqu'à ce que rien ne choque.
5. **Le poser dans une scène** et le regarder à la caméra du jeu, avec ses voisins.

Ce qui fait le niveau de détail attendu :

- une planche, une latte, une pierre = une pièce (`piece`, avec `ch` pour casser les arêtes), jamais une grande boîte unie ;
- chaque pièce a sa nuance (`varier`) et chaque matière son grain (`BOIS`, `ROUILLE`, `TOILE`…) ;
- les assemblages se voient : cerclages, rivets, équerres, cordes, pieds, essieux ;
- les matières ont leur forme : une toile pend (`toile`), une corde fait un creux (`corde`), un tas est irrégulier (`tas` + `caillou`) ;
- un détail raconte l'usage : la pelle dans le sable, le linge sur la bassine, le journal du jour devant la pile ;
- une ou deux touches vives (laiton, lumérite, fleur, peinture), le reste sobre.

Défauts déjà rencontrés, à chercher sur les photos : pièces qui flottent ou se traversent, socle lisse visible sous un tas, rouille trop rouge, blanc surexposé, roue qui ne touche pas le rail, objet plus haut qu'avant qui traverse un auvent.

Repères de coût : 200 à 5 000 triangles et 1 à 25 ms par objet (le train : 14 000). Tout l'objet partage la matière de l'atelier. Si un lieu met plus de 2 s à charger, alléger les objets les plus répétés.

Dans un bâtiment, utiliser `VilleAtelier.neuf(batisseur, graine)` : son hasard est séparé, les façades existantes ne changent pas. Pour ce qui est au ras du sol, passer `au_sol` à l'atelier.

## 3. Sprite d'un être vivant

1. Claude prépare le prompt ; il reste dans `conception/`, jamais dans le dépôt.
2. L'auteur génère et dépose les images ; Claude les renomme, les range dans `conception/` et découpe une copie.
3. Planche de 8 directions en bande, dans l'ordre des PNJ, sous `assets/carte/pnj/` ou `assets/carte/animaux/` (ignorés par git). Animaux : `ville_animal.gd`.
4. Le jeu doit rester lançable sans l'image : passer par `Planches` et prévoir un remplaçant.
5. Un sprite mêlé à de la 3D (cheval entre les brancards) s'avance vers la caméra, pour que la pièce du fond passe derrière lui et celle de devant, devant.

## 4. Vérifier

Depuis la racine du dépôt, avec un dossier temporaire pour les images (Maewa est dessus) :

```
godot --path jeu res://tests/studio_objets.tscn -- <dossier> v:charrette::foin d:wagonnet::rails
godot --path jeu res://tests/captures_carte.tscn -- <scène> <dossier> x,z x,z …
godot --headless --path jeu res://tests/acces_carte.tscn -- <scène>
```

- Studio : `v` pour `ville_accessoire.gd`, `d` pour `deepwell_decor.gd`, puis `type:longueur:contenu:graine:cadrage`. Les objets sont assemblés par neuf dans `planche_0.png`, `planche_1.png`…
- Un objet de `ville_accessoire.gd` sert à toutes les villes : en regarder aussi une autre que celle où l'on travaille.
- Lancer enfin les tests habituels (`CLAUDE.md`) et le jeu sans `assets/`.
