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
##   cloche, case : la case visée (Vector2i)         charge : sens (1 ou -1)
##   attente : ligne surveillée (int)                 differee, fil : indice de la cible

enum Type { ATTAQUE, PREPARER, OBJET, QUITTER, SORTIR }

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


## Sortir de sa posture durable.
static func quitter_posture() -> ActionCombat:
	var a := ActionCombat.new()
	a.type = Type.QUITTER
	return a


## Laisser sa place à un remplaçant.
static func sortir(indice_remplacant: int) -> ActionCombat:
	var a := ActionCombat.new()
	a.type = Type.SORTIR
	a.cible = indice_remplacant
	return a


static func utiliser(id_objet: String, indice_cible: int) -> ActionCombat:
	var a := ActionCombat.new()
	a.type = Type.OBJET
	a.objet = id_objet
	a.cible = indice_cible
	return a


## Côté vers lequel se tourne celui qui agit depuis `pos` : 1 à droite, -1 à gauche, 0 sans changement.
## `cases` : celles de MoteurCombat.cases_action, utiles quand la visée est un personnage.
func sens(pos: Vector2i, cases: Array[Vector2i] = []) -> int:
	if type != Type.ATTAQUE or visee == null:
		return 0
	match variante.genre:
		"murs":
			var colonne: int = visee.x if visee is Vector2i else visee
			return signi(colonne - pos.x)
		"deplacement":
			return signi(visee[1][-1].x - pos.x)
		"attente":
			return 0
		"differee", "fil":
			return 0 if cases.is_empty() else signi(cases[0].x - pos.x)
	if variante.forme == "cloche":
		return signi(visee.x - pos.x)
	if variante.elan > 0:
		return signi(visee[1].x)
	if visee is Vector2i:
		return signi(visee.x)
	return visee[0] if visee is Array else visee
