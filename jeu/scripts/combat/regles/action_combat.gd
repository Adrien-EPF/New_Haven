class_name ActionCombat
extends RefCounted
## Ce qu'un personnage fait après son déplacement. Désigne les personnages par leur indice,
## pour rester valable dans une copie du combat.
##
## `visee` dépend de l'attaque :
##   ligne, colonne, avant-cotes : sens (1 ou -1)      voisine : direction (Vector2i)
##   croix, avant-arriere, posture, couverture : null
##   ligne-voisine : [sens, ligne relative, sens de poussée]
##   élan : [case d'arrivée, direction]
##   murs : case (Vector2i), ou colonne (int) pour un rempart
##   deplacement : [indice de l'allié, chemin]

enum Type { ATTAQUE, PREPARER, OBJET }

var type: Type
var variante: VarianteAttaque
var visee: Variant
var objet: String
var cible: int


static func attaque(v: VarianteAttaque, une_visee: Variant = null) -> ActionCombat:
	var a := ActionCombat.new()
	a.type = Type.ATTAQUE
	a.variante = v
	a.visee = une_visee
	return a


static func preparer() -> ActionCombat:
	var a := ActionCombat.new()
	a.type = Type.PREPARER
	return a


static func utiliser(id_objet: String, indice_cible: int) -> ActionCombat:
	var a := ActionCombat.new()
	a.type = Type.OBJET
	a.objet = id_objet
	a.cible = indice_cible
	return a
