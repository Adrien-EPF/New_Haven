class_name VueMur
extends Node2D
## Bloc de glace provisoire, l'origine au niveau des pieds.

var _part: float = 1.0

@onready var _apercu: Label = $Apercu


func actualiser(mur: MurCombat) -> void:
	_part = mur.pv / float(mur.pvmax)
	queue_redraw()


func encaisser(n: int, pv: int) -> void:
	montrer_apercu("−%d" % n)
	var tween := create_tween()
	tween.tween_property(self, "modulate", Color(1.0, 0.6, 0.6), 0.08)
	tween.tween_property(self, "modulate", Color(1, 1, 1, 0.0 if pv <= 0 else 1.0), 0.25)
	tween.tween_callback(montrer_apercu.bind(""))


func montrer_apercu(texte: String) -> void:
	_apercu.text = texte


func _draw() -> void:
	var glace := Color(0.62, 0.86, 1.0, 0.82)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-34, 4), Vector2(-28, -40), Vector2(-8, -52), Vector2(14, -46), Vector2(32, -30),
		Vector2(36, 4)]), glace)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-28, -40), Vector2(-8, -52), Vector2(-2, -20), Vector2(-22, -10)]), glace.lightened(0.4))
	draw_line(Vector2(14, -46), Vector2(6, 4), Color(1, 1, 1, 0.6), 1.0)
	draw_rect(Rect2(-23, 7, 46, 5), Color(0.05, 0.05, 0.08, 0.9))
	draw_rect(Rect2(-22, 8, 44 * _part, 3), Color(0.75, 0.95, 1.0))
