class_name VilleBatisseur
extends RefCounted
## Assemble des formes simples en un seul maillage, une surface par matière.
## Une unité = une tuile de texture. « repere » déplace tout ce qui est ajouté ensuite.

class Couche:
	var sommets := PackedVector3Array()
	var normales := PackedVector3Array()
	var uvs := PackedVector2Array()
	var couleurs := PackedColorArray()
	var indices := PackedInt32Array()

var repere := Transform3D.IDENTITY
var _couches: Dictionary[Material, Couche] = {}


## Coins vus de face : bas gauche, bas droite, haut droite, haut gauche.
func quad(m: Material, a: Vector3, b: Vector3, c: Vector3, d: Vector3,
		couleur: Color = Color.WHITE, tuiles: Vector2 = Vector2.ONE) -> void:
	face(m, [a, b, c, d], [Vector2(0, tuiles.y), tuiles, Vector2(tuiles.x, 0), Vector2.ZERO], couleur)


## Polygone convexe, sommets dans le sens inverse des aiguilles d'une montre vus de face.
func face(m: Material, points: Array[Vector3], uvs: Array[Vector2], couleur: Color = Color.WHITE) -> void:
	if not _couches.has(m):
		_couches[m] = Couche.new()
	var k := _couches[m]
	var debut := k.sommets.size()
	var n := (points[1] - points[0]).cross(points[2] - points[0])
	if n.length_squared() < 1e-10:
		n = (points[2] - points[0]).cross(points[-1] - points[0])
	n = (repere.basis * n).normalized()
	for i: int in points.size():
		k.sommets.append(repere * points[i])
		k.normales.append(n)
		k.uvs.append(uvs[i])
		k.couleurs.append(couleur)
	for i: int in range(1, points.size() - 1):
		k.indices.append_array([debut, debut + i + 1, debut + i])


## Polygone déjà placé, avec une couleur par sommet (VilleAtelier).
func polygone(m: Material, points: PackedVector3Array, normale: Vector3, uvs: PackedVector2Array, couleurs: PackedColorArray) -> void:
	if not _couches.has(m):
		_couches[m] = Couche.new()
	var k := _couches[m]
	var debut := k.sommets.size()
	k.sommets.append_array(points)
	k.uvs.append_array(uvs)
	k.couleurs.append_array(couleurs)
	for i: int in points.size():
		k.normales.append(normale)
	for i: int in range(1, points.size() - 1):
		k.indices.append_array([debut, debut + i + 1, debut + i])


## Boîte posée à la hauteur y, centrée en x et z.
func boite(m: Material, x: float, y: float, z: float, l: float, h: float, p: float,
		couleur: Color = Color.WHITE, echelle: float = 1.0) -> void:
	var a := Vector3(x - l / 2, y, z - p / 2)
	var b := Vector3(x + l / 2, y + h, z + p / 2)
	var e := echelle
	quad(m, Vector3(a.x, a.y, b.z), Vector3(b.x, a.y, b.z), Vector3(b.x, b.y, b.z), Vector3(a.x, b.y, b.z), couleur, Vector2(l, h) / e)
	quad(m, Vector3(b.x, a.y, a.z), Vector3(a.x, a.y, a.z), Vector3(a.x, b.y, a.z), Vector3(b.x, b.y, a.z), couleur, Vector2(l, h) / e)
	quad(m, Vector3(b.x, a.y, b.z), Vector3(b.x, a.y, a.z), Vector3(b.x, b.y, a.z), Vector3(b.x, b.y, b.z), couleur, Vector2(p, h) / e)
	quad(m, Vector3(a.x, a.y, a.z), Vector3(a.x, a.y, b.z), Vector3(a.x, b.y, b.z), Vector3(a.x, b.y, a.z), couleur, Vector2(p, h) / e)
	quad(m, Vector3(a.x, b.y, b.z), Vector3(b.x, b.y, b.z), Vector3(b.x, b.y, a.z), Vector3(a.x, b.y, a.z), couleur, Vector2(l, p) / e)
	if y > 0.02:
		quad(m, Vector3(a.x, a.y, a.z), Vector3(b.x, a.y, a.z), Vector3(b.x, a.y, b.z), Vector3(a.x, a.y, b.z), couleur, Vector2(l, p) / e)


