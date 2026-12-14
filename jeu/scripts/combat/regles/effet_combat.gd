class_name EffetCombat
extends RefCounted
## Effet posé sur une case (brûlure, gel…). Une case n'en a qu'un.

var type: String
var camp: int
## Tours d'équipe restants.
var restant: int


func _init(un_type: String, un_camp: int, duree: int) -> void:
	type = un_type
	camp = un_camp
	restant = duree


func cloner() -> EffetCombat:
	return EffetCombat.new(type, camp, restant)
