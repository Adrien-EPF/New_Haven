@tool
class_name VilleAccessoire
extends Node3D
## Objet de décor, d'extérieur ou d'intérieur, choisi dans une liste.
## L'origine est au sol ; l'avant regarde +Z.

@export_enum("lampadaire", "banc", "fontaine", "statue", "etal", "massif", "haie", "jardiniere", "arbre", "arbre_automne",
	"sapin", "buisson", "tonneaux", "caisses", "kiosque_musique", "colonne_affiches", "kiosque_journaux", "caleche", "charrette",
	"arret_tram", "boite_lettres", "panneau", "grille", "portail", "table_parasol", "guirlande", "drapeau", "barriere", "puits",
	"roseaux", "rocher", "obelisque", "comptoir", "table", "chaise", "tabouret", "etagere", "armoire", "lit", "cheminee", "poele",
	"piano", "tapis", "tonneau", "bureau", "lustre", "mannequin", "enclume", "forge", "ratelier", "autel", "banc_eglise", "vitrail",
	"cadre", "plante", "horloge", "vitrine", "paravent", "tableau_paris", "guichet", "lampe", "coffre", "echelle", "casiers",
	"cible", "trophee", "rempart") var type: String = "banc": set = _set_type
@export var couleur: Color = Color("a33b3b"): set = _set_couleur
## Longueur ou largeur, pour les objets qui s'étirent (haie, comptoir, tapis, étal, grille…).
@export var longueur: float = 1.0: set = _set_longueur
## Variante : marchandises d'un étal, objets d'une étagère, texte d'un panneau.
@export var contenu: String = "": set = _set_contenu
@export var graine: int = 1
@export var solide: bool = true

const BOIS := Color("6b4a35")
const BOIS_CLAIR := Color("9a7350")
const FER := Color("343a48")
const LAITON := Color("c79a4b")
const PIERRE := Color("c9c0b2")
const PAPIER := Color("e9dfc8")
const VERT := Color("4d7f45")
const ACIER := Color("b9c2d0")
const LUMERITE := Color("8fd0ff")
const CHAUD := Color("ffd27a")

## Modèles Kenney, remplacés par une forme simple s'ils manquent.
const MODELES: Dictionary[String, String] = {
	"arbre": "retro_fantasy/tree-large", "arbre_automne": "retro_urban/tree-large",
	"sapin": "retro_urban/tree-pine-large", "buisson": "retro_fantasy/tree-shrub"}

static var _scenes: Dictionary[String, PackedScene] = {}

var _b: VilleBatisseur
var _uni: ShaderMaterial
var _lueur: ShaderMaterial
var _alea: RandomNumberGenerator
## Emprise au sol (x, z) ; ZERO : on passe au travers.
var _emprise: Vector2


func _ready() -> void:
	construire()


func construire() -> void:
	VilleBatisseur.vider(self)
	_b = VilleBatisseur.new()
	_uni = VilleMatieres.uni()
	_lueur = VilleMatieres.lueur()
	_alea = RandomNumberGenerator.new()
	_alea.seed = graine * 104729
	_emprise = Vector2.ZERO
	call("_" + type)
	if not _b.vide():
		_b.poser_dans(self, type not in ["tapis", "cadre", "vitrail"])
	if solide and _emprise != Vector2.ZERO and not Engine.is_editor_hint():
		VilleBatisseur.obstacle(self, Vector3(0, 0.75, 0), Vector3(_emprise.x, 1.5, _emprise.y))


static func fumee(c: Color, quantite: int = 9, taille: float = 0.3, vie: float = 3.2) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = quantite
	p.lifetime = vie
	p.preprocess = vie
	p.direction = Vector3(0.35, 1, 0)
	p.spread = 12.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 0.5
	var courbe := Curve.new()
	courbe.add_point(Vector2(0, 0.35))
	courbe.add_point(Vector2(1, 1.0))
	p.scale_amount_curve = courbe
	p.color_ramp = _degrade(c, Color(c, 0.0))
	p.mesh = grain(taille, false)
	return p


static func _degrade(debut: Color, fin: Color) -> Gradient:
	var d := Gradient.new()
	d.set_color(0, debut)
	d.set_color(1, fin)
	return d


static func grain(taille: float, lumineux: bool) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(taille, taille)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if lumineux else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	q.material = m
	return q


# --- raccourcis ---

func _bo(x: float, y: float, z: float, l: float, h: float, p: float, c: Color) -> void:
	_b.boite(_uni, x, y, z, l, h, p, c)


func _cy(x: float, y: float, z: float, r0: float, r1: float, h: float, c: Color, n: int = 8) -> void:
	_b.cylindre(_uni, x, y, z, r0, r1, h, c, n)


func _interne(n: Node) -> void:
	add_child(n, false, Node.INTERNAL_MODE_BACK)


func _halo(x: float, z: float, r: float, c: Color) -> void:
	var b := VilleBatisseur.new()
	b.dalle(VilleMatieres.halo(), x, 0.05, z, r * 2, r * 2, c)
	b.poser_dans(self, false)


func _lumiere(c: Color, force: float, portee: float, ou: Vector3) -> void:
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = force
	l.omni_range = portee
	l.position = ou
	_interne(l)


func _texte(t: String, ou: Vector3, pixel: float, c: Color, large: float = 0.0) -> Label3D:
	var l := Label3D.new()
	l.text = t
	l.font_size = 32
	l.pixel_size = pixel
	l.modulate = c
	l.outline_size = 0
	l.position = ou
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	l.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	if large > 0.0:
		l.width = large
		l.autowrap_mode = TextServer.AUTOWRAP_WORD
	_interne(l)
	return l


func _modele() -> void:
	var echelle := longueur * _alea.randf_range(0.95, 1.25)
	var chemin := "res://assets/essai_3d/%s.glb" % MODELES[type]
	if not ResourceLoader.exists(chemin):
		_cy(0, 0, 0, 0.08, 0.06, 0.6 * echelle, BOIS)
		_b.boule(_uni, 0, 1.0 * echelle, 0, 0.5 * echelle, VERT)
		return
	if not _scenes.has(type):
		_scenes[type] = load(chemin)
	var arbre: Node3D = _scenes[type].instantiate()
	for noeud: Node in arbre.find_children("*", "MeshInstance3D", true, false):
		var vue := noeud as MeshInstance3D
		for i: int in vue.mesh.get_surface_count():
			var m := vue.mesh.surface_get_material(i) as BaseMaterial3D
			if m != null:
				m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				m.alpha_scissor_threshold = 0.4
				if type != "arbre_automne":
					m.albedo_color = Color(0.78, 1.0, 0.55)
	arbre.scale = Vector3.ONE * echelle
	arbre.rotation.y = _alea.randf() * TAU
	_interne(arbre)


# --- extérieur ---

func _arbre() -> void:
	_modele()
	_emprise = Vector2(0.24, 0.24)


func _arbre_automne() -> void:
	_arbre()


func _sapin() -> void:
	_arbre()


func _buisson() -> void:
	_modele()


func _lampadaire() -> void:
	var bleu := contenu == "bleu"
	_cy(0, 0, 0, 0.11, 0.09, 0.16, FER)
	_cy(0, 0.16, 0, 0.05, 0.035, 1.25, FER, 6)
	_bo(0, 1.22, 0, 0.3, 0.03, 0.03, FER)
	_b.cylindre(_lueur, 0, 1.4, 0, 0.065, 0.11, 0.22, LUMERITE if bleu else Color("fff0c0"), 6)
	_b.tour(_uni, Vector3(0, 1.62, 0), [Vector2(0.15, 0), Vector2(0.05, 0.1), Vector2(0, 0.18)], 6, FER)
	_halo(0, 0, 1.5, LUMERITE if bleu else CHAUD)
	_emprise = Vector2(0.16, 0.16)


func _banc() -> void:
	for i: int in 3:
		_bo(0, 0.2, -0.09 + i * 0.09, 0.85, 0.03, 0.07, BOIS_CLAIR)
	for i: int in 2:
		_bo(0, 0.3 + i * 0.1, -0.15, 0.85, 0.07, 0.03, BOIS_CLAIR)
	for s: int in [-1, 1]:
		_bo(s * 0.36, 0, 0, 0.05, 0.22, 0.28, FER)
		_bo(s * 0.36, 0.2, -0.16, 0.05, 0.28, 0.04, FER)
		_bo(s * 0.36, 0.33, 0.02, 0.05, 0.03, 0.24, FER)
	_emprise = Vector2(0.85, 0.32)


