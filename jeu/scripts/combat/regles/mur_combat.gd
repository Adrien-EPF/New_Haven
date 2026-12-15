class_name MurCombat
extends RefCounted
## Bloc posé sur une case : bloque le passage, les tirs directs et perçants.

## Durée d'un mur qui tombe au prochain tour de son propriétaire (Ailes protectrices).
const JUSQU_AU_TOUR := -1

var pos: Vector2i
var pv: int
var pvmax: int
var camp: int
## Tours d'équipe restants, ou JUSQU_AU_TOUR.
var restant: int
## Indice de celui qui l'a posé, -1 si inconnu.
var proprio: int


func _init(une_pos: Vector2i, des_pv: int, un_camp: int, duree: int, un_proprio: int = -1) -> void:
	pos = une_pos
	pv = des_pv
	pvmax = des_pv
	camp = un_camp
	restant = duree
	proprio = un_proprio


func cloner() -> MurCombat:
	var m := MurCombat.new(pos, pvmax, camp, restant, proprio)
	m.pv = pv
	return m
