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

const A := preload("res://scripts/essais/ville/ville_atelier.gd")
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
var _a: VilleAtelier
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
	_a = VilleAtelier.new(_b, _alea)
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
	var c: Color = A.C_FER
	_a.tour(A.PIERRE, Vector3.ZERO, [Vector2(0.15, 0), Vector2(0.15, 0.03), Vector2(0.12, 0.05), Vector2(0, 0.05)], PIERRE, 8)
	_a.tour(A.METAL, Vector3(0, 0.05, 0), [Vector2(0.1, 0), Vector2(0.1, 0.05), Vector2(0.07, 0.09), Vector2(0.075, 0.2), Vector2(0.05, 0.25), Vector2(0.038, 0.27), Vector2(0.03, 1.2)], c, 8)
	for y: float in [0.29, 0.72, 1.14]:
		_a.cercle(A.METAL, 0, y, 0, 0.034, 0.03, LAITON if y > 1.0 else c.lightened(0.12), 8)
	# traverse de l'allumeur et volutes
	_a.tube(A.METAL, Vector3(-0.16, 1.22, 0), Vector3(0.16, 1.22, 0), 0.011, 0.011, c, 5)
	for s: int in [-1, 1]:
		_a.boule(A.METAL, s * 0.165, 1.22, 0, 0.02, LAITON, 6)
		_a.anse(A.METAL, Vector3(s * 0.055, 1.3, 0), 0.05, PI if s < 0 else 0.0, PI * 1.5, 0.008, c, 5)
	# lanterne : verre, montants, couronne et chapeau
	_a.tour(A.METAL, Vector3(0, 1.35, 0), [Vector2(0.03, 0), Vector2(0.075, 0.035), Vector2(0.075, 0.05), Vector2(0, 0.05)], c, 6)
	_b.cylindre(_lueur, 0, 1.4, 0, 0.06, 0.1, 0.22, LUMERITE if bleu else Color("fff0c0"), 6)
	for i: int in 6:
		var t := TAU * i / 6
		var d := Vector3(sin(t), 0, cos(t))
		_a.barre(A.METAL, Vector3(0, 1.395, 0) + d * 0.066, Vector3(0, 1.63, 0) + d * 0.108, 0.011, c)
	_a.tour(A.METAL, Vector3(0, 1.62, 0), [Vector2(0.14, 0), Vector2(0.14, 0.018), Vector2(0.09, 0.06), Vector2(0.05, 0.1), Vector2(0.05, 0.13), Vector2(0.065, 0.14), Vector2(0.015, 0.18), Vector2(0, 0.2)], c, 6)
	_a.boule(A.METAL, 0, 1.83, 0, 0.022, LAITON, 6)
	_halo(0, 0, 1.5, LUMERITE if bleu else CHAUD)
	_emprise = Vector2(0.16, 0.16)


func _banc() -> void:
	for i: int in 4:
		_a.piece(A.BOIS, 0, 0.215, -0.1 + i * 0.07, 0.88, 0.025, 0.058, _a.varier(A.C_BOIS_CLAIR), 0.006)
	for i: int in 3:
		_a.pousser(Vector3(0, 0.29 + i * 0.078, -0.145 - i * 0.014), Vector3(-0.18, 0, 0))
		_a.piece(A.BOIS, 0, 0, 0, 0.88, 0.06, 0.022, _a.varier(A.C_BOIS_CLAIR), 0.006)
		_a.tirer()
	for s: int in [-1, 1]:
		var x := s * 0.37
		# piètement de fonte : deux jambes courbes, dossier et accoudoir
		_a.fil(A.METAL, [Vector3(x, 0.0, 0.14), Vector3(x, 0.07, 0.1), Vector3(x, 0.15, 0.09), Vector3(x, 0.21, 0.12)], 0.017, FER, 5)
		_a.fil(A.METAL, [Vector3(x, 0.0, -0.17), Vector3(x, 0.08, -0.12), Vector3(x, 0.21, -0.13), Vector3(x, 0.5, -0.19)], 0.017, FER, 5)
		_a.barre(A.METAL, Vector3(x, 0.2, -0.14), Vector3(x, 0.2, 0.13), 0.026, FER)
		_a.barre(A.METAL, Vector3(x, 0.08, -0.12), Vector3(x, 0.08, 0.1), 0.014, FER)
		_a.fil(A.METAL, [Vector3(x, 0.37, -0.16), Vector3(x, 0.38, 0.0), Vector3(x, 0.37, 0.11), Vector3(x, 0.32, 0.14), Vector3(x, 0.22, 0.12)], 0.015, FER, 5)
		_a.boule(A.METAL, x, 0.52, -0.195, 0.022, LAITON, 6)
		for z: float in [0.13, -0.17]:
			_a.piece(A.METAL, x, 0, z, 0.05, 0.015, 0.05, FER)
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
	_b.boite(m, 0, 0, 0, 1.6, 0.12, 1.6)
	_a.piece(A.PIERRE, 0, 0.1, 0, 1.56, 0.1, 1.56, PIERRE, 0.03)
	_b.boite(m, 0, 0.2, 0, 1.1, 0.5, 1.1)
	_a.piece(A.PIERRE, 0, 0.2, 0, 1.2, 0.07, 1.2, PIERRE, 0.025)
	_a.piece(A.PIERRE, 0, 0.7, 0, 1.22, 0.05, 1.22, PIERRE, 0.015)
	_a.piece(A.PIERRE, 0, 0.75, 0, 1.1, 0.06, 1.1, PIERRE.darkened(0.06), 0.02)
	_a.piece(A.PIERRE, 0, 0.8, 0, 0.8, 0.07, 0.8, PIERRE, 0.025)
	# fût en assises de pierre, filets creux entre elles
	var n := 7
	for i: int in n:
		var y0 := 0.87 + 3.33 * i / n
		var y1 := 0.87 + 3.33 * (i + 1) / n - 0.018
		var l0 := lerpf(0.66, 0.4, float(i) / n)
		var l1 := lerpf(0.66, 0.4, float(i + 1) / n)
		var c := _a.varier(PIERRE, 0.04)
		for k: int in 4:
			var r := Basis(Vector3.UP, k * PI / 2)
			_a.poly(A.PIERRE, [r * Vector3(-l0 / 2, y0, l0 / 2), r * Vector3(l0 / 2, y0, l0 / 2), r * Vector3(l1 / 2, y1, l1 / 2), r * Vector3(-l1 / 2, y1, l1 / 2)], c)
		_a.piece(A.PIERRE, 0, y1, 0, l1 - 0.03, 0.02, l1 - 0.03, PIERRE.darkened(0.35))
	_a.cercle(A.METAL, 0, 4.16, 0, 0.27, 0.05, LAITON, 4, 0.03)
	_b.tronc(_lueur, 4.2, 4.65, 0.4, 0.4, 0.01, 0.01, LUMERITE)
	for k: int in 4:
		# plaque gravée, pic et pelle croisés au-dessus
		_a.pousser(Vector3.ZERO, Vector3(0, k * PI / 2, 0))
		_a.piece(A.METAL, 0, 0.3, 0.555, 0.76, 0.38, 0.02, LAITON.darkened(0.25), 0.006)
		_a.piece(A.METAL, 0, 0.33, 0.565, 0.68, 0.32, 0.015, LAITON)
		for i: int in 4:
			_a.piece(A.METAL, 0, 0.38 + i * 0.06, 0.574, [0.34, 0.56, 0.5, 0.42][i], 0.018, 0.004, LAITON.darkened(0.5))
		for s: int in [-1, 1]:
			for y: float in [0.315, 0.655]:
				_a.piece(A.METAL, s * 0.36, y, 0.572, 0.02, 0.02, 0.012, LAITON.lightened(0.3))
			_a.pousser(Vector3(s * 0.16, 0.95, 0.345), Vector3(-0.04, 0, s * 0.62), 0.75)
			if s > 0:
				_a.pioche(LAITON.darkened(0.2), LAITON)
			else:
				_a.pelle(LAITON.darkened(0.2), LAITON)
			_a.tirer()
		_a.tirer()
	_halo(0, 0, 2.2, LUMERITE)
	_emprise = Vector2(1.6, 1.6)


func _etal() -> void:
	var l := maxf(longueur, 1.4)
	# comptoir : planches debout, plateau, tréteaux et jupe de toile
	var n := int(l / 0.13)
	for i: int in n:
		_a.piece(A.BOIS, -l / 2 + l * (i + 0.5) / n, 0.03, 0.385, l / n - 0.008, 0.38, 0.025, _a.varier(A.C_BOIS, 0.16))
	for s: int in [-1, 1]:
		_a.piece(A.PLANCHES, s * (l / 2 - 0.02), 0, 0.1, 0.03, 0.42, 0.56, A.C_BOIS.darkened(0.1))
	_a.piece(A.BOIS, 0, 0.1, 0.402, l, 0.04, 0.015, A.C_BOIS_SOMBRE)
	for i: int in 4:
		_a.piece(A.BOIS, 0, 0.41, -0.17 + i * 0.172, l + 0.08, 0.045, 0.165, _a.varier(A.C_BOIS_CLAIR), 0.008)
	_a.piece(A.PLANCHES, 0, 0.16, -0.05, l - 0.06, 0.03, 0.4, A.C_BOIS_SOMBRE)
	for s: int in [-1, 1]:
		var x := s * (l / 2 - 0.02)
		_a.barre(A.BOIS, Vector3(x, 0, -0.42), Vector3(x, 1.6, -0.42), 0.055, A.C_BOIS_SOMBRE, 0.0, 0.008)
		_a.barre(A.BOIS, Vector3(x, 0, 0.47), Vector3(x, 1.26, 0.47), 0.05, A.C_BOIS_SOMBRE, 0.0, 0.008)
		_a.barre(A.BOIS, Vector3(x, 1.2, 0.47), Vector3(x, 1.53, -0.44), 0.03, A.C_BOIS)
		_a.barre(A.BOIS, Vector3(x, 0.95, -0.42), Vector3(x, 1.3, -0.1), 0.03, A.C_BOIS)
	# auvent : toile rayée qui pend un peu, lambrequin à festons
	var large := l + 0.24
	var bandes := int(large / 0.17)
	var rayure := func(u: float) -> Color: return couleur if int(u * bandes) % 2 == 0 else PAPIER
	_a.toile(func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * large, lerpf(1.63, 1.28, v) - sin(v * PI) * 0.03 - sin(u * PI * 3.0) * sin(v * PI) * 0.015, lerpf(-0.5, 0.56, v)),
		bandes, 4, rayure)
	for i: int in bandes:
		var x0 := (float(i) / bandes - 0.5) * large
		var x1 := (float(i + 1) / bandes - 0.5) * large
		var xm := (x0 + x1) / 2
		_a.feuille(A.TOILE, [Vector3(x0, 1.28, 0.56), Vector3(x0, 1.2, 0.565), Vector3(xm, 1.155, 0.57), Vector3(x1, 1.2, 0.565), Vector3(x1, 1.28, 0.56)], (rayure.call((i + 0.5) / bandes) as Color).darkened(0.12))
	_a.tube(A.BOIS, Vector3(-large / 2, 1.272, 0.55), Vector3(large / 2, 1.272, 0.55), 0.014, 0.014, A.C_BOIS, 5)
	# une lanterne sous l'auvent
	_a.pousser(Vector3(l / 2 - 0.16, 1.05, 0.36), Vector3.ZERO, 0.8)
	_a.lampe(CHAUD)
	_a.tirer()
	var bacs := int(l / 0.36)
	for i: int in bacs:
		_marchandise(-l / 2 + l * (i + 0.5) / bacs, i)
	_emprise = Vector2(l, 0.95)


