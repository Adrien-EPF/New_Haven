@tool
class_name VilleCaleche
extends Node3D
## Calèche et son cheval : caisse de bois peint galbée, portières, lanternes, roues à rayons
## qui tournent quand elle avance. L'avant regarde +Z ; l'origine est au sol.

const BOIS := Color("6b4a35")
const BOIS_CLAIR := Color("9a7350")
const FER := Color("2c303a")
const LAITON := Color("c79a4b")
const CUIR := Color("5a2a22")
## Hauteur des brancards le long du cheval.
const BRANCARDS := 0.53
const CHAUD := Color("ffd27a")
const ROUE_ARRIERE := 0.28
const ROUE_AVANT := 0.21

@export var couleur: Color = Color("7a2c2c")
## Impaire : cheval bai ; paire : cheval gris.
@export var graine: int = 1
## Cocher sur le banc, avec ses rênes (calèche en service).
@export var cocher: bool = false
## Planche de assets/carte/pnj/ du cocher ; provisoire, en attendant un cocher assis.
@export var sprite_cocher: String = "habitant_15_capitaine"

var _b: VilleBatisseur
var _uni: ShaderMaterial
var _corps: Node3D
var _roues: Array[MeshInstance3D] = []
var _avant: Vector3
var _chemin: float


func _ready() -> void:
	_uni = VilleMatieres.uni()
	_corps = Node3D.new()
	add_child(_corps, false, Node.INTERNAL_MODE_BACK)
	_b = VilleBatisseur.new()
	_caisse()
	_banc()
	_b.poser_dans(_corps)
	_b = VilleBatisseur.new()
	_chassis()
	_b.poser_dans(self)
	for s: int in [-1, 1]:
		_roue(s * 0.35, -0.64, ROUE_ARRIERE)
		_roue(s * 0.33, 0.2, ROUE_AVANT)
	_atteler()
	_avant = global_position


func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var d := global_position - _avant
	_avant = global_position
	var pas := d.dot(global_basis.z)
	if absf(pas) < 0.00001 or absf(pas) > 1.0:
		return
	_chemin += pas
	for roue: MeshInstance3D in _roues:
		roue.rotation.x = fposmod(_chemin / (roue.position.y), TAU)
	# la caisse oscille sur ses ressorts, les roues restent au sol
	_corps.position.y = sin(_chemin * 7.0) * 0.008
	_corps.rotation.x = sin(_chemin * 4.3) * 0.008


func _bo(x: float, y: float, z: float, l: float, h: float, p: float, c: Color) -> void:
	_b.boite(_uni, x, y, z, l, h, p, c)


## Polygone plat tourné vers « vers », quel que soit l'ordre des points.
func _poly(m: Material, points: Array[Vector3], vers: Vector3, c: Color, tuile: float = 0.5) -> void:
	var pts := points.duplicate()
	if (pts[1] - pts[0]).cross(pts[2] - pts[0]).dot(vers) < 0.0:
		pts.reverse()
	var uvs: Array[Vector2] = []
	for p: Vector3 in pts:
		if absf(vers.x) > 0.7:
			uvs.append(Vector2(p.z, -p.y) / tuile)
		elif absf(vers.y) > 0.7:
			uvs.append(Vector2(p.x, p.z) / tuile)
		else:
			uvs.append(Vector2(p.x, -p.y) / tuile)
	_b.face(m, pts, uvs, c)


## Profil (z, y) étiré sur la largeur : deux flancs et la bande qui les relie.
func _profil(m: Material, profil: Array[Vector2], demi: float, c: Color) -> void:
	var centre := Vector2.ZERO
	for p: Vector2 in profil:
		centre += p / profil.size()
	for s: int in [-1, 1]:
		var pts: Array[Vector3] = []
		for p: Vector2 in profil:
			pts.append(Vector3(s * demi, p.y, p.x))
		_poly(m, pts, Vector3(s, 0, 0), c)
	for i: int in profil.size():
		var p := profil[i]
		var q := profil[(i + 1) % profil.size()]
		var n := (p + q) / 2 - centre
		_poly(m, [Vector3(-demi, p.y, p.x), Vector3(demi, p.y, p.x), Vector3(demi, q.y, q.x), Vector3(-demi, q.y, q.x)],
			Vector3(0, n.y, n.x).normalized(), c)


