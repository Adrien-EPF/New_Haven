extends Node
## Vérifie qu'on peut aller partout à pied : remplit le terrain depuis Maewa avec sa forme de
## collision, puis cherche les habitants, portes et zones hors d'atteinte.
## godot --headless --path jeu res://tests/acces_carte.tscn -- <scène>

const PAS := 0.15
const RAYON := 0.14


func _ready() -> void:
	var lieu := (load(OS.get_cmdline_user_args()[0]) as PackedScene).instantiate() as VilleLieu
	add_child(lieu)
	for i: int in 4:
		await get_tree().physics_frame
	var espace := lieu.get_world_3d().direct_space_state
	var forme := SphereShape3D.new()
	forme.radius = RAYON
	var essai := PhysicsShapeQueryParameters3D.new()
	essai.shape = forme
	essai.collision_mask = 1
	var exclus: Array[RID] = [lieu.maewa.get_rid()]
	# les habitants se déplacent ou se contournent : on ne compte que le décor
	for n: Node in lieu.find_children("*", "AnimatableBody3D", true, false):
		exclus.append((n as AnimatableBody3D).get_rid())
	essai.exclude = exclus
	var depart := lieu.maewa.global_position
	var vus: Dictionary[Vector2i, bool] = {Vector2i.ZERO: true}
	var file: Array[Vector2i] = [Vector2i.ZERO]
	while not file.is_empty() and vus.size() < 200000:
		var c: Vector2i = file.pop_back()
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var v := c + d
			if vus.has(v):
				continue
			essai.transform = Transform3D(Basis.IDENTITY, depart + Vector3(v.x * PAS, 0.3, v.y * PAS))
			if espace.intersect_shape(essai, 1).is_empty():
				vus[v] = true
				file.append(v)
	var mini := Vector2.INF
	var maxi_ := -Vector2.INF
	for v: Vector2i in vus:
		var p := Vector2(depart.x, depart.z) + Vector2(v) * PAS
		mini = mini.min(p)
		maxi_ = maxi_.max(p)
	print("Terrain accessible : %.0f m², de %s à %s" % [vus.size() * PAS * PAS, mini, maxi_])
	var rates := 0
	for n: Node in get_tree().get_nodes_in_group("ville_interactif"):
		var i := n as VilleInteractif
		if not _proche(vus, depart, i.global_position, minf(i.rayon, 0.75)):
			rates += 1
			print("HORS D'ATTEINTE : ", i.name, " ", i.global_position)
		if i.dialogue != "" and not (lieu.get("_donnees") as Dictionary).has(i.dialogue):
			rates += 1
			print("DISCUSSION ABSENTE : ", i.dialogue)
	for n: Node in get_tree().get_nodes_in_group("ville_zone"):
		if not _proche(vus, depart, (n as Node3D).global_position, 2.0):
			rates += 1
			print("ZONE HORS D'ATTEINTE : ", n.name)
	print("Résultat : ", "tout est accessible" if rates == 0 else "%d problème(s)" % rates)
	get_tree().quit(0 if rates == 0 else 1)


func _proche(vus: Dictionary[Vector2i, bool], depart: Vector3, ou: Vector3, rayon: float) -> bool:
	var n := int(rayon / PAS)
	var centre := Vector2i(roundi((ou.x - depart.x) / PAS), roundi((ou.z - depart.z) / PAS))
	for x: int in range(-n, n + 1):
		for z: int in range(-n, n + 1):
			if Vector2(x, z).length() * PAS <= rayon and vus.has(centre + Vector2i(x, z)):
				return true
	return false
