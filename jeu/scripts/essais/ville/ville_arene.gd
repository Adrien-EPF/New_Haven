@tool
class_name VilleArene
extends Node3D
## Intérieur d'Old Park : sable, mur de lice, gradins et public.

@export var rayon: float = 8.5
@export var gradins: int = 9
@export_range(0.0, 1.0) var remplissage: float = 0.82

const PIERRE := Color("cdb397")
const FOULE: Shader = preload("res://scripts/essais/ville/foule.gdshader")
const SPECTATEURS: Array[String] = ["bourgeois", "bourgeoise", "ouvrier", "ouvriere", "industriel", "bourgeoise", "soldat", "marchand", "bleu", "ouvrier", "marchande", "guilde"]

var matiere_foule: ShaderMaterial


func _ready() -> void:
	construire()


func construire() -> void:
	VilleBatisseur.vider(self)
	var b := VilleBatisseur.new()
	var uni := VilleMatieres.uni()
	var sable := VilleMatieres.sol("floor_ground_sand")
	var brique := VilleMatieres.texture("wall_brick_small_sand")
	var n := 40
	b.tour(sable, Vector3.ZERO, [Vector2(rayon + 0.1, 0), Vector2(0, 0.001)], n, Color(1.12, 1.1, 1.05), 0.0)
	b = _sable(b, sable)
	var h0 := 1.25
	for i: int in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		var d0 := Vector3(sin(a0), 0, cos(a0))
		var d1 := Vector3(sin(a1), 0, cos(a1))
		_anneau(b, brique, d0, d1, rayon, 0, rayon, h0, Color.WHITE, 2.0)
		_anneau(b, uni, d0, d1, rayon - 0.06, h0, rayon - 0.06, h0 + 0.12, Color("2f4468"), 1.0)
		_anneau(b, uni, d0, d1, rayon - 0.06, h0 + 0.12, rayon + 0.25, h0 + 0.12, Color("2f4468"), 1.0)
		for g: int in gradins:
			var r := rayon + 0.25 + g * 0.5
			var y := h0 + g * 0.34
			_anneau(b, uni, d0, d1, r, y, r, y + 0.34, PIERRE.darkened(0.25), 1.0)
			_anneau(b, uni, d0, d1, r, y + 0.34, r + 0.5, y + 0.34, PIERRE.darkened(0.04 * (i % 2)), 1.0)
		var rf := rayon + 0.25 + gradins * 0.5
		var yf := h0 + gradins * 0.34
		_anneau(b, brique, d0, d1, rf, yf, rf, yf + 2.4, Color(0.9, 0.82, 0.76), 2.0)
		if i % 4 == 0:
			b.repere = Transform3D(Basis(Vector3.UP, a0 + PI), d0 * (rayon - 0.02))
			var c := Color("8e2f2c") if i % 8 == 0 else Color("24427a")
			b.panneau(uni, 0, 0.3, 0.03, 0.55, 0.8, c)
			b.panneau(uni, 0, 0.55, 0.04, 0.24, 0.24, Color("e0b95c"))
			b.repere = Transform3D(Basis(Vector3.UP, a0 + PI), d0 * rf)
			b.cylindre(uni, 0, yf, 0.1, 0.12, 0.1, 2.6, PIERRE.lightened(0.2), 7)
			b.boite(VilleMatieres.lueur(), 0, yf + 1.9, 0.3, 0.16, 0.26, 0.16, Color("ffd27a"))
			b.repere = Transform3D.IDENTITY
		# arceaux de la verrière
		if i % 2 == 0:
			for k: int in 5:
				var t0 := k / 5.0
				var t1 := (k + 1) / 5.0
				var p0 := d0 * lerpf(rf, 1.5, t0) + Vector3.UP * (yf + 2.4 + sin(t0 * PI / 2) * 4.0)
				var p1 := d0 * lerpf(rf, 1.5, t1) + Vector3.UP * (yf + 2.4 + sin(t1 * PI / 2) * 4.0)
				var e := d0.cross(Vector3.UP) * 0.05
				b.quad(uni, p0 - e, p0 + e, p1 + e, p1 - e, Color("4a5668"))
				b.quad(uni, p0 + e, p0 - e, p1 - e, p1 + e, Color("4a5668"))
	# cercle de lice, au centre du sable
	for i: int in 24:
		var a := TAU * i / 24
		b.repere = Transform3D(Basis(Vector3.UP, a), Vector3(sin(a), 0, cos(a)) * 3.2)
		b.dalle(VilleMatieres.uni_sol(), 0, 0.02, 0, 0.7, 0.12, Color("f2ead8"))
		if i % 3 == 0:
			b.boite(VilleMatieres.lueur(), 0, 0.0, 0.16, 0.12, 0.05, 0.12, VilleAtelier.C_LUMERITE)
	b.repere = Transform3D.IDENTITY
	for a: float in [0.0, PI]:
		b.repere = Transform3D(Basis(Vector3.UP, a), Vector3.ZERO) * Transform3D(Basis(Vector3.UP, 0.0), Vector3(0, 0, -rayon + 0.12))
		b.arche(VilleMatieres.texture("wall_stone"), 0, 0, 0.1, 2.6, 2.1, 1.6, 0.85, 0.3, PIERRE)
		b.panneau(uni, 0, 0, -0.04, 1.7, 1.7, Color("231d26"))
		b.panneau(VilleMatieres.texture("door_metal_gate"), 0, 0, 0.0, 1.6, 1.6, Color(0.8, 0.8, 0.9), Vector2(2, 2))
	b.repere = Transform3D.IDENTITY
	_loge(b, h0)
	b.poser_dans(self)
	_public(h0)
	if not Engine.is_editor_hint():
		for i: int in n:
			var a := TAU * (i + 0.5) / n
			var bloc := Node3D.new()
			bloc.transform = Transform3D(Basis(Vector3.UP, a), Vector3(sin(a), 0, cos(a)) * (rayon + 0.2))
			add_child(bloc, false, Node.INTERNAL_MODE_BACK)
			VilleBatisseur.obstacle(bloc, Vector3(0, 1, 0), Vector3(TAU * rayon / n + 0.3, 2, 0.7))