func _marchandise(x: float, i: int) -> void:
	var y := 0.455
	_a.pousser(Vector3(x, y, 0.09))
	match contenu:
		"tissus":
			if i % 2 == 0:
				for k: int in 4:
					# étoffes pliées, tranche visible
					var c := Color.from_hsv(_alea.randf(), _alea.randf_range(0.3, 0.55), 0.78)
					_a.piece(A.TOILE, _alea.randf_range(-0.01, 0.01), k * 0.055, 0, 0.29, 0.052, 0.38, c, 0.014)
					_a.piece(A.TOILE, 0, k * 0.055 + 0.022, 0.188, 0.27, 0.007, 0.008, c.darkened(0.4))
			else:
				for k: int in 3:
					# rouleaux avec leur pan déroulé
					var c := Color.from_hsv(_alea.randf(), _alea.randf_range(0.35, 0.6), 0.75)
					var cx := -0.1 + k * 0.1
					_a.tube(A.TOILE, Vector3(cx, 0.05, -0.2), Vector3(cx, 0.05, 0.2), 0.048, 0.048, c, 8)
					_a.tube(A.BOIS, Vector3(cx, 0.05, 0.19), Vector3(cx, 0.05, 0.225), 0.016, 0.016, BOIS_CLAIR, 6)
				var d := Color.from_hsv(_alea.randf(), 0.5, 0.8)
				_a.feuille(A.TOILE, [Vector3(-0.1, 0.1, 0.2), Vector3(0.1, 0.1, 0.2), Vector3(0.1, 0.0, 0.345), Vector3(-0.1, 0.0, 0.345)], d)
				_a.feuille(A.TOILE, [Vector3(-0.1, 0.0, 0.345), Vector3(0.1, 0.0, 0.345), Vector3(0.1, -0.2, 0.36), Vector3(-0.1, -0.17, 0.36)], d)
		"fleurs":
			_a.seau(Color("7d8796"), Color("5b4636"), 0.13)
			var teinte: float = [0.0, 0.13, 0.92, 0.62, 0.08][i % 5]
			_a.touffe(Vector3(0, 0.2, 0), 0.13, VERT, 8)
			for k: int in 8:
				var t := TAU * k / 8
				var r := 0.03 if k % 4 == 0 else 0.1
				_a.fleur(Vector3(cos(t) * r, 0.2, sin(t) * r), _alea.randf_range(0.11, 0.2), 0.05, Color.from_hsv(teinte, 0.55, 0.95))
		"poisson":
			_a.bac(A.PLANCHES, 0.0, 0.07, 0.3, 0.46, 0.32, 0.48, 0.015, Color("9fb0b8"))
			_a.tas(A.SABLE, Vector3(0, 0.045, 0), 0.15, 0.23, 0.04, Color("e4f1f6"), true, 10)
			for k: int in 3:
				var c := Color("8fa6bc") if (k + i) % 2 else Color("c08a72")
				_a.pousser(Vector3(-0.09 + k * 0.09, 0.1, _alea.randf_range(-0.03, 0.03)), Vector3(0, _alea.randf_range(-0.2, 0.2), 0))
				_a.pousser(Vector3.ZERO, Vector3(PI / 2, 0, 0))
				_a.tour(A.METAL, Vector3(0, -0.14, 0), [Vector2(0.006, 0.0), Vector2(0.02, 0.06), Vector2(0.036, 0.15), Vector2(0.028, 0.24), Vector2(0, 0.28)], c, 6)
				_a.tirer()
				_a.feuille(A.METAL, [Vector3(0, 0.0, -0.13), Vector3(-0.035, 0.005, -0.19), Vector3(0, 0.0, -0.17), Vector3(0.035, 0.005, -0.19)], c.darkened(0.2))
				_a.feuille(A.METAL, [Vector3(0, 0.03, 0.02), Vector3(0, 0.055, -0.03), Vector3(0, 0.028, -0.06)], c.darkened(0.3))
				for s: int in [-1, 1]:
					_a.piece(A.UNI, s * 0.022, 0.008, 0.098, 0.008, 0.01, 0.01, Color("1e1e26"))
				_a.tirer()
		"pain":
			_a.bac(A.OSIER, 0.0, 0.085, 0.27, 0.42, 0.32, 0.48, 0.018, Color("b98d55"))
			_a.feuille(A.TOILE, [Vector3(-0.13, 0.06, 0.2), Vector3(0.13, 0.06, 0.2), Vector3(0.13, 0.06, -0.2), Vector3(-0.13, 0.06, -0.2)], PAPIER)
			for k: int in 5:
				var croute := _a.varier(Color("c98d4b"))
				if i % 2:
					_a.tour(A.SABLE, Vector3(-0.07 + (k % 2) * 0.14, 0.06, -0.14 + (k / 2) * 0.14), [Vector2(0.05, 0), Vector2(0.078, 0.03), Vector2(0.055, 0.068), Vector2(0, 0.082)], croute, 8)
					_a.piece(A.UNI, -0.07 + (k % 2) * 0.14, 0.135, -0.14 + (k / 2) * 0.14, 0.07, 0.008, 0.012, Color("f0d49a"))
				else:
					_a.pousser(Vector3(-0.1 + k * 0.05, 0.09, 0), Vector3(0.12, _alea.randf_range(-0.12, 0.12), 0))
					_a.pousser(Vector3.ZERO, Vector3(PI / 2, 0, 0))
					_a.tour(A.SABLE, Vector3(0, -0.2, 0), [Vector2(0, 0), Vector2(0.026, 0.04), Vector2(0.032, 0.2), Vector2(0.026, 0.36), Vector2(0, 0.4)], croute, 6)
					_a.tirer()
					for q: int in 4:
						_a.pousser(Vector3(0, 0.028, -0.12 + q * 0.08), Vector3(0, 0.6, 0))
						_a.piece(A.UNI, 0, 0, 0, 0.04, 0.007, 0.01, Color("f0d49a"))
						_a.tirer()
					_a.tirer()
		"bibelots":
			_a.feuille(A.TOILE, [Vector3(-0.16, 0.002, 0.24), Vector3(0.16, 0.002, 0.24), Vector3(0.16, 0.002, -0.2), Vector3(-0.16, 0.002, -0.2)], Color("6a3a44"))
			match i % 4:
				0:
					_a.pousser(Vector3(-0.06, 0, 0.08))
					_a.lampe()
					_a.tirer()
					_a.bouteille(Color("5a8a6a"), 0.2)
					_a.tour(A.METAL, Vector3(0.09, 0, 0.08), [Vector2(0.05, 0), Vector2(0.02, 0.02), Vector2(0.02, 0.08), Vector2(0.055, 0.1), Vector2(0.06, 0.16), Vector2(0.05, 0.16), Vector2(0, 0.11)], LAITON, 8)
				1:
					# horloge de table
					_a.piece(A.BOIS, 0, 0, 0, 0.2, 0.03, 0.1, BOIS, 0.008)
					_a.piece(A.BOIS, 0, 0.03, 0, 0.16, 0.2, 0.08, A.C_BOIS, 0.02)
					_a.pousser(Vector3(0, 0.14, 0.041), Vector3(PI / 2, 0, 0))
					_a.tour(A.METAL, Vector3.ZERO, [Vector2(0.065, 0), Vector2(0.065, 0.008), Vector2(0.052, 0.008)], LAITON, 10)
					_a.tour(A.UNI, Vector3.ZERO, [Vector2(0.054, 0.005), Vector2(0, 0.006)], PAPIER, 10)
					_a.tirer()
					_a.barre(A.UNI, Vector3(0, 0.14, 0.05), Vector3(0, 0.18, 0.05), 0.007, Color("20202a"))
					_a.barre(A.UNI, Vector3(0, 0.14, 0.05), Vector3(0.028, 0.15, 0.05), 0.007, Color("20202a"))
				2:
					# coffret ouvert et ses éclats
					_a.bac(A.BOIS, 0.0, 0.08, 0.2, 0.14, 0.2, 0.14, 0.012, A.C_BOIS)
					_a.pousser(Vector3(0, 0.08, -0.07), Vector3(-0.5, 0, 0))
					_a.piece(A.BOIS, 0, 0, 0, 0.2, 0.12, 0.015, A.C_BOIS.lightened(0.1))
					_a.tirer()
					for k: int in 5:
						_b.boule(_lueur, -0.07 + k * 0.035, 0.075, _alea.randf_range(-0.03, 0.03), 0.022, LUMERITE, 4)
				3:
					# livres empilés et théière
					for k: int in 3:
						var c: Color = [Color("7a3434"), Color("3a5670"), Color("5f6a3a")][k]
						_a.pousser(Vector3(-0.05, k * 0.04, 0), Vector3(0, _alea.randf_range(-0.3, 0.3), 0))
						_a.piece(A.CUIR, 0, 0, 0, 0.16, 0.038, 0.12, c)
						_a.piece(A.PAPIER, 0.006, 0.006, 0.004, 0.152, 0.026, 0.12, PAPIER)
						_a.tirer()
					_a.tour(A.METAL, Vector3(0.1, 0, 0.09), [Vector2(0.04, 0), Vector2(0.065, 0.05), Vector2(0.045, 0.1), Vector2(0, 0.115)], Color("b0705a"), 8)
					_a.tube(A.METAL, Vector3(0.1, 0.05, 0.14), Vector3(0.1, 0.1, 0.2), 0.016, 0.009, Color("b0705a"), 5)
					_a.boule(A.METAL, 0.1, 0.125, 0.09, 0.013, LAITON, 5)
		_:
			_a.bac(A.PLANCHES, 0.0, 0.09, 0.3, 0.48, 0.32, 0.5, 0.015, A.C_BOIS_CLAIR)
			_legumes((i + graine) % 5, 0.06)
	_a.tirer()