## Forme tournée autour de l'axe vertical. Profil : (rayon, hauteur), de bas en haut.
func tour(m: Material, centre: Vector3, profil: Array[Vector2], cotes: int = 8,
		couleur: Color = Color.WHITE, tuiles: float = 0.0) -> void:
	for j: int in profil.size() - 1:
		var bas := profil[j]
		var haut := profil[j + 1]
		for i: int in cotes:
			var a0 := TAU * i / cotes
			var a1 := TAU * (i + 1) / cotes
			var d0 := Vector3(sin(a0), 0, cos(a0))
			var d1 := Vector3(sin(a1), 0, cos(a1))
			var t := Vector2.ONE if tuiles <= 0.0 else Vector2(tuiles / cotes, maxf(bas.distance_to(haut), 0.01))
			var u := Vector2(t.x * i, 0)
			if haut.x < 0.001:
				face(m, [centre + d0 * bas.x + Vector3.UP * bas.y, centre + d1 * bas.x + Vector3.UP * bas.y, centre + Vector3.UP * haut.y],
					[u + Vector2(0, t.y), u + t, u + Vector2(t.x / 2, 0)], couleur)
			elif bas.x < 0.001:
				face(m, [centre + Vector3.UP * bas.y, centre + d1 * haut.x + Vector3.UP * haut.y, centre + d0 * haut.x + Vector3.UP * haut.y],
					[u + Vector2(t.x / 2, t.y), u + Vector2(t.x, 0), u], couleur)
			else:
				face(m, [centre + d0 * bas.x + Vector3.UP * bas.y, centre + d1 * bas.x + Vector3.UP * bas.y,
					centre + d1 * haut.x + Vector3.UP * haut.y, centre + d0 * haut.x + Vector3.UP * haut.y],
					[u + Vector2(0, t.y), u + t, u + Vector2(t.x, 0), u], couleur)


func cylindre(m: Material, x: float, y: float, z: float, rayon_bas: float, rayon_haut: float, h: float,
		couleur: Color = Color.WHITE, cotes: int = 8, tuiles: float = 0.0) -> void:
	tour(m, Vector3(x, y, z), [Vector2(rayon_bas, 0), Vector2(rayon_haut, h), Vector2(0, h)], cotes, couleur, tuiles)


## Boule à facettes.
func boule(m: Material, x: float, y: float, z: float, r: float, couleur: Color = Color.WHITE, cotes: int = 7) -> void:
	tour(m, Vector3(x, y, z), [Vector2(0, -r), Vector2(r * 0.8, -r * 0.6), Vector2(r, 0), Vector2(r * 0.75, r * 0.65), Vector2(0, r)], cotes, couleur)


## Tronc de pyramide : toits, socles.
func tronc(m: Material, y0: float, y1: float, l0: float, p0: float, l1: float, p1: float, couleur: Color = Color.WHITE) -> void:
	for cote: int in 4:
		var long := cote % 2 == 0
		var a := (l0 if long else p0) / 2
		var b := (l1 if long else p1) / 2
		var za := (p0 if long else l0) / 2
		var zb := (p1 if long else l1) / 2
		var r := Basis(Vector3.UP, cote * PI / 2)
		var pente := Vector2(za - zb, y1 - y0).length()
		face(m, [r * Vector3(-a, y0, za), r * Vector3(a, y0, za), r * Vector3(b, y1, zb), r * Vector3(-b, y1, zb)],
			[Vector2(-a, pente), Vector2(a, pente), Vector2(b, 0), Vector2(-b, 0)], couleur)
	if l1 > 0.01 and p1 > 0.01:
		quad(m, Vector3(-l1 / 2, y1, p1 / 2), Vector3(l1 / 2, y1, p1 / 2), Vector3(l1 / 2, y1, -p1 / 2), Vector3(-l1 / 2, y1, -p1 / 2), couleur, Vector2(l1, p1))


## Rectangle posé à plat, tourné vers le haut.
func dalle(m: Material, x: float, y: float, z: float, l: float, p: float, couleur: Color = Color.WHITE, tuiles: Vector2 = Vector2.ONE) -> void:
	quad(m, Vector3(x - l / 2, y, z + p / 2), Vector3(x + l / 2, y, z + p / 2), Vector3(x + l / 2, y, z - p / 2), Vector3(x - l / 2, y, z - p / 2), couleur, tuiles)


