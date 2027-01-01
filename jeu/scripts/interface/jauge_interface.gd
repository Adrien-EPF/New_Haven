@tool
class_name JaugeInterface
extends Control
## Jauge de PV, rangée de cristaux (énergie ou coût), rangée de crans (caractéristiques) ou barre
## d'énergie (PIERRE, quand la place manque pour les cristaux).
## Couleurs et style viennent du thème (type « JaugeInterface »).

enum Genre { PV, CRISTAUX, CRANS, PIERRE }

@export var genre: Genre = Genre.PV:
	set(v):
		genre = v
		_changer()
@export var valeur: int = 7:
	set(v):
		valeur = v
		_changer()
@export var maximum: int = 10:
	set(v):
		maximum = v
		_changer()

const CRISTAL: Array[String] = ["..o..", ".oco.", "occvo", "ocvvo", "ocvvo", ".ovo.", "..o.."]


func _changer() -> void:
	update_minimum_size()
	queue_redraw()


func _notification(quoi: int) -> void:
	if quoi == NOTIFICATION_THEME_CHANGED:
		queue_redraw()


func _get_minimum_size() -> Vector2:
	match genre:
		Genre.CRISTAUX:
			return Vector2(maximum * 6 - 1, 7)
		Genre.CRANS:
			return Vector2(maximum * 6 - 1, 6)
	return Vector2(20, 7)


func _draw() -> void:
	var plein := get_theme_color("plein", "JaugeInterface")
	var vide := get_theme_color("vide", "JaugeInterface")
	var bord := get_theme_color("bord", "JaugeInterface")
	match genre:
		Genre.CRISTAUX:
			# une pierre vidée devient grise, comme dans l'histoire
			for i: int in maximum:
				var reste := i < valeur
				var v := get_theme_color("pierre", "JaugeInterface") if reste else Color("77757c")
				pixels(self, Vector2(i * 6, 0), CRISTAL, {"o": bord, "v": v, "c": v.lightened(0.5 if reste else 0.18)})
		Genre.CRANS:
			for i: int in maximum:
				draw_rect(Rect2(i * 6, 0, 5, 6), bord)
				draw_rect(Rect2(i * 6 + 1, 1, 3, 4), plein if i < valeur else vide)
		_:
			var l := roundf(size.x)
			var part := clampf(valeur / float(maxi(1, maximum)), 0.0, 1.0)
			var h := roundf(size.y)
			var c := plein if part > 0.3 else get_theme_color("danger", "JaugeInterface")
			if genre == Genre.PIERRE:
				c = get_theme_color("pierre", "JaugeInterface")
			draw_rect(Rect2(0, 0, l, h), bord)
			draw_rect(Rect2(1, 1, l - 2, h - 2), vide)
			var large := roundf((l - 2) * part)
			draw_rect(Rect2(1, 1, large, h - 2), c)
			draw_rect(Rect2(1, 1, large, 1), c.lightened(0.4))
			draw_rect(Rect2(1, h - 2, large, 1), c.darkened(0.25))
			if l > 50:
				for i: int in range(1, 4):
					draw_rect(Rect2(roundf(l * i / 4.0), h - 3, 1, 2), bord)


## Dessine une petite image écrite en lettres ; « . » : vide.
static func pixels(ou: CanvasItem, coin: Vector2, lignes: Array[String], couleurs: Dictionary) -> void:
	for y: int in lignes.size():
		for x: int in lignes[y].length():
			var lettre := lignes[y][x]
			if couleurs.has(lettre):
				ou.draw_rect(Rect2(coin + Vector2(x, y), Vector2.ONE), couleurs[lettre])
