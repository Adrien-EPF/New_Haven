class_name MurCombat
extends RefCounted
## Bloc posé sur une case : bloque le passage, les tirs directs et perçants.

var pos: Vector2i
var pv: int
var pvmax: int
var camp: int
## Tours d'équipe restants.
var restant: int


func _init(une_pos: Vector2i, des_pv: int, un_camp: int, duree: int) -> void:
	pos = une_pos
	pv = des_pv
	pvmax = des_pv
	camp = un_camp
	restant = duree


func cloner() -> MurCombat:
	var m := MurCombat.new(pos, pvmax, camp, restant)
	m.pv = pv
	return m
