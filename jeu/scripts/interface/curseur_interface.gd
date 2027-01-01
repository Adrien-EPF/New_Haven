@tool
class_name CurseurInterface
extends Control
## Curseur des menus : une pierre sertie de laiton. « suite » : pointe vers le bas, pour lire la suite.

@export var suite: bool = false

const SERTIE: Array[String] = ["oooo.....", "obbboo...", "oblvvvoo.", "obvvvvvvo", "obvvvdoo.", "obbboo...", "oooo....."]

var _temps: float


func _process(delta: float) -> void:
	if not Engine.is_editor_hint() and is_visible_in_tree():
		_temps += delta
		queue_redraw()


func _draw() -> void:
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