func _massif() -> void:
	var r := longueur
	var n := maxi(12, int(r * 14))
	# bordure de pierres taillées, une par une
	for i: int in n:
		var t := TAU * (i + 0.5) / n
		_a.pousser(Vector3(sin(t) * (r - 0.06), 0, cos(t) * (r - 0.06)), Vector3(0, t, 0))
		_a.piece(A.PIERRE, 0, 0, 0, TAU * r / n - 0.015, 0.16 + _alea.randf_range(-0.01, 0.015), 0.13, _a.varier(PIERRE, 0.08), 0.018)
		_a.tirer()
	_a.tour(A.TERRE, Vector3(0, 0.06, 0), [Vector2(r - 0.1, 0.02), Vector2(r * 0.5, 0.07), Vector2(0, 0.09)], Color("6b4a35"), 12)
	var teintes: Array[Color] = [couleur, Color("f4e8d6"), couleur.lightened(0.25)]
	for anneau: int in int(r / 0.2):
		var ra := r - 0.24 - anneau * 0.2
		if ra < 0.05:
			break
		var nb := maxi(3, int(TAU * ra / 0.19))
		for i: int in nb:
			var t := TAU * i / nb + anneau
			var ou := Vector3(cos(t) * ra, 0.1, sin(t) * ra)
			_a.touffe(ou, 0.15, VERT.darkened(0.08 * (i % 2)), 6)
			_a.fleur(ou, 0.17 + 0.05 * (i % 2), 0.075, teintes[anneau % 3])
	_emprise = Vector2(r * 1.7, r * 1.7)


func _haie() -> void:
	_b.boite(VilleMatieres.texture("floor_ground_grass"), 0, 0, 0, longueur, 0.48, 0.34, Color(0.72, 0.9, 0.66), 0.7)
	for i: int in int(longueur / 0.4):
		_b.boule(_uni, -longueur / 2 + 0.2 + i * 0.4, 0.48, _alea.randf_range(-0.06, 0.06), 0.13, VERT.darkened(_alea.randf_range(0.2, 0.4)), 5)
	_emprise = Vector2(longueur, 0.36)


func _jardiniere() -> void:
	var l := longueur
	var c := PIERRE.darkened(0.05)
	_a.piece(A.PIERRE, 0, 0, 0, l, 0.05, 0.34, c.darkened(0.08), 0.012)
	_a.piece(A.PIERRE, 0, 0.05, 0, l - 0.05, 0.16, 0.28, c)
	# panneaux en relief et lèvre du bac
	var n := maxi(1, roundi(l / 0.42))
	for i: int in n:
		for s: int in [-1, 1]:
			_a.piece(A.PIERRE, -l / 2 + 0.03 + (l - 0.06) * (i + 0.5) / n, 0.075, s * 0.143, (l - 0.06) / n - 0.06, 0.11, 0.014, c.lightened(0.12), 0.006)
	for s: int in [-1, 1]:
		_a.piece(A.PIERRE, 0, 0.2, s * 0.145, l, 0.045, 0.05, c.lightened(0.06), 0.01)
		_a.piece(A.PIERRE, s * (l / 2 - 0.025), 0.2, 0, 0.05, 0.045, 0.24, c.lightened(0.06), 0.01)
	_a.piece(A.TERRE, 0, 0.19, 0, l - 0.08, 0.03, 0.25, Color("5f4230"))
	for i: int in int(l / 0.1):
		var x := -l / 2 + 0.1 + i * 0.1
		if x > l / 2 - 0.07:
			break
		var z := 0.055 if i % 2 else -0.055
		_a.touffe(Vector3(x, 0.215, z), 0.125, _a.varier(VERT), 6)
		_a.fleur(Vector3(x, 0.22, z), _alea.randf_range(0.14, 0.21), 0.062, couleur if i % 3 else Color("f4e8d6"))
		if i % 3 == 1:
			# feuillage qui retombe devant
			_a.touffe(Vector3(x, 0.2, 0.15), 0.1, VERT.darkened(0.15), 5)
	_emprise = Vector2(l, 0.32)


func _un_tonneau(x: float, z: float, y: float = 0.0) -> void:
	_a.pousser(Vector3(x, y, z), Vector3(0, _alea.randf() * TAU, 0))
	_a.tonneau(0.38, _a.varier(A.C_BOIS.lightened(0.06), 0.08))
	_a.tirer()


func _tonneaux() -> void:
	_un_tonneau(-0.2, 0.05)
	_un_tonneau(0.2, 0.0)
	_un_tonneau(0.0, -0.3)
	# celui du dessus est couché, calé entre les trois
	_a.pousser(Vector3(-0.19, 0.54, -0.08), Vector3(0, 0.15, -PI / 2))
	_a.tonneau(0.38, A.C_BOIS.lightened(0.1), 0.17)
	_a.tirer()
	_emprise = Vector2(0.75, 0.75)


func _tonneau() -> void:
	_un_tonneau(0, 0)
	_emprise = Vector2(0.34, 0.34)


func _caisses() -> void:
	_a.pousser(Vector3(-0.24, 0, 0))
	_a.caisse(0.44, A.C_BOIS.lightened(0.08))
	_a.tirer()
	_a.pousser(Vector3(0.26, 0, 0.05), Vector3(0, 0.12, 0))
	_a.caisse(0.37, A.C_BOIS, true)
	# ouverte : paille et bouteilles
	_a.tas(A.PAILLE, Vector3(0, 0.27, 0), 0.16, 0.16, 0.07, Color("d9ba6c"), true, 10)
	for i: int in 3:
		_a.pousser(Vector3(-0.09 + i * 0.09, 0.27, 0.04 - (i % 2) * 0.1), Vector3(_alea.randf_range(-0.2, 0.2), 0, _alea.randf_range(-0.25, 0.25)))
		_a.bouteille([Color("4f7a5a"), Color("8a5a34"), Color("4f7a5a")][i], 0.2)
		_a.tirer()
	_a.tirer()
	_a.pousser(Vector3(-0.22, 0.45, -0.02), Vector3(0, 0.35, 0))
	_a.caisse(0.3, A.C_BOIS_CLAIR)
	_a.tirer()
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
	var vert := Color("45634f")
	_a.tour(A.PIERRE, Vector3.ZERO, [Vector2(0.38, 0), Vector2(0.38, 0.04), Vector2(0.35, 0.06), Vector2(0, 0.06)], PIERRE, 14)
	_a.tour(A.METAL, Vector3(0, 0.06, 0), [Vector2(0.34, 0), Vector2(0.34, 0.06), Vector2(0.3, 0.1), Vector2(0.3, 0.16), Vector2(0.28, 0.18), Vector2(0.28, 1.1), Vector2(0.31, 1.13), Vector2(0.31, 1.18)], vert, 14)
	_a.cercle(A.METAL, 0, 0.2, 0, 0.28, 0.025, LAITON, 14)
	_a.cercle(A.METAL, 0, 1.12, 0, 0.3, 0.025, LAITON, 14)
	# corniche à denticules, dôme d'écailles, fleuron
	for i: int in 16:
		_a.pousser(Vector3.ZERO, Vector3(0, TAU * i / 16, 0))
		_a.piece(A.METAL, 0, 1.17, 0.33, 0.05, 0.05, 0.05, vert.lightened(0.15))
		_a.tirer()
	var toit := Color("2f4a3a")
	_a.tour(A.METAL, Vector3(0, 1.22, 0), [Vector2(0.4, 0), Vector2(0.4, 0.045), Vector2(0.36, 0.06), Vector2(0.33, 0.13), Vector2(0.25, 0.21), Vector2(0.13, 0.27), Vector2(0.06, 0.29), Vector2(0.05, 0.35), Vector2(0.07, 0.37), Vector2(0.02, 0.42), Vector2(0, 0.5)], toit, 14, true)
	_a.boule(A.METAL, 0, 1.73, 0, 0.03, LAITON, 7)
	for i: int in 5:
		_a.pousser(Vector3.ZERO, Vector3(0, TAU * i / 5 + 0.1, _alea.randf_range(-0.03, 0.03)))
		var c: Color = [Color("b8453a"), Color("e0b24e"), Color("3c5f95"), PAPIER, Color("7a9a5a")][(i + graine) % 5]
		var encre := c.darkened(0.6) if c.get_luminance() > 0.45 else PAPIER
		_a.piece(A.UNI, 0, 0.36, 0.28, 0.27, 0.66, 0.012, c.lightened(0.12))
		_a.piece(A.UNI, 0, 0.38, 0.283, 0.24, 0.62, 0.012, c)
		_a.piece(A.UNI, 0, 0.9, 0.287, 0.2, 0.05, 0.012, encre)
		_a.piece(A.UNI, 0, 0.855, 0.287, 0.14, 0.022, 0.012, encre)
		match i % 3:
			0:
				# combattant : buste et tête
				_a.piece(A.UNI, 0, 0.58, 0.287, 0.15, 0.1, 0.012, encre)
				_a.piece(A.UNI, 0, 0.68, 0.287, 0.09, 0.05, 0.012, encre)
				_a.piece(A.UNI, 0, 0.74, 0.287, 0.06, 0.07, 0.012, encre)
			1:
				# éclat de Lumérite
				_a.poly(A.UNI, [Vector3(-0.07, 0.69, 0.296), Vector3(0, 0.57, 0.296), Vector3(0.07, 0.69, 0.296), Vector3(0, 0.82, 0.296)], LUMERITE)
				_a.poly(A.UNI, [Vector3(0, 0.57, 0.297), Vector3(0.07, 0.69, 0.297), Vector3(0, 0.72, 0.297)], LUMERITE.darkened(0.3))
			2:
				_a.piece(A.UNI, 0, 0.58, 0.287, 0.17, 0.22, 0.012, encre)
				_a.piece(A.UNI, 0, 0.61, 0.29, 0.1, 0.13, 0.012, c.lightened(0.3))
		for k: int in 3:
			_a.piece(A.UNI, 0, 0.43 + k * 0.035, 0.287, 0.18 - k * 0.03, 0.014, 0.012, encre)
		_a.tirer()
	_emprise = Vector2(0.55, 0.55)


