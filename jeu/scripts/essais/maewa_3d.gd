class_name Maewa3D
extends CharacterBody3D
## Essai visuel : Maewa en sprite 2D dans un décor 3D. Marche relative à la caméra.

@export var vitesse: float = 2.3
@export var images_par_seconde: float = 8.5
## Taille d'un pixel du sprite, en unités 3D (48 pixels de haut : 0,0115 donne 0,55 unité).
@export var pixel_size: float = 0.0115
## Opacité de Maewa quand un mur la cache (0 : elle disparaît complètement).
@export_range(0.0, 1.0) var opacite_cachee: float = 0.4

## Ligne de la planche pour chaque direction, vue de la caméra.
const LIGNES: Dictionary[Vector2i, int] = {
	Vector2i.DOWN: 0, Vector2i.LEFT: 1, Vector2i.RIGHT: 2, Vector2i.UP: 3}

## Couche de collision des sols en relief (escaliers, terrasses). Ailleurs, la hauteur ne change pas.
const COUCHE_SOL := 2

var active: bool = true
var _regard: Vector3 = Vector3.BACK
var _temps: float

@onready var _sprite: Sprite3D = $Sprite
## Même image, dessinée par-dessus le décor : ne se voit que là où un mur cache le sprite.
@onready var _fantome: Sprite3D = $Fantome
@onready var _silhouette: Node3D = $Silhouette


func _ready() -> void:
	var texture := Planches.texture("carte/maewa/marche.png")
	_silhouette.visible = texture == null
	for sprite: Sprite3D in [_sprite, _fantome]:
		sprite.texture = texture
		sprite.pixel_size = pixel_size
	_fantome.modulate.a = opacite_cachee


func _physics_process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var lacet := camera.global_rotation.y if camera != null else 0.0
	var voulu := Input.get_vector("gauche", "droite", "haut", "bas") if active else Vector2.ZERO
	var marche := Vector3(voulu.x, 0.0, voulu.y).rotated(Vector3.UP, lacet)
	velocity = marche * vitesse
	move_and_slide()
	_suivre_le_sol()
	if voulu == Vector2.ZERO:
		_temps = 0.0
	else:
		_temps += delta
		_regard = marche.normalized()
	_afficher(camera, lacet)


func regarder_vers(point: Vector3) -> void:
	_regard = (point - global_position).slide(Vector3.UP).normalized()


## Pose les pieds sur le sol en relief, s'il y en a un sous Maewa.
func _suivre_le_sol() -> void:
	var depart := global_position + Vector3.UP * 0.5
	var rayon := PhysicsRayQueryParameters3D.create(depart, depart + Vector3.DOWN * 1.5, COUCHE_SOL)
	var touche := get_world_3d().direct_space_state.intersect_ray(rayon)
	if not touche.is_empty():
		global_position.y = (touche["position"] as Vector3).y


func _afficher(camera: Camera3D, lacet: float) -> void:
	var vu := _regard.rotated(Vector3.UP, -lacet)
	var direction := Vector2i(0, 1 if vu.z > 0.0 else -1)
	# marge : en diagonale, le profil l'emporte, comme sur la carte 2D
	if absf(vu.x) >= absf(vu.z) - 0.01:
		direction = Vector2i(1 if vu.x > 0.0 else -1, 0)
	# Le sprite reste vertical, pour ne pas s'enfoncer dans le mur derrière lui ;
	# on l'étire pour annuler l'écrasement dû à la plongée.
	var etirement := 1.0
	if camera != null:
		etirement = 1.0 / maxf(cos(camera.global_rotation.x), 0.2)
	for sprite: Sprite3D in [_sprite, _fantome]:
		sprite.frame_coords = Vector2i(int(_temps * images_par_seconde) % 4, LIGNES[direction])
		sprite.scale.y = etirement
