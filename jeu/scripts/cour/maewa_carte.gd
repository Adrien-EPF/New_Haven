class_name MaewaCarte
extends CharacterBody2D
## Maewa sur la carte : marche dans huit directions, regarde dans quatre.

@export var vitesse: float = 110.0
@export var images_par_seconde: float = 7.0

## Ligne de la planche pour chaque direction.
const LIGNES: Dictionary[Vector2i, int] = {
	Vector2i.DOWN: 0, Vector2i.LEFT: 1, Vector2i.RIGHT: 2, Vector2i.UP: 3}

var active: bool = true
var _direction: Vector2i = Vector2i.DOWN
var _temps: float

@onready var _sprite: Sprite2D = $Sprite
@onready var _silhouette: Silhouette = $Silhouette


func _ready() -> void:
	_sprite.texture = Planches.texture("carte/maewa/marche.png")
	_silhouette.visible = _sprite.texture == null


func _physics_process(delta: float) -> void:
	var voulu := Input.get_vector("gauche", "droite", "haut", "bas") if active else Vector2.ZERO
	velocity = voulu * vitesse
	move_and_slide()
	if voulu == Vector2.ZERO:
		_temps = 0.0
	else:
		_temps += delta
		if absf(voulu.x) >= absf(voulu.y):
			_direction = Vector2i(int(signf(voulu.x)), 0)
		else:
			_direction = Vector2i(0, int(signf(voulu.y)))
	_sprite.frame_coords = Vector2i(int(_temps * images_par_seconde) % 4, LIGNES[_direction])


func regarder_vers(point: Vector2) -> void:
	var d := point - global_position
	if absf(d.x) > absf(d.y):
		_direction = Vector2i(int(signf(d.x)), 0)
	else:
		_direction = Vector2i(0, 1 if d.y > 0 else -1)