func _fontaine() -> void:
	var r := longueur
	_b.tour(VilleMatieres.texture("floor_stone_sand_random"), Vector3.ZERO, [Vector2(r + 0.25, 0), Vector2(r + 0.25, 0.1),
		Vector2(r + 0.05, 0.1), Vector2(r + 0.1, 0.42), Vector2(r + 0.14, 0.48), Vector2(r - 0.12, 0.48), Vector2(r - 0.14, 0.2)], 16, Color.WHITE, 12.0)
	_b.cylindre(VilleMatieres.eau(), 0, 0.2, 0, r - 0.1, r - 0.1, 0.14, Color.WHITE, 16, 6.0)
	_b.tour(_uni, Vector3(0, 0.2, 0), [Vector2(0.4, 0), Vector2(0.24, 0.3), Vector2(0.2, 0.7), Vector2(0.75, 0.95), Vector2(0.8, 1.02),
		Vector2(0.66, 1.0), Vector2(0.2, 0.96), Vector2(0.14, 1.4), Vector2(0.42, 1.55), Vector2(0.45, 1.6), Vector2(0.1, 1.58)], 12, PIERRE)
	_b.tour(_lueur, Vector3(0, 1.78, 0), [Vector2(0.06, 0), Vector2(0.2, 0.3), Vector2(0.12, 0.62), Vector2(0, 0.95)], 6, LUMERITE)
	_halo(0, 0, r + 2.2, LUMERITE)
	var jet := CPUParticles3D.new()
	jet.amount = 70
	jet.lifetime = 0.9
	jet.preprocess = 1.0
	jet.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	jet.emission_ring_axis = Vector3.UP
	jet.emission_ring_radius = 0.7
	jet.emission_ring_inner_radius = 0.6
	jet.emission_ring_height = 0.05
	jet.direction = Vector3.UP
	jet.spread = 35.0
	jet.initial_velocity_min = 0.8
	jet.initial_velocity_max = 1.3
	jet.gravity = Vector3(0, -5, 0)
	jet.color = Color(0.78, 0.9, 1.0, 0.8)
	jet.mesh = grain(0.06, true)
	jet.position.y = 1.2
	_interne(jet)
	_rond(r + 0.2)


## Obstacle à peu près rond.
func _rond(r: float) -> void:
	if Engine.is_editor_hint():
		return
	for i: int in 4:
		var n := Node3D.new()
		n.rotation.y = i * PI / 4
		_interne(n)
		VilleBatisseur.obstacle(n, Vector3(0, 0.75, 0), Vector3(r * 2, 1.5, r * 0.82))


func _statue() -> void:
	var c := LAITON if contenu == "or" else Color("5f7f74")
	_b.boite(VilleMatieres.texture("wall_stone"), 0, 0, 0, 1.0, 0.18, 1.0)
	_bo(0, 0.18, 0, 0.72, 0.7, 0.72, PIERRE)
	_bo(0, 0.88, 0, 0.84, 0.08, 0.84, PIERRE.lightened(0.1))
	_bo(0, 0.4, 0.37, 0.5, 0.26, 0.02, LAITON)
	var y := 0.96
	for s: int in [-1, 1]:
		_bo(s * 0.09, y, s * 0.04, 0.13, 0.4, 0.15, c.darkened(0.15))
	_b.tour(_uni, Vector3(0, y + 0.36, 0), [Vector2(0.2, 0), Vector2(0.17, 0.2), Vector2(0.22, 0.42), Vector2(0.07, 0.5)], 7, c)
	_b.boule(_uni, 0, y + 1.0, 0, 0.13, c)
	_bo(-0.26, y + 0.3, 0, 0.09, 0.45, 0.1, c)
	# bras levé tenant un éclat de Lumérite
	_bo(0.26, y + 0.65, 0.05, 0.09, 0.5, 0.09, c)
	_b.boule(_lueur, 0.26, y + 1.26, 0.05, 0.12, LUMERITE, 5)
	_b.tour(_uni, Vector3(0, y + 1.08, 0), [Vector2(0.2, 0), Vector2(0.1, 0.03), Vector2(0.1, 0.12), Vector2(0, 0.13)], 7, c.darkened(0.2))
	_emprise = Vector2(1.0, 1.0)


func _obelisque() -> void:
	var m := VilleMatieres.texture("floor_stone_sand_random")
	_b.boite(m, 0, 0, 0, 1.6, 0.2, 1.6)
	_b.boite(m, 0, 0.2, 0, 1.1, 0.6, 1.1)
	_b.tronc(_uni, 0.8, 4.2, 0.66, 0.66, 0.4, 0.4, PIERRE)
	_b.tronc(_lueur, 4.2, 4.65, 0.4, 0.4, 0.01, 0.01, LUMERITE)
	for c: int in 4:
		_b.repere = Transform3D(Basis(Vector3.UP, c * PI / 2), Vector3.ZERO)
		_b.panneau(_uni, 0, 0.32, 0.56, 0.7, 0.36, LAITON)
	_b.repere = Transform3D.IDENTITY
	_halo(0, 0, 2.2, LUMERITE)
	_emprise = Vector2(1.6, 1.6)


func _etal() -> void:
	var l := maxf(longueur, 1.4)
	_b.boite(VilleMatieres.texture("floor_wood_planks"), 0, 0, 0.1, l, 0.42, 0.6)
	_bo(0, 0.42, 0.1, l + 0.08, 0.04, 0.68, BOIS_CLAIR)
	for x: int in [-1, 1]:
		_bo(x * (l / 2 - 0.04), 0, -0.4, 0.06, 1.5, 0.06, BOIS)
		_bo(x * (l / 2 - 0.04), 0, 0.42, 0.06, 1.2, 0.06, BOIS)
	var n := int(l / 0.2)
	for i: int in n:
		var x0 := -l / 2 - 0.1 + (l + 0.2) * i / n
		var x1 := -l / 2 - 0.1 + (l + 0.2) * (i + 1) / n
		var c := couleur if i % 2 == 0 else PAPIER
		_b.quad(_uni, Vector3(x0, 1.15, 0.62), Vector3(x1, 1.15, 0.62), Vector3(x1, 1.55, -0.5), Vector3(x0, 1.55, -0.5), c)
		_b.quad(_uni, Vector3(x0, 1.04, 0.62), Vector3(x1, 1.04, 0.62), Vector3(x1, 1.15, 0.62), Vector3(x0, 1.15, 0.62), c.darkened(0.15))
		_b.quad(_uni, Vector3(x1, 1.55, -0.5), Vector3(x0, 1.55, -0.5), Vector3(x0, 1.15, 0.62), Vector3(x1, 1.15, 0.62), c.darkened(0.4))
	var bacs := int(l / 0.36)
	for i: int in bacs:
		_marchandise(-l / 2 + l * (i + 0.5) / bacs, i)
	_emprise = Vector2(l, 0.95)


func _marchandise(x: float, i: int) -> void:
	match contenu:
		"tissus":
			for k: int in 3:
				_bo(x, 0.46 + k * 0.07, 0.08, 0.3, 0.065, 0.42, Color.from_hsv(_alea.randf(), 0.45, 0.75))
		"fleurs":
			_cy(x, 0.46, 0.1, 0.1, 0.13, 0.16, Color("7d8796"), 7)
			var teinte: float = [0.0, 0.13, 0.92, 0.62, 0.08][i % 5]
			for k: int in 7:
				var a := TAU * k / 7
				_b.boule(_uni, x + cos(a) * 0.08, 0.72 + (k % 3) * 0.04, 0.1 + sin(a) * 0.08, 0.055, Color.from_hsv(teinte, 0.6, 0.92), 5)
		"poisson":
			_bo(x, 0.46, 0.1, 0.32, 0.06, 0.5, Color("cfe3ec"))
			for k: int in 3:
				_bo(x - 0.1 + k * 0.1, 0.52, 0.1, 0.06, 0.04, 0.32, Color("8397ad") if k % 2 else Color("b5866f"))
		"pain":
			_bo(x, 0.46, 0.1, 0.32, 0.07, 0.48, BOIS)
			for k: int in 4:
				_b.boule(_uni, x - 0.07 + (k % 2) * 0.14, 0.57, -0.02 + floorf(k / 2.0) * 0.22, 0.085, Color("c98d4b"), 6)
		"bibelots":
			for k: int in 3:
				var c: Color = [LAITON, LUMERITE, Color("a14d3d"), Color("6a8f7a")][_alea.randi() % 4]
				_cy(x - 0.08 + k * 0.08, 0.46, -0.05 + k * 0.14, 0.05, 0.03, _alea.randf_range(0.1, 0.26), c, 6)
		_:
			_bo(x, 0.46, 0.1, 0.32, 0.08, 0.52, BOIS)
			var fruit: Color = [Color("c2453a"), Color("e09a3c"), Color("7ba045"), Color("d9c04a"), Color("c9783d")][(i + graine) % 5]
			for k: int in 8:
				_b.boule(_uni, x - 0.1 + (k % 3) * 0.1, 0.57 + (0.05 if k == 4 else 0.0), -0.06 + floorf(k / 3.0) * 0.15, 0.062, fruit, 5)


