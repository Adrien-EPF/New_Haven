@tool
class_name VilleZone
extends Node3D
## Rectangle qui donne un nom au quartier et règle la caméra quand Maewa y entre.

@export var nom: String = ""
@export var taille: Vector2 = Vector2(10, 10)
@export var plongee: float = 42.0
@export var distance: float = 9.0
@export var champ: float = 30.0
## Quand deux zones se chevauchent, la plus haute l'emporte.
@export var priorite: int = 0


func _ready() -> void:
	add_to_group("ville_zone")


func contient(p: Vector3) -> bool:
	var d := p - global_position
	return absf(d.x) <= taille.x / 2 and absf(d.z) <= taille.y / 2
