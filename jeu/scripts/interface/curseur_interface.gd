@tool
class_name CurseurInterface
extends Control
## Curseur des menus : pierre sertie de laiton, main d'imprimeur ou cristal nu, selon le thème
## (constante « style » du type « CurseurInterface »). « suite » : pointe vers le bas.

@export var suite: bool = false

const SERTIE: Array[String] = ["oooo.....", "obbboo...", "oblvvvoo.", "obvvvvvvo", "obvvvdoo.", "obbboo...", "oooo....."]
const MAIN: Array[String] = ["....ooo.......", "..ooppoooooooo", "oopppppppppppo", "oppppppooooooo", "oppppppppo....", "oppppooooo....", "oppppppppo....", "oppppoooo.....", "oopppppo......", "..ooooo......."]
const CRISTAL: Array[String] = ["..ooooo....", "oolvvvvoo..", "llvvvvvvvoo", "oodvvvdoo..", "..ooooo...."]

var _temps: float


func _process(delta: float) -> void:
	if not Engine.is_editor_hint() and is_visible_in_tree():
		_temps += delta
		queue_redraw()


func _draw() -> void:
	var style := get_theme_constant("style", "CurseurInterface")
	var v := get_theme_color("pierre", "JaugeInterface")
	var eclat := 0.5 + 0.5 * sin(_temps * 4.0)
	var image: Array[String] = [SERTIE, MAIN, CRISTAL][clampi(style, 0, 2)]
	var couleurs: Dictionary = {"o": Color("1a1720"), "b": Color("d9ad5c"), "p": Color("fbf3de"),
		"v": v.lightened(0.25 * eclat), "l": v.lightened(0.6), "d": v.darkened(0.3)}
	var bouge := roundf(1.5 * sin(_temps * 5.0))
	if suite:
		draw_set_transform(Vector2(size.x, bouge), PI / 2)
	else:
		draw_set_transform(Vector2(bouge, 0))
	JaugeInterface.pixels(self, Vector2.ZERO, image, couleurs)