func _massif() -> void:
	var r := longueur
	_b.tour(VilleMatieres.texture("wall_stone"), Vector3.ZERO, [Vector2(r, 0), Vector2(r, 0.16), Vector2(r - 0.12, 0.16), Vector2(r - 0.12, 0.1)], 12, Color.WHITE, 8.0)
	_b.cylindre(VilleMatieres.texture("floor_ground_dirt"), 0, 0.06, 0, r - 0.1, r - 0.1, 0.05, Color.WHITE, 12, 4.0)
	var teintes: Array[Color] = [couleur, Color("f0e3d0"), couleur.lightened(0.25)]
	for anneau: int in int(r / 0.2):
		var ra := r - 0.24 - anneau * 0.2
		if ra < 0.05:
			break
		var n := maxi(3, int(TAU * ra / 0.19))
		for i: int in n:
			var a := TAU * i / n + anneau
			_b.boule(_uni, cos(a) * ra, 0.14, sin(a) * ra, 0.09, VERT.darkened(0.1 * (i % 2)), 5)
			_b.boule(_uni, cos(a) * ra, 0.25 + 0.03 * (i % 2), sin(a) * ra, 0.06, teintes[anneau % 3], 5)
	_emprise = Vector2(r * 1.7, r * 1.7)


func _haie() -> void:
	_b.boite(VilleMatieres.texture("floor_ground_grass"), 0, 0, 0, longueur, 0.48, 0.34, Color(0.72, 0.9, 0.66), 0.7)
	for i: int in int(longueur / 0.4):
		_b.boule(_uni, -longueur / 2 + 0.2 + i * 0.4, 0.48, _alea.randf_range(-0.06, 0.06), 0.13, VERT.darkened(_alea.randf_range(0.2, 0.4)), 5)
	_emprise = Vector2(longueur, 0.36)


func _jardiniere() -> void:
	_bo(0, 0, 0, longueur, 0.24, 0.32, PIERRE.darkened(0.1))
	for i: int in int(longueur / 0.16):
		var x := -longueur / 2 + 0.1 + i * 0.16
		_b.boule(_uni, x, 0.28, _alea.randf_range(-0.05, 0.05), 0.1, VERT, 5)
		_b.boule(_uni, x, 0.39, _alea.randf_range(-0.07, 0.07), 0.055, couleur if i % 3 else PAPIER, 5)
	_emprise = Vector2(longueur, 0.32)


func _un_tonneau(x: float, z: float, y: float = 0.0) -> void:
	_b.tour(VilleMatieres.texture("floor_wood_planks"), Vector3(x, y, z), [Vector2(0.14, 0), Vector2(0.18, 0.18), Vector2(0.14, 0.38), Vector2(0, 0.37)], 9, Color(1.0, 0.95, 0.88), 2.0)
	for h: float in [0.07, 0.28]:
		_cy(x, y + h, z, 0.172, 0.172, 0.03, FER, 9)


func _tonneaux() -> void:
	_un_tonneau(-0.2, 0.05)
	_un_tonneau(0.2, 0.0)
	_un_tonneau(0.0, -0.3)
	_un_tonneau(0.02, -0.08, 0.38)
	_emprise = Vector2(0.75, 0.75)


func _tonneau() -> void:
	_un_tonneau(0, 0)
	_emprise = Vector2(0.34, 0.34)


func _caisses() -> void:
	var m := VilleMatieres.texture("timber_square_planks_cross")
	_b.boite(m, -0.24, 0, 0, 0.44, 0.44, 0.44, Color.WHITE, 0.44)
	_b.boite(m, 0.26, 0, 0.06, 0.4, 0.4, 0.4, Color.WHITE, 0.4)
	_b.boite(m, -0.02, 0.44, -0.02, 0.36, 0.36, 0.36, Color.WHITE, 0.36)
	_emprise = Vector2(0.95, 0.46)


func _kiosque_musique() -> void:
	var r := 1.9
	var blanc := Color("e8e2d4")
	_b.cylindre(VilleMatieres.texture("wall_stone"), 0, 0, 0, r + 0.1, r + 0.1, 0.3, Color.WHITE, 8, 8.0)
	for i: int in 8:
		var a := TAU * i / 8
		_cy(sin(a) * (r - 0.1), 0.3, cos(a) * (r - 0.1), 0.05, 0.05, 1.5, blanc, 6)
		var milieu := a + PI / 8
		if i in [0, 7]:
			continue
		var tourne := Basis(Vector3.UP, milieu)
		_b.repere = Transform3D(tourne, tourne * Vector3(0, 0, (r - 0.1) * cos(PI / 8)))
		_bo(0, 0.68, 0, 1.36, 0.05, 0.05, blanc)
		for k: int in 5:
			_bo(-0.5 + k * 0.25, 0.3, 0, 0.03, 0.4, 0.03, FER)
		_b.repere = Transform3D.IDENTITY
	_b.tour(_uni, Vector3(0, 1.8, 0), [Vector2(r + 0.1, 0), Vector2(r + 0.16, 0.08), Vector2(0.9, 0.62), Vector2(0.35, 1.0), Vector2(0.3, 1.2), Vector2(0, 1.6)], 8, Color("3f6f7c"))
	_b.boule(_lueur, 0, 1.6, 0, 0.14, CHAUD)
	_halo(0, 0, 3.0, CHAUD)
	_rond(r)


func _colonne_affiches() -> void:
	_cy(0, 0, 0, 0.34, 0.32, 0.14, FER, 12)
	_cy(0, 0.14, 0, 0.28, 0.28, 1.1, Color("53654f"), 12)
	_b.tour(_uni, Vector3(0, 1.24, 0), [Vector2(0.38, 0), Vector2(0.38, 0.07), Vector2(0.2, 0.24), Vector2(0.06, 0.3), Vector2(0, 0.5)], 12, Color("2f4a3a"))
	for i: int in 5:
		_b.repere = Transform3D(Basis(Vector3.UP, TAU * i / 5), Vector3.ZERO)
		var c: Color = [Color("b8453a"), Color("e0b24e"), Color("3c5f95"), PAPIER, Color("7a9a5a")][(i + graine) % 5]
		_b.panneau(_uni, 0, 0.42, 0.285, 0.27, 0.6, c)
		_b.panneau(_uni, 0, 0.66, 0.29, 0.14, 0.22, c.darkened(0.55))
		_b.panneau(_uni, 0, 0.5, 0.29, 0.2, 0.05, PAPIER)
	_b.repere = Transform3D.IDENTITY
	_emprise = Vector2(0.55, 0.55)


func _kiosque_journaux() -> void:
	var vert := Color("2f5546")
	_bo(0, 0, -0.1, 1.3, 1.35, 0.8, vert)
	_bo(0, 0, 0.35, 1.3, 0.5, 0.25, vert.lightened(0.08))
	_bo(0, 0.5, 0.36, 1.36, 0.04, 0.34, BOIS_CLAIR)
	_b.panneau(_lueur, 0, 0.56, 0.31, 1.1, 0.6, Color("e8c27a"))
	_b.tronc(_uni, 1.35, 1.75, 1.6, 1.3, 0.5, 0.3, vert.darkened(0.2))
	for i: int in 5:
		_bo(-0.5 + i * 0.25, 0.54, 0.36, 0.2, 0.05 + 0.02 * (i % 3), 0.26, PAPIER if i % 2 else Color("d8cfb4"))
	_texte("THE HAVEN LANTERN", Vector3(0, 1.26, 0.32), 0.0034, Color("f2cf6b"))
	_halo(0, 0.7, 1.2, CHAUD)
	_emprise = Vector2(1.35, 1.1)