func _kiosque_journaux() -> void:
	var vert := Color("3a6a55")
	var clair := vert.lightened(0.12)
	_a.piece(A.PIERRE, 0, 0, 0.05, 1.42, 0.05, 1.16, PIERRE, 0.015)
	_a.piece(A.PEINT, 0, 0.05, -0.1, 1.3, 1.3, 0.8, vert)
	_a.piece(A.PEINT, 0, 0.05, 0.35, 1.26, 0.45, 0.22, vert)
	for s: int in [-1, 1]:
		for z: float in [0.3, -0.5]:
			_a.piece(A.BOIS, s * 0.635, 0.05, z, 0.07, 1.3, 0.07, clair, 0.012)
		_a.piece(A.BOIS, s * 0.655, 0.6, -0.1, 0.02, 0.05, 0.74, clair)
		_a.piece(A.BOIS, s * 0.655, 1.28, -0.1, 0.03, 0.07, 0.86, clair)
	# panneaux moulurés sous le comptoir
	for i: int in 3:
		_a.piece(A.BOIS, -0.41 + i * 0.41, 0.1, 0.465, 0.35, 0.34, 0.014, clair, 0.005)
		_a.piece(A.BOIS, -0.41 + i * 0.41, 0.14, 0.474, 0.27, 0.26, 0.008, vert.darkened(0.12))
	_a.piece(A.BOIS, 0, 0.5, 0.36, 1.38, 0.04, 0.36, A.C_BOIS_CLAIR, 0.01)
	_b.panneau(_lueur, 0, 0.56, 0.31, 1.1, 0.6, Color("e8c27a"))
	_a.piece(A.BOIS, 0, 0.86, 0.315, 1.14, 0.022, 0.02, A.C_BOIS_SOMBRE)
	for x: float in [-0.56, 0.56]:
		_a.piece(A.BOIS, x, 0.54, 0.32, 0.03, 0.64, 0.03, clair)
	# enseigne et toit de zinc à lambrequin découpé
	_a.piece(A.BOIS, 0, 1.17, 0.3, 1.24, 0.18, 0.02, Color("234236"), 0.006)
	_b.tronc(VilleMatieres.texture("roof_clay_grey_center"), 1.36, 1.75, 1.6, 1.3, 0.5, 0.3, Color(0.62, 0.86, 0.74))
	_a.piece(A.METAL, 0, 1.33, 0, 1.62, 0.035, 1.32, vert.darkened(0.3))
	for i: int in 13:
		for s: int in [-1, 1]:
			var x := -0.75 + i * 0.125
			_a.feuille(A.METAL, [Vector3(x - 0.06, 1.335, s * 0.655), Vector3(x, 1.27, s * 0.66), Vector3(x + 0.06, 1.335, s * 0.655)], LAITON)
	_a.piece(A.METAL, 0, 1.74, 0, 0.54, 0.03, 0.34, vert.darkened(0.3), 0.008)
	_a.tour(A.METAL, Vector3(0, 1.77, 0), [Vector2(0.05, 0), Vector2(0.03, 0.05), Vector2(0.05, 0.09), Vector2(0, 0.17)], LAITON, 7)
	# piles de journaux, magazines pincés sur un fil
	for i: int in 5:
		var h := 0.03 + 0.018 * (i % 3)
		_a.pousser(Vector3(-0.5 + i * 0.25, 0.54, 0.38), Vector3(0, _alea.randf_range(-0.08, 0.08), 0))
		_a.piece(A.UNI, 0, 0, 0, 0.2, h, 0.25, PAPIER.darkened(0.12))
		_a.piece(A.PAPIER, 0, h, 0, 0.2, 0.01, 0.25, PAPIER)
		_a.piece(A.UNI, 0, h + 0.01, -0.085, 0.17, 0.002, 0.035, Color("2a2a34"))
		_a.piece(A.UNI, 0.045, h + 0.01, 0.0, 0.07, 0.002, 0.08, Color("8a8a8e"))
		_a.tirer()
	_a.corde(Vector3(-0.56, 1.14, 0.35), Vector3(0.56, 1.14, 0.35), 0.03, 0.005)
	for i: int in 6:
		var c: Color = [Color("b8453a"), Color("3c5f95"), Color("d9a944"), Color("6f8f5a"), Color("8a5a8a"), Color("c9763c")][i]
		var x := -0.45 + i * 0.18
		_a.piece(A.UNI, x, 0.94, 0.352, 0.12, 0.17, 0.008, c)
		_a.piece(A.UNI, x, 1.06, 0.356, 0.1, 0.03, 0.006, PAPIER)
		_a.piece(A.UNI, x, 0.96, 0.356, 0.07, 0.08, 0.006, c.darkened(0.4))
		_a.piece(A.BOIS, x, 1.1, 0.354, 0.014, 0.035, 0.016, A.C_BOIS_CLAIR)
	_texte("THE HAVEN LANTERN", Vector3(0, 1.26, 0.32), 0.0034, Color("f2cf6b"))
	_halo(0, 0.7, 1.2, CHAUD)
	_emprise = Vector2(1.35, 1.1)


func _roue(x: float, z: float, r: float, c: Color) -> void:
	_b.repere = Transform3D(Basis(Vector3.FORWARD, PI / 2), Vector3(x, r, z))
	_cy(0, -0.03, 0, r, r, 0.06, c, 12)
	_cy(0, -0.04, 0, r * 0.25, r * 0.25, 0.08, LAITON, 6)
	_b.repere = Transform3D.IDENTITY


func _caleche() -> void:
	var c := VilleCaleche.new()
	c.couleur = couleur
	c.graine = graine
	add_child(c, false, Node.INTERNAL_MODE_BACK)
	_emprise = Vector2(0.8, 2.5)


## Charrette à bras. contenu : sable (par défaut), charbon, minerai, sacs, foin ou malles.
func _charrette() -> void:
	for i: int in 5:
		_a.piece(A.BOIS, -0.27 + i * 0.135, 0.28, 0, 0.128, 0.035, 1.08, _a.varier(A.C_BOIS_CLAIR, 0.14), 0.006)
	for s: int in [-1, 1]:
		_a.barre(A.BOIS, Vector3(s * 0.25, 0.265, -0.52), Vector3(s * 0.25, 0.265, 0.55), 0.045, A.C_BOIS_SOMBRE)
		# ridelles : deux planches tenues par trois montants ferrés
		for k: int in 2:
			_a.piece(A.BOIS, s * 0.335, 0.325 + k * 0.1, 0, 0.024, 0.088, 1.08, _a.varier(A.C_BOIS, 0.12), 0.005)
		for z: float in [-0.46, 0.0, 0.46]:
			_a.piece(A.BOIS, s * 0.358, 0.27, z, 0.03, 0.29, 0.045, A.C_BOIS_SOMBRE, 0.006)
			for y: float in [0.36, 0.46]:
				_a.piece(A.METAL, s * 0.376, y, z, 0.008, 0.016, 0.016, FER)
		_a.roue(Vector3(s * 0.42, 0.28, 0), 0.28, A.C_BOIS_CLAIR)
		# brancards usés, poignées, béquille
		_a.barre(A.BOIS, Vector3(s * 0.25, 0.27, 0.5), Vector3(s * 0.24, 0.33, 1.12), 0.04, A.C_BOIS, 0.0, 0.007)
		_a.tube(A.BOIS, Vector3(s * 0.24, 0.33, 1.1), Vector3(s * 0.238, 0.342, 1.24), 0.017, 0.02, A.C_BOIS_CLAIR, 6)
		_a.barre(A.BOIS, Vector3(s * 0.25, 0.0, 0.68), Vector3(s * 0.25, 0.29, 0.6), 0.03, A.C_BOIS_SOMBRE)
	_a.barre(A.BOIS, Vector3(-0.25, 0.1, 0.655), Vector3(0.25, 0.1, 0.655), 0.024, A.C_BOIS_SOMBRE)
	_a.tube(A.METAL, Vector3(-0.4, 0.255, 0), Vector3(0.4, 0.255, 0), 0.02, 0.02, FER, 6)
	for s: int in [-1, 1]:
		for k: int in 2:
			_a.piece(A.BOIS, 0, 0.325 + k * 0.1, s * 0.525, 0.65, 0.088, 0.024, _a.varier(A.C_BOIS, 0.12), 0.005)
	var y := 0.4
	match contenu:
		"charbon", "minerai":
			var noir := contenu == "charbon"
			var c := Color("3a3a44") if noir else Color("85858e")
			_a.tas(A.ROCHE, Vector3(0, y, 0), 0.325, 0.51, 0.2, c, true)
			for i: int in 46:
				var z := _alea.randf_range(-0.44, 0.44)
				var x := _alea.randf_range(-0.26, 0.26)
				var h := 0.23 * (1.0 - pow(Vector2(x / 0.32, z / 0.5).length(), 1.5))
				_a.caillou(A.ROCHE, Vector3(x, y + maxf(h, 0.04), z), _alea.randf_range(0.04, 0.085), _a.varier(c.lightened(0.1)))
				if not noir and i % 6 == 0:
					_b.boule(_lueur, x + 0.03, y + maxf(h, 0.04) + 0.065, z + 0.02, 0.026, LUMERITE, 4)
		"sacs":
			for i: int in 4:
				_a.pousser(Vector3(0.14 if i % 2 else -0.14, 0.315, -0.36 + i * 0.23), Vector3(0, _alea.randf() * TAU, _alea.randf_range(-0.1, 0.1)))
				_a.sac(_a.varier(Color("bfa474")), 0.36)
				_a.tirer()
			_a.pousser(Vector3(0, 0.5, 0.0), Vector3(0, 1.2, 0))
			_a.sac_couche(Color("a98c60"))
			_a.tirer()
		"foin":
			_a.tas(A.PAILLE, Vector3(0, y, 0), 0.315, 0.5, 0.42, Color("bf9f55"), true, 14)
			for i: int in 26:
				var t := _alea.randf() * TAU
				var r := _alea.randf_range(0.4, 0.95)
				var p := Vector3(cos(t) * 0.31 * r, y + 0.42 * (1.0 - pow(r, 1.5)), sin(t) * 0.49 * r)
				_a.barre(A.PAILLE, p, p + Vector3(cos(t) * 0.09, _alea.randf_range(-0.04, 0.08), sin(t) * 0.09), 0.012, _a.varier(Color("d3b560")))
			_a.pousser(Vector3(0.1, 0.55, -0.1), Vector3(-0.5, 0, -0.35))
			_a.tube(A.BOIS, Vector3.ZERO, Vector3(0, 0.6, 0), 0.014, 0.014, A.C_BOIS_CLAIR, 6)
			_a.tirer()
		"malles":
			for i: int in 3:
				_a.pousser(Vector3([-0.1, 0.06, -0.04][i], [0.315, 0.315, 0.53][i], [-0.27, 0.22, -0.02][i]), Vector3(0, [0.05, -0.1, 0.3][i], 0))
				var c: Color = [Color("7a4630"), Color("46604f"), Color("8a6a3e")][i]
				_a.piece(A.CUIR, 0, 0, 0, 0.44, 0.21, 0.32, c, 0.02)
				for s: int in [-1, 1]:
					_a.piece(A.CUIR, s * 0.12, -0.002, 0, 0.035, 0.216, 0.33, c.darkened(0.4))
					_a.piece(A.METAL, s * 0.12, 0.12, 0.167, 0.03, 0.03, 0.01, LAITON)
					for z: int in [-1, 1]:
						_a.piece(A.METAL, s * 0.205, 0.0, z * 0.145, 0.04, 0.215, 0.04, LAITON.darkened(0.2))
				_a.piece(A.METAL, 0, 0.13, 0.163, 0.05, 0.05, 0.01, LAITON)
				_a.tirer()
		_:
			# sable : tas creusé d'un côté, pelle plantée, seau accroché derrière
			_a.tas(A.SABLE, Vector3(0, y, -0.02), 0.325, 0.51, 0.27, Color("c6a877"), true, 16)
			_a.tas(A.SABLE, Vector3(0.06, y + 0.05, 0.24), 0.2, 0.2, 0.16, Color("cfb283"), false, 10)
			for i: int in 7:
				_a.caillou(A.PIERRE, Vector3(_alea.randf_range(-0.22, 0.22), y + 0.08 + _alea.randf() * 0.05, _alea.randf_range(0.28, 0.42)), 0.02, Color("b9a58a"))
			_a.pousser(Vector3(-0.08, y + 0.12, -0.12), Vector3(-0.35, 0.5, 0.28))
			_a.pelle()
			_a.tirer()
			_a.pousser(Vector3(0.2, 0.17, -0.64), Vector3(0, 0.4, 0), 0.8)
			_a.seau(Color("8b9099"), Color("c6a877"), 0.12)
			_a.tirer()
			_a.barre(A.METAL, Vector3(0.2, 0.34, -0.64), Vector3(0.2, 0.42, -0.53), 0.01, FER)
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
	var rouge := Color("b53a33")
	var noir := Color("2b2b34")
	_a.tour(A.METAL, Vector3.ZERO, [Vector2(0.18, 0), Vector2(0.18, 0.05), Vector2(0.155, 0.08), Vector2(0.15, 0.11)], noir, 12)
	_a.tour(A.METAL, Vector3(0, 0.1, 0), [Vector2(0.145, 0), Vector2(0.14, 0.5), Vector2(0.15, 0.52)], rouge, 12)
	_a.tour(A.METAL, Vector3(0, 0.61, 0), [Vector2(0.15, 0), Vector2(0.185, 0.03), Vector2(0.185, 0.065), Vector2(0.15, 0.08), Vector2(0.13, 0.115), Vector2(0.06, 0.145), Vector2(0, 0.15)], rouge, 12)
	_a.cercle(A.METAL, 0, 0.655, 0, 0.185, 0.015, LAITON, 12, 0.005)
	_a.cercle(A.METAL, 0, 0.13, 0, 0.144, 0.018, LAITON, 12, 0.006)
	_a.boule(A.METAL, 0, 0.775, 0, 0.022, LAITON, 7)
	# fente, volet, plaque des levées, porte et serrure
	_a.piece(A.METAL, 0, 0.5, 0.135, 0.17, 0.06, 0.03, rouge.lightened(0.1), 0.008)
	_a.piece(A.UNI, 0, 0.515, 0.146, 0.13, 0.022, 0.01, Color("15151c"))
	_a.piece(A.METAL, 0, 0.545, 0.16, 0.16, 0.012, 0.035, LAITON)
	_a.piece(A.METAL, 0, 0.17, 0.132, 0.17, 0.29, 0.02, rouge.darkened(0.12), 0.006)
	_a.piece(A.UNI, 0, 0.34, 0.14, 0.1, 0.09, 0.012, PAPIER)
	for i: int in 3:
		_a.piece(A.UNI, 0, 0.355 + i * 0.022, 0.1415, 0.07, 0.008, 0.012, Color("4a4a55"))
	_a.piece(A.METAL, 0.055, 0.25, 0.14, 0.025, 0.035, 0.014, LAITON)
	_emprise = Vector2(0.3, 0.3)