func _caisse() -> void:
	var peint := VilleMatieres.texture("wall_planches_grises")
	var vif := couleur.lightened(0.28)
	var sombre := Color("4a4a58")
	# bas galbé, comme un berceau
	_profil(peint, [Vector2(-0.92, 0.6), Vector2(-0.87, 0.42), Vector2(-0.73, 0.32), Vector2(-0.27, 0.32), Vector2(-0.13, 0.42), Vector2(-0.08, 0.6)], 0.27, vif)
	# moulure dorée à mi-hauteur
	_bo(0, 0.595, -0.5, 0.57, 0.03, 0.87, LAITON)
	# haut vitré, un peu plus étroit
	_b.boite(peint, 0, 0.62, -0.5, 0.52, 0.32, 0.8, sombre, 0.5)
	var vitre := VilleMatieres.fenetre("window_square_pane")
	for s: int in [-1, 1]:
		var r := _b.repere
		_b.repere = Transform3D(Basis(Vector3.UP, s * PI / 2), Vector3(s * 0.262, 0, -0.5))
		_b.panneau(vitre, 0, 0.65, 0.002, 0.27, 0.25)
		for k: int in [-1, 1]:
			_b.panneau(vitre, k * 0.28, 0.67, 0.002, 0.17, 0.21)
		# portière : cadre, poignée et marchepied
		for k: int in [-1, 1]:
			_bo(k * 0.155, 0.36, 0.012, 0.018, 0.56, 0.02, couleur.darkened(0.45))
		_bo(0.11, 0.54, 0.02, 0.05, 0.02, 0.03, LAITON)
		_b.repere = r
		_bo(s * 0.31, 0.2, -0.5, 0.1, 0.025, 0.22, FER)
		_bo(s * 0.28, 0.2, -0.5, 0.02, 0.14, 0.03, FER)
	_b.panneau(vitre, 0, 0.66, -0.095, 0.32, 0.24)
	var dos := _b.repere
	_b.repere = Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -0.905))
	_b.panneau(vitre, 0, 0.68, 0, 0.22, 0.18)
	_b.repere = dos
	_toit(peint)
	# malle à l'arrière
	_b.boite(VilleMatieres.texture("timber_square_planks_cross"), 0, 0.4, -1.0, 0.4, 0.2, 0.16, Color(0.9, 0.8, 0.7), 0.25)
	for s: int in [-1, 1]:
		_bo(s * 0.12, 0.395, -1.0, 0.035, 0.215, 0.175, CUIR)


## Toit arrondi, qui déborde de tous les côtés.
func _toit(m: Material) -> void:
	var z0 := -0.96
	var z1 := -0.03
	var pas := 6
	var c := Color("3a3a46")
	var bout: Array[Vector3] = []
	for i: int in pas + 1:
		var a := PI * i / pas
		bout.append(Vector3(cos(a) * 0.3, 0.94 + sin(a) * 0.1, 0))
	for i: int in pas:
		var p := bout[i]
		var q := bout[i + 1]
		var n := Vector3((p.x + q.x) / 2, 0.2, 0).normalized()
		_poly(m, [p + Vector3(0, 0, z0), p + Vector3(0, 0, z1), q + Vector3(0, 0, z1), q + Vector3(0, 0, z0)], n, c)
	for z: float in [z0, z1]:
		var pts: Array[Vector3] = []
		for p: Vector3 in bout:
			pts.append(p + Vector3(0, 0, z))
		_poly(_uni, pts, Vector3(0, 0, 1 if z == z1 else -1), c.darkened(0.3))
	_bo(0, 0.925, (z0 + z1) / 2, 0.62, 0.025, z1 - z0 + 0.02, LAITON.darkened(0.15))