func _roue(x: float, z: float, r: float, c: Color) -> void:
	_b.repere = Transform3D(Basis(Vector3.FORWARD, PI / 2), Vector3(x, r, z))
	_cy(0, -0.03, 0, r, r, 0.06, c, 12)
	_cy(0, -0.04, 0, r * 0.25, r * 0.25, 0.08, LAITON, 6)
	_b.repere = Transform3D.IDENTITY


func _caleche() -> void:
	_bo(0, 0.32, -0.35, 0.62, 0.42, 0.9, couleur)
	_bo(0, 0.74, -0.45, 0.66, 0.46, 0.7, Color("252531"))
	_b.panneau(_lueur, 0, 0.8, -0.095, 0.4, 0.26, Color("caa25e"))
	_bo(0, 0.5, 0.2, 0.56, 0.08, 0.3, BOIS)
	for s: int in [-1, 1]:
		_roue(s * 0.36, -0.6, 0.3, BOIS)
		_roue(s * 0.36, 0.1, 0.22, BOIS)
		_bo(s * 0.2, 0.36, 0.75, 0.03, 0.03, 1.1, BOIS)
		_b.boite(_lueur, s * 0.36, 0.66, 0.06, 0.07, 0.12, 0.07, CHAUD)
	_emprise = Vector2(0.8, 2.5)
	var z := 0.95
	# cheval en sprite ; à défaut de la planche, un cheval en boîtes
	var nom := "cheval_bai" if graine % 2 else "cheval_gris"
	if VilleAnimal.existe(nom):
		var cheval := VilleAnimal.new()
		cheval.sprite = nom
		cheval.echelle = 1.3
		cheval.longueur = 0.8
		cheval.position.z = z + 0.08
		add_child(cheval, false, Node.INTERNAL_MODE_BACK)
		return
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


func _charrette() -> void:
	_bo(0, 0.28, 0, 0.7, 0.05, 1.1, BOIS_CLAIR)
	for s: int in [-1, 1]:
		_bo(s * 0.34, 0.3, 0, 0.04, 0.2, 1.1, BOIS)
		_roue(s * 0.4, 0, 0.28, BOIS)
		_bo(s * 0.26, 0.28, 0.85, 0.04, 0.04, 0.7, BOIS)
	for i: int in 5:
		_b.boule(_uni, -0.18 + (i % 2) * 0.34, 0.42, -0.38 + i * 0.19, 0.16, Color("2c2c36") if contenu == "charbon" else Color("b59a62"), 6)
	_emprise = Vector2(0.85, 1.3)


func _arret_tram() -> void:
	var bleu := Color("3c5a6a")
	for s: int in [-1, 1]:
		_cy(s * 0.95, 0, -0.2, 0.045, 0.04, 1.5, FER, 6)
		_cy(s * 0.95, 0, 0.4, 0.045, 0.04, 1.5, FER, 6)
		_bo(s * 0.6, 0, -0.08, 0.05, 0.25, 0.22, FER)
	_bo(0, 0, -0.26, 1.9, 0.9, 0.04, bleu)
	_b.tronc(_uni, 1.5, 1.72, 2.3, 1.1, 1.8, 0.2, bleu)
	_bo(0, 0.24, -0.08, 1.5, 0.04, 0.26, BOIS_CLAIR)
	_bo(0, 1.26, 0.4, 1.3, 0.22, 0.05, Color("24364a"))
	_texte(contenu if contenu != "" else "TRAMWAY", Vector3(0, 1.37, 0.435), 0.0045, Color("f2e6c4"))
	_b.boule(_lueur, 0, 1.4, 0.1, 0.08, CHAUD)
	_halo(0, 0.3, 1.5, CHAUD)
	_emprise = Vector2(1.95, 0.4)


func _boite_lettres() -> void:
	var rouge := Color("a8342f")
	_cy(0, 0, 0, 0.17, 0.17, 0.08, FER)
	_cy(0, 0.08, 0, 0.14, 0.14, 0.56, rouge, 10)
	_b.tour(_uni, Vector3(0, 0.64, 0), [Vector2(0.18, 0), Vector2(0.18, 0.05), Vector2(0, 0.14)], 10, rouge.darkened(0.15))
	_bo(0, 0.5, 0.13, 0.14, 0.03, 0.03, Color("20202a"))
	_emprise = Vector2(0.3, 0.3)


func _panneau() -> void:
	_bo(0, 0, 0, 0.07, 1.0, 0.07, BOIS)
	_bo(0, 0.62, 0.05, longueur, 0.4, 0.05, BOIS_CLAIR)
	_texte(contenu, Vector3(0, 0.82, 0.08), 0.0034, Color("2a2028"), (longueur - 0.08) / 0.0034)
	_emprise = Vector2(0.16, 0.14)


func _grille() -> void:
	_bo(0, 0, 0, longueur, 0.14, 0.14, PIERRE.darkened(0.1))
	_bo(0, 0.24, 0, longueur, 0.03, 0.03, FER)
	_bo(0, 0.62, 0, longueur, 0.03, 0.03, FER)
	var n := maxi(1, int(longueur / 0.16))
	for i: int in n + 1:
		_bo(-longueur / 2 + longueur * i / n, 0.14, 0, 0.022, 0.6, 0.022, FER)
	for s: int in [-1, 1]:
		_bo(s * longueur / 2, 0, 0, 0.16, 0.82, 0.18, PIERRE)
	_emprise = Vector2(longueur, 0.16)


func _portail() -> void:
	for s: int in [-1, 1]:
		_b.boite(VilleMatieres.texture("wall_stone"), s * longueur / 2, 0, 0, 0.42, 1.5, 0.42)
		_bo(s * longueur / 2, 1.5, 0, 0.54, 0.1, 0.54, PIERRE)
		_b.boule(_lueur, s * longueur / 2, 1.74, 0, 0.13, CHAUD)
		if not Engine.is_editor_hint():
			VilleBatisseur.obstacle(self, Vector3(s * longueur / 2, 0.7, 0), Vector3(0.42, 1.4, 0.42))
	var n := 12
	for i: int in n:
		var a0 := PI * i / n
		var a1 := PI * (i + 1) / n
		var r := longueur / 2 - 0.1
		var p0 := Vector3(-cos(a0) * r, 1.45 + sin(a0) * 0.55, 0)
		var p1 := Vector3(-cos(a1) * r, 1.45 + sin(a1) * 0.55, 0)
		var e := Vector3.UP * 0.07
		_b.quad(_uni, p0, p1, p1 + e, p0 + e, FER)
		_b.quad(_uni, p1, p0, p0 + e, p1 + e, FER)
	if contenu != "":
		_texte(contenu, Vector3(0, 1.72, 0.04), 0.0052, Color("f2cf6b")).outline_size = 8


func _table_parasol() -> void:
	_cy(0, 0, 0, 0.16, 0.14, 0.04, FER)
	_cy(0, 0, 0, 0.025, 0.02, 1.25, FER, 5)
	_cy(0, 0.34, 0, 0.3, 0.3, 0.03, PAPIER, 10)
	for i: int in 8:
		var a0 := TAU * i / 8
		var a1 := TAU * (i + 1) / 8
		_b.face(_uni, [Vector3(sin(a0) * 0.68, 1.05, cos(a0) * 0.68), Vector3(sin(a1) * 0.68, 1.05, cos(a1) * 0.68), Vector3(0, 1.36, 0)],
			[Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], couleur if i % 2 == 0 else PAPIER)
	_cy(0.1, 0.37, 0.06, 0.035, 0.045, 0.06, Color.WHITE, 6)
	_cy(-0.12, 0.37, -0.04, 0.035, 0.045, 0.06, Color.WHITE, 6)
	for s: int in [-1, 1]:
		_chaise_en(s * 0.48, 0.05, -s * PI / 2, FER)
	_emprise = Vector2(0.6, 0.6)