func _sable(b: VilleBatisseur, m: Material) -> VilleBatisseur:
	# dalles à plat, pour que les grains ne s'étirent pas vers le centre
	var cote := int(rayon) + 1
	for x: int in range(-cote, cote):
		for z: int in range(-cote, cote):
			if Vector2(x + 0.5, z + 0.5).length() < rayon + 0.4:
				b.dalle(m, x + 0.5, 0.005, z + 0.5, 1, 1, Color(1.12, 1.1, 1.05))
	return b


func _anneau(b: VilleBatisseur, m: Material, d0: Vector3, d1: Vector3, r0: float, y0: float, r1: float, y1: float, c: Color, t: float) -> void:
	b.quad(m, d1 * r0 + Vector3.UP * y0, d0 * r0 + Vector3.UP * y0, d0 * r1 + Vector3.UP * y1, d1 * r1 + Vector3.UP * y1, c, Vector2(t, maxf(y1 - y0, r1 - r0)))


## Loge royale, au nord.
func _loge(b: VilleBatisseur, h0: float) -> void:
	var uni := VilleMatieres.uni()
	var or_ := Color("e0b95c")
	var bleu := Color("24427a")
	var z := -rayon - 1.3
	b.boite(VilleMatieres.texture("floor_stone_sand_random"), 0, 0, z, 4.2, h0 + 1.15, 2.2)
	b.boite(uni, 0, h0 + 1.15, z + 1.05, 4.2, 0.3, 0.08, bleu)
	b.boite(uni, 0, h0 + 1.45, z + 1.05, 4.3, 0.05, 0.14, or_)
	for s: int in [-1, 1]:
		b.cylindre(uni, s * 1.95, h0 + 1.15, z + 0.95, 0.09, 0.08, 1.8, Color("efe6d4"), 8)
		b.cylindre(uni, s * 1.95, h0 + 1.15, z - 0.8, 0.09, 0.08, 1.8, Color("efe6d4"), 8)
	b.repere = Transform3D(Basis.IDENTITY, Vector3(0, 0, z))
	b.tronc(uni, h0 + 2.95, h0 + 3.7, 4.5, 2.5, 0.8, 0.5, bleu)
	b.boule(VilleMatieres.lueur(), 0, h0 + 3.85, 0, 0.18, VilleAtelier.C_LUMERITE)
	b.repere = Transform3D.IDENTITY
	b.boite(uni, 0, h0 + 1.15, z - 0.2, 0.6, 0.3, 0.5, Color("8e2f2c"))
	b.boite(uni, 0, h0 + 1.15, z - 0.45, 0.66, 1.1, 0.1, or_)
	b.boite(uni, 0, h0 + 1.35, z - 0.39, 0.46, 0.75, 0.04, Color("8e2f2c"))


func _public(h0: float) -> void:
	if Engine.is_editor_hint():
		return
	var planche := Image.create_empty(32 * SPECTATEURS.size(), 48, false, Image.FORMAT_RGBA8)
	for i: int in SPECTATEURS.size():
		var p := VilleHabits.planche(SPECTATEURS[i], i + 1).get_image()
		planche.blit_rect(p, Rect2i(0, 0, 32, 48), Vector2i(i * 32, 0))
	matiere_foule = ShaderMaterial.new()
	matiere_foule.shader = FOULE
	matiere_foule.set_shader_parameter("planche", ImageTexture.create_from_image(planche))
	matiere_foule.set_shader_parameter("colonnes", float(SPECTATEURS.size()))
	var alea := RandomNumberGenerator.new()
	alea.seed = 61
	var ou: Array[Transform3D] = []
	var qui: Array[Color] = []
	for g: int in gradins:
		var r := rayon + 0.55 + g * 0.5
		var places := int(TAU * r / 0.34)
		for i: int in places:
			var a := TAU * i / places
			var p := Vector3(sin(a) * r, h0 + (g + 1) * 0.34, cos(a) * r)
			var escalier := fposmod(a, TAU / 8) < 0.5 / r
			if alea.randf() > remplissage or escalier or (p.z < -rayon + 1.5 and absf(p.x) < 2.4):
				continue
			ou.append(Transform3D(Basis.IDENTITY, p))
			qui.append(Color((alea.randi() % SPECTATEURS.size() + 0.5) / SPECTATEURS.size(), alea.randf(), alea.randf(), a / TAU))
	var q := QuadMesh.new()
	q.size = Vector2(0.36, 0.54)
	q.center_offset = Vector3(0, 0.22, 0)
	q.material = matiere_foule
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = q
	mm.instance_count = ou.size()
	for i: int in ou.size():
		mm.set_instance_transform(i, ou[i])
		mm.set_instance_custom_data(i, qui[i])
	var vue := MultiMeshInstance3D.new()
	vue.multimesh = mm
	add_child(vue, false, Node.INTERNAL_MODE_BACK)


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var joueur := get_tree().get_first_node_in_group("ville_joueur") as Node3D
	if matiere_foule != null and camera != null and joueur != null:
		matiere_foule.set_shader_parameter("oeil", camera.global_position)
		matiere_foule.set_shader_parameter("joueur", joueur.global_position + Vector3.UP * 0.3)