## Image ou panneau vertical, tourné vers +Z.
func panneau(m: Material, x: float, y: float, z: float, l: float, h: float, couleur: Color = Color.WHITE, tuiles: Vector2 = Vector2.ONE) -> void:
	quad(m, Vector3(x - l / 2, y, z), Vector3(x + l / 2, y, z), Vector3(x + l / 2, y + h, z), Vector3(x - l / 2, y + h, z), couleur, tuiles)


## Mur percé d'une arche en plein cintre, tourné vers +Z, avec l'épaisseur du passage.
func arche(m: Material, x: float, y: float, z: float, l: float, h: float, ouverture: float, naissance: float,
		epaisseur: float, couleur: Color = Color.WHITE) -> void:
	var r := ouverture / 2
	var o := Vector3(x, y, z)
	var bord := (l - ouverture) / 2
	for s: int in [-1, 1]:
		var xc := s * (l / 2 - bord / 2)
		quad(m, o + Vector3(xc - bord / 2, 0, 0), o + Vector3(xc + bord / 2, 0, 0), o + Vector3(xc + bord / 2, h, 0), o + Vector3(xc - bord / 2, h, 0), couleur, Vector2(bord, h))
	var pas := 8
	var sombre := couleur.darkened(0.3)
	for i: int in pas:
		var a0 := PI - PI * i / pas
		var a1 := PI - PI * (i + 1) / pas
		var p0 := Vector3(cos(a0) * r, naissance + sin(a0) * r, 0)
		var p1 := Vector3(cos(a1) * r, naissance + sin(a1) * r, 0)
		face(m, [o + p0, o + p1, o + Vector3(p1.x, h, 0), o + Vector3(p0.x, h, 0)],
			[Vector2(p0.x, h - p0.y), Vector2(p1.x, h - p1.y), Vector2(p1.x, 0), Vector2(p0.x, 0)], couleur)
		var fond := Vector3(0, 0, -epaisseur)
		quad(m, o + p1, o + p0, o + p0 + fond, o + p1 + fond, sombre, Vector2(0.3, epaisseur))
	var f := Vector3(0, 0, -epaisseur)
	var g := o + Vector3(-r, 0, 0)
	var d := o + Vector3(r, 0, 0)
	var n := Vector3(0, naissance, 0)
	quad(m, g, g + f, g + f + n, g + n, sombre, Vector2(epaisseur, naissance))
	quad(m, d + f, d, d + n, d + f + n, sombre, Vector2(epaisseur, naissance))


func vide() -> bool:
	return _couches.is_empty()


func finir() -> ArrayMesh:
	var maillage := ArrayMesh.new()
	for m: Material in _couches:
		var k := _couches[m]
		var t: Array = []
		t.resize(Mesh.ARRAY_MAX)
		t[Mesh.ARRAY_VERTEX] = k.sommets
		t[Mesh.ARRAY_NORMAL] = k.normales
		t[Mesh.ARRAY_TEX_UV] = k.uvs
		t[Mesh.ARRAY_COLOR] = k.couleurs
		t[Mesh.ARRAY_INDEX] = k.indices
		maillage.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t)
		maillage.surface_set_material(maillage.get_surface_count() - 1, m)
	return maillage


## Crée le maillage comme enfant interne (jamais enregistré dans la scène).
func poser_dans(parent: Node3D, ombre: bool = true) -> MeshInstance3D:
	var vue := MeshInstance3D.new()
	vue.mesh = finir()
	if not ombre:
		vue.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(vue, false, Node.INTERNAL_MODE_BACK)
	return vue


static func obstacle(parent: Node3D, centre: Vector3, taille: Vector3, couche: int = 1) -> void:
	var corps := StaticBody3D.new()
	corps.collision_layer = couche
	var forme := CollisionShape3D.new()
	var boite_ := BoxShape3D.new()
	boite_.size = taille
	forme.shape = boite_
	corps.add_child(forme)
	corps.position = centre
	parent.add_child(corps, false, Node.INTERNAL_MODE_BACK)


static func vider(parent: Node3D) -> void:
	for enfant: Node in parent.get_children(true):
		if not parent.get_children(false).has(enfant):
			parent.remove_child(enfant)
			enfant.queue_free()