func _guirlande() -> void:
	for s: int in [-1, 1]:
		_cy(s * longueur / 2, 0, 0, 0.05, 0.04, 2.2, BOIS, 6)
	var n := int(longueur / 0.35)
	var teintes: Array[Color] = [Color("ffd27a"), Color("ff9a6a"), Color("9fdcff"), Color("ffe9b0")]
	for i: int in n:
		var a := Vector3(-longueur / 2 + longueur * i / n, 2.15 - sin(PI * i / n) * 0.4, 0)
		var b := Vector3(-longueur / 2 + longueur * (i + 1) / n, 2.15 - sin(PI * (i + 1) / n) * 0.4, 0)
		_b.quad(_uni, a, b, b + Vector3.UP * 0.02, a + Vector3.UP * 0.02, FER)
		if i > 0:
			_b.boule(_lueur, a.x, a.y - 0.09, 0, 0.075, teintes[i % 4], 6)


func _drapeau() -> void:
	_cy(0, 0, 0, 0.12, 0.1, 0.12, PIERRE)
	_cy(0, 0.12, 0, 0.04, 0.025, 2.9, Color("d9d2c4"), 6)
	_b.boule(_uni, 0, 3.05, 0, 0.06, LAITON, 6)
	for i: int in 5:
		var x0 := 0.04 + i * 0.2
		var z0 := sin(i * 1.2) * 0.07
		var z1 := sin((i + 1) * 1.2) * 0.07
		for s: int in 2:
			var y := 2.2 + 0.35 * s
			var c := couleur if s == 0 else PAPIER
			_b.quad(_uni, Vector3(x0, y, z0), Vector3(x0 + 0.2, y, z1), Vector3(x0 + 0.2, y + 0.35, z1), Vector3(x0, y + 0.35, z0), c)
			_b.quad(_uni, Vector3(x0 + 0.2, y, z1), Vector3(x0, y, z0), Vector3(x0, y + 0.35, z0), Vector3(x0 + 0.2, y + 0.35, z1), c)
	_emprise = Vector2(0.2, 0.2)


func _barriere() -> void:
	for s: int in [-1, 1]:
		_bo(s * (longueur / 2 - 0.1), 0, 0, 0.08, 0.6, 0.08, BOIS)
		_bo(s * (longueur / 2 - 0.1), 0, 0, 0.08, 0.06, 0.4, BOIS)
	var n := maxi(1, int(longueur / 0.25))
	for i: int in n:
		_bo(-longueur / 2 + longueur * (i + 0.5) / n, 0.36, 0, longueur / n, 0.17, 0.05, Color("b8382f") if i % 2 else PAPIER)
	_emprise = Vector2(longueur, 0.2)


func _puits() -> void:
	_b.tour(VilleMatieres.texture("wall_stone"), Vector3.ZERO, [Vector2(0.5, 0), Vector2(0.5, 0.45), Vector2(0.36, 0.45), Vector2(0.36, 0.1)], 10, Color.WHITE, 4.0)
	for s: int in [-1, 1]:
		_bo(s * 0.45, 0.4, 0, 0.07, 0.8, 0.07, BOIS)
	_b.tronc(VilleMatieres.texture("roof_clay_red_center"), 1.2, 1.55, 1.2, 0.8, 1.0, 0.02)
	_bo(0, 1.0, 0, 0.9, 0.06, 0.06, BOIS)
	_emprise = Vector2(0.95, 0.95)


func _roseaux() -> void:
	for i: int in 12:
		var x := _alea.randf_range(-0.4, 0.4)
		var z := _alea.randf_range(-0.2, 0.2)
		var h := _alea.randf_range(0.3, 0.6)
		_bo(x, 0, z, 0.03, h, 0.03, VERT.lightened(_alea.randf() * 0.2))
		if i % 3 == 0:
			_bo(x, h, z, 0.05, 0.12, 0.05, BOIS)


func _rocher() -> void:
	for i: int in 3:
		_b.boule(_uni, (i - 1) * 0.22 * longueur, 0.06, _alea.randf_range(-0.1, 0.1), _alea.randf_range(0.14, 0.26) * longueur, Color("8d8f96").darkened(_alea.randf() * 0.2), 6)


## Mur de soutènement de la place, avec sa balustrade.
func _rempart() -> void:
	_b.boite(VilleMatieres.texture("wall_stone"), 0, 0, 0, longueur, 2.0, 0.4, Color(0.95, 0.92, 0.88))
	_bo(0, 1.96, 0, longueur + 0.06, 0.1, 0.54, PIERRE)
	_bo(0, 2.42, 0, longueur + 0.06, 0.08, 0.3, PIERRE.lightened(0.1))
	var n := maxi(1, int(longueur / 0.32))
	for i: int in n + 1:
		_bo(-longueur / 2 + longueur * i / n, 2.06, 0, 0.2 if i % 8 == 0 else 0.09, 0.36, 0.2 if i % 8 == 0 else 0.1, PIERRE)
	if not Engine.is_editor_hint():
		VilleBatisseur.obstacle(self, Vector3(0, 1.8, 0), Vector3(longueur, 3.6, 0.42))


# --- intérieur ---

func _comptoir() -> void:
	_b.boite(VilleMatieres.texture("floor_wood_planks"), 0, 0, 0, longueur, 0.48, 0.42)
	_bo(0, 0.48, 0, longueur + 0.1, 0.05, 0.54, BOIS_CLAIR)
	_bo(0, 0.1, 0.24, longueur, 0.03, 0.03, LAITON)
	match contenu:
		"pub":
			for i: int in 3:
				_cy(-0.2 + i * 0.16, 0.53, -0.05, 0.03, 0.025, 0.22, LAITON, 6)
				_bo(-0.2 + i * 0.16, 0.75, 0, 0.04, 0.1, 0.04, [couleur, PAPIER, Color("24427a")][i])
			for i: int in int(longueur / 0.6):
				_chope(-longueur / 2 + 0.3 + i * 0.6, 0.53, 0.12)
		"caisse":
			_bo(longueur / 2 - 0.35, 0.53, 0, 0.3, 0.2, 0.26, LAITON)
			_bo(longueur / 2 - 0.35, 0.73, -0.06, 0.24, 0.12, 0.08, LAITON.darkened(0.2))
			_bo(-0.2, 0.53, 0, 0.3, 0.04, 0.24, PAPIER)
		"the":
			for i: int in int(longueur / 0.45):
				var x := -longueur / 2 + 0.25 + i * 0.45
				_cy(x, 0.53, 0, 0.04, 0.12, 0.1, PIERRE.lightened(0.2), 8)
				_b.boule(_uni, x, 0.69, 0, 0.09, [Color("d98aa8"), Color("c98d4b"), Color("7a4a35"), Color("f0e3b8")][i % 4], 6)
	_emprise = Vector2(longueur, 0.5)


func _chope(x: float, y: float, z: float) -> void:
	_cy(x, y, z, 0.04, 0.04, 0.1, Color("b5762e"), 6)
	_cy(x, y + 0.1, z, 0.045, 0.04, 0.03, PAPIER, 6)


func _table() -> void:
	var ronde := contenu == "ronde"
	if ronde:
		_cy(0, 0, 0, 0.14, 0.05, 0.1, BOIS)
		_cy(0, 0.05, 0, 0.05, 0.05, 0.36, BOIS, 6)
		_cy(0, 0.4, 0, 0.42, 0.42, 0.04, couleur if couleur != Color("a33b3b") else BOIS_CLAIR, 12)
		_emprise = Vector2(0.65, 0.65)
	else:
		_b.boite(VilleMatieres.texture("floor_wood_planks"), 0, 0.38, 0, longueur, 0.05, 0.62)
		for s: int in [-1, 1]:
			for t: int in [-1, 1]:
				_bo(s * (longueur / 2 - 0.07), 0, t * 0.24, 0.07, 0.38, 0.07, BOIS)
		_emprise = Vector2(longueur, 0.6)
	for i: int in maxi(2, int(longueur * 1.6)):
		var x := _alea.randf_range(-0.3, 0.3) * (1.0 if ronde else longueur)
		var z := _alea.randf_range(-0.18, 0.18)
		match i % 3:
			0: _chope(x, 0.44, z)
			1: _cy(x, 0.44, z, 0.1, 0.12, 0.025, PAPIER, 8)
			2: _b.cylindre(_lueur, x, 0.44, z, 0.025, 0.015, 0.1, CHAUD, 5)