## Banc du cocher, plancher, pare-boue et lanternes.
func _banc() -> void:
	_b.boite(VilleMatieres.texture("wall_planches_grises"), 0, 0.34, 0.05, 0.46, 0.2, 0.24, couleur.lightened(0.1), 0.5)
	_bo(0, 0.54, 0.05, 0.48, 0.05, 0.26, CUIR)
	_b.boite(VilleMatieres.texture("floor_wood_planks"), 0, 0.33, 0.3, 0.46, 0.03, 0.28)
	var r := _b.repere
	_b.repere = Transform3D(Basis(Vector3.RIGHT, 0.25), Vector3(0, 0.34, 0.43))
	_bo(0, 0, 0, 0.46, 0.2, 0.025, Color("2a2226"))
	_bo(0, 0.19, 0, 0.48, 0.02, 0.035, LAITON)
	_b.repere = r
	for s: int in [-1, 1]:
		_bo(s * 0.31, 0.66, -0.12, 0.07, 0.03, 0.04, FER)
		_bo(s * 0.34, 0.62, -0.1, 0.085, 0.025, 0.085, LAITON)
		_b.boite(VilleMatieres.lueur(), s * 0.34, 0.645, -0.1, 0.065, 0.1, 0.065, CHAUD)
		_b.tour(_uni, Vector3(s * 0.34, 0.745, -0.1), [Vector2(0.06, 0), Vector2(0.03, 0.04), Vector2(0, 0.07)], 6, LAITON)


## Essieux, ressorts, garde-boue et brancards.
func _chassis() -> void:
	_bo(0, ROUE_ARRIERE - 0.02, -0.64, 0.66, 0.04, 0.04, FER)
	_bo(0, ROUE_AVANT - 0.02, 0.2, 0.62, 0.04, 0.04, FER)
	_bo(0, 0.26, -0.22, 0.07, 0.05, 0.9, BOIS)
	for s: int in [-1, 1]:
		_bo(s * 0.2, 0.28, -0.64, 0.04, 0.05, 0.34, FER)
		_bo(s * 0.2, 0.23, 0.2, 0.04, 0.1, 0.2, FER)
		_arc(s * 0.35, -0.64, ROUE_ARRIERE)
		# brancard : part du châssis, monte, puis longe le flanc jusqu'à l'épaule
		var x := s * 0.17
		_bo(x, 0.3, 0.41, 0.032, 0.032, 0.22, BOIS_CLAIR)
		var monte := Vector2(0.28, BRANCARDS - 0.3)
		var r := _b.repere
		_b.repere = Transform3D(Basis(Vector3.RIGHT, -monte.angle()), Vector3(x, 0.3, 0.5))
		_bo(0, 0, monte.length() / 2, 0.032, 0.032, monte.length() + 0.02, BOIS_CLAIR)
		_b.repere = r
		_bo(x, BRANCARDS, 1.04, 0.032, 0.032, 0.54, BOIS_CLAIR)
		_bo(x, BRANCARDS - 0.004, 1.32, 0.04, 0.04, 0.05, LAITON)
	_bo(0, 0.29, 0.4, 0.42, 0.035, 0.035, BOIS)


func _arc(x: float, z: float, rayon: float) -> void:
	var r := _b.repere
	for i: int in 7:
		var a := lerpf(-1.15, 1.15, i / 6.0)
		_b.repere = Transform3D(Basis(Vector3.RIGHT, a), Vector3(x, rayon, z))
		_bo(0, rayon + 0.035, 0, 0.11, 0.018, 0.13, couleur.darkened(0.45))
	_b.repere = r