func _panneau() -> void:
	var l := longueur
	_a.caillou(A.PIERRE, Vector3(-0.07, 0.01, 0.05), 0.06, PIERRE.darkened(0.15))
	_a.caillou(A.PIERRE, Vector3(0.07, 0.01, 0.03), 0.07, PIERRE.darkened(0.1))
	_a.piece(A.BOIS, 0, 0, 0, 0.08, 1.07, 0.08, A.C_BOIS, 0.012)
	_a.piece(A.BOIS, 0, 1.06, 0, 0.12, 0.03, 0.12, A.C_BOIS_SOMBRE, 0.01)
	for i: int in 3:
		_a.piece(A.BOIS, 0, 0.625 + i * 0.13, 0.055, l, 0.125, 0.03, _a.varier(A.C_BOIS_CLAIR.lightened(0.14), 0.05), 0.005)
	# cadre, équerres et clous
	for y: float in [0.6, 1.005]:
		_a.piece(A.BOIS, 0, y, 0.06, l + 0.06, 0.035, 0.05, A.C_BOIS_SOMBRE, 0.008)
	for s: int in [-1, 1]:
		_a.piece(A.BOIS, s * (l / 2 + 0.01), 0.6, 0.06, 0.035, 0.44, 0.045, A.C_BOIS_SOMBRE, 0.008)
		for y: float in [0.605, 0.995]:
			_a.piece(A.METAL, s * (l / 2 - 0.005), y, 0.087, 0.075, 0.045, 0.006, FER.lightened(0.1))
			_a.piece(A.METAL, s * (l / 2 - 0.02), y + 0.015, 0.092, 0.014, 0.014, 0.006, A.C_ACIER)
		_a.barre(A.BOIS, Vector3(s * 0.03, 0.42, 0.02), Vector3(s * 0.24, 0.61, 0.03), 0.03, A.C_BOIS)
	_texte(contenu, Vector3(0, 0.82, 0.08), 0.0034, Color("2a2028"), (l - 0.08) / 0.0034)
	_emprise = Vector2(0.16, 0.14)


func _grille() -> void:
	var l := longueur
	_a.piece(A.PIERRE, 0, 0, 0, l, 0.11, 0.14, PIERRE.darkened(0.12))
	_a.piece(A.PIERRE, 0, 0.11, 0, l, 0.035, 0.17, PIERRE, 0.01)
	for y: float in [0.23, 0.61]:
		_a.piece(A.METAL, 0, y, 0, l, 0.022, 0.032, FER)
	var n := maxi(1, int(l / 0.16))
	for i: int in n + 1:
		var x := -l / 2 + l * i / n
		_a.piece(A.METAL, x, 0.14, 0, 0.02, 0.56, 0.02, FER)
		_a.tour(A.METAL, Vector3(x, 0.69, 0), [Vector2(0.01, 0), Vector2(0.026, 0.035), Vector2(0, 0.11)], FER.lightened(0.12), 4)
		if i < n:
			_a.piece(A.METAL, x + l / n / 2, 0.24, 0, 0.014, 0.17, 0.014, FER)
			_a.boule(A.METAL, x + l / n / 2, 0.425, 0, 0.019, LAITON.darkened(0.15), 5)
	for s: int in [-1, 1]:
		var x := s * l / 2
		_a.piece(A.PIERRE, x, 0, 0, 0.2, 0.1, 0.22, PIERRE.darkened(0.1), 0.014)
		_a.piece(A.PIERRE, x, 0.1, 0, 0.16, 0.64, 0.18, PIERRE)
		_a.piece(A.PIERRE, x, 0.4, 0, 0.17, 0.014, 0.19, PIERRE.darkened(0.3))
		_a.piece(A.PIERRE, x, 0.74, 0, 0.22, 0.05, 0.24, PIERRE.lightened(0.05), 0.014)
		_a.boule(A.PIERRE, x, 0.85, 0, 0.07, PIERRE, 8)
	_emprise = Vector2(l, 0.16)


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
	_a.tour(A.METAL, Vector3.ZERO, [Vector2(0.18, 0), Vector2(0.18, 0.025), Vector2(0.06, 0.06), Vector2(0.035, 0.1)], FER, 10)
	_a.tube(A.BOIS, Vector3(0, 0.05, 0), Vector3(0, 1.42, 0), 0.018, 0.016, A.C_BOIS_CLAIR, 6)
	_a.tour(A.TOILE, Vector3(0, 0.345, 0), [Vector2(0.3, 0), Vector2(0.305, 0.03), Vector2(0, 0.032)], PAPIER, 12)
	# nappe : pans tombants
	for i: int in 12:
		var a0 := TAU * i / 12
		var a1 := TAU * (i + 1) / 12
		var d0 := Vector3(sin(a0), 0, cos(a0))
		var d1 := Vector3(sin(a1), 0, cos(a1))
		_a.feuille(A.TOILE, [d0 * 0.325 + Vector3.UP * (0.24 if i % 2 else 0.2), d1 * 0.325 + Vector3.UP * (0.2 if i % 2 else 0.24), d1 * 0.306 + Vector3.UP * 0.376, d0 * 0.306 + Vector3.UP * 0.376], couleur.lightened(0.15) if i % 2 else PAPIER)
	# parasol : huit pans qui se creusent entre les baleines, festons
	for i: int in 8:
		var c := couleur if i % 2 == 0 else PAPIER
		var a0 := TAU * i / 8
		var a1 := TAU * (i + 1) / 8
		var am := (a0 + a1) / 2
		var d0 := Vector3(sin(a0), 0, cos(a0))
		var d1 := Vector3(sin(a1), 0, cos(a1))
		var dm := Vector3(sin(am), 0, cos(am))
		var cime := Vector3(0, 1.38, 0)
		var m0 := d0 * 0.38 + Vector3.UP * 1.25
		var m1 := d1 * 0.38 + Vector3.UP * 1.25
		var b0 := d0 * 0.7 + Vector3.UP * 1.06
		var b1 := d1 * 0.7 + Vector3.UP * 1.06
		var bm := dm * 0.655 + Vector3.UP * 1.075
		_a.feuille(A.TOILE, [m0, m1, cime], c)
		_a.feuille(A.TOILE, [b0, bm, m0], c)
		_a.feuille(A.TOILE, [bm, m1, m0], c.darkened(0.03))
		_a.feuille(A.TOILE, [bm, b1, m1], c.darkened(0.06))
		_a.feuille(A.TOILE, [b0, d0.lerp(dm, 0.5) * 0.7 + Vector3.UP * 0.98, bm], c.darkened(0.12))
		_a.feuille(A.TOILE, [bm, dm.lerp(d1, 0.5) * 0.7 + Vector3.UP * 0.98, b1], c.darkened(0.12))
		_a.barre(A.BOIS, Vector3(0, 1.0, 0) + d0 * 0.02, d0 * 0.38 + Vector3.UP * 1.235, 0.009, A.C_BOIS)
		_a.barre(A.BOIS, d0 * 0.03 + Vector3.UP * 1.37, d0 * 0.715 + Vector3.UP * 1.05, 0.01, A.C_BOIS)
	_a.boule(A.METAL, 0, 1.43, 0, 0.03, LAITON, 7)
	for p: Vector3 in [Vector3(0.14, 0.377, 0.1), Vector3(-0.15, 0.377, 0.04)]:
		_a.tour(A.UNI, p, [Vector2(0.03, 0), Vector2(0.06, 0.008), Vector2(0, 0.006)], Color("f4f0e6"), 9)
		_a.tour(A.UNI, p + Vector3.UP * 0.008, [Vector2(0.018, 0), Vector2(0.034, 0.045), Vector2(0.028, 0.045), Vector2(0, 0.03)], Color("f4f0e6"), 8)
		_a.anse(A.UNI, p + Vector3(0.036, 0.03, 0), 0.014, -PI / 2, PI / 2, 0.004, Color("f4f0e6"), 4)
		_a.tour(A.UNI, p + Vector3.UP * 0.036, [Vector2(0.029, 0), Vector2(0, 0.001)], Color("5a3626"), 8)
	_a.pousser(Vector3(0.0, 0.377, 0.17))
	_a.assiette()
	_a.tour(A.SABLE, Vector3(0, 0.01, 0), [Vector2(0.045, 0), Vector2(0.05, 0.02), Vector2(0, 0.04)], Color("d79a52"), 7)
	_a.tirer()
	for s: int in [-1, 1]:
		_chaise_en(s * 0.5, 0.05, -s * PI / 2, FER)
	_emprise = Vector2(0.6, 0.6)