func _chaise_en(x: float, z: float, angle: float, c: Color) -> void:
	_b.repere = Transform3D(Basis(Vector3.UP, angle), Vector3(x, 0, z))
	_bo(0, 0.22, 0, 0.28, 0.04, 0.28, c.lightened(0.15))
	for s: int in [-1, 1]:
		_bo(s * 0.12, 0, 0.12, 0.035, 0.22, 0.035, c)
		_bo(s * 0.12, 0, -0.12, 0.035, 0.56, 0.035, c)
	_bo(0, 0.42, -0.12, 0.24, 0.12, 0.03, c)
	_b.repere = Transform3D.IDENTITY


func _chaise() -> void:
	_chaise_en(0, 0, 0, BOIS)


func _tabouret() -> void:
	_cy(0, 0, 0, 0.12, 0.04, 0.05, FER)
	_cy(0, 0, 0, 0.03, 0.03, 0.32, FER, 5)
	_cy(0, 0.32, 0, 0.13, 0.13, 0.05, couleur, 9)


func _etagere() -> void:
	var l := longueur
	_bo(0, 0, -0.1, l, 1.35, 0.04, BOIS.darkened(0.25))
	for s: int in [-1, 1]:
		_bo(s * (l / 2 - 0.02), 0, 0, 0.05, 1.4, 0.24, BOIS)
	for r: int in 5:
		_bo(0, r * 0.33, 0, l, 0.04, 0.24, BOIS_CLAIR)
		var x := -l / 2 + 0.08
		while r < 4 and x < l / 2 - 0.08:
			x += _article(x, r * 0.33 + 0.04)
	_emprise = Vector2(l, 0.28)


## Pose un objet sur une étagère et rend la place qu'il prend.
func _article(x: float, y: float) -> float:
	match contenu:
		"livres":
			var e := _alea.randf_range(0.035, 0.07)
			_bo(x, y, 0.02, e - 0.006, _alea.randf_range(0.16, 0.26), 0.15, Color.from_hsv(_alea.randf(), 0.45, _alea.randf_range(0.35, 0.7)))
			return e
		"bouteilles":
			var c: Color = [Color("4e7a4a"), Color("8a4a2e"), Color("b8863c"), Color("4a6f8a"), Color("d8d2c0")][_alea.randi() % 5]
			_cy(x, y, 0.02, 0.035, 0.035, 0.14, c, 6)
			_cy(x, y + 0.14, 0.02, 0.014, 0.014, 0.06, c.lightened(0.15), 5)
			return 0.1
		"fioles":
			_b.boule(_uni if _alea.randf() < 0.75 else _lueur, x, y + 0.05, 0.02, 0.045, Color.from_hsv(_alea.randf(), 0.5, 0.85), 6)
			_bo(x, y + 0.09, 0.02, 0.02, 0.06, 0.02, BOIS_CLAIR)
			return 0.13
		"tissus":
			_cy(x + 0.03, y, 0.02, 0.05, 0.05, 0.22, Color.from_hsv(_alea.randf(), 0.4, 0.75), 7)
			return 0.13
		"armes":
			_bo(x, y, 0.02, 0.03, 0.24, 0.02, ACIER)
			_bo(x, y + 0.06, 0.02, 0.09, 0.02, 0.03, LAITON)
			return 0.16
		"colis":
			var e := _alea.randf_range(0.14, 0.24)
			_bo(x + e / 2 - 0.02, y, 0.02, e - 0.03, _alea.randf_range(0.1, 0.22), 0.17, Color("b08d62").darkened(_alea.randf() * 0.25))
			return e
	if _alea.randf() < 0.5:
		_cy(x, y, 0.02, 0.05, 0.05, 0.12, Color.from_hsv(_alea.randf(), 0.35, 0.8), 7)
		_cy(x, y + 0.12, 0.02, 0.052, 0.052, 0.025, BOIS, 7)
	else:
		_bo(x, y, 0.02, 0.1, 0.15, 0.12, Color.from_hsv(_alea.randf(), 0.4, 0.7))
	return 0.14


func _armoire() -> void:
	_bo(0, 0, 0, 0.9, 1.35, 0.4, BOIS)
	_bo(0, 1.35, 0, 1.0, 0.07, 0.48, BOIS_CLAIR)
	for s: int in [-1, 1]:
		_bo(s * 0.21, 0.12, 0.2, 0.36, 1.1, 0.02, BOIS_CLAIR.darkened(0.15))
		_b.boule(_uni, s * 0.05, 0.65, 0.23, 0.025, LAITON, 5)
	_emprise = Vector2(0.9, 0.42)


func _lit() -> void:
	_bo(0, 0.1, 0, 0.7, 0.14, 1.3, BOIS)
	_bo(0, 0.24, 0.05, 0.64, 0.1, 1.15, PAPIER)
	_bo(0, 0.28, 0.22, 0.68, 0.09, 0.84, couleur)
	_bo(0, 0.34, -0.42, 0.5, 0.08, 0.24, Color.WHITE)
	_bo(0, 0, -0.64, 0.76, 0.75, 0.06, BOIS)
	_bo(0, 0, 0.64, 0.76, 0.4, 0.06, BOIS)
	_emprise = Vector2(0.72, 1.3)


func _feu(y: float, z: float, force: float) -> void:
	var f := CPUParticles3D.new()
	f.amount = 16
	f.lifetime = 0.7
	f.preprocess = 1.0
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	f.emission_box_extents = Vector3(0.16, 0.01, 0.04) * force
	f.direction = Vector3.UP
	f.spread = 8.0
	f.gravity = Vector3.ZERO
	f.initial_velocity_min = 0.3 * force
	f.initial_velocity_max = 0.6 * force
	f.color_ramp = _degrade(Color("ffe38a"), Color(0.85, 0.25, 0.1, 0.0))
	f.mesh = grain(0.11 * force, true)
	f.position = Vector3(0, y, z)
	_interne(f)
	_lumiere(Color("ff9a4a"), 1.1 * force, 3.2, Vector3(0, y + 0.4, z + 0.5))


func _cheminee() -> void:
	var m := VilleMatieres.texture("wall_stone")
	for s: int in [-1, 1]:
		_b.boite(m, s * 0.5, 0, 0, 0.3, 0.8, 0.45)
	_b.boite(m, 0, 0.8, 0, 1.3, 0.3, 0.45)
	_bo(0, 1.1, 0.04, 1.5, 0.08, 0.56, BOIS_CLAIR)
	_b.boite(m, 0, 1.18, -0.05, 0.9, 1.0, 0.34)
	_bo(0, 0, -0.2, 0.75, 0.8, 0.04, Color("1c1618"))
	for i: int in 3:
		_bo(0, 0.04 + 0.05 * (i % 2), -0.05 + i * 0.06, 0.5, 0.07, 0.07, BOIS.darkened(0.3))
	_cy(-0.45, 1.18, 0.1, 0.04, 0.05, 0.14, LAITON, 6)
	_bo(0.4, 1.18, 0.1, 0.16, 0.2, 0.08, BOIS)
	_feu(0.14, 0.02, 1.0)
	_emprise = Vector2(1.35, 0.5)


func _poele() -> void:
	_bo(0, 0.1, 0, 0.5, 0.6, 0.42, FER)
	_bo(0, 0.7, 0, 0.56, 0.05, 0.48, FER.lightened(0.15))
	_b.panneau(_lueur, 0, 0.26, 0.215, 0.26, 0.2, Color("ff8a3c"))
	_cy(0, 0.7, -0.1, 0.07, 0.07, 1.4, FER, 7)
	for s: int in [-1, 1]:
		_bo(s * 0.2, 0, 0, 0.05, 0.1, 0.36, FER)
	_emprise = Vector2(0.52, 0.44)


func _piano() -> void:
	var noir := Color("3a241f")
	_bo(0, 0, -0.08, 1.15, 0.95, 0.3, noir)
	_bo(0, 0.42, 0.14, 1.15, 0.08, 0.26, noir.lightened(0.08))
	_bo(0, 0.5, 0.16, 1.02, 0.02, 0.18, PAPIER)
	for i: int in 12:
		if i % 4 != 3:
			_bo(-0.46 + i * 0.083, 0.515, 0.12, 0.03, 0.02, 0.1, Color("1c1618"))
	for s: int in [-1, 1]:
		_bo(s * 0.52, 0, 0.2, 0.06, 0.42, 0.06, noir)
		_b.cylindre(_lueur, s * 0.42, 0.95, -0.05, 0.025, 0.02, 0.12, CHAUD, 5)
	_bo(0, 0.58, 0.08, 0.36, 0.22, 0.02, PAPIER)
	_emprise = Vector2(1.15, 0.5)


