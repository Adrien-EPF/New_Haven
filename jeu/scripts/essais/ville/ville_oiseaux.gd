class_name VilleOiseaux
extends Node3D
## Pigeons qui picorent et s'envolent quand Maewa approche, puis reviennent.

@export var nombre: int = 9
@export var etendue: float = 1.6

var _oiseaux: Array[Sprite3D] = []
var _places: Array[Vector3] = []
var _envol: float = -1.0
var _temps: float
var _joueur: Node3D


func _ready() -> void:
	var image := Image.create_empty(24, 8, false, Image.FORMAT_RGBA8)
	var gris := Color("8c93a6")
	for f: int in 3:
		var x := f * 8
		image.fill_rect(Rect2i(x + 2, 4, 4, 2), gris)
		image.set_pixel(x + (1 if f != 1 else 1), 3 if f != 1 else 6, Color("4f6f74"))
		image.set_pixel(x + 6, 4, gris.darkened(0.3))
		if f == 2:
			image.fill_rect(Rect2i(x + 2, 1, 4, 3), gris.lightened(0.2))
	var texture := ImageTexture.create_from_image(image)
	for i: int in nombre:
		var s := Sprite3D.new()
		s.texture = texture
		s.hframes = 3
		s.pixel_size = 0.018
		s.offset = Vector2(0, 2)
		s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		var a := i * 2.4
		_places.append(Vector3(cos(a), 0, sin(a)) * etendue * sqrt((i + 0.5) / nombre))
		s.position = _places[i]
		s.flip_h = i % 2 == 0
		add_child(s)
		_oiseaux.append(s)


func _process(delta: float) -> void:
	_temps += delta
	if _joueur == null:
		_joueur = get_tree().get_first_node_in_group("ville_joueur") as Node3D
		return
	if _envol < 0.0 and _joueur.global_position.distance_to(global_position) < etendue + 0.5:
		_envol = 0.0
	if _envol >= 0.0:
		_envol += delta
		if _envol > 14.0 and _joueur.global_position.distance_to(global_position) > etendue + 5.0:
			_envol = -1.0
	for i: int in _oiseaux.size():
		var s := _oiseaux[i]
		if _envol < 0.0:
			s.visible = true
			s.position = _places[i]
			s.frame = 1 if sin(_temps * 5.0 + i * 1.7) > 0.5 else 0
		else:
			var t := maxf(0.0, _envol - i * 0.04)
			var fuite := Vector3(cos(i * 1.3) + 0.8, 0, sin(i * 1.3) - 0.6) * t * 1.8
			s.position = _places[i] + fuite + Vector3.UP * t * 2.2
			s.frame = 2 if fposmod(_temps * 12.0 + i, 2.0) < 1.0 else 0
			s.visible = t < 5.0
