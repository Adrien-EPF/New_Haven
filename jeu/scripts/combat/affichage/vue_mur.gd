class_name VueMur
extends Node2D
## Bloc de glace provisoire, l'origine au niveau des pieds.

@export var echelle: float = 1.0

var _part: float = 1.0
## Griffon des Ailes protectrices, au lieu d'un bloc de glace.
var _griffon: bool

@onready var _apercu: Label = $Apercu


func actualiser(mur: MurCombat) -> void:
	_part = mur.pv / float(mur.pvmax)
	_griffon = mur.restant == MurCombat.JUSQU_AU_TOUR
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
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * echelle)
	if _griffon:
		_dessiner_ailes()
	else:
		_dessiner_glace()
	draw_rect(Rect2(-23, 7, 46, 5), Color(0.05, 0.05, 0.08, 0.9))
	draw_rect(Rect2(-22, 8, 44 * _part, 3), Color(0.75, 0.95, 1.0))


func _dessiner_ailes() -> void:
	var or_clair := Color(0.93, 0.76, 0.35, 0.92)
	for s: int in [-1, 1]:
		for i: int in 3:
			draw_colored_polygon(PackedVector2Array([Vector2(0, -6 - i * 8), Vector2(s * 12, -26 - i * 12),
				Vector2(s * (36 - i * 5), -22 - i * 15), Vector2(s * 20, -8 - i * 9)]), or_clair.darkened(i * 0.14))
	draw_colored_polygon(PackedVector2Array([
		Vector2(-8, 4), Vector2(-7, -32), Vector2(0, -42), Vector2(7, -32), Vector2(8, 4)]), or_clair.darkened(0.35))


func _dessiner_glace() -> void:
	var glace := Color(0.62, 0.86, 1.0, 0.82)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-34, 4), Vector2(-28, -40), Vector2(-8, -52), Vector2(14, -46), Vector2(32, -30),
		Vector2(36, 4)]), glace)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-28, -40), Vector2(-8, -52), Vector2(-2, -20), Vector2(-22, -10)]), glace.lightened(0.4))
	draw_line(Vector2(14, -46), Vector2(6, 4), Color(1, 1, 1, 0.6), 1.0)
