@tool
class_name VilleColisee
extends Node3D
## Façade extérieure d'Old Park : un arc de travées à trois étages d'arcades, le grand porche
## et la verrière. L'origine est au centre du colisée. Angles : 0° à l'est, 90° au sud.

@export var rayon: float = 30.0
@export var angle_debut: float = 62.0
@export var angle_fin: float = 212.0
@export var angle_porte: float = 108.0
@export var hauteur_etage: float = 2.1

const PIERRE := Color("d8bfa0")


func _ready() -> void:
	add_to_group("ville_colisee")
	construire()


func construire() -> void:
	VilleBatisseur.vider(self)
	var n := maxi(3, roundi(deg_to_rad(angle_fin - angle_debut) * rayon / 1.95))
	var pas := (angle_fin - angle_debut) / n
	var large := 2.0 * rayon * tan(deg_to_rad(pas / 2)) + 0.02
	var communes: Array[Transform3D] = []
	var ornees: Array[Transform3D] = []
	for i: int in n:
		var a := angle_debut + pas * (i + 0.5)
		if absf(a - angle_porte) < pas * 1.45:
			continue
		(ornees if i % 3 == 1 else communes).append(_repere(a, rayon))
		if not Engine.is_editor_hint():
			var bloc := Node3D.new()
			bloc.transform = _repere(a, rayon)
			add_child(bloc, false, Node.INTERNAL_MODE_BACK)
			VilleBatisseur.obstacle(bloc, Vector3(0, 1.5, -0.4), Vector3(large, 3, 1.1))
	_semer(_travee(large, false), communes)
	_semer(_travee(large, true), ornees)
	_porche(large * 3)
	_verriere()


func _repere(angle: float, r: float) -> Transform3D:
	var a := deg_to_rad(angle)
	var d := Vector3(cos(a), 0, sin(a))
	return Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)), d * r)


func _semer(maillage: ArrayMesh, ou: Array[Transform3D]) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = maillage
	mm.instance_count = ou.size()
	for i: int in ou.size():
		mm.set_instance_transform(i, ou[i])
	var vue := MultiMeshInstance3D.new()
	vue.multimesh = mm
	add_child(vue, false, Node.INTERNAL_MODE_BACK)


func _travee(l: float, ornee: bool) -> ArrayMesh:
	var b := VilleBatisseur.new()
	var m := VilleMatieres.texture("wall_brick_small_sand")
	var uni := VilleMatieres.uni()
	var h := hauteur_etage
	for e: int in 3:
		var y := e * h
		b.arche(m, 0, y, 0, l, h, 1.05, 1.0, 0.5, PIERRE if e % 2 == 0 else PIERRE.lightened(0.12))
		if e == 0:
			b.panneau(VilleMatieres.texture("door_metal_gate"), 0, y, -0.4, 1.06, 1.55, Color(0.55, 0.55, 0.62), Vector2(1, 1.5))
		else:
			b.panneau(VilleMatieres.fenetre("window_tall_rounded"), 0, y + 0.25, -0.4, 0.8, 1.22)
			b.boite(uni, 0, y + 0.12, 0.02, 1.15, 0.08, 0.14, PIERRE.lightened(0.25))
		b.panneau(uni, 0, y, -0.5, 1.1, 1.6, Color("2a2530"))
		b.boite(uni, 0, y + h - 0.16, 0.04, l + 0.02, 0.16, 0.26, PIERRE.lightened(0.3))
		for s: int in [-1, 1]:
			b.boite(uni, s * l / 2, y, 0.05, 0.22, 0.14, 0.26, PIERRE.lightened(0.2))
			b.cylindre(uni, s * l / 2, y + 0.14, 0.05, 0.1, 0.085, h - 0.4, PIERRE.lightened(0.22), 7)
			b.boite(uni, s * l / 2, y + h - 0.28, 0.05, 0.24, 0.12, 0.24, PIERRE.lightened(0.28))
	# attique et couronnement
	b.panneau(m, 0, 3 * h, 0, l, 0.95, PIERRE, Vector2(l, 0.95))
	b.boite(uni, 0, 3 * h + 0.3, 0.02, 0.5, 0.4, 0.06, PIERRE.lightened(0.25))
	b.boite(uni, 0, 3 * h + 0.95, -0.15, l + 0.04, 0.14, 0.6, PIERRE.lightened(0.3))
	if ornee:
		var c := Color("24427a")
		var or_ := Color("e0b95c")
		b.boite(uni, 0, 2 * h - 0.14, 0.2, 0.86, 0.05, 0.05, or_)
		b.panneau(uni, 0, 2 * h - 1.9, 0.2, 0.74, 1.76, c)
		b.panneau(uni, 0, 2 * h - 1.8, 0.21, 0.64, 0.06, or_)
		b.panneau(uni, 0, 2 * h - 1.1, 0.21, 0.34, 0.34, or_)
		b.panneau(uni, 0, 2 * h - 1.02, 0.215, 0.18, 0.18, VilleAtelier.C_LUMERITE.lightened(0.3))
		b.boite(uni, 0, 3 * h + 1.05, -0.15, 0.05, 1.3, 0.05, Color("d9d2c4"))
		b.quad(uni, Vector3(0.02, 3 * h + 1.85, -0.15), Vector3(0.8, 3 * h + 1.8, -0.1), Vector3(0.8, 3 * h + 2.25, -0.1), Vector3(0.02, 3 * h + 2.3, -0.15), Color("b8382f"))
	return b.finir()


