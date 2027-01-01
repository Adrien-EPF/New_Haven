class_name VillePlan
extends Control
## Plan de la ville, dessiné d'après la scène : sols, bâtiments, portes et position de Maewa.

@export var marge: float = 6.0

const POLICE := preload("res://polices/imprimerie_10.ttf")

var joueur: Node3D
var _temps: float


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_temps += delta
		queue_redraw()


func _draw() -> void:
	if joueur == null:
		return
	var lieu := joueur.owner as VilleLieu
	var bornes := lieu.bornes_plan if lieu != null else Rect2(-50, -38, 104, 70)
	var e := minf((size.x - marge * 2) / bornes.size.x, (size.y - marge * 2) / bornes.size.y)
	var o := size / 2 - bornes.get_center() * e
	draw_rect(Rect2(Vector2.ZERO, size), Color("2a2f36"))
	for n: Node in get_tree().get_nodes_in_group("ville_plan"):
		var sol := n as VilleSol
		if sol.couleur_plan.a < 0.1:
			continue
		var pts := PackedVector2Array()
		for p: Vector2 in sol.contour:
			pts.append((p + Vector2(sol.global_position.x, sol.global_position.z)) * e + o)
		draw_colored_polygon(pts, sol.couleur_plan)
	for n: Node in get_tree().get_nodes_in_group("ville_colisee"):
		var c := n as VilleColisee
		var centre := Vector2(c.global_position.x, c.global_position.z) * e + o
		var arc := PackedVector2Array([centre])
		for i: int in 33:
			var a := deg_to_rad(lerpf(95.0, 190.0, i / 32.0))
			arc.append(centre + Vector2(cos(a), sin(a)) * c.rayon * e)
		draw_colored_polygon(arc, Color("b97a56"))
		_nommer("COLISÉE", centre + Vector2(-13, 12) * e, 10, Color("fbe9c6"))
	for n: Node in get_tree().get_nodes_in_group("ville_batiment"):
		var b := n as VilleBatiment
		var t := b.taille * e
		draw_set_transform(Vector2(b.global_position.x, b.global_position.z) * e + o, -b.global_rotation.y)
		draw_rect(Rect2(-t / 2, t), Color("17171d"))
		draw_rect(Rect2(-t / 2, t), Color("6b6f7c"), false, 1.0)
		draw_set_transform(Vector2.ZERO)
	# cabanes et autres blocs qui ne sont pas des VilleBatiment
	for n: Node in get_tree().get_nodes_in_group("ville_plan_bloc"):
		var bloc := n as Node3D
		var t: Vector2 = bloc.get("taille") * e
		draw_set_transform(Vector2(bloc.global_position.x, bloc.global_position.z) * e + o, -bloc.global_rotation.y)
		draw_rect(Rect2(-t / 2, t), Color("3a2c24"))
		draw_set_transform(Vector2.ZERO)
	var noms: Array[Rect2] = []
	for n: Node in get_tree().get_nodes_in_group("ville_interactif"):
		var i := n as VilleInteractif
		if i.scene == "":
			continue
		var p := Vector2(i.global_position.x, i.global_position.z) * e + o
		draw_rect(Rect2(p - Vector2(2, 2), Vector2(4, 4)), Color("f2cf6b"))
		# descend le nom tant qu'il en recouvre un autre
		var large := POLICE.get_string_size(i.nom, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x + 4
		var cadre := Rect2(p.x - large / 2, p.y + 3, large, 11)
		while noms.any(func(a: Rect2) -> bool: return a.intersects(cadre)):
			cadre.position.y += 11
		noms.append(cadre)
		_nommer(i.nom, Vector2(p.x, cadre.position.y + 9), 10, Color("f6e6b8"))
	if fmod(_temps, 0.8) < 0.55:
		var p := Vector2(joueur.global_position.x, joueur.global_position.z) * e + o
		draw_circle(p, 4.0, Color.WHITE)
		draw_circle(p, 3.0, Color("d0403a"))


func _nommer(texte: String, ou: Vector2, corps: int, c: Color) -> void:
	var l := POLICE.get_string_size(texte, HORIZONTAL_ALIGNMENT_LEFT, -1, corps).x
	var p := ou - Vector2(l / 2, 0)
	p.x = clampf(p.x, 2.0, size.x - l - 2.0)
	draw_string_outline(POLICE, p, texte, HORIZONTAL_ALIGNMENT_LEFT, -1, corps, 4, Color(0, 0, 0, 0.85))
	draw_string(POLICE, p, texte, HORIZONTAL_ALIGNMENT_LEFT, -1, corps, c)
