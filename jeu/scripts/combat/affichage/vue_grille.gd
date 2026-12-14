class_name VueGrille
extends Node2D
## Dessine la grille, ses effets et les cases mises en valeur. L'origine du nœud est le coin haut gauche.

@export var taille_case: Vector2 = Vector2(96, 48)
## Position des pieds dans une case, depuis son coin haut gauche.
@export var pieds: Vector2 = Vector2(48, 36)
## Décalage vers la droite d'une ligne à la suivante : évite que les personnages se cachent.
@export var inclinaison: float = 34.0

@export_group("Couleurs")
@export var couleur_gauche: Color = Color(0.36, 0.45, 0.62, 0.28)
@export var couleur_droite: Color = Color(0.64, 0.42, 0.34, 0.28)
@export var couleur_trait: Color = Color(1, 1, 1, 0.3)
@export var couleur_deplacement: Color = Color(0.35, 0.65, 1.0, 0.38)
@export var couleur_cible_possible: Color = Color(1.0, 0.75, 0.3, 0.28)
@export var couleur_cible: Color = Color(1.0, 0.3, 0.25, 0.5)
@export var couleur_curseur: Color = Color(1, 1, 0.75)
@export var couleur_choisie: Color = Color(1.0, 0.85, 0.35, 0.5)
@export var couleur_deplacement_ennemi: Color = Color(0.72, 0.4, 1.0, 0.42)
@export var couleur_danger: Color = Color(1.0, 0.25, 0.2, 0.75)

var dimensions: Vector2i = Vector2i(5, 3)
var curseur: Vector2i = Vector2i(-1, -1)
var deplacements: Array[Vector2i] = []
var cibles_possibles: Array[Vector2i] = []
var cibles: Array[Vector2i] = []
## Case du personnage qui joue, (-1, -1) si aucun.
var case_choisie: Vector2i = Vector2i(-1, -1)
## Cases où l'ennemi survolé peut aller, et cases que l'ennemi peut frapper.
var zone_deplacement: Array[Vector2i] = []
var zone_danger: Array[Vector2i] = []
## Déplacements forcés prévus : [case de départ, case d'arrivée].
var fleches: Array[Array] = []
## Case -> type d'effet, tenu à jour par l'écran de combat.
var effets: Dictionary[Vector2i, String] = {}


func case_sous(point_global: Vector2) -> Vector2i:
	var p := to_local(point_global)
	p.x -= inclinaison * p.y / taille_case.y
	var c := Vector2i((p / taille_case).floor())
	return c if contient(c) else Vector2i(-1, -1)


func contient(c: Vector2i) -> bool:
	return Rect2i(Vector2i.ZERO, dimensions).has_point(c)


## Position des pieds d'un personnage sur la case, dans le repère du parent.
func point(c: Vector2i) -> Vector2:
	return position + _incliner(Vector2(c) * taille_case + pieds)


func _incliner(p: Vector2) -> Vector2:
	return Vector2(p.x + inclinaison * p.y / taille_case.y, p.y)


## Contour d'une case, rétréci de `marge`.
func _contour(c: Vector2i, marge: float = 0.0) -> PackedVector2Array:
	var r := Rect2(Vector2(c) * taille_case, taille_case).grow(-marge)
	return PackedVector2Array([_incliner(r.position), _incliner(Vector2(r.end.x, r.position.y)),
		_incliner(r.end), _incliner(Vector2(r.position.x, r.end.y)), _incliner(r.position)])


func _remplir(c: Vector2i, couleur: Color, marge: float = 2.0) -> void:
	var contour := _contour(c, marge)
	contour.remove_at(4)
	draw_colored_polygon(contour, couleur)


func _hachurer(c: Vector2i, couleur: Color) -> void:
	var coin := Vector2(c) * taille_case
	for k: int in range(8, int(taille_case.x + taille_case.y), 12):
		var a := minf(k, taille_case.x)
		var b := minf(k, taille_case.y)
		draw_line(_incliner(coin + Vector2(a, k - a)), _incliner(coin + Vector2(k - b, b)), couleur, 1.0)


func _centre(c: Vector2i) -> Vector2:
	return _incliner((Vector2(c) + Vector2(0.5, 0.5)) * taille_case)


func effacer_surlignage() -> void:
	deplacements.clear()
	cibles_possibles.clear()
	cibles.clear()
	fleches.clear()
	case_choisie = Vector2i(-1, -1)
	zone_deplacement.clear()
	zone_danger.clear()
	queue_redraw()


func _draw() -> void:
	for x: int in dimensions.x:
		for y: int in dimensions.y:
			var c := Vector2i(x, y)
			# la colonne du milieu d'une grille impaire n'appartient à personne
			var milieu := (dimensions.x - 1) / 2.0
			if x != milieu:
				_remplir(c, couleur_gauche if x < milieu else couleur_droite, 0.0)
			if effets.has(c):
				_dessiner_effet(c, effets[c])
			if c in zone_deplacement:
				_remplir(c, couleur_deplacement_ennemi)
			elif c == case_choisie:
				_remplir(c, couleur_choisie)
			elif c in deplacements:
				_remplir(c, couleur_deplacement)
			if c in zone_danger:
				_hachurer(c, couleur_danger)
			if c in cibles:
				_remplir(c, couleur_cible)
			elif c in cibles_possibles:
				_remplir(c, couleur_cible_possible)
			draw_polyline(_contour(c), couleur_trait, 1.0)
	if contient(curseur):
		draw_polyline(_contour(curseur, 1.0), couleur_curseur, 2.0)
	for f: Array in fleches:
		_dessiner_fleche(_centre(f[0]), _centre(f[1]))


func _dessiner_effet(c: Vector2i, type: String) -> void:
	var coin := Vector2(c) * taille_case
	if type == "brulure":
		_remplir(c, Color(0.85, 0.25, 0.05, 0.45), 3.0)
		for i: int in 5:
			var pied := _incliner(coin + Vector2(
				14 + i * (taille_case.x - 28) / 4.0, taille_case.y - 6 - (i % 2) * 16))
			draw_colored_polygon(PackedVector2Array([
				pied + Vector2(-5, 0), pied + Vector2(0, -14), pied + Vector2(5, 0)]), Color(1.0, 0.6, 0.15))
	elif type == "gel":
		_remplir(c, Color(0.6, 0.88, 1.0, 0.45), 3.0)
		for i: int in 3:
			var a := _incliner(coin + Vector2(16 + i * 24, 10 + (i % 2) * 14))
			draw_line(a, a + Vector2(14, 12), Color(0.95, 1, 1, 0.9), 1.0)


func _dessiner_fleche(a: Vector2, b: Vector2) -> void:
	var d := (b - a).normalized()
	var cote := d.orthogonal() * 5
	draw_line(a, b - d * 6, Color.WHITE, 2.0)
	draw_colored_polygon(PackedVector2Array([b, b - d * 9 + cote, b - d * 9 - cote]), Color.WHITE)