## « contenu » donne la profondeur (par défaut, 0,6 fois la longueur).
func _tapis() -> void:
	var m := VilleMatieres.uni_sol()
	var p := longueur * 0.6 if contenu == "" else contenu.to_float()
	_b.dalle(m, 0, 0.012, 0, longueur, p, couleur.darkened(0.3))
	_b.dalle(m, 0, 0.016, 0, longueur - 0.14, p - 0.14, LAITON)
	_b.dalle(m, 0, 0.02, 0, longueur - 0.2, p - 0.2, couleur)
	if longueur > 1.2 and p > 1.0:
		for i: int in 3:
			var t := 1.0 - i * 0.3
			_b.dalle(m, 0, 0.024 + i * 0.004, 0, (longueur - 0.8) * t, (p - 0.7) * t, [couleur.lightened(0.2), couleur.darkened(0.2), LAITON][i])


func _bureau() -> void:
	_bo(0, 0.4, 0, 1.2, 0.05, 0.6, BOIS_CLAIR)
	for s: int in [-1, 1]:
		_bo(s * 0.42, 0, 0, 0.32, 0.4, 0.54, BOIS)
	_bo(-0.1, 0.45, 0.05, 0.3, 0.02, 0.22, PAPIER)
	_bo(0.3, 0.45, -0.05, 0.2, 0.08, 0.26, Color("7a3b35"))
	_cy(-0.42, 0.45, -0.1, 0.05, 0.02, 0.18, LAITON, 6)
	_b.boule(_lueur, -0.42, 0.68, -0.1, 0.07, CHAUD, 6)
	_emprise = Vector2(1.2, 0.6)


func _lustre() -> void:
	_cy(0, 1.75, 0, 0.015, 0.015, 0.7, FER, 4)
	_cy(0, 1.72, 0, 0.36, 0.36, 0.04, BOIS, 10)
	for i: int in 6:
		var a := TAU * i / 6
		_b.cylindre(_lueur, sin(a) * 0.32, 1.76, cos(a) * 0.32, 0.03, 0.02, 0.12, CHAUD, 5)
	_lumiere(Color("ffcf8f"), 0.9, 4.6, Vector3(0, 1.6, 0))


func _lampe() -> void:
	_cy(0, 0, 0, 0.12, 0.1, 0.05, LAITON)
	_cy(0, 0.05, 0, 0.02, 0.02, 0.8, LAITON, 5)
	_b.tour(_lueur, Vector3(0, 0.85, 0), [Vector2(0.18, 0), Vector2(0.1, 0.2), Vector2(0, 0.2)], 8, Color("f7d9a0"))
	_lumiere(Color("ffcf8f"), 0.6, 2.8, Vector3.UP)
	_emprise = Vector2(0.2, 0.2)


func _mannequin() -> void:
	_cy(0, 0, 0, 0.16, 0.12, 0.04, BOIS)
	_cy(0, 0.04, 0, 0.025, 0.025, 0.4, BOIS, 5)
	_b.tour(_uni, Vector3(0, 0.4, 0), [Vector2(0.2, 0), Vector2(0.13, 0.2), Vector2(0.18, 0.42), Vector2(0.06, 0.5), Vector2(0.05, 0.56), Vector2(0, 0.58)], 8, couleur)
	_b.tour(_uni, Vector3(0, 0.12, 0), [Vector2(0.24, 0), Vector2(0.13, 0.45)], 8, couleur.darkened(0.18))
	_bo(0, 0.6, 0.15, 0.05, 0.22, 0.05, PAPIER)
	_emprise = Vector2(0.36, 0.36)


func _enclume() -> void:
	_cy(0, 0, 0, 0.2, 0.18, 0.24, BOIS)
	_bo(0, 0.24, 0, 0.16, 0.1, 0.14, FER)
	_bo(0, 0.34, 0, 0.44, 0.1, 0.18, FER.lightened(0.12))
	_b.boite(_lueur, 0.05, 0.44, 0, 0.34, 0.025, 0.05, Color("ff9a4a"))
	_emprise = Vector2(0.42, 0.36)


func _forge() -> void:
	var m := VilleMatieres.texture("wall_brick_small_stone")
	_b.boite(m, 0, 0, 0, 1.5, 0.5, 0.8)
	_b.boite(m, 0, 0.5, -0.3, 1.5, 1.6, 0.2)
	_b.tronc(m, 1.3, 2.1, 1.5, 0.75, 0.6, 0.4)
	_b.boite(_lueur, 0, 0.5, 0.05, 0.9, 0.06, 0.45, Color("ff7a2c"))
	_bo(0.95, 0.2, 0, 0.34, 0.4, 0.5, Color("7a3b2c"))
	_feu(0.58, 0.05, 1.5)
	_emprise = Vector2(1.6, 0.85)


func _ratelier() -> void:
	_bo(0, 0.2, 0, longueur, 0.06, 0.16, BOIS)
	_bo(0, 0.85, -0.04, longueur, 0.06, 0.08, BOIS)
	for i: int in int(longueur / 0.2):
		var x := -longueur / 2 + 0.12 + i * 0.2
		match i % 3:
			0:
				_bo(x, 0.1, 0.03, 0.03, 1.25, 0.03, BOIS_CLAIR)
				_b.tour(_uni, Vector3(x, 1.35, 0.03), [Vector2(0.02, 0), Vector2(0.05, 0.07), Vector2(0, 0.24)], 4, ACIER)
			1:
				_bo(x, 0.24, 0.03, 0.05, 0.7, 0.02, ACIER)
				_bo(x, 0.9, 0.03, 0.16, 0.03, 0.04, LAITON)
				_bo(x, 0.93, 0.03, 0.03, 0.14, 0.03, BOIS)
			2:
				_bo(x, 0.2, 0.03, 0.03, 0.95, 0.03, BOIS)
				_bo(x + 0.06, 0.98, 0.03, 0.14, 0.2, 0.03, ACIER.darkened(0.15))
	_emprise = Vector2(longueur, 0.22)


func _autel() -> void:
	for i: int in 3:
		_b.boite(VilleMatieres.sol("floor_stone_sand_random"), 0, 0, 0, 3.4 - i * 0.4, 0.07 * (i + 1), 1.7 - i * 0.3)
	_bo(0, 0.2, 0, 1.6, 0.5, 0.5, PIERRE)
	_bo(0, 0.7, 0, 1.75, 0.05, 0.6, PAPIER)
	_bo(0, 0.28, 0.26, 0.5, 0.4, 0.02, LAITON)
	_cy(0, 0.75, 0, 0.16, 0.08, 0.2, LAITON)
	_b.tour(_lueur, Vector3(0, 0.95, 0), [Vector2(0.05, 0), Vector2(0.22, 0.35), Vector2(0.15, 0.75), Vector2(0, 1.15)], 6, LUMERITE)
	for s: int in [-1, 1]:
		_cy(s * 0.6, 0.75, 0, 0.05, 0.03, 0.2, LAITON, 6)
		_b.cylindre(_lueur, s * 0.6, 0.95, 0, 0.03, 0.02, 0.16, CHAUD, 5)
	_lumiere(LUMERITE, 1.6, 5.0, Vector3(0, 1.6, 0.6))
	_emprise = Vector2(3.4, 1.7)


func _banc_eglise() -> void:
	_bo(0, 0.2, 0, longueur, 0.05, 0.3, BOIS_CLAIR)
	_bo(0, 0.2, 0.16, longueur, 0.36, 0.04, BOIS)
	for s: int in [-1, 1]:
		_bo(s * longueur / 2, 0, 0, 0.06, 0.6, 0.38, BOIS)
	_emprise = Vector2(longueur, 0.36)


func _vitrail() -> void:
	var teintes: Array[Color] = [Color("3f6fc0"), Color("e0b24e"), Color("c0493f"), Color("8fd0ff"), Color("4f9a6a")]
	_bo(0, 0.5, 0, 0.78, 1.5, 0.04, FER)
	for r: int in 6:
		for c: int in 3:
			_b.panneau(_lueur, -0.23 + c * 0.23, 0.56 + r * 0.235, 0.025, 0.2, 0.2, teintes[(r * 2 + c * c + graine) % 5])