## Roue à rayons, dans son propre nœud pour pouvoir tourner.
func _roue(x: float, z: float, rayon: float) -> void:
	_b = VilleBatisseur.new()
	var n := 14
	var corde := TAU * rayon / n * 1.03
	for i: int in n:
		_b.repere = Transform3D(Basis(Vector3.RIGHT, TAU * i / n), Vector3.ZERO)
		_bo(0, rayon - 0.05, 0, 0.04, 0.038, corde * 0.9, BOIS_CLAIR)
		_bo(0, rayon - 0.014, 0, 0.046, 0.014, corde, FER)
	for i: int in 8:
		_b.repere = Transform3D(Basis(Vector3.RIGHT, TAU * i / 8), Vector3.ZERO)
		_bo(0, 0.03, 0, 0.022, rayon - 0.07, 0.026, BOIS_CLAIR.darkened(0.1))
	_b.repere = Transform3D(Basis(Vector3.BACK, PI / 2), Vector3.ZERO)
	for s: int in [-1, 1]:
		_b.boule(_uni, 0, s * 0.02, 0, 0.045, LAITON, 8)
	_b.cylindre(_uni, 0, -0.04, 0, 0.045, 0.045, 0.08, BOIS, 8)
	var roue := _b.poser_dans(self)
	roue.position = Vector3(x, rayon, z)
	_roues.append(roue)


func _atteler() -> void:
	var nom := "cheval_bai" if graine % 2 else "cheval_gris"
	if VilleAnimal.existe(nom):
		var cheval := VilleAnimal.new()
		cheval.sprite = nom
		cheval.echelle = 1.3
		cheval.longueur = 0.8
		cheval.brancards = BRANCARDS
		cheval.position.z = 1.06
		add_child(cheval, false, Node.INTERNAL_MODE_BACK)
	else:
		_b = VilleBatisseur.new()
		_cheval_en_boites(1.0)
		_b.poser_dans(self)
	if not cocher or not VilleAnimal.existe(sprite_cocher, "pnj"):
		return
	var homme := VilleAnimal.new()
	homme.dossier = "pnj"
	homme.sprite = sprite_cocher
	homme.coupe = 14
	homme.longueur = 0.0
	homme.position = Vector3(0, 0.55, 0.07)
	_corps.add_child(homme)
	# genoux sous une couverture, bottes, et rênes jusqu'au cheval
	_b = VilleBatisseur.new()
	_bo(0, 0.58, 0.21, 0.24, 0.07, 0.24, Color("2f3f38"))
	_bo(0, 0.4, 0.33, 0.24, 0.22, 0.05, Color("2f3f38").darkened(0.15))
	_bo(0, 0.5, 0.335, 0.245, 0.02, 0.05, LAITON.darkened(0.2))
	for s: int in [-1, 1]:
		_bo(s * 0.06, 0.36, 0.34, 0.07, 0.05, 0.1, Color("1e1a1c"))
		_b.repere = Transform3D(Basis(Vector3.RIGHT, 0.06), Vector3(s * 0.07, 0.72, 0.24))
		_bo(0, 0, 0.5, 0.01, 0.012, 1.0, Color("2a2022"))
		_b.repere = Transform3D.IDENTITY
	_b.poser_dans(_corps)


## Sans la planche du cheval : un cheval fait de boîtes.
func _cheval_en_boites(z: float) -> void:
	var robe := Color("7a4f36") if graine % 2 else Color("8d8a88")
	var crin := Color("2a2022")
	_bo(0, 0.36, z, 0.24, 0.26, 0.62, robe)
	for s: int in [-1, 1]:
		_bo(s * 0.08, 0, z - 0.24, 0.07, 0.38, 0.08, robe.darkened(0.2))
		_bo(s * 0.08, 0, z + 0.24, 0.07, 0.38, 0.08, robe.darkened(0.2))
	_bo(0, 0.56, z + 0.34, 0.14, 0.3, 0.18, robe)
	_bo(0, 0.76, z + 0.46, 0.13, 0.14, 0.3, robe.lightened(0.06))
	_bo(0, 0.6, z + 0.24, 0.05, 0.32, 0.08, crin)
	_bo(0, 0.24, z - 0.34, 0.06, 0.32, 0.06, crin)