func _guirlande() -> void:
	for s: int in [-1, 1]:
		var x := s * longueur / 2
		_a.tour(A.PIERRE, Vector3(x, 0, 0), [Vector2(0.12, 0), Vector2(0.1, 0.1), Vector2(0, 0.1)], PIERRE, 8)
		_a.tube(A.BOIS, Vector3(x, 0.08, 0), Vector3(x, 2.24, 0), 0.045, 0.034, A.C_BOIS, 7)
		_a.boule(A.METAL, x, 2.28, 0, 0.045, LAITON, 7)
		for y: float in [0.3, 2.1]:
			_a.cercle(A.METAL, x, y, 0, 0.04, 0.03, FER, 7)
	var n := int(longueur / 0.35)
	var teintes: Array[Color] = [Color("ffd27a"), Color("ff9a6a"), Color("9fdcff"), Color("ffe9b0")]
	var points: Array[Vector3] = []
	for i: int in n + 1:
		points.append(Vector3(-longueur / 2 + longueur * i / n, 2.15 - sin(PI * i / n) * 0.4, 0))
	_a.fil(A.METAL, points, 0.009, FER, 3)
	for i: int in range(1, n):
		var p := points[i]
		_a.tour(A.METAL, p + Vector3.DOWN * 0.055, [Vector2(0.03, 0), Vector2(0.024, 0.045), Vector2(0, 0.05)], LAITON, 6)
		_b.boule(_lueur, p.x, p.y - 0.1, 0, 0.062, teintes[i % 4], 7)
		if i % 2 == 0:
			# fanion entre deux ampoules
			var q := (p + points[i + 1]) / 2
			_a.feuille(A.TOILE, [q + Vector3(-0.07, 0, 0), q + Vector3(0, -0.15, 0.01), q + Vector3(0.07, 0, 0)], [Color("b8453a"), PAPIER, Color("3c5f95")][(i / 2) % 3])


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
		var x := s * (longueur / 2 - 0.12)
		for z: int in [-1, 1]:
			_a.barre(A.BOIS, Vector3(x, 0, z * 0.17), Vector3(x, 0.6, z * 0.015), 0.045, A.C_BOIS, 0.06, 0.007)
		_a.piece(A.BOIS, x, 0.16, 0, 0.03, 0.045, 0.27, A.C_BOIS_SOMBRE)
		_a.piece(A.METAL, x, 0.55, 0, 0.07, 0.05, 0.09, FER)
		# falot rouge de chantier
		_a.pousser(Vector3(x, 0.6, 0), Vector3.ZERO, 0.75)
		_a.lampe(Color("ff6a4a"))
		_a.tirer()
	var n := maxi(1, int(longueur / 0.25))
	for k: int in 2:
		var y := 0.38 if k == 0 else 0.18
		var h := 0.15 if k == 0 else 0.075
		for i: int in n:
			var c := Color("c2423a") if i % 2 else PAPIER
			_a.piece(A.PEINT if k == 0 else A.BOIS, -longueur / 2 + longueur * (i + 0.5) / n, y, 0.045, longueur / n, h, 0.03, c if k == 0 else A.C_BOIS_CLAIR)
	_emprise = Vector2(longueur, 0.2)


func _puits() -> void:
	# margelle de pierres posées une à une, sur trois rangs
	for rang: int in 3:
		for i: int in 11:
			var t := TAU * (i + 0.5 * (rang % 2)) / 11
			_a.pousser(Vector3(sin(t) * 0.44, rang * 0.14, cos(t) * 0.44), Vector3(0, t, 0))
			_a.piece(A.PIERRE, 0, 0, 0, 0.255, 0.135, 0.14 + _alea.randf() * 0.02, _a.varier(Color("9a9ca6"), 0.13), 0.02)
			_a.tirer()
	for i: int in 9:
		var t := TAU * i / 9
		_a.pousser(Vector3(sin(t) * 0.44, 0.415, cos(t) * 0.44), Vector3(0, t, 0))
		_a.piece(A.PIERRE, 0, 0, 0, 0.325, 0.06, 0.2, _a.varier(PIERRE, 0.06), 0.018)
		_a.tirer()
	_b.cylindre(VilleMatieres.eau(), 0, 0.1, 0, 0.37, 0.37, 0.03, Color(0.6, 0.7, 0.8), 10)
	for s: int in [-1, 1]:
		_a.piece(A.BOIS, s * 0.45, 0.4, 0, 0.075, 0.85, 0.075, A.C_BOIS, 0.01)
		_a.barre(A.BOIS, Vector3(s * 0.45, 1.02, 0), Vector3(s * 0.45, 1.2, 0.26), 0.035, A.C_BOIS_SOMBRE)
		_a.barre(A.BOIS, Vector3(s * 0.45, 1.02, 0), Vector3(s * 0.45, 1.2, -0.26), 0.035, A.C_BOIS_SOMBRE)
	_b.tronc(VilleMatieres.texture("roof_clay_red_center"), 1.2, 1.55, 1.2, 0.8, 1.0, 0.02)
	_a.piece(A.BOIS, 0, 1.18, 0, 1.18, 0.03, 0.78, A.C_BOIS_SOMBRE)
	_a.piece(A.BOIS, 0, 1.535, 0, 1.06, 0.04, 0.06, A.C_BOIS, 0.01)
	# treuil, manivelle, corde et seau
	_a.tube(A.BOIS, Vector3(-0.42, 1.0, 0), Vector3(0.42, 1.0, 0), 0.05, 0.05, A.C_BOIS_CLAIR, 8)
	for i: int in 7:
		_a.tube(A.TOILE, Vector3(-0.1 + i * 0.03, 1.0, 0), Vector3(-0.072 + i * 0.03, 1.0, 0), 0.064, 0.064, _a.varier(A.C_CORDE), 8)
	_a.fil(A.METAL, [Vector3(0.44, 1.0, 0), Vector3(0.55, 1.0, 0), Vector3(0.55, 0.86, 0.05), Vector3(0.65, 0.86, 0.05)], 0.014, FER, 5)
	_a.tube(A.TOILE, Vector3(0.0, 0.97, 0.06), Vector3(0.0, 0.74, 0.06), 0.009, 0.009, A.C_CORDE, 4)
	_a.pousser(Vector3(0, 0.5, 0.06), Vector3.ZERO, 0.9)
	_a.seau(A.C_BOIS_CLAIR, Color.TRANSPARENT, 0.13, A.BOIS)
	_a.tirer()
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
	_a.pousser(Vector3(x, y, z), Vector3(0, _alea.randf() * TAU, 0))
	_a.chope()
	_a.tirer()


func _table() -> void:
	var ronde := contenu == "ronde"
	var c := couleur if couleur != Color("a33b3b") else A.C_BOIS_CLAIR
	if ronde:
		for i: int in 3:
			_a.pousser(Vector3.ZERO, Vector3(0, TAU * i / 3, 0))
			_a.fil(A.BOIS, [Vector3(0.19, 0.0, 0), Vector3(0.12, 0.06, 0), Vector3(0.03, 0.12, 0)], 0.022, A.C_BOIS, 5)
			_a.tirer()
		_a.tour(A.BOIS, Vector3(0, 0.07, 0), [Vector2(0.045, 0), Vector2(0.055, 0.06), Vector2(0.032, 0.12), Vector2(0.05, 0.18), Vector2(0.032, 0.25), Vector2(0.07, 0.33)], A.C_BOIS, 8)
		_a.tour(A.BOIS, Vector3(0, 0.395, 0), [Vector2(0.38, 0), Vector2(0.41, 0.008), Vector2(0.41, 0.04)], c.darkened(0.2), 14)
		# plateau en planches, cerclé de fer
		for i: int in 6:
			var z0 := -0.405 + i * 0.135
			var z1 := z0 + 0.13
			var x0 := sqrt(maxf(0.0, 0.168 - z0 * z0))
			var x1 := sqrt(maxf(0.0, 0.168 - z1 * z1))
			_a.poly(A.BOIS, [Vector3(-x1, 0.441, z1), Vector3(x1, 0.441, z1), Vector3(x0, 0.441, z0), Vector3(-x0, 0.441, z0)], _a.varier(c, 0.12), Vector3.RIGHT, Vector3.UP)
		_a.tour(A.BOIS, Vector3(0, 0.434, 0), [Vector2(0.41, 0), Vector2(0, 0.002)], c.darkened(0.45), 14)
		_a.cercle(A.METAL, 0, 0.41, 0, 0.405, 0.022, FER, 14, 0.01)
		_emprise = Vector2(0.65, 0.65)
	else:
		for i: int in 4:
			_a.piece(A.BOIS, 0, 0.385, -0.235 + i * 0.157, longueur, 0.045, 0.15, _a.varier(A.C_BOIS_CLAIR, 0.12), 0.008)
		for s: int in [-1, 1]:
			var x := s * (longueur / 2 - 0.1)
			for t: int in [-1, 1]:
				_a.barre(A.BOIS, Vector3(x, 0, t * 0.26), Vector3(x, 0.39, t * 0.16), 0.055, A.C_BOIS, 0.0, 0.008)
			_a.piece(A.BOIS, x, 0.35, 0, 0.05, 0.04, 0.5, A.C_BOIS_SOMBRE)
			_a.piece(A.BOIS, x, 0.13, 0, 0.035, 0.05, 0.42, A.C_BOIS_SOMBRE)
		_a.piece(A.BOIS, 0, 0.14, 0, longueur - 0.16, 0.035, 0.05, A.C_BOIS)
		_emprise = Vector2(longueur, 0.6)
	for i: int in maxi(2, int(longueur * 1.6)):
		var x := _alea.randf_range(-0.3, 0.3) * (1.0 if ronde else longueur)
		var z := _alea.randf_range(-0.18, 0.18)
		match i % 3:
			0: _chope(x, 0.442, z)
			1:
				_a.pousser(Vector3(x, 0.442, z))
				_a.assiette()
				_a.tour(A.SABLE, Vector3(-0.015, 0.008, 0), [Vector2(0.04, 0), Vector2(0.042, 0.025), Vector2(0, 0.035)], Color("c98d4b"), 7)
				_a.boule(A.UNI, 0.04, 0.02, 0.02, 0.014, Color("b8453a"), 5)
				_a.piece(A.METAL, 0.12, 0.0, 0, 0.012, 0.005, 0.1, A.C_ACIER)
				_a.tirer()
			2:
				_a.tour(A.METAL, Vector3(x, 0.442, z), [Vector2(0.045, 0), Vector2(0.05, 0.012), Vector2(0.018, 0.014), Vector2(0.018, 0.03), Vector2(0, 0.03)], LAITON, 8)
				_a.tube(A.UNI, Vector3(x, 0.465, z), Vector3(x, 0.54, z), 0.014, 0.012, Color("f2e9d2"), 6)
				_b.tour(_lueur, Vector3(x, 0.54, z), [Vector2(0.004, 0), Vector2(0.012, 0.014), Vector2(0, 0.045)], 5, CHAUD)