func _cadre() -> void:
	var l := longueur
	_bo(0, 0.95, 0, l, l * 0.75, 0.04, LAITON)
	_b.panneau(_uni, 0, 0.95 + l * 0.07, 0.025, l * 0.86, l * 0.6, couleur)
	_b.panneau(_uni, 0, 0.95 + l * 0.07, 0.028, l * 0.86, l * 0.2, couleur.darkened(0.4))
	_b.panneau(_uni, l * 0.18, 0.95 + l * 0.42, 0.03, l * 0.14, l * 0.14, PAPIER)


func _plante() -> void:
	_b.tour(_uni, Vector3.ZERO, [Vector2(0.13, 0), Vector2(0.18, 0.26), Vector2(0, 0.25)], 8, Color("a35c44"))
	for i: int in 9:
		var a := TAU * i / 9
		var d := Vector3(sin(a), 0, cos(a))
		var t := d.cross(Vector3.UP) * 0.05
		var pied := Vector3(0, 0.25, 0)
		var pointe := d * 0.3 + Vector3.UP * (0.6 + 0.14 * (i % 3))
		_b.face(_uni, [pied - t, pied + t, pointe], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], VERT.lightened(0.08 * (i % 3)))
		_b.face(_uni, [pied + t, pied - t, pointe], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], VERT.darkened(0.1))
	_emprise = Vector2(0.3, 0.3)


func _horloge() -> void:
	_bo(0, 0, 0, 0.42, 0.3, 0.3, BOIS)
	_bo(0, 0.3, 0, 0.32, 0.8, 0.24, BOIS.lightened(0.05))
	_bo(0, 1.1, 0, 0.44, 0.44, 0.3, BOIS)
	_b.panneau(_lueur, 0, 1.18, 0.155, 0.28, 0.28, Color("f3e8c8"))
	_bo(0, 1.31, 0.16, 0.02, 0.1, 0.01, FER)
	_bo(0.04, 1.31, 0.16, 0.09, 0.02, 0.01, FER)
	_b.panneau(_uni, 0, 0.42, 0.125, 0.16, 0.5, Color("2a1c18"))
	_b.boule(_uni, 0.02, 0.55, 0.14, 0.05, LAITON, 6)
	_emprise = Vector2(0.44, 0.3)


func _vitrine() -> void:
	_bo(0, 0, 0, longueur, 0.4, 0.5, BOIS)
	_bo(0, 0.4, 0, longueur - 0.06, 0.02, 0.44, couleur)
	for s: int in [-1, 1]:
		for t: int in [-1, 1]:
			_bo(s * (longueur / 2 - 0.02), 0.4, t * 0.23, 0.035, 0.42, 0.035, LAITON)
		_bo(0, 0.82, s * 0.23, longueur, 0.03, 0.035, LAITON)
	for i: int in int(longueur / 0.25):
		var x := -longueur / 2 + 0.16 + i * 0.25
		match contenu:
			"armes":
				_bo(x, 0.44, 0, 0.04, 0.02, 0.34, ACIER)
				_bo(x, 0.44, 0.1, 0.12, 0.03, 0.03, LAITON)
			"trophee":
				_cy(x, 0.42, 0, 0.04, 0.02, 0.1, LAITON, 6)
				_cy(x, 0.52, 0, 0.03, 0.08, 0.14, LAITON, 8)
			_:
				_b.boule(_lueur if i % 2 else _uni, x, 0.48, 0, 0.06, LUMERITE if i % 2 else LAITON, 5)
	_emprise = Vector2(longueur, 0.5)


func _trophee() -> void:
	_b.boite(VilleMatieres.texture("wall_stone"), 0, 0, 0, 0.8, 0.5, 0.8)
	_b.tour(_uni, Vector3(0, 0.5, 0), [Vector2(0.22, 0), Vector2(0.06, 0.14), Vector2(0.06, 0.28), Vector2(0.28, 0.55), Vector2(0.32, 0.85), Vector2(0.26, 0.84), Vector2(0, 0.5)], 10, LAITON)
	_b.boule(_lueur, 0, 1.42, 0, 0.13, LUMERITE, 6)
	_emprise = Vector2(0.8, 0.8)


func _paravent() -> void:
	for i: int in 3:
		_b.repere = Transform3D(Basis(Vector3.UP, 0.5 if i % 2 else -0.5), Vector3(-0.42 + i * 0.42, 0, 0))
		_bo(0, 0, 0, 0.46, 1.1, 0.04, couleur)
		_bo(0, 0.12, 0.022, 0.36, 0.86, 0.01, PAPIER)
	_b.repere = Transform3D.IDENTITY
	_emprise = Vector2(1.3, 0.25)


func _tableau_paris() -> void:
	_bo(0, 0.75, 0, longueur, 1.0, 0.06, BOIS)
	_b.panneau(_uni, 0, 0.8, 0.035, longueur - 0.1, 0.9, Color("22312c"))
	_texte(contenu.replace("|", "\n"), Vector3(0, 1.25, 0.05), 0.0036, PAPIER)


func _guichet() -> void:
	_bo(0, 0, 0, 1.2, 0.55, 0.4, couleur)
	_bo(0, 0.55, 0.04, 1.26, 0.05, 0.5, BOIS_CLAIR)
	for s: int in [-1, 1]:
		_bo(s * 0.56, 0.6, 0, 0.1, 0.8, 0.12, couleur)
	_bo(0, 1.35, 0, 1.3, 0.26, 0.16, couleur.darkened(0.2))
	for i: int in 7:
		_bo(-0.45 + i * 0.15, 0.72, 0, 0.025, 0.63, 0.025, LAITON)
	_texte(contenu, Vector3(0, 1.48, 0.09), 0.004, Color("f2cf6b"))
	_emprise = Vector2(1.2, 0.45)


func _coffre() -> void:
	_b.boite(VilleMatieres.texture("floor_wood_planks"), 0, 0, 0, 0.7, 0.3, 0.42)
	_bo(0, 0.3, 0, 0.74, 0.12, 0.46, BOIS)
	for s: int in [-1, 1]:
		_bo(s * 0.24, 0, 0, 0.06, 0.44, 0.48, FER)
	_bo(0, 0.24, 0.22, 0.1, 0.12, 0.04, LAITON)
	_emprise = Vector2(0.72, 0.45)


func _echelle() -> void:
	_b.repere = Transform3D(Basis(Vector3.RIGHT, -0.22), Vector3(0, 0, 0.25))
	for s: int in [-1, 1]:
		_bo(s * 0.16, 0, 0, 0.04, 1.6, 0.04, BOIS_CLAIR)
	for i: int in 6:
		_bo(0, 0.18 + i * 0.24, 0, 0.3, 0.03, 0.03, BOIS_CLAIR)
	_b.repere = Transform3D.IDENTITY


func _casiers() -> void:
	_bo(0, 0, -0.05, longueur, 1.5, 0.2, BOIS)
	var n := maxi(1, int(longueur / 0.24))
	for i: int in n:
		for j: int in 5:
			var x := -longueur / 2 + longueur * (i + 0.5) / n
			_b.panneau(_uni, x, 0.1 + j * 0.27, 0.055, longueur / n - 0.04, 0.22, Color("2e1e18"))
			if _alea.randf() < 0.7:
				_bo(x, 0.1 + j * 0.27, 0.06, longueur / n - 0.1, _alea.randf_range(0.04, 0.14), 0.03, PAPIER.darkened(_alea.randf() * 0.2))
	_emprise = Vector2(longueur, 0.25)


func _cible() -> void:
	_b.repere = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0.8, 0))
	for i: int in 4:
		_cy(0, i * 0.015, 0, 0.36 - i * 0.09, 0.36 - i * 0.09, 0.03, Color("b8382f") if i % 2 else PAPIER, 12)
	_b.repere = Transform3D.IDENTITY
	for s: int in [-1, 1]:
		_bo(s * 0.2, 0, -0.06, 0.05, 1.0, 0.05, BOIS)
	_emprise = Vector2(0.6, 0.2)


func _refaire() -> void:
	if is_node_ready() and Engine.is_editor_hint():
		construire()


func _set_type(v: String) -> void:
	type = v
	_refaire()


func _set_couleur(v: Color) -> void:
	couleur = v
	_refaire()


func _set_longueur(v: float) -> void:
	longueur = v
	_refaire()


func _set_contenu(v: String) -> void:
	contenu = v
	_refaire()