func _porche(l: float) -> void:
	var b := VilleBatisseur.new()
	var m := VilleMatieres.texture("wall_brick_sand_center")
	var uni := VilleMatieres.uni()
	var clair := PIERRE.lightened(0.3)
	var or_ := Color("e0b95c")
	var h := 3 * hauteur_etage + 1.6
	b.repere = _repere(angle_porte, rayon + 0.9)
	b.arche(m, 0, 0, 0, l, h, 3.0, 2.2, 1.2, PIERRE.lightened(0.15))
	b.panneau(uni, 0, 0, -1.2, 3.2, 3.9, Color("2a2530"))
	b.panneau(VilleMatieres.fenetre("door_wood_window"), -0.5, 0, -1.15, 1.0, 1.6)
	b.panneau(VilleMatieres.fenetre("door_wood_window"), 0.5, 0, -1.15, 1.0, 1.6)
	b.panneau(VilleMatieres.vitrine("window_square_vertical"), 0, 1.7, -1.15, 2.6, 1.6, Color.WHITE, Vector2(3, 2))
	for s: int in [-1, 1]:
		# retours du porche vers la façade
		var x := s * l / 2
		if s > 0:
			b.quad(m, Vector3(x, 0, 0), Vector3(x, 0, -1.4), Vector3(x, h, -1.4), Vector3(x, h, 0), PIERRE, Vector2(1.4, h))
		else:
			b.quad(m, Vector3(x, 0, -1.4), Vector3(x, 0, 0), Vector3(x, h, 0), Vector3(x, h, -1.4), PIERRE, Vector2(1.4, h))
		for k: int in 2:
			var xc := s * (1.85 + k * 0.72)
			b.boite(uni, xc, 0, 0.3, 0.56, 0.4, 0.56, clair)
			b.cylindre(uni, xc, 0.4, 0.3, 0.2, 0.16, 4.1, clair, 10)
			b.boite(uni, xc, 4.5, 0.3, 0.5, 0.22, 0.5, clair)
		b.boite(uni, s * 2.2, 5.95, 0.12, 0.95, 0.06, 0.08, or_)
		b.panneau(uni, s * 2.2, 4.85, 0.14, 0.8, 1.1, Color("8e2f2c"))
		b.panneau(uni, s * 2.2, 5.2, 0.15, 0.36, 0.36, or_)
		b.boule(VilleMatieres.lueur(), s * 1.2, 2.6, 0.2, 0.16, Color("ffd27a"))
	b.boite(uni, 0, 4.72, 0.25, l + 0.1, 0.22, 0.7, clair)
	b.boite(uni, 0, 5.0, 0.16, 3.0, 0.72, 0.1, Color("24427a"))
	b.boite(uni, 0, 4.95, 0.14, 3.16, 0.82, 0.08, or_)
	b.boite(uni, 0, h - 0.1, 0.1, l + 0.3, 0.2, 0.5, clair)
	b.face(uni, [Vector3(-l / 2 - 0.1, h + 0.1, 0.1), Vector3(l / 2 + 0.1, h + 0.1, 0.1), Vector3(0, h + 1.3, 0.1)], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], clair)
	b.boule(VilleMatieres.lueur(), 0, h + 0.55, 0.16, 0.26, VilleAtelier.C_LUMERITE)
	for k: int in 3:
		b.boite(VilleMatieres.uni_sol(), 0, 0, 0.5 + 0.1 * (3 - k), 4.4 + 0.3 * (3 - k), 0.035 * (k + 1), 1.2, PIERRE.lightened(0.1 * k))
	var t := Label3D.new()
	t.text = "OLD PARK"
	t.font_size = 64
	t.pixel_size = 0.0085
	t.modulate = Color("f6d982")
	t.outline_size = 0
	t.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	t.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	t.transform = b.repere * Transform3D(Basis.IDENTITY, Vector3(0, 5.36, 0.23))
	add_child(t, false, Node.INTERNAL_MODE_BACK)
	b.poser_dans(self)
	if Engine.is_editor_hint():
		return
	var bloc := Node3D.new()
	bloc.transform = _repere(angle_porte, rayon + 0.9)
	add_child(bloc, false, Node.INTERNAL_MODE_BACK)
	for s: int in [-1, 1]:
		VilleBatisseur.obstacle(bloc, Vector3(s * 2.2, 1.5, 0), Vector3(1.4, 3, 1.2))
	VilleBatisseur.obstacle(bloc, Vector3(0, 1.5, -1.3), Vector3(l, 3, 0.5))


