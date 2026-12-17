@tool
class_name VilleSol
extends Node3D
## Morceau de sol : un contour (x, z) rempli d'une texture, avec une bordure facultative.

@export var contour: PackedVector2Array = PackedVector2Array([Vector2(-5, -5), Vector2(5, -5), Vector2(5, 5), Vector2(-5, 5)]): set = _set_contour
@export var texture: String = "floor_stone_pattern": set = _set_texture
@export var teinte: Color = Color.WHITE
## Nombre de tuiles par unité.
@export var densite: float = 1.0
@export var eau: bool = false
## Hauteur de la bordure ; 0 : pas de bordure.
@export var bordure: float = 0.0
@export var couleur_bordure: Color = Color("a9a39a")
## Empêche d'entrer dans la surface (bassin, massif).
@export var infranchissable: bool = false
## Sol surélevé : les personnages marchent dessus.
@export var porteur: bool = false
## Hauteur ajoutée au sol invisible sous les pieds.
@export var rehausse: float = 0.0
## Couleur sur le plan de la ville ; transparent : absent du plan.
@export var couleur_plan: Color = Color(0, 0, 0, 0)


func _ready() -> void:
	add_to_group("ville_plan")
	construire()


func construire() -> void:
	VilleBatisseur.vider(self)
	if contour.size() < 3:
		return
	var m := VilleMatieres.eau() if eau else VilleMatieres.sol(texture)
	var b := VilleBatisseur.new()
	var triangles := Geometry2D.triangulate_polygon(contour)
	for i: int in range(0, triangles.size(), 3):
		var pts: Array[Vector3] = []
		var uvs: Array[Vector2] = []
		for k: int in 3:
			var p := contour[triangles[i + k]]
			pts.append(Vector3(p.x, 0, p.y))
			uvs.append((p + Vector2(position.x, position.z)) * densite)
		if (pts[1] - pts[0]).cross(pts[2] - pts[0]).y < 0.0:
			pts.reverse()
			uvs.reverse()
		b.face(m, pts, uvs, teinte)
	if bordure > 0.0:
		for i: int in contour.size():
			var p := contour[i]
			var q := contour[(i + 1) % contour.size()]
			var d := q - p
			b.repere = Transform3D(Basis(Vector3.UP, -d.angle()), Vector3((p.x + q.x) / 2, 0, (p.y + q.y) / 2))
			b.boite(VilleMatieres.uni_sol(), 0, 0, 0, d.length() + 0.12, bordure, 0.14, couleur_bordure)
	b.poser_dans(self, false)
	if Engine.is_editor_hint():
		return
	if infranchissable or porteur:
		var corps := StaticBody3D.new()
		corps.collision_layer = 1 if infranchissable else 2
		for morceau: PackedVector2Array in Geometry2D.decompose_polygon_in_convex(contour):
			var forme := CollisionShape3D.new()
			var convexe := ConvexPolygonShape3D.new()
			var pts := PackedVector3Array()
			for p: Vector2 in morceau:
				pts.append(Vector3(p.x, rehausse, p.y))
				pts.append(Vector3(p.x, 1.0 if infranchissable else -0.4, p.y))
			convexe.points = pts
			forme.shape = convexe
			corps.add_child(forme)
		add_child(corps, false, Node.INTERNAL_MODE_BACK)


func _set_contour(v: PackedVector2Array) -> void:
	contour = v
	if is_node_ready() and Engine.is_editor_hint():
		construire()


func _set_texture(v: String) -> void:
	texture = v
	if is_node_ready() and Engine.is_editor_hint():
		construire()
