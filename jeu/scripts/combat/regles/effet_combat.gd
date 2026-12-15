class_name EffetCombat
extends RefCounted
## Effet posé sur une case (brûlure, gel…). Une case n'en a qu'un.

var type: String
var camp: int
## Tours d'équipe restants.
var restant: int
## Indices des personnages que la case retient (ronces).
var retenus: Array[int] = []


func _init(un_type: String, un_camp: int, duree: int) -> void:
	type = un_type
	camp = un_camp
	restant = duree


func cloner() -> EffetCombat:
	var e := EffetCombat.new(type, camp, restant)
	e.retenus = retenus.duplicate()
	return e