func _chaise_en(x: float, z: float, angle: float, c: Color) -> void:
	var fer := c == FER
	var g: int = A.METAL if fer else A.BOIS
	var t := c if fer else A.C_BOIS
	_a.pousser(Vector3(x, 0, z), Vector3(0, angle, 0))
	for s: int in [-1, 1]:
		_a.barre(g, Vector3(s * 0.13, 0, 0.13), Vector3(s * 0.115, 0.225, 0.115), 0.022 if fer else 0.032, t)
		_a.barre(g, Vector3(s * 0.125, 0, -0.145), Vector3(s * 0.115, 0.23, -0.115), 0.022 if fer else 0.032, t)
		_a.barre(g, Vector3(s * 0.115, 0.22, -0.115), Vector3(s * 0.12, 0.56, -0.165), 0.02 if fer else 0.03, t)
		_a.barre(g, Vector3(s * 0.122, 0.1, -0.125), Vector3(s * 0.122, 0.1, 0.12), 0.014, t)
		_a.boule(g, s * 0.12, 0.575, -0.167, 0.019, LAITON if fer else t.lightened(0.1), 6)
	_a.barre(g, Vector3(-0.12, 0.13, 0.122), Vector3(0.12, 0.13, 0.122), 0.014, t)
	if fer:
		_a.tour(A.METAL, Vector3(0, 0.22, 0), [Vector2(0.15, 0), Vector2(0.155, 0.02), Vector2(0, 0.025)], t.lightened(0.2), 10)
		_a.anse(A.METAL, Vector3(0, 0.42, -0.15), 0.1, 0.0, PI, 0.01, t, 8)
		_a.anse(A.METAL, Vector3(0, 0.37, -0.14), 0.055, 0.0, TAU, 0.008, t, 9)
	else:
		_a.piece(A.BOIS, 0, 0.215, 0, 0.275, 0.025, 0.275, t, 0.006)
		_a.piece(A.PAILLE, 0, 0.24, 0, 0.235, 0.016, 0.235, Color("d9ba74"), 0.006)
		for k: int in 3:
			_a.piece(A.BOIS, 0, 0.3 + k * 0.085, -0.127 - k * 0.013, 0.23, 0.045, 0.016, _a.varier(t.lightened(0.15)), 0.004)
	_a.tirer()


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
	# pieu croisé, corps de paille cousu, heaume cabossé et bouclier de bois
	for s: int in [-1, 1]:
		_a.barre(A.BOIS, Vector3(s * 0.19, 0, 0), Vector3(0, 0.16, 0), 0.035, A.C_BOIS_SOMBRE)
		_a.barre(A.BOIS, Vector3(0, 0, s * 0.19), Vector3(0, 0.16, 0), 0.035, A.C_BOIS_SOMBRE)
	_a.tube(A.BOIS, Vector3.ZERO, Vector3(0, 0.95, 0), 0.03, 0.026, A.C_BOIS, 7)
	_a.tube(A.BOIS, Vector3(-0.31, 0.77, 0), Vector3(0.31, 0.77, 0), 0.023, 0.023, A.C_BOIS, 6)
	_a.tour(A.TOILE, Vector3(0, 0.3, 0), [Vector2(0.1, 0), Vector2(0.17, 0.08), Vector2(0.15, 0.24), Vector2(0.19, 0.42), Vector2(0.12, 0.53), Vector2(0.05, 0.57)], couleur, 10, false, 0.05)
	for y: float in [0.4, 0.57]:
		_a.cercle(A.CUIR, 0, y, 0, 0.165, 0.03, Color("5f4030"), 10, 0.012)
	for s: int in [-1, 1]:
		_a.tube(A.TOILE, Vector3(s * 0.12, 0.77, 0), Vector3(s * 0.27, 0.765, 0), 0.055, 0.045, couleur.darkened(0.08), 7)
		for i: int in 6:
			var t := TAU * i / 6
			_a.barre(A.PAILLE, Vector3(s * 0.26, 0.765 + sin(t) * 0.03, cos(t) * 0.03), Vector3(s * 0.34, 0.755 + sin(t) * 0.06, cos(t) * 0.06), 0.012, _a.varier(Color("dcc070")))
	for i: int in 9:
		var t := TAU * i / 9
		var d := Vector3(sin(t), 0, cos(t))
		_a.barre(A.PAILLE, Vector3(0, 0.31, 0) + d * 0.09, Vector3(0, 0.21, 0) + d * 0.14, 0.016, _a.varier(Color("dcc070")))
	# couture et cible peinte
	for i: int in 4:
		_a.piece(A.UNI, 0.075, 0.45 + i * 0.05, 0.15, 0.03, 0.008, 0.02, Color("4a3628"))
	_a.pousser(Vector3(0, 0.67, 0.19), Vector3(PI / 2 - 0.1, 0, 0))
	for k: int in 3:
		_a.tour(A.TOILE, Vector3(0, k * 0.005, 0), [Vector2(0.085 - k * 0.03, 0), Vector2(0, 0.001)], [Color("b8453a"), PAPIER, Color("b8453a")][k], 10)
	_a.tirer()
	_a.tour(A.TOILE, Vector3(0, 0.87, 0), [Vector2(0.05, 0), Vector2(0.085, 0.05), Vector2(0.08, 0.12), Vector2(0, 0.17)], couleur.lightened(0.1), 9)
	_a.tour(A.ROUILLE, Vector3(0, 0.94, 0), [Vector2(0.115, 0), Vector2(0.095, 0.015), Vector2(0.09, 0.07), Vector2(0.05, 0.12), Vector2(0, 0.135)], A.C_ACIER, 10)
	for s: int in [-1, 1]:
		_a.piece(A.UNI, s * 0.03, 0.905, 0.08, 0.016, 0.016, 0.01, Color("2a2028"))
	_a.pousser(Vector3(-0.3, 0.68, 0.06), Vector3(PI / 2, 0, 0))
	_a.tour(A.BOIS, Vector3.ZERO, [Vector2(0.13, 0), Vector2(0.13, 0.02), Vector2(0, 0.03)], A.C_BOIS_CLAIR, 10, true)
	_a.cercle(A.METAL, 0, 0, 0, 0.122, 0.028, FER, 10, 0.012)
	_a.boule(A.METAL, 0, 0.03, 0, 0.032, A.C_ACIER, 7)
	_a.tirer()
	_emprise = Vector2(0.36, 0.36)


func _enclume() -> void:
	_a.tour(A.BOIS, Vector3.ZERO, [Vector2(0.21, 0), Vector2(0.19, 0.1), Vector2(0.185, 0.23), Vector2(0.17, 0.24), Vector2(0, 0.24)], A.C_BOIS, 10, true, 0.03)
	_a.cercle(A.METAL, 0, 0.15, 0, 0.188, 0.03, FER, 10)
	var c := FER.lightened(0.1)
	_a.piece(A.METAL, 0, 0.24, 0, 0.24, 0.035, 0.18, c, 0.01)
	_a.piece(A.METAL, 0, 0.275, 0, 0.13, 0.055, 0.1, c)
	_a.piece(A.METAL, 0, 0.33, 0, 0.28, 0.085, 0.14, c.lightened(0.08), 0.012)
	_a.piece(A.METAL, 0, 0.412, 0, 0.27, 0.006, 0.13, A.C_ACIER)
	# bigorne ronde d'un côté, talon de l'autre
	_a.tube(A.METAL, Vector3(0.13, 0.372, 0), Vector3(0.31, 0.392, 0), 0.05, 0.008, c.lightened(0.12), 8)
	_a.piece(A.METAL, -0.17, 0.355, 0, 0.09, 0.06, 0.1, c, 0.01)
	# fer rouge en cours et marteau posé
	_b.boite(_lueur, 0.03, 0.418, 0.02, 0.26, 0.018, 0.035, Color("ff8a3a"))
	_a.pousser(Vector3(-0.08, 0.43, -0.03), Vector3(0, 0.5, -PI / 2), 0.45)
	_a.masse()
	_a.tirer()
	# pinces appuyées contre le billot
	for s: int in [-1, 1]:
		_a.fil(A.METAL, [Vector3(0.19 + s * 0.02, 0.0, 0.14), Vector3(0.17, 0.2, 0.13), Vector3(0.155 - s * 0.018, 0.29, 0.12)], 0.008, FER, 4)
	_emprise = Vector2(0.42, 0.36)


