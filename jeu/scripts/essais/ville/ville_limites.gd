class_name VilleLimites
extends Node3D
## Murs invisibles autour de la partie accessible.

@export var zone: Vector2 = Vector2(-50, -50)
@export var fin: Vector2 = Vector2(50, 50)


func _ready() -> void:
	var c := (zone + fin) / 2
	var t := fin - zone
	for s: int in [-1, 1]:
		VilleBatisseur.obstacle(self, Vector3(c.x + s * t.x / 2, 2, c.y), Vector3(1, 8, t.y + 2))
		VilleBatisseur.obstacle(self, Vector3(c.x, 2, c.y + s * t.y / 2), Vector3(t.x + 2, 8, 1))