## Toit de verre et d'acier derrière la façade.
func _verriere() -> void:
	var b := VilleBatisseur.new()
	var uni := VilleMatieres.uni()
	var h := 3 * hauteur_etage + 0.6
	var n := 30
	var profil: Array[Vector2] = [Vector2(rayon - 0.5, h), Vector2(rayon - 4, h + 2.4), Vector2(rayon - 10, h + 4.6), Vector2(rayon - 18, h + 5.6)]
	for i: int in n:
		var a0 := deg_to_rad(lerpf(angle_debut, angle_fin, float(i) / n))
		var a1 := deg_to_rad(lerpf(angle_debut, angle_fin, float(i + 1) / n))
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		for j: int in profil.size() - 1:
			var p := profil[j]
			var q := profil[j + 1]
			var c := Color("86a9bd") if (i + j) % 2 == 0 else Color("9dbccb")
			b.quad(uni, d1 * p.x + Vector3.UP * p.y, d0 * p.x + Vector3.UP * p.y, d0 * q.x + Vector3.UP * q.y, d1 * q.x + Vector3.UP * q.y, c)
			var haut := Vector3.UP * 0.1
			b.quad(uni, d0 * p.x * 1.0 + Vector3.UP * p.y + haut + d1.cross(Vector3.UP) * 0.08, d0 * p.x + Vector3.UP * p.y + haut - d1.cross(Vector3.UP) * 0.08,
				d0 * q.x + Vector3.UP * q.y + haut - d1.cross(Vector3.UP) * 0.08, d0 * q.x + Vector3.UP * q.y + haut + d1.cross(Vector3.UP) * 0.08, Color("3d4656"))
	b.poser_dans(self, false)