func _forge() -> void:
	var m := VilleMatieres.texture("wall_brick_small_stone")
	_b.boite(m, 0, 0, 0, 1.5, 0.45, 0.8)
	_a.piece(A.PIERRE, 0, 0, 0, 1.56, 0.07, 0.86, Color("8a8c96"), 0.02)
	# plan de travail en dalles, rebord du foyer
	for i: int in 4:
		for s: int in [-1, 1]:
			_a.piece(A.PIERRE, -0.57 + i * 0.38, 0.45, s * 0.335, 0.37, 0.07, 0.16, _a.varier(Color("9a9ca6"), 0.1), 0.014)
	for s: int in [-1, 1]:
		_a.piece(A.PIERRE, s * 0.62, 0.45, 0, 0.27, 0.07, 0.5, _a.varier(Color("9a9ca6"), 0.1), 0.014)
	# niche à bois sous le foyer
	_a.piece(A.UNI, -0.3, 0.1, 0.402, 0.5, 0.26, 0.006, Color("1c1a20"))
	for i: int in 5:
		_a.buche(Vector3(-0.47 + (i % 3) * 0.16 + (i / 3) * 0.08, 0.16 + (i / 3) * 0.12, 0.36), 0.14, 0.06, _a.varier(A.C_BOIS))
	_a.piece(A.METAL, -0.3, 0.36, 0.41, 0.58, 0.05, 0.03, FER, 0.008)
	_b.boite(m, 0, 0.5, -0.3, 1.5, 1.6, 0.2)
	_b.tronc(m, 1.3, 2.1, 1.5, 0.75, 0.6, 0.4)
	_a.piece(A.BOIS, 0, 1.24, 0.06, 1.56, 0.09, 0.72, A.C_BOIS_SOMBRE, 0.014)
	# braises et charbon
	_b.boite(_lueur, 0, 0.46, 0.0, 0.92, 0.05, 0.48, Color("ff6a24"))
	for i: int in 26:
		var x := _alea.randf_range(-0.42, 0.42)
		var z := _alea.randf_range(-0.2, 0.2)
		if i % 3 == 0:
			_b.boule(_lueur, x, 0.53, z, 0.035, Color("ffb04a"), 4)
		else:
			_a.caillou(A.ROCHE, Vector3(x, 0.52, z), _alea.randf_range(0.03, 0.05), Color("34323a"))
	# soufflet
	_a.pousser(Vector3(0.96, 0.24, 0.05))
	for s: int in [-1, 1]:
		_a.barre(A.BOIS, Vector3(s * 0.12, -0.24, -0.16), Vector3(s * 0.12, 0.0, -0.16), 0.035, A.C_BOIS_SOMBRE)
		_a.barre(A.BOIS, Vector3(s * 0.12, -0.24, 0.16), Vector3(s * 0.12, 0.0, 0.16), 0.035, A.C_BOIS_SOMBRE)
	_a.piece(A.BOIS, 0, 0, 0, 0.3, 0.03, 0.46, A.C_BOIS, 0.008)
	for i: int in 4:
		_a.piece(A.CUIR, 0, 0.03 + i * 0.04, 0, 0.23 + 0.04 * (i % 2), 0.04, 0.38 + 0.04 * (i % 2), Color("8a4a34"))
	_a.piece(A.BOIS, 0, 0.19, 0, 0.3, 0.03, 0.46, A.C_BOIS, 0.008)
	_a.tube(A.BOIS, Vector3(0, 0.21, 0.2), Vector3(0, 0.3, 0.42), 0.016, 0.016, A.C_BOIS_CLAIR, 6)
	_a.tube(A.METAL, Vector3(-0.14, 0.1, 0), Vector3(-0.34, 0.24, 0), 0.03, 0.016, FER, 7)
	_a.tirer()
	# outils pendus au manteau
	for i: int in 4:
		_a.pousser(Vector3(-0.5 + i * 0.2, 1.25, 0.44), Vector3(PI, 0, 0), 0.5)
		if i % 2:
			_a.masse()
		else:
			_a.pioche()
		_a.tirer()
	_feu(0.58, 0.05, 1.5)
	_emprise = Vector2(1.6, 0.85)


func _ratelier() -> void:
	var l := longueur
	for s: int in [-1, 1]:
		_a.piece(A.BOIS, s * (l / 2 - 0.02), 0, -0.06, 0.055, 1.02, 0.055, A.C_BOIS, 0.01)
		_a.piece(A.BOIS, s * (l / 2 - 0.02), 0, 0, 0.06, 0.05, 0.3, A.C_BOIS_SOMBRE, 0.01)
		_a.barre(A.BOIS, Vector3(s * (l / 2 - 0.02), 0.04, 0.12), Vector3(s * (l / 2 - 0.02), 0.3, -0.05), 0.03, A.C_BOIS_SOMBRE)
	_a.piece(A.BOIS, 0, 0.14, 0.02, l, 0.04, 0.16, A.C_BOIS, 0.008)
	for y: float in [0.45, 0.85]:
		_a.piece(A.BOIS, 0, y, -0.05, l, 0.06, 0.035, _a.varier(A.C_BOIS), 0.008)
	var n := int(l / 0.2)
	for i: int in n:
		var x := -l / 2 + 0.12 + i * 0.2
		for s: int in [-1, 1]:
			_a.tube(A.BOIS, Vector3(x + s * 0.035, 0.89, -0.04), Vector3(x + s * 0.035, 0.91, 0.06), 0.009, 0.009, A.C_BOIS_CLAIR, 5)
		match i % 4:
			0:
				# lance
				_a.tube(A.BOIS, Vector3(x, 0.18, 0.03), Vector3(x, 1.32, 0.0), 0.015, 0.013, A.C_BOIS_CLAIR, 6)
				_a.cercle(A.CUIR, x, 1.25, 0.002, 0.015, 0.06, Color("8a3a30"), 6, 0.008)
				_a.feuille(A.METAL, [Vector3(x, 1.31, 0.0), Vector3(x + 0.04, 1.37, 0.0), Vector3(x, 1.56, 0.0), Vector3(x - 0.04, 1.37, 0.0)], ACIER)
				_a.barre(A.METAL, Vector3(x, 1.31, 0.0), Vector3(x, 1.5, 0.0), 0.014, ACIER.darkened(0.2))
			1:
				# épée, pointe en bas
				_a.feuille(A.METAL, [Vector3(x, 0.19, 0.03), Vector3(x + 0.028, 0.27, 0.03), Vector3(x + 0.03, 0.88, 0.03), Vector3(x - 0.03, 0.88, 0.03), Vector3(x - 0.028, 0.27, 0.03)], ACIER)
				_a.piece(A.METAL, x, 0.3, 0.03, 0.012, 0.58, 0.012, ACIER.lightened(0.3))
				_a.piece(A.METAL, x, 0.88, 0.03, 0.17, 0.028, 0.035, LAITON, 0.008)
				_a.tube(A.CUIR, Vector3(x, 0.9, 0.03), Vector3(x, 1.02, 0.03), 0.015, 0.015, Color("5f3a2c"), 6)
				_a.boule(A.METAL, x, 1.04, 0.03, 0.025, LAITON, 7)
			2:
				# hache
				_a.tube(A.BOIS, Vector3(x, 0.18, 0.03), Vector3(x, 1.15, 0.02), 0.016, 0.014, A.C_BOIS, 6)
				_a.piece(A.METAL, x, 0.98, 0.022, 0.045, 0.12, 0.045, FER)
				for z: float in [0.01, 0.034]:
					_a.feuille(A.METAL, [Vector3(x + 0.02, 1.0, z), Vector3(x + 0.13, 0.92, 0.022), Vector3(x + 0.15, 1.04, 0.022), Vector3(x + 0.13, 1.15, 0.022), Vector3(x + 0.02, 1.08, z)], ACIER.darkened(0.1))
			3:
				# bouclier accroché
				_a.pousser(Vector3(x, 0.66, 0.0), Vector3(PI / 2, 0, 0))
				_a.tour(A.BOIS, Vector3.ZERO, [Vector2(0.15, 0), Vector2(0.15, 0.02), Vector2(0, 0.045)], Color("7a3a34"), 12, true)
				_a.cercle(A.METAL, 0, 0, 0, 0.142, 0.028, ACIER.darkened(0.2), 12, 0.014)
				_a.boule(A.METAL, 0, 0.045, 0, 0.038, LAITON, 8)
				_a.tirer()
	_emprise = Vector2(l, 0.22)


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


## Fruits ou légumes dans un bac de 0,3 × 0,48, à la hauteur y.
func _legumes(sorte: int, y: float) -> void:
	VilleAccessoire.legumes(_a, sorte, y)


## Cinq récoltes : pommes, carottes, choux, oignons, pommes de terre. Dans un carré de 0,28 × 0,44.
static func legumes(a: VilleAtelier, sorte: int, y: float, profondeur: float = 0.44) -> void:
	var rangs := maxi(2, roundi(profondeur / 0.11))
	for k: int in rangs * 3:
		var x := -0.095 + (k % 3) * 0.095 + a.alea.randf_range(-0.008, 0.008)
		var z := -profondeur / 2 + 0.055 + (k / 3) * (profondeur - 0.11) / maxi(1, rangs - 1)
		var h := y + 0.035 + (0.028 if (k + k / 3) % 2 else 0.0)
		match sorte:
			0:
				a.tour(A.UNI, Vector3(x, h - 0.045, z), [Vector2(0.025, 0), Vector2(0.052, 0.035), Vector2(0.046, 0.07), Vector2(0.012, 0.08), Vector2(0, 0.07)], a.varier(Color("c2453a") if k % 4 else Color("c9a03c")), 7)
				a.barre(A.BOIS, Vector3(x, h + 0.025, z), Vector3(x + 0.012, h + 0.055, z), 0.006, A.C_BOIS_SOMBRE)
				if k % 2 == 0:
					a.feuille(A.FEUILLE, [Vector3(x, h + 0.04, z), Vector3(x + 0.03, h + 0.055, z + 0.015), Vector3(x + 0.045, h + 0.045, z)], Color("6f9a4a"))
			1:
				if k % 3 == 2:
					continue
				var xx := -0.07 + (k % 3) * 0.14
				a.tube(A.TERRE, Vector3(xx, h, z - 0.05), Vector3(xx + 0.01, h - 0.01, z + 0.08), 0.026, 0.004, a.varier(Color("ea8a34")), 6)
				a.touffe(Vector3(xx, h, z - 0.05), 0.055, Color("6f9a4a"), 5)
			2:
				if k % 3 == 2 or (k / 3) % 2 == 1:
					continue
				var xc := -0.07 + (k % 3) * 0.14
				a.tour(A.FEUILLE, Vector3(xc, h - 0.04, z), [Vector2(0.03, 0), Vector2(0.066, 0.04), Vector2(0.05, 0.09), Vector2(0, 0.105)], a.varier(Color("a8c47a")), 7)
				for q: int in 5:
					var t := TAU * q / 5 + k
					var d := Vector3(cos(t), 0, sin(t))
					var c := Vector3(-d.z, 0, d.x) * 0.045
					var o := Vector3(xc, h - 0.03, z)
					a.feuille(A.FEUILLE, [o + d * 0.03, o + d * 0.075 + c + Vector3.UP * 0.03, o + d * 0.08 + Vector3.UP * 0.085, o + d * 0.075 - c + Vector3.UP * 0.03], a.varier(Color("7fa257")))
			3:
				a.tour(A.PAILLE, Vector3(x, h - 0.04, z), [Vector2(0.015, 0), Vector2(0.048, 0.03), Vector2(0.034, 0.062), Vector2(0.01, 0.082), Vector2(0.014, 0.1)], a.varier(Color("c98a4a") if k % 3 else Color("a85a6a")), 7)
			_:
				a.caillou(A.TERRE, Vector3(x, h, z), 0.05, a.varier(Color("c4a06a")))
