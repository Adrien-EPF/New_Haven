@tool
class_name CurseurInterface
extends Control
## Curseur des menus : une pierre sertie de laiton. « suite » : pointe vers le bas, pour lire la suite.

@export var suite: bool = false
## Suit le bouton choisi dans cette partie de l'écran et disparaît s'il n'y en a pas.
@export var zone: NodePath

const SERTIE: Array[String] = ["oooo.....", "obbboo...", "oblvvvoo.", "obvvvvvvo", "obvvvdoo.", "obbboo...", "oooo....."]

var _temps: float
var _cache: bool


func _process(delta: float) -> void:
	if not Engine.is_editor_hint() and is_visible_in_tree():
		_temps += delta
		if not zone.is_empty():
			_suivre()
		queue_redraw()


func _suivre() -> void:
	var choisi := get_viewport().gui_get_focus_owner()
	_cache = choisi == null or not choisi.is_visible_in_tree() or not get_node(zone).is_ancestor_of(choisi)
	if not _cache:
		global_position = (choisi.global_position + Vector2(4, choisi.size.y / 2 - 4)).round()


func _draw() -> void:
	if _cache:
		return
	var v := get_theme_color("pierre", "JaugeInterface")
	var eclat := 0.5 + 0.5 * sin(_temps * 4.0)
	var couleurs: Dictionary = {"o": Color("1a1720"), "b": Color("d9ad5c"),
		"v": v.lightened(0.25 * eclat), "l": v.lightened(0.6), "d": v.darkened(0.3)}
	var bouge := roundf(1.5 * sin(_temps * 5.0))
	if suite:
		draw_set_transform(Vector2(size.x, bouge), PI / 2)
	else:
		draw_set_transform(Vector2(bouge, 0))
	JaugeInterface.pixels(self, Vector2.ZERO, SERTIE, couleurs)
