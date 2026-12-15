@tool
class_name IconePerso
extends Node2D
## Pion rond avec le symbole du personnage, posé sur l'origine du nœud. Remplace le sprite pour
## distinguer deux équipes faites des mêmes personnages.

@export var id: String = "maewa":
	set(valeur):
		id = valeur
		queue_redraw()
@export var couleur: Color = Color.GRAY:
	set(valeur):
		couleur = valeur
		queue_redraw()
@export var couleur_bord: Color = Color("ff6a4a")
@export var rayon: float = 15.0
## Côté regardé : 1 à droite, -1 à gauche.
var sens: int = -1:
	set(valeur):
		sens = valeur
		queue_redraw()


func _draw() -> void:
	var centre := Vector2(0, -rayon - 3)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.35))
	draw_circle(Vector2.ZERO, rayon * 0.8, Color(0, 0, 0, 0.35))
	draw_set_transform(centre, 0.0, Vector2.ONE)
	var pointe := Vector2(sens * (rayon + 6.0), 0)
	draw_colored_polygon(PackedVector2Array([
		pointe, Vector2(sens * rayon * 0.8, -6), Vector2(sens * rayon * 0.8, 6)]), couleur_bord)
	draw_circle(Vector2.ZERO, rayon + 1.0, Color(0.08, 0.05, 0.07))
	draw_circle(Vector2.ZERO, rayon, couleur_bord)
	draw_circle(Vector2.ZERO, rayon - 2.5, couleur.darkened(0.45))
	# les symboles sont dessinés dans un carré de 20 × 20
	draw_set_transform(centre, 0.0, Vector2.ONE * rayon / 15.0)
	_symbole(couleur.lightened(0.55))


func _symbole(c: Color) -> void:
	match id:
		"maewa":     # éclair
			_forme(c, [2, -10, -6, 2, -1, 2, -3, 10, 6, -3, 1, -3])
		"kaio":     # vent
			for i: int in 3:
				var y := -5.0 + i * 5.0
				var fin := 3.0 + (i % 2) * 3.0
				draw_line(Vector2(-8, y), Vector2(fin, y), c, 2.0)
				draw_arc(Vector2(fin, y - 2.5), 2.5, -PI * 0.7, PI / 2, 8, c, 2.0)
		"sixtine":     # flamme
			_forme(c, [0, -10, 5, -3, 7, 3, 4, 8, -4, 8, -7, 3, -4, -2, -2, 0])
			_forme(couleur.darkened(0.2), [0, 0, 3, 5, 0, 8, -3, 5])
		"jordan":     # flocon
			for i: int in 6:
				var d := Vector2.UP.rotated(i * PI / 3)
				draw_line(Vector2.ZERO, d * 9, c, 1.5)
				for s: int in [-1, 1]:
					draw_line(d * 5, d * 5 + d.rotated(s * PI / 4) * 3.5, c, 1.5)
		"tess":     # arc et flèche
			draw_arc(Vector2(-3, 0), 9, -PI / 2, PI / 2, 14, c, 2.0)
			draw_line(Vector2(-3, -9), Vector2(-3, 9), c, 1.0)
			draw_line(Vector2(-8, 0), Vector2(8, 0), c, 1.5)
			_forme(c, [10, 0, 5, -3, 5, 3])
		"lily":     # couteaux croisés
			for s: int in [-1, 1]:
				draw_line(Vector2(-7 * s, 8), Vector2(-3 * s, 3), c.darkened(0.35), 3.0)
				_forme(c, [-4 * s, 2, 8 * s, -9, -2 * s, 5])
				draw_line(Vector2(-6 * s, 1), Vector2(-1 * s, 6), c, 1.5)
		"ezra":     # rocher
			_forme(c, [-9, 6, -7, -3, -1, -8, 6, -5, 9, 2, 7, 7, -6, 8])
			draw_polyline(PackedVector2Array([
				Vector2(-1, -8), Vector2(1, -1), Vector2(-3, 3), Vector2(-1, 8)]), couleur.darkened(0.45), 1.5)
			draw_line(Vector2(1, -1), Vector2(8, 1), couleur.darkened(0.45), 1.5)
		"mark":     # aile du griffon
			for i: int in 3:
				_forme(c.darkened(i * 0.15), [-8, 7 - i, 9 - i * 2, -8 + i * 5, 5 - i * 2, 0 + i * 3, -4, 7])
		_:
			draw_circle(Vector2.ZERO, 5, c)


func _forme(c: Color, xy: Array[float]) -> void:
	var points := PackedVector2Array()
	for i: int in range(0, xy.size(), 2):
		points.append(Vector2(xy[i], xy[i + 1]))
	draw_colored_polygon(points, c)
