@tool
class_name DeepwellDecor
extends Node3D
## Décor propre à Deepwell : bidonville, ville minière et gare. Complète VilleAccessoire.
## L'origine est au sol ; l'avant regarde +Z. Les objets longs s'étirent le long de X.

@export_enum("tente", "linge", "ferraille", "four", "chevalement", "terril", "poteau", "palissade", "muraille",
	"pompe", "rails", "train", "marquise", "lanterne", "wagonnet", "bordure_quai", "butoir", "tas_pierres",
	"bassine", "seau", "panneau_gare", "fleche", "cloture", "potager", "brasero", "citerne", "tas_bois", "banc_planche", "bordure_rue", "passage", "ardoise", "cageots",
	"outils", "borne", "abreuvoir", "journaux") var type: String = "tente": set = _set_type
@export var couleur: Color = Color("c9bfa4"): set = _set_couleur
## Longueur des objets qui s'étirent ; échelle des autres.
@export var longueur: float = 1.0: set = _set_longueur
## Texte d'un panneau, ou variante.
@export var contenu: String = ""
@export var graine: int = 1
@export var solide: bool = true

const A := preload("res://scripts/essais/ville/ville_atelier.gd")
const BOIS := Color("5a3f2c")
const BOIS_CLAIR := Color("8a6a4a")
const FER := Color("34363e")
const ROUILLE := Color("94614a")
const PIERRE := Color("b9b2a6")
const GRIS := Color("6e7078")
const LUMERITE := VilleAtelier.C_LUMERITE
const LINGE: Array[Color] = [Color("d8d0bc"), Color("8fa3b8"), Color("b8644a"), Color("6f8a5a"), Color("c9a64a"), Color("7a5a8a")]

var _b: VilleBatisseur
var _a: VilleAtelier
var _uni: ShaderMaterial
var _lueur: ShaderMaterial
var _alea: RandomNumberGenerator
var _emprise: Vector2
var _hauteur_obstacle: float = 1.5


func _ready() -> void:
	construire()


func construire() -> void:
	VilleBatisseur.vider(self)
	_b = VilleBatisseur.new()
	_uni = VilleMatieres.uni()
	_lueur = VilleMatieres.lueur()
	_alea = RandomNumberGenerator.new()
	_alea.seed = graine * 92821
	_a = VilleAtelier.new(_b, _alea, type in ["rails", "bordure_quai", "bordure_rue", "passage"])
	_emprise = Vector2.ZERO
	_hauteur_obstacle = 1.5
	call("_" + type)
	if not _b.vide():
		_b.poser_dans(self, type not in ["rails", "bordure_quai", "bordure_rue", "passage"])
	if solide and _emprise != Vector2.ZERO and not Engine.is_editor_hint():
		VilleBatisseur.obstacle(self, Vector3(0, _hauteur_obstacle / 2, 0), Vector3(_emprise.x, _hauteur_obstacle, _emprise.y))


func _bo(x: float, y: float, z: float, l: float, h: float, p: float, c: Color) -> void:
	_b.boite(_uni, x, y, z, l, h, p, c)


func _cy(x: float, y: float, z: float, r0: float, r1: float, h: float, c: Color, n: int = 8) -> void:
	_b.cylindre(_uni, x, y, z, r0, r1, h, c, n)


func _interne(n: Node) -> void:
	add_child(n, false, Node.INTERNAL_MODE_BACK)


func _lumiere(c: Color, force: float, portee: float, ou: Vector3) -> void:
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = force
	l.omni_range = portee
	l.position = ou
	_interne(l)


func _fumee(ou: Vector3, c: Color, quantite: int = 9, taille: float = 0.3) -> void:
	if Engine.is_editor_hint():
		return
	var f := VilleAccessoire.fumee(c, quantite, taille)
	f.position = ou
	_interne(f)


# --- bidonville ---

## Tente en toile : pans qui pendent, rabats ouverts, pièces cousues, cordes et piquets. longueur : profondeur.
func _tente() -> void:
	var l := 1.5
	var p := 1.6 * longueur
	var h := 1.05
	var c := couleur
	for s: int in [-1, 1]:
		_a.toile(func(u: float, v: float) -> Vector3:
			var creux := sin(v * PI) * (0.05 + 0.03 * sin(u * PI * 3.0))
			return Vector3(s * (lerpf(0.02, l / 2, v) - creux * 0.7), lerpf(h, 0.03, v) - creux, lerpf(-p / 2, p / 2, u)),
			6, 5, func(u: float) -> Color: return c.darkened(0.05 if int(u * 6) % 2 else 0.0))
		# pièces cousues
		for k: int in 2:
			var z := _alea.randf_range(-0.3, 0.3) * p
			var v := _alea.randf_range(0.35, 0.7)
			var q: Array[Vector3] = []
			for d: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var w := v + d.y * 0.09
				var zc := z + d.x * 0.12
				var creux := sin(w * PI) * (0.05 + 0.03 * sin((zc / p + 0.5) * PI * 3.0))
				q.append(Vector3(s * (lerpf(0.02, l / 2, w) - creux * 0.7 + 0.014), lerpf(h, 0.03, w) - creux + 0.012, zc))
			_a.feuille(A.TOILE, q, LINGE[(_alea.randi() + k) % LINGE.size()].lerp(c, 0.45))
		# rabat d'entrée retroussé
		_a.feuille(A.TOILE, [Vector3(s * l / 2, 0.02, p / 2), Vector3(s * 0.01, h, p / 2), Vector3(s * 0.05, h * 0.7, p / 2 + 0.03), Vector3(s * 0.3, 0.3, p / 2 + 0.07), Vector3(s * 0.38, 0.02, p / 2 + 0.05)], c.lightened(0.08))
		_a.piece(A.CUIR, s * 0.3, 0.32, p / 2 + 0.07, 0.07, 0.03, 0.03, Color("6a4630"))
		for z: float in [-p / 2, 0.0, p / 2]:
			var bout := Vector3(s * (l / 2 + 0.28), 0.04, z * 1.06)
			_a.corde(Vector3(s * l * 0.33, h * 0.38, z), bout, 0.01, 0.008, A.C_CORDE, 3)
			_a.barre(A.BOIS, bout + Vector3(s * 0.02, -0.04, 0), bout + Vector3(s * 0.05, 0.09, 0), 0.026, A.C_BOIS)
	_a.feuille(A.TOILE, [Vector3(l / 2, 0.02, -p / 2), Vector3(-l / 2, 0.02, -p / 2), Vector3(0, h, -p / 2)], c.darkened(0.05))
	# intérieur : ombre, paillasse et couverture
	_a.poly(A.UNI, [Vector3(-l / 2 + 0.1, 0.03, -p / 2 + 0.06), Vector3(l / 2 - 0.1, 0.03, -p / 2 + 0.06), Vector3(0, h - 0.08, -p / 2 + 0.06)], Color("2a221c"))
	_a.piece(A.PAILLE, 0.16, 0.0, 0.08, 0.42, 0.07, p * 0.75, Color("b89a5a"), 0.02)
	_a.piece(A.TOILE, 0.16, 0.05, 0.2, 0.44, 0.05, p * 0.45, LINGE[graine % LINGE.size()], 0.02)
	_a.tube(A.BOIS, Vector3(0, h + 0.015, -p / 2 - 0.16), Vector3(0, h + 0.015, p / 2 + 0.16), 0.022, 0.02, A.C_BOIS, 6)
	for s: int in [-1, 1]:
		_a.tube(A.BOIS, Vector3(0, 0, s * (p / 2 + 0.1)), Vector3(0, h + 0.08, s * (p / 2 + 0.1)), 0.026, 0.02, A.C_BOIS, 6)
		_a.cercle(A.TOILE, 0, h - 0.01, s * (p / 2 + 0.1), 0.022, 0.05, A.C_CORDE, 6, 0.014)
	if contenu != "":
		var t := Label3D.new()
		t.text = contenu
		t.font_size = 32
		t.pixel_size = 0.0045
		t.modulate = Color("f4ead0")
		t.outline_modulate = Color("2a1c14")
		t.outline_size = 8
		t.position = Vector3(0, h + 0.18, p / 2 + 0.1)
		t.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		_interne(t)
	_emprise = Vector2(l, p)


## Corde à linge entre deux perches : chemises, pantalons, draps, chaussettes. longueur : écart.
func _linge() -> void:
	var l := longueur
	for s: int in [-1, 1]:
		_a.tube(A.BOIS, Vector3(s * l / 2, 0, 0), Vector3(s * (l / 2 + 0.03), 1.3, 0), 0.03, 0.024, A.C_BOIS, 6)
		_a.barre(A.BOIS, Vector3(s * (l / 2 + 0.025), 1.1, -0.14), Vector3(s * (l / 2 + 0.025), 1.22, 0.14), 0.028, A.C_BOIS_SOMBRE)
		_a.cercle(A.TOILE, s * (l / 2 + 0.027), 1.18, 0, 0.026, 0.05, A.C_CORDE, 6, 0.012)
		for i: int in 3:
			_a.caillou(A.PIERRE, Vector3(s * l / 2 + cos(i * 2.1) * 0.07, 0.01, sin(i * 2.1) * 0.07), 0.045, Color("8f8a86"))
	var de := Vector3(-l / 2, 1.21, 0)
	var vers := Vector3(l / 2, 1.21, 0)
	var creux := minf(0.16, l * 0.05)
	_a.corde(de, vers, creux, 0.008, Color("d8d0bc"), 10)
	var x := -l / 2 + 0.2
	while x < l / 2 - 0.3:
		var large := _alea.randf_range(0.24, 0.42)
		var haut := _alea.randf_range(0.32, 0.5)
		var c: Color = LINGE[_alea.randi() % LINGE.size()]
		var y := VilleAtelier.sur_corde(de, vers, creux, (x + large / 2 + l / 2) / l).y
		var souffle := _alea.randf_range(0.03, 0.07)
		_a.pousser(Vector3(x + large / 2, y, 0))
		match _alea.randi() % 4:
			0:
				# chemise, pendue par le bas des épaules
				var d := large / 2
				_a.feuille(A.TOILE, [Vector3(-d * 0.6, 0, 0), Vector3(-d * 0.66, -haut, souffle), Vector3(d * 0.66, -haut, souffle * 0.6), Vector3(d * 0.6, 0, 0)], c)
				for s: int in [-1, 1]:
					_a.feuille(A.TOILE, [Vector3(s * d * 0.58, 0, 0), Vector3(s * d * 0.62, -haut * 0.34, souffle * 0.3), Vector3(s * d * 1.02, -haut * 0.62, souffle), Vector3(s * d * 1.22, -haut * 0.5, souffle)], c.darkened(0.07))
				_a.feuille(A.UNI, [Vector3(-0.035, 0.002, 0.004), Vector3(0, -0.07, 0.014), Vector3(0.035, 0.002, 0.004)], c.darkened(0.45))
				for k: int in 3:
					_a.piece(A.UNI, 0, -0.13 - k * haut * 0.24, souffle * (0.3 + k * 0.3) + 0.004, 0.012, 0.012, 0.008, c.lightened(0.5))
			1:
				# pantalon
				var d := large * 0.36
				_a.piece(A.TOILE, 0, -0.07, 0.004, d * 2, 0.07, 0.014, c.darkened(0.15))
				for s: int in [-1, 1]:
					_a.feuille(A.TOILE, [Vector3(s * 0.006, -0.06, 0), Vector3(s * 0.03, -haut * 1.1, souffle * (1.0 + s * 0.4)), Vector3(s * d * 1.05, -haut * 1.08, souffle * (1.0 + s * 0.4)), Vector3(s * d, -0.06, 0)], c.darkened(0.04 + s * 0.04))
			2:
				# chaussettes et mouchoir
				for k: int in 3:
					var xs := (k - 1) * large * 0.34
					var cs: Color = LINGE[(k + graine) % LINGE.size()]
					_a.feuille(A.TOILE, [Vector3(xs - 0.03, 0, 0), Vector3(xs - 0.03, -0.17, 0.02), Vector3(xs + 0.065, -0.2, 0.03), Vector3(xs + 0.07, -0.155, 0.03), Vector3(xs + 0.03, -0.13, 0.015), Vector3(xs + 0.03, 0, 0)], cs)
					_a.piece(A.TOILE, xs, -0.03, 0.002, 0.064, 0.026, 0.012, cs.lightened(0.4))
			_:
				# drap qui ondule, avec sa bande
				_a.toile(func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * large, -v * haut, sin(u * TAU * 1.5 + v) * 0.025 * v + souffle * v),
					6, 3, func(u: float) -> Color: return c.lightened(0.25) if int(u * 6) in [1, 4] else c)
		for s: int in [-1, 1]:
			_a.piece(A.BOIS, s * large * 0.27, -0.035, 0.006, 0.016, 0.06, 0.024, A.C_BOIS_CLAIR.lightened(0.2))
		_a.tirer()
		x += large + _alea.randf_range(0.08, 0.2)
	solide = false


## Tas de ferraille : tôles ondulées, bidons, engrenages, roues, tuyaux, ressorts.
func _ferraille() -> void:
	var e := longueur
	_a.tas(A.TERRE, Vector3.ZERO, 0.76 * e, 0.54 * e, 0.3 * e, Color("5b5352"), false, 12)
	for i: int in 24:
		var x := _alea.randf_range(-0.72, 0.72) * e
		var z := _alea.randf_range(-0.48, 0.48) * e
		var y := maxf(0.02, 0.34 * e * (1.0 - pow(minf(Vector2(x / 0.88, z / 0.66).length() / e, 1.0), 1.5)))
		var c: Color = [ROUILLE, Color("7b818d"), Color("8f8a84"), Color("5d7a68"), Color("5c6f8a")][_alea.randi() % 5]
		match i % 8:
			0, 4:
				# tôle ondulée tordue
				_a.pousser(Vector3(x, y + 0.08 * e, z), Vector3(_alea.randf_range(-0.7, 0.7), _alea.randf() * TAU, _alea.randf_range(-0.6, 0.6)))
				var large := _alea.randf_range(0.45, 0.7) * e
				var prof := _alea.randf_range(0.35, 0.55) * e
				_a.toile(func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * large, sin(u * TAU * 3.0) * 0.016 + (v - 0.5) * (v - 0.5) * 0.12 * e, (v - 0.5) * prof),
					12, 2, func(_u: float) -> Color: return c.lightened(0.12), A.ROUILLE)
				_a.tirer()
			1:
				# bidon cabossé
				_a.pousser(Vector3(x, y, z), Vector3(_alea.randf_range(-0.5, 0.9), _alea.randf() * TAU, _alea.randf_range(-0.4, 0.4)))
				var r := 0.15 * e
				_a.tour(A.ROUILLE, Vector3.ZERO, [Vector2(0, 0), Vector2(r, 0), Vector2(r, r), Vector2(r * 1.07, r * 1.05), Vector2(r, r * 1.1), Vector2(r, r * 1.9), Vector2(r * 1.07, r * 1.95), Vector2(r, r * 2.0), Vector2(r, r * 2.8), Vector2(r * 0.9, r * 2.8), Vector2(r * 0.9, r * 2.2), Vector2(0, r * 2.2)], c, 10, false, 0.03)
				_a.tirer()
			2:
				# roue de wagonnet
				_a.pousser(Vector3(x, y + 0.12 * e, z), Vector3(_alea.randf_range(-1.2, -0.4), _alea.randf() * TAU, 0))
				_a.roue_fer(Vector3.ZERO, 0.17 * e, 1, ROUILLE.darkened(0.1), 6)
				_a.tirer()
			3, 7:
				# tuyau à collerettes
				_a.pousser(Vector3(x, y + 0.06 * e, z), Vector3(_alea.randf_range(-0.3, 0.5), _alea.randf() * TAU, 0))
				var demi := _alea.randf_range(0.25, 0.42) * e
				_a.tube(A.ROUILLE, Vector3(0, 0, -demi), Vector3(0, 0, demi), 0.035 * e, 0.035 * e, c, 8, false)
				for s: int in [-1, 1]:
					_a.tube(A.METAL, Vector3(0, 0, s * demi - 0.012), Vector3(0, 0, s * demi + 0.012), 0.055 * e, 0.055 * e, c.darkened(0.2), 8)
					_a.tube(A.UNI, Vector3(0, 0, s * (demi + 0.0125)), Vector3(0, 0, s * (demi + 0.0135)), 0.03 * e, 0.03 * e, Color("17171c"), 8)
				_a.tirer()
			5:
				# engrenage
				_a.pousser(Vector3(x, y + 0.09 * e, z), Vector3(_alea.randf_range(-0.9, 0.9), _alea.randf() * TAU, 0.3))
				var r := 0.14 * e
				_a.tour(A.METAL, Vector3.ZERO, [Vector2(r * 0.35, 0), Vector2(r, 0), Vector2(r, 0.035), Vector2(r * 0.35, 0.035), Vector2(r * 0.35, 0)], c, 12)
				for k: int in 10:
					var a := TAU * k / 10
					_a.pousser(Vector3(sin(a) * r * 1.07, 0.002, cos(a) * r * 1.07), Vector3(0, a, 0))
					_a.piece(A.METAL, 0, 0, 0, r * 0.28, 0.03, r * 0.26, c.darkened(0.1))
					_a.tirer()
				_a.tirer()
			6:
				# ressort
				_a.pousser(Vector3(x, y, z), Vector3(_alea.randf_range(-0.8, 0.8), 0, _alea.randf_range(-0.8, 0.8)))
				var pts: Array[Vector3] = []
				for k: int in 29:
					var a := TAU * k / 7.0
					pts.append(Vector3(cos(a) * 0.055, k * 0.011, sin(a) * 0.055) * e)
				_a.fil(A.METAL, pts, 0.01 * e, A.C_ACIER.darkened(0.2), 3)
				_a.tirer()
	for i: int in 18:
		var a := _alea.randf() * TAU
		_a.caillou(A.ROUILLE, Vector3(cos(a) * 0.76 * e, 0.02, sin(a) * 0.55 * e), _alea.randf_range(0.025, 0.05), _a.varier(ROUILLE))
	_emprise = Vector2(1.7, 1.2) * e


## Four de briques rond avec sa cheminée, braises et fumée (forge du bidonville).
func _four() -> void:
	var brique := Color("a8705c")
	# assises de briques une à une, resserrées vers le haut
	for rang: int in 9:
		var y := rang * 0.115
		var r := 0.6 if rang < 6 else 0.6 - (rang - 5) * 0.105
		var n := 15 if rang < 6 else 15 - (rang - 5) * 3
		for i: int in n:
			var a := TAU * (i + 0.5 * (rang % 2)) / n
			if rang in [1, 2, 3] and absf(angle_difference(a, 0.0)) < 0.38:
				continue
			_a.pousser(Vector3(sin(a) * r, y, cos(a) * r), Vector3(0, a, 0))
			_a.piece(A.PIERRE, 0, 0, 0, TAU * r / n - 0.012, 0.106, 0.15, _a.varier(brique, 0.16))
			_a.tirer()
	_a.tour(A.TERRE, Vector3.ZERO, [Vector2(0.56, 0), Vector2(0.56, 0.68), Vector2(0.3, 0.98), Vector2(0, 1.05)], Color("5a4038"), 12)
	_b.boite(_lueur, 0, 0.12, 0.5, 0.42, 0.34, 0.1, Color("ff7a2c"))
	for i: int in 6:
		_a.caillou(A.ROCHE, Vector3(-0.15 + i * 0.06, 0.14, 0.57), 0.035, Color("34323a"))
	# linteau, plaque de fer, porte ouverte
	_a.piece(A.PIERRE, 0, 0.46, 0.6, 0.62, 0.09, 0.15, Color("8a8c96"), 0.015)
	_a.piece(A.PIERRE, 0, 0.0, 0.66, 0.6, 0.11, 0.2, Color("8a8c96"), 0.015)
	_a.pousser(Vector3(0.27, 0.12, 0.66), Vector3(0, -0.5, 0))
	_a.piece(A.ROUILLE, 0.14, 0, 0, 0.27, 0.33, 0.02, Color("5c5a62"))
	for y: float in [0.05, 0.25]:
		_a.piece(A.METAL, 0.12, y, 0.012, 0.22, 0.03, 0.01, FER)
	_a.boule(A.METAL, 0.25, 0.17, 0.02, 0.016, A.C_LAITON, 6)
	_a.tirer()
	_a.tour(A.ROUILLE, Vector3(0.28, 0.85, -0.2), [Vector2(0.11, 0), Vector2(0.1, 0.5), Vector2(0.115, 0.51), Vector2(0.115, 0.56), Vector2(0.1, 0.57), Vector2(0.095, 1.25)], Color("5a5860"), 8)
	_a.tour(A.METAL, Vector3(0.28, 2.16, -0.2), [Vector2(0.17, 0), Vector2(0.04, 0.09), Vector2(0, 0.1)], Color("3a3a42"), 8)
	for i: int in 3:
		var a := TAU * i / 3
		_a.barre(A.METAL, Vector3(0.28 + sin(a) * 0.09, 2.08, -0.2 + cos(a) * 0.09), Vector3(0.28 + sin(a) * 0.13, 2.18, -0.2 + cos(a) * 0.13), 0.012, FER)
	_fumee(Vector3(0.28, 2.3, -0.2), Color(0.55, 0.55, 0.58, 0.6), 12, 0.4)
	_lumiere(Color("ff9a4a"), 1.2, 3.0, Vector3(0, 0.4, 0.9))
	# tas de bois et pelle à cendres
	_a.pousser(Vector3(-0.95, 0, -0.1), Vector3(0, PI / 2, 0))
	for i: int in 9:
		var rang := 0 if i < 4 else (1 if i < 7 else 2)
		var k := i - [0, 4, 7][rang] as int
		_a.buche(Vector3(-0.21 + k * 0.14 + rang * 0.07, 0.066 + rang * 0.118, 0), 0.55, 0.066, _a.varier(A.C_BOIS, 0.15))
	_a.tirer()
	_a.pousser(Vector3(0.62, 0.03, 0.42), Vector3(-0.28, -0.8, 0.1))
	_a.pelle(A.C_BOIS, Color("6c717c"))
	_a.tirer()
	_emprise = Vector2(1.3, 1.3)


## Chevalement de mine : treillis, molettes à rayons, câbles, bâtiment de machine. Décor lointain.
func _chevalement() -> void:
	var e := longueur
	var h := 6.5 * e
	var c := Color("57504f")
	var coin := func(k: int, y: float) -> Vector3:
		var demi := lerpf(1.1, 0.35, y / h) * e
		return Vector3(demi if k in [0, 1] else -demi, y, demi if k in [0, 3] else -demi)
	for k: int in 4:
		_a.barre(A.ROUILLE, coin.call(k, 0.0), coin.call(k, h), 0.16 * e, c)
		var pied: Vector3 = coin.call(k, 0.0)
		_a.piece(A.PIERRE, pied.x, 0, pied.z, 0.5 * e, 0.28 * e, 0.5 * e, Color("8a8a90"), 0.05 * e)
	for i: int in 6:
		var y0 := h * i / 6.0 + 0.1 * e
		var y1 := h * (i + 1) / 6.0
		for k: int in 4:
			_a.barre(A.ROUILLE, coin.call(k, y1), coin.call((k + 1) % 4, y1), 0.08 * e, c.lightened(0.05))
			_a.barre(A.ROUILLE, coin.call(k, y0), coin.call((k + 1) % 4, y1), 0.055 * e, c)
			_a.barre(A.ROUILLE, coin.call((k + 1) % 4, y0), coin.call(k, y1), 0.055 * e, c)
	# plate-forme, garde-corps, molettes
	_a.piece(A.PLANCHES, 0, h, 0, 1.5 * e, 0.1 * e, 1.5 * e, Color("6a4e3a"))
	for s: int in [-1, 1]:
		for y: float in [0.28, 0.5]:
			_a.barre(A.METAL, Vector3(-0.72 * e, h + y * e, s * 0.72 * e), Vector3(0.72 * e, h + y * e, s * 0.72 * e), 0.04 * e, FER)
			_a.barre(A.METAL, Vector3(s * 0.72 * e, h + y * e, -0.72 * e), Vector3(s * 0.72 * e, h + y * e, 0.72 * e), 0.04 * e, FER)
		for k: int in 4:
			_a.barre(A.METAL, Vector3((-0.72 + k * 0.48) * e, h, s * 0.72 * e), Vector3((-0.72 + k * 0.48) * e, h + 0.5 * e, s * 0.72 * e), 0.04 * e, FER)
		_a.pousser(Vector3(s * 0.25 * e, h + 0.72 * e, 0), Vector3(0, PI / 2, 0), 3.4 * e)
		_a.roue_fer(Vector3.ZERO, 0.18, 1, Color("6a6268"), 8)
		_a.tirer()
		for z: int in [-1, 1]:
			_a.barre(A.ROUILLE, Vector3(s * 0.25 * e, h, z * 0.45 * e), Vector3(s * 0.25 * e, h + 0.72 * e, 0), 0.07 * e, c)
		_a.tube(A.METAL, Vector3(s * 0.25 * e, h + 0.72 * e, 0.6 * e), Vector3(s * 0.25 * e, 1.9 * e, 2.6 * e), 0.02 * e, 0.02 * e, Color("2a2a30"), 4)
		_a.tube(A.METAL, Vector3(s * 0.25 * e, h + 0.72 * e, -0.3 * e), Vector3(s * 0.25 * e, 0, -0.3 * e), 0.02 * e, 0.02 * e, Color("2a2a30"), 4)
	# bâtiment de la machine
	_a.piece(A.PIERRE, 0, 0, 2.6 * e, 2.7 * e, 0.3 * e, 2.3 * e, Color("7a7a82"), 0.04 * e)
	_b.boite(VilleMatieres.texture("wall_planches"), 0, 0.3 * e, 2.6 * e, 2.6 * e, 1.9 * e, 2.2 * e, Color(0.85, 0.78, 0.74))
	for sx: int in [-1, 1]:
		for sz: int in [-1, 1]:
			_a.piece(A.BOIS, sx * 1.3 * e, 0.25 * e, (2.6 + sz * 1.1) * e, 0.14 * e, 1.95 * e, 0.14 * e, A.C_BOIS_SOMBRE)
	_b.repere = Transform3D(Basis.IDENTITY, Vector3(0, 0, 2.6 * e))
	_b.tronc(VilleMatieres.texture("roof_tole_rouille"), 2.2 * e, 2.9 * e, 3.0 * e, 2.6 * e, 2.9 * e, 0.1)
	_b.repere = Transform3D.IDENTITY
	_b.boite(_lueur, 0, 1.1 * e, 3.71 * e, 0.6 * e, 0.5 * e, 0.02, LUMERITE)
	for x: float in [-0.3, 0.0, 0.3]:
		_a.piece(A.BOIS, x * e, 1.08 * e, 3.73 * e, 0.05 * e, 0.54 * e, 0.04 * e, A.C_BOIS_SOMBRE)
	for y: float in [1.05, 1.6]:
		_a.piece(A.BOIS, 0, y * e, 3.73 * e, 0.72 * e, 0.06 * e, 0.05 * e, A.C_BOIS_SOMBRE)
	_a.tour(A.ROUILLE, Vector3(0.8 * e, 2.2 * e, 2.6 * e), [Vector2(0.17 * e, 0), Vector2(0.14 * e, 0.85 * e), Vector2(0.19 * e, 0.87 * e), Vector2(0.19 * e, 0.97 * e), Vector2(0, 0.97 * e)], c, 9)
	_fumee(Vector3(0.8 * e, 3.2 * e, 2.6 * e), Color(0.5, 0.5, 0.52, 0.55), 10, 0.7)
	_emprise = Vector2(2.6, 6.0) * e
	_hauteur_obstacle = 3.0


## Terril : colline grise de pierre épuisée, ravinée, avec ses blocs roulés. Décor lointain.
func _terril() -> void:
	# modelé au quart de sa taille, puis agrandi : gros pixels, comme il sied au lointain
	_a.pousser(Vector3.ZERO, Vector3.ZERO, 4.0 * longueur)
	var niveaux: Array[Vector2] = [Vector2(1.55, 0), Vector2(1.4, 0.13), Vector2(1.18, 0.36), Vector2(0.94, 0.62), Vector2(0.68, 0.86), Vector2(0.4, 1.08), Vector2(0.15, 1.24)]
	var n := 20
	var ravines: Array[float] = []
	for i: int in n:
		ravines.append(_alea.randf_range(0.86, 1.02) if i % 2 else _alea.randf_range(0.98, 1.1))
	var rangs: Array[PackedVector3Array] = []
	for k: int in niveaux.size():
		var rang := PackedVector3Array()
		for i: int in n:
			var a := TAU * i / n
			var r := niveaux[k].x * ravines[i] * _alea.randf_range(0.96, 1.04)
			rang.append(Vector3(sin(a) * r, niveaux[k].y * (1.0 if k == 0 else _alea.randf_range(0.94, 1.06)), cos(a) * r))
		rangs.append(rang)
	for k: int in niveaux.size() - 1:
		var base := Color("6c6c76").lerp(Color("85858f"), float(k) / niveaux.size())
		for i: int in n:
			var j := (i + 1) % n
			_a.poly(A.ROCHE, [rangs[k][i], rangs[k][j], rangs[k + 1][j]], _a.varier(base, 0.09))
			_a.poly(A.ROCHE, [rangs[k][i], rangs[k + 1][j], rangs[k + 1][i]], _a.varier(base, 0.09))
	for i: int in n:
		_a.poly(A.ROCHE, [rangs[-1][i], rangs[-1][(i + 1) % n], Vector3(0, 1.3, 0)], Color("8a8a94"))
	for i: int in 44:
		var a := _alea.randf() * TAU
		var t := pow(_alea.randf(), 2.0) * 0.8
		_a.caillou(A.ROCHE, Vector3(sin(a) * lerpf(1.52, 0.25, t), lerpf(0.02, 1.15, t), cos(a) * lerpf(1.52, 0.25, t)), _alea.randf_range(0.035, 0.1) * (1.0 - t * 0.5), _a.varier(Color("7c7c86"), 0.12))
	_a.tirer()
	_emprise = Vector2(9.0, 9.0) * longueur
	_hauteur_obstacle = 3.0


## Poteau d'entraînement : pieu entaillé, bourrage de corde, bras de bois et sciure au pied.
func _poteau() -> void:
	_a.tour(A.BOIS, Vector3.ZERO, [Vector2(0.075, 0), Vector2(0.07, 0.5), Vector2(0.066, 1.12), Vector2(0.04, 1.19), Vector2(0, 1.2)], A.C_BOIS, 8, true)
	# corde enroulée, tour par tour
	for i: int in 9:
		_a.cercle(A.TOILE, 0, 0.5 + i * 0.033, 0, 0.066, 0.03, _a.varier(A.C_CORDE, 0.1), 9, 0.02)
	_a.tube(A.BOIS, Vector3(-0.33, 0.87, 0), Vector3(0.33, 0.87, 0), 0.032, 0.032, A.C_BOIS_CLAIR, 7)
	_a.tube(A.BOIS, Vector3(0, 0.4, 0.03), Vector3(0.05, 0.37, 0.33), 0.028, 0.024, A.C_BOIS_CLAIR, 7)
	for s: int in [-1, 1]:
		_a.tube(A.CUIR, Vector3(s * 0.22, 0.87, 0), Vector3(s * 0.33, 0.87, 0), 0.045, 0.045, Color("7a4634"), 7)
	# entailles de lame
	for i: int in 5:
		_a.pousser(Vector3(_alea.randf_range(-0.02, 0.02), 0.95 + i * 0.035, 0.064), Vector3(0, 0, _alea.randf_range(-0.7, 0.7)))
		_a.piece(A.UNI, 0, 0, 0, 0.07, 0.008, 0.012, Color("d9b07a"))
		_a.tirer()
	for i: int in 5:
		var a := TAU * i / 5
		_a.caillou(A.PIERRE, Vector3(cos(a) * 0.12, 0.01, sin(a) * 0.12), 0.05, _a.varier(Color("8a8480")))
	for i: int in 8:
		_a.pousser(Vector3(_alea.randf_range(-0.28, 0.28), 0.004, _alea.randf_range(0.08, 0.34)), Vector3(0, _alea.randf() * TAU, 0))
		_a.piece(A.BOIS, 0, 0, 0, 0.055, 0.008, 0.02, Color("d2a873"))
		_a.tirer()
	_emprise = Vector2(0.3, 0.3)


## Palissade de planches de hauteurs inégales, longueur le long de X.
func _palissade() -> void:
	var l := longueur
	var n := maxi(1, int(l / 0.17))
	for i: int in n:
		var x := -l / 2 + l * (i + 0.5) / n
		var h := _alea.randf_range(0.76, 1.0)
		var w := l / n / 2 - 0.008
		var c := _a.varier(A.C_BOIS_CLAIR.darkened(0.12), 0.18)
		_a.pousser(Vector3(x, 0, 0), Vector3(0, 0, _alea.randf_range(-0.025, 0.025)))
		_a.piece(A.BOIS, 0, 0, 0, w * 2, h, 0.03, c)
		for z: int in [-1, 1]:
			_a.poly(A.BOIS, [Vector3(-w, h, z * 0.015), Vector3(w, h, z * 0.015), Vector3(0, h + 0.07, z * 0.015)], c, Vector3.UP, Vector3(0, 0, z))
		for s: int in [-1, 1]:
			_a.poly(A.BOIS, [Vector3(s * w, h, 0.015), Vector3(s * w, h, -0.015), Vector3(0, h + 0.07, -0.015), Vector3(0, h + 0.07, 0.015)], c.lightened(0.15), Vector3.UP, Vector3(s, 1, 0))
		for y: float in [0.27, 0.72]:
			_a.piece(A.METAL, 0, y, 0.018, 0.014, 0.014, 0.008, FER)
		_a.tirer()
	for y: float in [0.25, 0.7]:
		_a.piece(A.BOIS, 0, y, -0.035, l, 0.07, 0.035, A.C_BOIS_SOMBRE)
	_emprise = Vector2(l, 0.12)


## Mur qui sépare le bidonville de la ville : pierre, contreforts, pointes de fer, longueur le long de X.
func _muraille() -> void:
	var l := longueur
	var h := 2.6
	_b.boite(VilleMatieres.texture("wall_stone"), 0, 0, 0, l, h, 0.7, Color(0.78, 0.78, 0.8))
	# soubassement et couronnement en blocs taillés
	var blocs := maxi(1, roundi(l / 0.7))
	for i: int in blocs:
		var x := -l / 2 + l * (i + 0.5) / blocs
		_a.piece(A.PIERRE, x, 0, 0, l / blocs - 0.015, 0.34 + _alea.randf() * 0.05, 0.84, _a.varier(Color("80828c"), 0.1), 0.03)
		_a.piece(A.PIERRE, x, h, 0, l / blocs - 0.012, 0.15, 0.88, _a.varier(PIERRE.darkened(0.15), 0.07), 0.025)
	var contreforts := maxi(1, int(l / 3.2))
	for i: int in contreforts:
		var x := -l / 2 + l * (i + 0.5) / contreforts
		for s: int in [-1, 1]:
			for k: int in 5:
				_a.piece(A.PIERRE, x, k * 0.42, s * (0.43 - k * 0.022), (0.78 if k % 2 else 0.66) - k * 0.03, 0.41, 0.3, _a.varier(Color("8a8c98"), 0.08), 0.028)
			_a.piece(A.PIERRE, x, 2.1, s * 0.34, 0.66, 0.09, 0.34, PIERRE.darkened(0.15), 0.025)
	var n := int(l / 0.25)
	for i: int in n:
		var x := -l / 2 + l * (i + 0.5) / n
		_a.piece(A.METAL, x, h + 0.14, 0, 0.026, 0.3, 0.026, FER)
		_a.tour(A.METAL, Vector3(x, h + 0.43, 0), [Vector2(0.014, 0), Vector2(0.034, 0.04), Vector2(0, 0.15)], FER.lightened(0.15), 4)
	for y: float in [0.22, 0.38]:
		_a.piece(A.METAL, 0, h + y, 0, l, 0.03, 0.035, FER)
	_emprise = Vector2(l, 0.75)
	_hauteur_obstacle = 3.0


## Pompe à eau en fonte : fût cannelé, bec courbe, levier, seau sur sa grille.
func _pompe() -> void:
	var c := Color("3d5a4c")
	_a.piece(A.PIERRE, 0, 0, 0.05, 0.74, 0.06, 0.8, PIERRE, 0.015)
	_a.piece(A.UNI, 0, 0.058, 0.33, 0.34, 0.006, 0.26, Color("23252c"))
	for i: int in 5:
		_a.piece(A.METAL, -0.13 + i * 0.065, 0.06, 0.33, 0.022, 0.012, 0.27, FER)
	_a.tour(A.METAL, Vector3(0, 0.06, 0), [Vector2(0.16, 0), Vector2(0.16, 0.035), Vector2(0.11, 0.06), Vector2(0.085, 0.1), Vector2(0.075, 0.6), Vector2(0.1, 0.63), Vector2(0.1, 0.68), Vector2(0.085, 0.7), Vector2(0.085, 0.86), Vector2(0.115, 0.88), Vector2(0.1, 0.94), Vector2(0.04, 1.0), Vector2(0, 1.0)], c, 10)
	for i: int in 8:
		var a := TAU * i / 8
		_a.barre(A.METAL, Vector3(sin(a) * 0.084, 0.17, cos(a) * 0.084), Vector3(sin(a) * 0.076, 0.64, cos(a) * 0.076), 0.016, c.lightened(0.12))
	for y: float in [0.7, 0.95]:
		_a.cercle(A.METAL, 0, y, 0, 0.088 if y < 0.9 else 0.1, 0.02, A.C_LAITON, 10)
	_a.boule(A.METAL, 0, 1.08, 0, 0.035, A.C_LAITON, 7)
	_a.fil(A.METAL, [Vector3(0, 0.8, 0.07), Vector3(0, 0.83, 0.18), Vector3(0, 0.81, 0.27), Vector3(0, 0.74, 0.32), Vector3(0, 0.66, 0.325)], 0.032, c.lightened(0.08), 7)
	_a.cercle(A.METAL, 0, 0.65, 0.325, 0.03, 0.03, A.C_LAITON, 8)
	# levier à contrepoids
	_a.barre(A.METAL, Vector3(0, 0.95, -0.02), Vector3(0, 1.02, -0.14), 0.035, c)
	_a.fil(A.METAL, [Vector3(0, 1.1, 0.0), Vector3(0, 1.03, -0.14), Vector3(0, 0.9, -0.3), Vector3(0, 0.66, -0.4), Vector3(0, 0.52, -0.4)], 0.015, FER, 5)
	_a.boule(A.METAL, 0, 0.5, -0.4, 0.035, A.C_LAITON, 7)
	_a.tube(A.UNI, Vector3(0, 0.655, 0.325), Vector3(0, 0.3, 0.325), 0.009, 0.006, Color("a8d4ea"), 4)
	_a.pousser(Vector3(0, 0.072, 0.33))
	_a.seau()
	_a.tirer()
	_b.dalle(VilleMatieres.eau(), 0, 0.27, 0.33, 0.18, 0.18)
	_emprise = Vector2(0.5, 0.5)


## Voie ferrée : ballast, traverses tirefonnées, deux rails à champignon. longueur le long de X.
func _rails() -> void:
	var l := longueur
	_b.dalle(VilleMatieres.sol("floor_stone_sand_random"), 0, 0.012, 0, l, 1.5, Color(0.55, 0.53, 0.52), Vector2(l, 1.5))
	var n := int(l / 0.45)
	for i: int in n:
		var x := -l / 2 + (i + 0.5) * l / n
		_a.piece(A.BOIS, x, 0.012, 0, 0.17, 0.05, _alea.randf_range(1.24, 1.36), _a.varier(A.C_BOIS_SOMBRE.lightened(0.1), 0.15))
		for s: int in [-1, 1]:
			_a.piece(A.METAL, x, 0.062, s * 0.43, 0.13, 0.012, 0.17, FER)
			for z: int in [-1, 1]:
				_a.piece(A.METAL, x, 0.07, s * 0.43 + z * 0.06, 0.025, 0.02, 0.025, Color("6c717c"))
	for s: int in [-1, 1]:
		_a.piece(A.ROUILLE, 0, 0.072, s * 0.43, l, 0.012, 0.085, Color("7a6a64"))
		_a.piece(A.ROUILLE, 0, 0.08, s * 0.43, l, 0.035, 0.022, Color("7a6a64"))
		_a.piece(A.METAL, 0, 0.11, s * 0.43, l, 0.022, 0.05, A.C_ACIER)
	for i: int in int(l * 5.0):
		var z := _alea.randf_range(0.5, 0.74) * (1 if i % 2 else -1)
		_a.caillou(A.PIERRE, Vector3(_alea.randf_range(-l / 2, l / 2), 0.02, z), _alea.randf_range(0.025, 0.045), _a.varier(Color("8c8884"), 0.14))
	solide = false


## Train arrêté : locomotive à Lumérite et wagons ; longueur = nombre de wagons. Le wagon gris
## (contenu « gris ») est celui des porteurs de permis.
func _train() -> void:
	var nb := maxi(1, int(longueur))
	# les roues portent sur le champignon des rails
	_a.pousser(Vector3(0, 0.1, 0))
	_locomotive()
	var x := -2.2
	for i: int in nb:
		x -= 2.0
		_a.pousser(Vector3(x, 0, 0))
		_wagon(i, contenu == "gris" and i == nb - 1)
		_a.tirer()
		x -= 2.0
	_a.tirer()
	_emprise = Vector2(0, 0)
	if solide and not Engine.is_editor_hint():
		var centre := (2.0 + x) / 2
		VilleBatisseur.obstacle(self, Vector3(centre, 0.8, 0), Vector3(2.0 - x, 1.6, 1.1))


## Marquise de quai : colonnes de fonte, consoles ajourées, verrière et lambrequin. longueur le long de X.
func _marquise() -> void:
	var l := longueur
	var h := 2.3
	var c := Color("3d5a4c")
	var n := maxi(2, int(l / 3.0))
	for i: int in n + 1:
		var x := -l / 2 + l * i / n
		_a.piece(A.PIERRE, x, 0, 0.9, 0.24, 0.08, 0.24, PIERRE, 0.015)
		_a.tour(A.METAL, Vector3(x, 0.08, 0.9), [Vector2(0.095, 0), Vector2(0.095, 0.08), Vector2(0.065, 0.12), Vector2(0.07, 0.3), Vector2(0.05, 0.34), Vector2(0.042, h - 0.42), Vector2(0.065, h - 0.38), Vector2(0.085, h - 0.3), Vector2(0.085, h - 0.25)], c, 9)
		for y: float in [0.42, h - 0.34]:
			_a.cercle(A.METAL, x, y, 0.9, 0.05 if y < 1.0 else 0.06, 0.03, A.C_LAITON, 9)
		# ferme et consoles en volute
		_a.barre(A.METAL, Vector3(x, h - 0.1, 1.28), Vector3(x, h + 0.3, -0.88), 0.055, c)
		_a.barre(A.METAL, Vector3(x, h - 0.2, 0.9), Vector3(x, h - 0.2, -0.85), 0.045, c)
		for k: int in 4:
			_a.barre(A.METAL, Vector3(x, h - 0.2, 0.7 - k * 0.42), Vector3(x, h + (0.02 + k * 0.08), 0.5 - k * 0.42), 0.024, c)
		_a.pousser(Vector3(x, h - 0.45, 0.9), Vector3(0, PI / 2, 0))
		_a.anse(A.METAL, Vector3(-0.28, 0.0, 0), 0.26, 0, PI / 2, 0.018, c, 7)
		_a.anse(A.METAL, Vector3(0.28, 0.0, 0), 0.26, PI / 2, PI, 0.018, c, 7)
		_a.anse(A.METAL, Vector3(0.13, 0.13, 0), 0.055, 0, TAU, 0.011, c, 8)
		_a.anse(A.METAL, Vector3(-0.13, 0.13, 0), 0.055, 0, TAU, 0.011, c, 8)
		_a.tirer()
		if solide and not Engine.is_editor_hint():
			VilleBatisseur.obstacle(self, Vector3(x, 0.6, 0.9), Vector3(0.18, 1.2, 0.18))
	_b.quad(VilleMatieres.texture("roof_tole_center"), Vector3(-l / 2, h - 0.05, 1.3), Vector3(l / 2, h - 0.05, 1.3), Vector3(l / 2, h + 0.35, -0.9), Vector3(-l / 2, h + 0.35, -0.9), Color(0.75, 0.82, 0.85), Vector2(l, 2.3))
	# nervures et panneaux de verre
	var travees := maxi(1, int(l / 0.75))
	for i: int in travees + 1:
		var x := -l / 2 + l * i / travees
		_a.barre(A.METAL, Vector3(x, h - 0.035, 1.3), Vector3(x, h + 0.365, -0.9), 0.035, c.lightened(0.1))
		if i < travees and i % 3 == 1:
			var x1 := x + l / travees
			_a.poly(A.UNI, [Vector3(x, h + 0.085, 0.65), Vector3(x1, h + 0.085, 0.65), Vector3(x1, h + 0.285, -0.45), Vector3(x, h + 0.285, -0.45)], Color("6d98a6"), Vector3.RIGHT, Vector3.UP)
	for z: Vector2 in [Vector2(0.65, 0.09), Vector2(-0.45, 0.29)]:
		_a.barre(A.METAL, Vector3(-l / 2, h + z.y, z.x), Vector3(l / 2, h + z.y, z.x), 0.03, c.lightened(0.1))
	_a.piece(A.METAL, 0, h - 0.17, 1.3, l + 0.1, 0.14, 0.05, c, 0.01)
	_a.piece(A.METAL, 0, h - 0.045, 1.31, l + 0.12, 0.03, 0.07, A.C_LAITON)
	_a.piece(A.METAL, 0, h + 0.34, -0.9, l + 0.06, 0.05, 0.08, c)
	for i: int in int(l / 0.2):
		# lambrequin en lancettes
		var x := -l / 2 + 0.1 + i * 0.2
		_a.feuille(A.METAL, [Vector3(x - 0.085, h - 0.17, 1.31), Vector3(x - 0.085, h - 0.24, 1.31), Vector3(x, h - 0.31, 1.31), Vector3(x + 0.085, h - 0.24, 1.31), Vector3(x + 0.085, h - 0.17, 1.31)], Color("e0d8bf"))
		_a.piece(A.METAL, x, h - 0.235, 1.315, 0.03, 0.03, 0.012, c)
	solide = false


## Lanterne de fer sur perche de bois, tenue par une console et une chaîne.
func _lanterne() -> void:
	_a.tube(A.BOIS, Vector3.ZERO, Vector3(0.0, 1.66, 0), 0.042, 0.03, A.C_BOIS, 7)
	_a.barre(A.BOIS, Vector3(-0.07, 1.55, 0), Vector3(0.36, 1.57, 0), 0.036, A.C_BOIS_SOMBRE)
	_a.barre(A.BOIS, Vector3(0.0, 1.32, 0), Vector3(0.2, 1.55, 0), 0.026, A.C_BOIS_SOMBRE)
	_a.cercle(A.TOILE, 0, 1.5, 0, 0.032, 0.09, A.C_CORDE, 7, 0.014)
	for i: int in 3:
		_a.caillou(A.PIERRE, Vector3(cos(i * 2.1) * 0.075, 0.01, sin(i * 2.1) * 0.075), 0.05, _a.varier(Color("8a8480")))
	_a.anse(A.METAL, Vector3(0.3, 1.52, 0), 0.025, 0, TAU, 0.006, FER, 6)
	var y := 1.24
	_a.piece(A.METAL, 0.3, y, 0, 0.13, 0.025, 0.13, FER, 0.006)
	_b.boite(_lueur, 0.3, y + 0.025, 0, 0.085, 0.14, 0.085, Color("ffc76a"))
	for sx: int in [-1, 1]:
		for sz: int in [-1, 1]:
			_a.piece(A.METAL, 0.3 + sx * 0.05, y + 0.02, sz * 0.05, 0.014, 0.15, 0.014, FER)
	_a.piece(A.METAL, 0.3, y + 0.09, 0, 0.112, 0.01, 0.112, FER)
	_a.tour(A.METAL, Vector3(0.3, y + 0.165, 0), [Vector2(0.1, 0), Vector2(0.085, 0.02), Vector2(0.03, 0.065), Vector2(0.03, 0.085), Vector2(0, 0.09)], FER, 4)
	_lumiere(Color("ffc27a"), 0.7, 3.2, Vector3(0.3, 1.2, 0))
	_emprise = Vector2(0.12, 0.12)


## Wagonnet de mine : benne rivetée, châssis, roues à boudin, chargement de minerai à éclats de
## Lumérite. contenu « rails » : posé sur un bout de voie, comme devant l'Office des Mines ;
## « voie » : sur une voie de la gare, plus large.
func _wagonnet() -> void:
	var c := ROUILLE.lightened(0.06)
	var h0 := 0.132 if contenu == "voie" else 0.0
	var ecart := 0.42 if contenu == "voie" else 0.25
	if contenu == "rails":
		h0 = 0.06
		for i: int in 4:
			_a.piece(A.BOIS, -0.48 + i * 0.32, 0, 0, 0.11, 0.035, 0.76, _a.varier(A.C_BOIS_SOMBRE.lightened(0.1)), 0.006)
		for s: int in [-1, 1]:
			_a.piece(A.METAL, 0, 0.035, s * 0.25, 1.25, 0.025, 0.035, A.C_ACIER)
	_a.pousser(Vector3(0, h0, 0))
	for s: int in [-1, 1]:
		_a.piece(A.BOIS, 0, 0.13, s * 0.17, 0.86, 0.055, 0.05, A.C_BOIS_SOMBRE, 0.008)
		# tampons et crochets d'attelage
		_a.tube(A.METAL, Vector3(s * 0.42, 0.155, 0), Vector3(s * 0.49, 0.155, 0), 0.02, 0.03, FER, 7)
		_a.anse(A.METAL, Vector3(s * 0.5, 0.12, 0), 0.028, 0, TAU, 0.008, FER, 6)
		for x: float in [-0.24, 0.24]:
			_a.roue_fer(Vector3(x, 0.1, s * ecart), 0.1, s, FER, 5)
			_a.piece(A.METAL, x, 0.09, s * 0.19, 0.08, 0.07, 0.035, FER.lightened(0.1))
	for x: float in [-0.24, 0.24]:
		_a.tube(A.METAL, Vector3(x, 0.1, -ecart), Vector3(x, 0.1, ecart), 0.016, 0.016, FER, 6)
	_a.bac(A.ROUILLE, 0.18, 0.58, 0.62, 0.42, 0.86, 0.6, 0.022, c)
	# cornières, lèvre, nervures et rivets
	for sx: int in [-1, 1]:
		for sz: int in [-1, 1]:
			_a.barre(A.METAL, Vector3(sx * 0.31, 0.18, sz * 0.21), Vector3(sx * 0.43, 0.58, sz * 0.3), 0.032, FER.lightened(0.08))
	for s: int in [-1, 1]:
		_a.piece(A.METAL, 0, 0.56, s * 0.302, 0.9, 0.035, 0.024, FER.lightened(0.1), 0.006)
		_a.piece(A.METAL, s * 0.432, 0.56, 0, 0.024, 0.035, 0.6, FER.lightened(0.1), 0.006)
		for x: float in [-0.14, 0.14]:
			_a.barre(A.METAL, Vector3(x * 0.85, 0.19, s * 0.216), Vector3(x, 0.56, s * 0.3), 0.026, FER.lightened(0.05), 0.014)
		for i: int in 7:
			_a.piece(A.METAL, -0.36 + i * 0.12, 0.571, s * 0.317, 0.014, 0.014, 0.01, A.C_ACIER)
		for i: int in 5:
			_a.piece(A.METAL, -0.24 + i * 0.12, 0.215, s * 0.222, 0.014, 0.014, 0.012, A.C_ACIER)
		for i: int in 4:
			_a.piece(A.METAL, s * 0.447, 0.571, -0.2 + i * 0.133, 0.01, 0.014, 0.014, A.C_ACIER)
		# numéro peint
	_a.piece(A.PEINT, 0, 0.36, 0.268, 0.17, 0.11, 0.008, Color("e4dcc4"))
	for k: int in 2:
		_a.piece(A.UNI, -0.035 + k * 0.06, 0.375, 0.274, 0.018 if (graine + k) % 2 else 0.036, 0.08, 0.006, Color("2a2a30"))
	# minerai : gros blocs et cristaux
	var gris := Color("7e7e88")
	_a.tas(A.ROCHE, Vector3(0, 0.5, 0), 0.4, 0.27, 0.17, gris.darkened(0.15), true)
	for i: int in 24:
		var x := _alea.randf_range(-0.33, 0.33)
		var z := _alea.randf_range(-0.2, 0.2)
		var h := 0.19 * (1.0 - pow(minf(Vector2(x / 0.4, z / 0.27).length(), 1.0), 1.5))
		_a.caillou(A.ROCHE, Vector3(x, 0.53 + h, z), _alea.randf_range(0.05, 0.095), _a.varier(gris, 0.13))
	for i: int in 4:
		_cristal(Vector3([-0.17, 0.08, 0.22, -0.02][i], [0.67, 0.73, 0.63, 0.65][i], [0.06, -0.02, 0.07, 0.15][i]), 0.085)
	_a.tirer()
	_emprise = Vector2(0.9, 0.65)


## Bord de quai : pierres taillées et ligne jaune, longueur le long de X ; on ne descend pas sur les voies.
func _bordure_quai() -> void:
	var l := longueur
	var n := maxi(1, roundi(l / 0.8))
	for i: int in n:
		var x := -l / 2 + l * (i + 0.5) / n
		_a.piece(A.PIERRE, x, 0, 0, l / n - 0.012, 0.062, 0.26, _a.varier(PIERRE, 0.06), 0.008)
		_a.piece(A.PEINT, x, 0.062, 0.04, l / n - 0.012, 0.004, 0.1, Color("d3b254"))
	_emprise = Vector2(l, 0.3)
	_hauteur_obstacle = 2.0


## Butoir en bout de voie : chevalet de rails, traverse rayée, tampons et fanal.
func _butoir() -> void:
	for s: int in [-1, 1]:
		_a.barre(A.ROUILLE, Vector3(0.1, 0, s * 0.43), Vector3(0.0, 0.72, s * 0.43), 0.075, FER.lightened(0.1))
		_a.barre(A.ROUILLE, Vector3(-0.5, 0, s * 0.43), Vector3(0.0, 0.62, s * 0.43), 0.065, FER.lightened(0.1))
		_a.tube(A.METAL, Vector3(0.1, 0.55, s * 0.36), Vector3(0.2, 0.55, s * 0.36), 0.04, 0.04, FER, 8)
		_a.tube(A.METAL, Vector3(0.2, 0.55, s * 0.36), Vector3(0.23, 0.55, s * 0.36), 0.085, 0.085, A.C_ACIER.darkened(0.25), 10)
	for i: int in 8:
		_a.piece(A.PEINT, 0.05, 0.43, -0.56 + i * 0.16, 0.11, 0.24, 0.158, Color("b53a33") if i % 2 else Color("ece3cd"))
	for s: int in [-1, 1]:
		_a.piece(A.METAL, 0.05, 0.41, s * 0.62, 0.13, 0.28, 0.04, FER, 0.008)
	_a.pousser(Vector3(0.04, 0.67, 0), Vector3.ZERO, 1.1)
	_a.lampe(Color("ff5a3c"))
	_a.tirer()
	for i: int in 9:
		_a.caillou(A.PIERRE, Vector3(_alea.randf_range(-0.5, 0.1), 0.03, _alea.randf_range(-0.35, 0.35)), 0.06, _a.varier(Color("8c8884")))
	_emprise = Vector2(0.4, 1.3)


## Tas de pierre triée (minerai gris aux éclats bleus).
func _tas_pierres() -> void:
	var e := longueur
	var c := Color("77777f")
	_a.tas(A.ROCHE, Vector3.ZERO, 0.72 * e, 0.72 * e, 0.4 * e, c.darkened(0.2), false, 12)
	for i: int in 90:
		var a := _alea.randf() * TAU
		var d := sqrt(_alea.randf()) * 0.78
		var y := 0.44 * (1.0 - pow(d / 0.8, 1.5))
		_a.caillou(A.ROCHE, Vector3(cos(a) * d, y + 0.02, sin(a) * d) * e, _alea.randf_range(0.07, 0.15) * (1.2 - d * 0.4) * e, _a.varier(c, 0.15))
	for i: int in 5:
		var a := TAU * i / 5 + _alea.randf()
		var d := _alea.randf_range(0.15, 0.5)
		_cristal(Vector3(cos(a) * d, 0.5 * (1.0 - pow(d / 0.8, 1.5)) + 0.07, sin(a) * d) * e, 0.11 * e)
	for i: int in 7:
		var a := _alea.randf() * TAU
		_a.caillou(A.ROCHE, Vector3(cos(a) * 0.9, 0.015, sin(a) * 0.9) * e, _alea.randf_range(0.025, 0.05), _a.varier(c))
	_emprise = Vector2(1.3, 1.3) * e


## Lessive : baquet de douves sur un banc, planche à laver, savon et linge qui déborde.
func _bassine() -> void:
	for s: int in [-1, 1]:
		for z: int in [-1, 1]:
			_a.barre(A.BOIS, Vector3(s * 0.34, 0, z * 0.19), Vector3(s * 0.29, 0.41, z * 0.13), 0.04, A.C_BOIS)
		_a.piece(A.BOIS, s * 0.32, 0.14, 0, 0.03, 0.035, 0.3, A.C_BOIS_SOMBRE)
	for i: int in 3:
		_a.piece(A.BOIS, 0, 0.41, -0.15 + i * 0.15, 0.8, 0.035, 0.143, _a.varier(A.C_BOIS_CLAIR), 0.006)
	_a.tour(A.BOIS, Vector3(-0.04, 0.445, 0), [Vector2(0.21, 0), Vector2(0.265, 0.19), Vector2(0.24, 0.19), Vector2(0.2, 0.04)], A.C_BOIS_CLAIR.lightened(0.1), 12, true)
	for y: float in [0.03, 0.14]:
		_a.cercle(A.METAL, -0.04, 0.445 + y, 0, 0.212 + y * 0.29, 0.02, Color("8b9099"), 12, 0.008)
	_b.cylindre(VilleMatieres.eau(), -0.04, 0.58, 0, 0.235, 0.235, 0.01, Color.WHITE, 12)
	for i: int in 20:
		var a := _alea.randf() * TAU
		var d := _alea.randf_range(0.1, 0.2)
		_a.boule(A.UNI, -0.04 + cos(a) * d, 0.59, sin(a) * d, _alea.randf_range(0.014, 0.03), Color("e2eaee"), 6)
	# planche à laver
	_a.pousser(Vector3(0.06, 0.5, 0.04), Vector3(-0.5, 0, 0))
	_a.piece(A.BOIS, 0, 0, 0, 0.2, 0.34, 0.022, A.C_BOIS, 0.005)
	for i: int in 6:
		_a.piece(A.METAL, 0, 0.06 + i * 0.036, 0.014, 0.16, 0.018, 0.012, A.C_ACIER)
	_a.tirer()
	_a.toile(func(u: float, v: float) -> Vector3: return Vector3(-0.2 + u * 0.16, 0.62 - maxf(0.0, v - 0.3) * 0.35, 0.16 + v * 0.12 + sin(u * PI * 2) * 0.012), 4, 3, func(_u: float) -> Color: return LINGE[graine % LINGE.size()])
	_a.piece(A.UNI, 0.32, 0.445, 0.05, 0.08, 0.03, 0.05, Color("e6d7a0"), 0.008)
	_a.pousser(Vector3(0.3, 0.445, -0.1))
	_a.piece(A.TOILE, 0, 0, 0, 0.16, 0.035, 0.13, LINGE[(graine + 1) % LINGE.size()], 0.01)
	_a.piece(A.TOILE, 0.005, 0.035, 0, 0.15, 0.035, 0.12, LINGE[(graine + 3) % LINGE.size()], 0.01)
	_a.tirer()
	_emprise = Vector2(0.75, 0.45)


func _seau() -> void:
	_a.seau()
	_b.dalle(VilleMatieres.eau(), 0, 0.2, 0, 0.18, 0.18)
	_emprise = Vector2.ZERO


## Panneau de gare émaillé (nom de la ville ou du quai), poteaux de fonte et petit fronton.
func _panneau_gare() -> void:
	var c := Color("3d5a4c")
	for s: int in [-1, 1]:
		_a.tour(A.METAL, Vector3(s * 0.8, 0, 0), [Vector2(0.08, 0), Vector2(0.08, 0.06), Vector2(0.05, 0.12), Vector2(0.036, 0.16), Vector2(0.032, 1.98)], c, 8)
		_a.cercle(A.METAL, s * 0.8, 1.42, 0, 0.033, 0.03, A.C_LAITON, 8)
		_a.boule(A.METAL, s * 0.8, 2.04, 0, 0.055, A.C_LAITON, 8)
		_a.fil(A.METAL, [Vector3(s * 0.78, 1.3, 0), Vector3(s * 0.755, 1.4, 0), Vector3(s * 0.69, 1.48, 0), Vector3(s * 0.57, 1.525, 0)], 0.013, c, 5)
		_a.anse(A.METAL, Vector3(s * 0.72, 1.48, 0), 0.03, 0, TAU, 0.008, A.C_LAITON, 7)
	_a.piece(A.METAL, 0, 1.52, 0, 1.66, 0.48, 0.045, Color("ece3cd"), 0.01)
	_a.piece(A.METAL, 0, 1.55, 0, 1.58, 0.42, 0.058, Color("264566"))
	for s: int in [-1, 1]:
		for y: float in [1.55, 1.94]:
			_a.piece(A.METAL, 0, y, s * 0.0295, 1.5, 0.012, 0.004, A.C_LAITON)
		for x: float in [-0.77, 0.77]:
			for y: float in [1.565, 1.93]:
				_a.piece(A.METAL, x, y, s * 0.031, 0.022, 0.022, 0.008, A.C_ACIER)
	_a.piece(A.METAL, 0, 2.0, 0, 1.5, 0.03, 0.06, c, 0.008)
	_a.anse(A.METAL, Vector3(0, 2.02, 0), 0.11, 0, PI, 0.014, c, 8)
	_a.boule(A.METAL, 0, 2.07, 0, 0.04, A.C_LAITON, 7)
	var t := Label3D.new()
	t.text = contenu if contenu != "" else "DEEPWELL"
	t.font_size = 40
	t.pixel_size = minf(0.005, 1.6 / maxf(1.0, t.text.length() * 26.0))
	t.modulate = Color("f2e6c8")
	t.outline_size = 0
	t.position = Vector3(0, 1.76, 0.035)
	t.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_interne(t)
	_emprise = Vector2(1.8, 0.12)
	_hauteur_obstacle = 1.0


## Poteau indicateur. contenu : une planche par « | » ; « < » ou « > » en tête donne le sens.
func _fleche() -> void:
	_a.tube(A.BOIS, Vector3.ZERO, Vector3(0, 1.72, 0), 0.055, 0.045, A.C_BOIS, 7)
	_a.tour(A.BOIS, Vector3(0, 1.72, 0), [Vector2(0.046, 0), Vector2(0.03, 0.05), Vector2(0, 0.06)], A.C_BOIS_CLAIR, 7)
	for i: int in 5:
		var a := TAU * i / 5
		_a.caillou(A.PIERRE, Vector3(cos(a) * 0.1, 0.02, sin(a) * 0.1), 0.06, _a.varier(Color("8a8480")))
	_a.touffe(Vector3(0.1, 0, 0.1), 0.09, Color("6f8f4a"), 5)
	var y := 1.48
	for ligne: String in contenu.split("|", false):
		var s := -1.0 if ligne.begins_with("<") else 1.0
		var texte := ligne.trim_prefix("<").trim_prefix(">")
		var l := maxf(0.7, texte.length() * 0.085 + 0.2)
		var x := s * (l / 2 - 0.12)
		var c := _a.varier(A.C_BOIS_CLAIR, 0.08)
		# planche taillée en pointe, bout fendu, clous
		var bord: Array[Vector2] = [Vector2(-l / 2, 0.0), Vector2(l / 2, 0.0), Vector2(l / 2 + 0.15, 0.11), Vector2(l / 2, 0.22), Vector2(-l / 2, 0.22), Vector2(-l / 2 + 0.05, 0.12)]
		for z: float in [0.045, 0.082]:
			for demi: Array in [[0, 1, 2, 5], [5, 2, 3, 4]]:
				var pts: Array[Vector3] = []
				for i: int in demi:
					pts.append(Vector3(x + s * bord[i].x, y + bord[i].y, z))
				_a.poly(A.BOIS, pts, c, Vector3.RIGHT, Vector3(0, 0, 1 if z > 0.06 else -1))
		for i: int in 6:
			var p := bord[i]
			var q := bord[(i + 1) % 6]
			var n := Vector2(q.y - p.y, p.x - q.x)
			_a.poly(A.BOIS, [Vector3(x + s * p.x, y + p.y, 0.045), Vector3(x + s * q.x, y + q.y, 0.045), Vector3(x + s * q.x, y + q.y, 0.082), Vector3(x + s * p.x, y + p.y, 0.082)], c.lightened(0.15), Vector3.RIGHT, Vector3(n.x * s, n.y, 0))
		for k: float in [0.05, 0.16]:
			_a.piece(A.METAL, 0, y + k, 0.085, 0.02, 0.02, 0.01, FER)
		var t := Label3D.new()
		t.text = texte
		t.font_size = 32
		t.pixel_size = 0.0045
		t.modulate = Color("fff3d4")
		t.outline_modulate = Color("2a1c14")
		t.outline_size = 10
		t.position = Vector3(x, y + 0.11, 0.09)
		t.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		_interne(t)
		y -= 0.29
	_emprise = Vector2(0.14, 0.14)


## Clôture basse de piquets refendus et de traverses, pour le bord sud des chemins : ne cache pas Maewa.
func _cloture() -> void:
	var l := longueur
	var n := maxi(1, roundi(l / 0.55))
	var hauts: Array[float] = []
	for i: int in n + 1:
		var h := _alea.randf_range(0.34, 0.46)
		hauts.append(h)
		var x := -l / 2 + l * i / n
		var c := _a.varier(A.C_BOIS, 0.15)
		_a.tour(A.BOIS, Vector3(x, 0, 0), [Vector2(0.045, 0), Vector2(0.04, h), Vector2(0, h + 0.06)], c, 5, true, 0.08)
		for y: float in [0.13, 0.29]:
			_a.cercle(A.TOILE, x, y, 0, 0.04, 0.035, A.C_CORDE.darkened(0.15), 5, 0.02)
	for i: int in n:
		for y: float in [0.15, 0.31]:
			_a.barre(A.BOIS, Vector3(-l / 2 + l * i / n - 0.05, y + _alea.randf_range(-0.02, 0.02), 0.045), Vector3(-l / 2 + l * (i + 1) / n + 0.05, y + _alea.randf_range(-0.02, 0.02), 0.045), 0.036, _a.varier(A.C_BOIS_CLAIR.darkened(0.1), 0.15), 0.022)
		if i % 3 == graine % 3:
			_a.touffe(Vector3(-l / 2 + l * (i + 0.5) / n, 0, 0.02), 0.1, Color("7a8f4a"), 5)
	solide = false


## Petit potager : billons de terre, choux, carottes et haricots grimpants. longueur le long de X.
func _potager() -> void:
	var l := longueur
	_a.piece(A.TERRE, 0, 0, 0, l, 0.025, 1.16, Color("553b2a"))
	for k: int in 3:
		var z := -0.4 + k * 0.4
		_a.tas(A.TERRE, Vector3(0, 0, z), l / 2, 0.16, 0.09, Color("6a4a34"), true, 14)
		var n := int(l / 0.3)
		for i: int in n:
			if _alea.randf() < 0.1:
				continue
			var x := -l / 2 + 0.12 + (l - 0.24) * (i + 0.5) / n
			match (k + graine) % 3:
				0:
					# chou
					for q: int in 6:
						var a := TAU * q / 6 + i
						var d := Vector3(cos(a), 0, sin(a))
						var w := Vector3(-d.z, 0, d.x) * 0.05
						var o := Vector3(x, 0.07, z)
						_a.feuille(A.FEUILLE, [o, o + d * 0.07 - w + Vector3.UP * 0.04, o + d * 0.13 + Vector3.UP * 0.07, o + d * 0.07 + w + Vector3.UP * 0.04], _a.varier(Color("7fa05a"), 0.12))
					_a.boule(A.FEUILLE, x, 0.12, z, 0.065, _a.varier(Color("a9c47c")), 7)
				1:
					_a.touffe(Vector3(x, 0.07, z), 0.13, _a.varier(Color("6f9a4a"), 0.15), 7)
					_a.tube(A.TERRE, Vector3(x, 0.05, z), Vector3(x, 0.1, z), 0.028, 0.02, Color("e08434"), 6)
				2:
					# rame et haricots
					_a.barre(A.BOIS, Vector3(x, 0.05, z), Vector3(x + _alea.randf_range(-0.03, 0.03), 0.5, z), 0.016, A.C_BOIS_CLAIR)
					for q: int in 3:
						_a.touffe(Vector3(x, 0.1 + q * 0.12, z), 0.085 - q * 0.012, _a.varier(Color("6a9450"), 0.14), 5)
					if i % 2:
						_a.boule(A.UNI, x + 0.05, 0.24, z + 0.04, 0.026, Color("c8402e"), 6)
	# bordure de planches et arrosoir
	for s: int in [-1, 1]:
		_a.piece(A.BOIS, 0, 0, s * 0.59, l + 0.04, 0.08, 0.025, _a.varier(A.C_BOIS), 0.006)
		_a.piece(A.BOIS, s * (l / 2 + 0.01), 0, 0, 0.025, 0.08, 1.16, _a.varier(A.C_BOIS), 0.006)
	_emprise = Vector2(l, 1.1)
	_hauteur_obstacle = 0.5


## Bidon percé où brûle un feu, sur trois briques.
func _brasero() -> void:
	for i: int in 3:
		var a := TAU * i / 3
		_a.pousser(Vector3(sin(a) * 0.14, 0, cos(a) * 0.14), Vector3(0, a, 0))
		_a.piece(A.PIERRE, 0, 0, 0, 0.13, 0.055, 0.08, _a.varier(Color("a8705c")), 0.006)
		_a.tirer()
	var c := ROUILLE.darkened(0.08)
	_a.tour(A.ROUILLE, Vector3(0, 0.055, 0), [Vector2(0.18, 0), Vector2(0.19, 0.15), Vector2(0.205, 0.16), Vector2(0.19, 0.17), Vector2(0.195, 0.3), Vector2(0.21, 0.31), Vector2(0.195, 0.32), Vector2(0.2, 0.44), Vector2(0.215, 0.45), Vector2(0.18, 0.45), Vector2(0.17, 0.33)], c, 11, false, 0.02)
	for i: int in 9:
		# trous rougeoyants
		var a := TAU * i / 9
		_b.repere = Transform3D(Basis(Vector3.UP, a), Vector3.ZERO)
		_b.boite(_lueur, 0, 0.12 + (i % 2) * 0.17, 0.188, 0.04, 0.045, 0.012, Color("ff8a3c"))
		_b.repere = Transform3D.IDENTITY
	_b.cylindre(_lueur, 0, 0.42, 0, 0.178, 0.178, 0.02, Color("ff7a2c"), 9)
	for i: int in 9:
		var a := _alea.randf() * TAU
		var r := _alea.randf() * 0.13
		if i % 3:
			_a.caillou(A.ROCHE, Vector3(cos(a) * r, 0.45, sin(a) * r), 0.035, Color("34323a"))
		else:
			_b.boule(_lueur, cos(a) * r, 0.45, sin(a) * r, 0.03, Color("ffb04a"), 5)
	for i: int in 4:
		var a := TAU * i / 4 + 0.4
		_a.tube(A.BOIS, Vector3(cos(a) * 0.1, 0.38, sin(a) * 0.1), Vector3(-cos(a) * 0.05, 0.66, -sin(a) * 0.05), 0.022, 0.016, Color("4a342a"), 5)
	# flammes : lames croisées
	for i: int in 7:
		var a := TAU * i / 7
		var r := 0.07 if i else 0.0
		_b.tour(_lueur, Vector3(cos(a) * r, 0.44, sin(a) * r), [Vector2(0.03, 0), Vector2(0.045, 0.07), Vector2(0, _alea.randf_range(0.18, 0.34))], 4, Color("ffc24a") if i % 2 else Color("ff9a3a"))
	_fumee(Vector3(0, 0.85, 0), Color(0.5, 0.5, 0.52, 0.45), 7, 0.22)
	_lumiere(Color("ff9a4a"), 1.0, 3.0, Vector3(0, 0.8, 0))
	_emprise = Vector2(0.42, 0.42)


## Citerne de douves cerclées sur pilotis, échelle, robinet et seau.
func _citerne() -> void:
	for k: int in 4:
		_a.pousser(Vector3.ZERO, Vector3(0, k * PI / 2, 0))
		_a.piece(A.BOIS, 0.44, 0, 0.44, 0.1, 0.9, 0.1, A.C_BOIS, 0.012)
		_a.piece(A.PIERRE, 0.44, 0, 0.44, 0.18, 0.07, 0.18, Color("8a8c96"), 0.015)
		_a.barre(A.BOIS, Vector3(-0.42, 0.14, 0.45), Vector3(0.42, 0.82, 0.45), 0.045, A.C_BOIS_SOMBRE, 0.03)
		_a.tirer()
	for i: int in 7:
		_a.piece(A.BOIS, 0, 0.88, -0.48 + i * 0.16, 1.14, 0.05, 0.152, _a.varier(A.C_BOIS_CLAIR), 0.007)
	_a.tour(A.BOIS, Vector3(0, 0.93, 0), [Vector2(0.49, 0), Vector2(0.5, 0.45), Vector2(0.47, 0.97)], Color("7f7a72"), 16, true)
	for q: Vector2 in [Vector2(0.06, 0.49), Vector2(0.34, 0.498), Vector2(0.62, 0.492), Vector2(0.88, 0.474)]:
		_a.cercle(A.ROUILLE, 0, 0.93 + q.x, 0, q.y, 0.035, ROUILLE, 16, 0.012)
	_b.tour(VilleMatieres.texture("roof_tole_rouille"), Vector3(0, 1.9, 0), [Vector2(0.58, 0), Vector2(0.06, 0.26), Vector2(0, 0.28)], 10, Color.WHITE, 5.0)
	_a.tour(A.METAL, Vector3(0, 2.15, 0), [Vector2(0.06, 0), Vector2(0.03, 0.05), Vector2(0.045, 0.09), Vector2(0, 0.13)], FER, 7)
	# descente, volant, seau
	_a.fil(A.METAL, [Vector3(0, 1.02, 0.48), Vector3(0, 1.02, 0.58), Vector3(0, 0.95, 0.6), Vector3(0, 0.5, 0.6), Vector3(0, 0.45, 0.66), Vector3(0, 0.38, 0.67)], 0.027, GRIS, 7)
	_a.cercle(A.METAL, 0, 0.7, 0.6, 0.027, 0.035, A.C_LAITON, 8)
	_a.pousser(Vector3(0, 0.56, 0.645), Vector3(PI / 2, 0, 0))
	_a.tour(A.METAL, Vector3.ZERO, [Vector2(0.045, 0), Vector2(0.06, 0), Vector2(0.06, 0.014), Vector2(0.045, 0.014), Vector2(0.045, 0)], Color("b53a33"), 9)
	_a.barre(A.METAL, Vector3(-0.05, 0.007, 0), Vector3(0.05, 0.007, 0), 0.012, Color("b53a33"))
	_a.tirer()
	_a.pousser(Vector3(0, 0, 0.66))
	_a.seau()
	_a.tirer()
	_b.dalle(VilleMatieres.eau(), 0, 0.2, 0.66, 0.18, 0.18)
	for s: int in [-1, 1]:
		_a.barre(A.BOIS, Vector3(0.66, 0, s * 0.13), Vector3(0.52, 1.72, s * 0.11), 0.034, A.C_BOIS)
	for i: int in 7:
		var t := (i + 0.7) / 7.4
		_a.barre(A.BOIS, Vector3(0.66 - 0.14 * t, 1.72 * t, -0.13), Vector3(0.66 - 0.14 * t, 1.72 * t, 0.13), 0.026, A.C_BOIS_CLAIR)
	_emprise = Vector2(1.1, 1.2)


## Bûches empilées entre deux piquets, billot et hache. longueur le long de X.
func _tas_bois() -> void:
	var n := maxi(3, int(longueur / 0.17))
	for rang: int in 3:
		for i: int in n - rang:
			_a.buche(Vector3((i - (n - rang - 1) / 2.0) * 0.17, 0.08 + rang * 0.145, _alea.randf_range(-0.03, 0.03)), _alea.randf_range(0.44, 0.54), _alea.randf_range(0.074, 0.086), _a.varier(A.C_BOIS, 0.2))
	for s: int in [-1, 1]:
		for z: float in [-0.16, 0.16]:
			_a.barre(A.BOIS, Vector3(s * (n * 0.085 + 0.03), 0, z), Vector3(s * (n * 0.085 + 0.05), 0.5, z), 0.035, A.C_BOIS_SOMBRE)
	for i: int in 7:
		_a.pousser(Vector3(_alea.randf_range(-0.5, 0.5) * longueur, 0.003, _alea.randf_range(0.28, 0.4)), Vector3(0, _alea.randf() * TAU, 0))
		_a.piece(A.BOIS, 0, 0, 0, 0.07, 0.012, 0.025, _a.varier(Color("cfa673")))
		_a.tirer()
	_emprise = Vector2(n * 0.17, 0.5)
	_hauteur_obstacle = 0.6


## Planche usée posée sur deux rondins, pour s'asseoir.
func _banc_planche() -> void:
	for s: int in [-1, 1]:
		_a.tour(A.BOIS, Vector3(s * 0.4, 0, 0), [Vector2(0.13, 0), Vector2(0.12, 0.05), Vector2(0.115, 0.235)], A.C_BOIS, 8, true, 0.04)
	_a.piece(A.BOIS, 0, 0.235, -0.07, 1.22, 0.04, 0.135, _a.varier(A.C_BOIS_CLAIR), 0.008)
	_a.piece(A.BOIS, 0.02, 0.235, 0.073, 1.16, 0.04, 0.135, _a.varier(A.C_BOIS_CLAIR), 0.008)
	for s: int in [-1, 1]:
		for z: float in [-0.07, 0.07]:
			_a.piece(A.METAL, s * 0.4, 0.274, z, 0.016, 0.005, 0.016, FER)
	_emprise = Vector2(1.2, 0.3)
	_hauteur_obstacle = 0.5


# --- Grand-Rue ---

## Bordure de trottoir en pierres taillées, longueur le long de X.
func _bordure_rue() -> void:
	var n := maxi(1, roundi(longueur / 0.9))
	for i: int in n:
		_a.piece(A.PIERRE, -longueur / 2 + (i + 0.5) * longueur / n, 0, 0, longueur / n - 0.014, 0.062, 0.16, _a.varier(PIERRE, 0.08), 0.012)
	solide = false


## Passage de pavés clairs en travers de la chaussée ; longueur : largeur de la chaussée, le long de Z.
func _passage() -> void:
	var n := maxi(1, roundi(longueur / 0.42))
	for i: int in n:
		for k: int in 4:
			_a.piece(A.PIERRE, -0.4125 + k * 0.275, 0.002, -longueur / 2 + (i + 0.5) * longueur / n, 0.265, 0.01, 0.26, _a.varier(Color("908d8a"), 0.09))
	solide = false


## Ardoise de trottoir à deux pans. contenu : texte, lignes séparées par « | ».
func _ardoise() -> void:
	for s: int in [-1, 1]:
		_a.pousser(Vector3(0, 0, s * 0.15), Vector3(-s * 0.22, 0, 0))
		_a.piece(A.UNI, 0, 0.1, 0, 0.48, 0.6, 0.02, Color("2b3436"))
		for x: int in [-1, 1]:
			_a.piece(A.BOIS, x * 0.255, 0, 0, 0.05, 0.76, 0.045, _a.varier(A.C_BOIS), 0.008)
		_a.piece(A.BOIS, 0, 0.69, 0, 0.5, 0.05, 0.045, A.C_BOIS, 0.008)
		_a.piece(A.BOIS, 0, 0.08, 0, 0.5, 0.045, 0.045, A.C_BOIS, 0.008)
		_a.piece(A.BOIS, 0, 0.12, s * 0.035, 0.46, 0.014, 0.04, A.C_BOIS_CLAIR)
		# craies, filet tracé à la main
		for k: int in 3:
			_a.piece(A.UNI, -0.14 + k * 0.07, 0.134, s * 0.04, 0.045, 0.012, 0.012, [Color("f4f0e6"), Color("e8a0a0"), Color("f0d880")][k])
		for x: int in [-1, 1]:
			_a.piece(A.UNI, x * 0.215, 0.17, s * 0.0105, 0.006, 0.49, 0.002, Color("8a9696"))
		for y: float in [0.165, 0.66]:
			_a.piece(A.UNI, 0, y, s * 0.0105, 0.43, 0.006, 0.002, Color("8a9696"))
		_a.tirer()
	for x: int in [-1, 1]:
		_a.piece(A.METAL, x * 0.16, 0.725, 0, 0.06, 0.03, 0.05, A.C_LAITON)
		_a.corde(Vector3(x * 0.28, 0.3, 0.085), Vector3(x * 0.28, 0.3, -0.085), 0.05, 0.006, FER.lightened(0.3), 5)
	var t := Label3D.new()
	t.text = contenu.replace("|", "\n")
	t.font_size = 32
	t.pixel_size = 0.0027
	t.modulate = Color("f0ead8")
	t.outline_size = 0
	t.position = Vector3(0, 0.4, 0.112)
	t.rotation.x = -0.22
	t.position = Vector3(0, 0.4, 0.15 - sin(0.22) * 0.4 + 0.016)
	t.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_interne(t)
	_emprise = Vector2(0.56, 0.4)


## Cageots de fruits et légumes en gradins, avec leurs étiquettes. longueur le long de X.
func _cageots() -> void:
	var n := maxi(1, roundi(longueur / 0.42))
	for s: int in [-1, 1]:
		var x := s * (longueur / 2 - 0.03)
		_a.barre(A.BOIS, Vector3(x, 0, -0.3), Vector3(x, 0.5, -0.3), 0.045, A.C_BOIS_SOMBRE)
		_a.barre(A.BOIS, Vector3(x, 0, 0.33), Vector3(x, 0.17, 0.33), 0.045, A.C_BOIS_SOMBRE)
		_a.barre(A.BOIS, Vector3(x, 0.14, 0.35), Vector3(x, 0.45, -0.32), 0.04, A.C_BOIS)
	for rang: int in 2:
		for i: int in n:
			var x := -longueur / 2 + (i + 0.5) * longueur / n
			var l := longueur / n - 0.03
			_a.pousser(Vector3(x, 0.38 - rang * 0.17, -0.14 + rang * 0.345), Vector3(0.36, 0, 0))
			# cageot à claire-voie
			_a.piece(A.PLANCHES, 0, 0, 0, l, 0.014, 0.33, A.C_BOIS)
			for s: int in [-1, 1]:
				for k: int in 2:
					_a.piece(A.BOIS, 0, 0.015 + k * 0.05, s * 0.165, l, 0.038, 0.014, _a.varier(A.C_BOIS_CLAIR.lightened(0.1), 0.12))
					_a.piece(A.BOIS, s * l / 2, 0.015 + k * 0.05, 0, 0.014, 0.038, 0.33, _a.varier(A.C_BOIS_CLAIR.lightened(0.1), 0.12))
				for z: int in [-1, 1]:
					_a.piece(A.BOIS, s * (l / 2 - 0.015), 0, z * 0.148, 0.03, 0.125, 0.03, A.C_BOIS)
			_a.pousser(Vector3.ZERO, Vector3.ZERO, 1.0)
			VilleAccessoire.legumes(_a, (i + rang * 2 + graine) % 5, 0.03, 0.31)
			_a.tirer()
			_a.piece(A.UNI, 0, 0.1, 0.175, 0.12, 0.075, 0.008, Color("f4ecd6"))
			_a.piece(A.UNI, 0, 0.13, 0.18, 0.08, 0.012, 0.004, Color("3a3a44"))
			_a.piece(A.UNI, 0, 0.112, 0.18, 0.05, 0.01, 0.004, Color("b8453a"))
			_a.tirer()
	_emprise = Vector2(longueur, 0.7)
	_hauteur_obstacle = 0.6


## Devanture de quincaillier : pelles, pioches, masses et lampes pendues à un panneau, bacs devant.
func _outils() -> void:
	var l := maxf(longueur, 1.0)
	var n := int(l / 0.13)
	for i: int in n:
		_a.piece(A.BOIS, -l / 2 + (i + 0.5) * l / n, 0.1, -0.15, l / n - 0.006, 0.98, 0.025, _a.varier(A.C_BOIS, 0.14))
	for s: int in [-1, 1]:
		_a.piece(A.BOIS, s * (l / 2 + 0.01), 0, -0.14, 0.06, 1.16, 0.06, A.C_BOIS_SOMBRE, 0.01)
		_a.barre(A.BOIS, Vector3(s * (l / 2 + 0.01), 0.02, 0.18), Vector3(s * (l / 2 + 0.01), 0.42, -0.13), 0.035, A.C_BOIS_SOMBRE)
	# auvent de bardeaux
	for i: int in int(l / 0.16) + 1:
		_a.pousser(Vector3(-l / 2 + i * l / int(l / 0.16), 1.2, -0.13), Vector3(0.42, 0, 0))
		_a.piece(A.BOIS, 0, 0, 0.06, 0.155, 0.018, 0.26, _a.varier(A.C_BOIS_CLAIR, 0.16), 0.005)
		_a.tirer()
	_a.piece(A.BOIS, 0, 1.13, -0.13, l + 0.08, 0.05, 0.05, A.C_BOIS_SOMBRE, 0.008)
	_a.piece(A.BOIS, 0, 0.93, -0.125, l, 0.05, 0.03, A.C_BOIS_SOMBRE, 0.006)
	var k := maxi(3, int(l / 0.24))
	for i: int in k:
		var x := -l / 2 + (i + 0.5) * l / k
		_a.tube(A.METAL, Vector3(x, 0.955, -0.12), Vector3(x, 0.975, -0.05), 0.009, 0.009, FER, 5)
		match i % 5:
			0:
				# pelle pendue par la poignée
				_a.pousser(Vector3(x, 0.19, -0.075), Vector3(0, 0, _alea.randf_range(-0.03, 0.03)), 1.0)
				_a.pelle(A.C_BOIS_CLAIR, A.C_ACIER)
				_a.tirer()
			1:
				_a.pousser(Vector3(x, 0.32, -0.085))
				_a.pioche()
				_a.tirer()
			2:
				_a.pousser(Vector3(x, 0.74, -0.06), Vector3.ZERO, 1.05)
				_a.lampe()
				_a.tirer()
				# corde enroulée dessous
				for q: int in 3:
					_a.anse(A.TOILE, Vector3(x, 0.55, -0.1 + q * 0.018), 0.085 - q * 0.006, 0, TAU, 0.013, _a.varier(A.C_CORDE), 9)
			3:
				_a.pousser(Vector3(x, 0.19, -0.075), Vector3(0, 0, 0.03))
				_a.pelle(A.C_BOIS, Color("7d8796"))
				_a.tirer()
			4:
				_a.pousser(Vector3(x, 0.36, -0.07))
				_a.masse()
				_a.tirer()
	# bacs inclinés devant : clous, seaux, pierres à aiguiser
	_a.piece(A.BOIS, 0, 0, 0.1, l - 0.02, 0.05, 0.3, A.C_BOIS_SOMBRE, 0.01)
	var bacs := maxi(2, int(l / 0.32))
	for i: int in bacs:
		_a.pousser(Vector3(-l / 2 + (i + 0.5) * l / bacs, 0.05, 0.13))
		if i % 4 == 1:
			_a.seau(Color("8b9099"), Color.TRANSPARENT, 0.1)
			_a.pousser(Vector3(0, 0.055, 0))
			_a.seau(Color("9aa0aa"), Color.TRANSPARENT, 0.1)
			_a.tirer()
		elif i % 4 == 3:
			_a.pousser(Vector3.ZERO, Vector3.ZERO, 0.85)
			_a.lampe(Color("ffc76a"))
			_a.tirer()
			_a.pousser(Vector3(0.1, 0, 0.04), Vector3.ZERO, 0.85)
			_a.lampe()
			_a.tirer()
		else:
			_a.bac(A.BOIS, 0.0, 0.13, 0.24, 0.2, 0.26, 0.22, 0.016, A.C_BOIS_CLAIR)
			for q: int in 16:
				var p := Vector3(_alea.randf_range(-0.09, 0.09), 0.09, _alea.randf_range(-0.07, 0.07))
				var a := _alea.randf() * TAU
				if i % 4 == 0:
					_a.barre(A.METAL, p, p + Vector3(cos(a) * 0.05, _alea.randf_range(0.0, 0.035), sin(a) * 0.05), 0.009, A.C_ACIER)
				elif q < 8:
					_a.pousser(p, Vector3(0, a, 0))
					_a.piece(A.METAL, 0, 0, 0, 0.07, 0.025, 0.03, Color("8a6a50"), 0.005)
					_a.tirer()
		_a.tirer()
	_emprise = Vector2(l, 0.45)


## Borne de fonte au bord du trottoir : pied mouluré, cannelures, bague et boule de laiton.
func _borne() -> void:
	var c := Color("3b3e4a")
	_a.tour(A.METAL, Vector3.ZERO, [Vector2(0.105, 0), Vector2(0.105, 0.03), Vector2(0.085, 0.05), Vector2(0.088, 0.08), Vector2(0.07, 0.1), Vector2(0.062, 0.3), Vector2(0.08, 0.32), Vector2(0.08, 0.37), Vector2(0.06, 0.385), Vector2(0.05, 0.4), Vector2(0, 0.4)], c, 10)
	for i: int in 7:
		var a := TAU * i / 7
		_a.barre(A.METAL, Vector3(sin(a) * 0.069, 0.1, cos(a) * 0.069), Vector3(sin(a) * 0.063, 0.3, cos(a) * 0.063), 0.014, c.lightened(0.14))
	_a.cercle(A.METAL, 0, 0.333, 0, 0.079, 0.024, A.C_LAITON, 10, 0.007)
	_a.boule(A.METAL, 0, 0.455, 0, 0.068, c.lightened(0.1), 9)
	_a.tour(A.METAL, Vector3(0, 0.51, 0), [Vector2(0.025, 0), Vector2(0.018, 0.015), Vector2(0, 0.03)], A.C_LAITON, 7)
	_emprise = Vector2(0.16, 0.16)
	_hauteur_obstacle = 0.6


## Abreuvoir en blocs de pierre, anneaux d'attache, goulotte. longueur le long de X.
func _abreuvoir() -> void:
	var l := maxf(longueur, 1.2)
	var n := maxi(2, roundi(l / 0.45))
	var c := Color("9a9ca6")
	_a.piece(A.PIERRE, 0, 0, 0, l + 0.06, 0.05, 0.56, c.darkened(0.15), 0.012)
	for s: int in [-1, 1]:
		for rang: int in 2:
			for i: int in n:
				_a.piece(A.PIERRE, -l / 2 + l * (i + 0.5) / n, 0.05 + rang * 0.145, s * 0.215, l / n - 0.008, 0.14, 0.07, _a.varier(c, 0.12), 0.012)
		_a.piece(A.PIERRE, s * (l / 2 - 0.035), 0.05, 0, 0.07, 0.285, 0.37, _a.varier(c, 0.08), 0.012)
		_a.piece(A.PIERRE, 0, 0.335, s * 0.215, l + 0.03, 0.05, 0.1, PIERRE, 0.014)
		_a.piece(A.PIERRE, s * (l / 2 - 0.035), 0.335, 0, 0.1, 0.05, 0.34, PIERRE, 0.014)
		# anneaux pour les longes
		_a.piece(A.METAL, s * l * 0.28, 0.24, 0.255, 0.04, 0.04, 0.014, FER)
		_a.anse(A.METAL, Vector3(s * l * 0.28, 0.215, 0.268), 0.032, 0, TAU, 0.007, FER.lightened(0.15), 8)
	_b.dalle(VilleMatieres.eau(), 0, 0.345, 0, l - 0.12, 0.35, Color.WHITE, Vector2(l, 0.35))
	# borne-fontaine au bout
	_a.piece(A.PIERRE, -l / 2 + 0.02, 0.38, -0.22, 0.16, 0.34, 0.14, PIERRE.darkened(0.05), 0.02)
	_a.fil(A.METAL, [Vector3(-l / 2 + 0.02, 0.62, -0.16), Vector3(-l / 2 + 0.03, 0.63, -0.08), Vector3(-l / 2 + 0.05, 0.57, -0.03)], 0.018, A.C_LAITON, 6)
	_a.tube(A.UNI, Vector3(-l / 2 + 0.05, 0.57, -0.03), Vector3(-l / 2 + 0.06, 0.35, 0.0), 0.009, 0.006, Color("a8d4ea"), 4)
	for i: int in 5:
		_a.touffe(Vector3(_alea.randf_range(-0.5, 0.5) * l, 0, 0.29), 0.05, Color("6f8f4a"), 4)
	_emprise = Vector2(l, 0.5)
	_hauteur_obstacle = 0.6


## Piles de journaux ficelées sur une caisse, l'édition du jour dressée devant.
func _journaux() -> void:
	_a.pousser(Vector3(-0.17, 0, 0))
	_a.caisse(0.33, A.C_BOIS)
	_a.tirer()
	_a.pousser(Vector3(0.17, 0, 0))
	_a.caisse(0.33, A.C_BOIS.lightened(0.05))
	_a.tirer()
	var papier := Color("efe7d3")
	for i: int in 2:
		var h := 0.1 + 0.05 * i
		_a.pousser(Vector3(-0.17 + i * 0.34, 0.33, 0), Vector3(0, _alea.randf_range(-0.07, 0.07), 0))
		for k: int in int(h / 0.025):
			_a.piece(A.UNI, _alea.randf_range(-0.004, 0.004), k * 0.025, _alea.randf_range(-0.005, 0.005), 0.27, 0.022, 0.34, papier.darkened(0.06 + 0.1 * (k % 2)))
		_a.piece(A.PAPIER, 0, h, 0, 0.27, 0.008, 0.34, papier)
		_a.piece(A.UNI, 0, h + 0.008, -0.12, 0.23, 0.002, 0.04, Color("24242c"))
		_a.piece(A.UNI, -0.055, h + 0.008, -0.01, 0.1, 0.002, 0.1, Color("77777c"))
		if i == 0:
			_a.piece(A.TOILE, 0, -0.002, 0, 0.012, h + 0.014, 0.35, A.C_CORDE)
			_a.piece(A.TOILE, 0, -0.002, 0, 0.28, h + 0.014, 0.012, A.C_CORDE)
		else:
			_a.caillou(A.PIERRE, Vector3(0.06, h + 0.03, 0.08), 0.045, Color("8c8884"))
		_a.tirer()
	_a.pousser(Vector3(0, 0.0, 0.265), Vector3(-0.2, 0, 0))
	_a.piece(A.PAPIER, 0, 0, 0, 0.24, 0.31, 0.008, papier)
	_a.piece(A.UNI, 0, 0.255, 0.005, 0.2, 0.035, 0.002, Color("24242c"))
	_a.piece(A.UNI, 0, 0.13, 0.005, 0.15, 0.1, 0.002, Color("77777c"))
	_a.tirer()
	_emprise = Vector2(0.7, 0.45)
	_hauteur_obstacle = 0.5


func _set_type(v: String) -> void:
	type = v
	_reconstruire()


func _set_couleur(v: Color) -> void:
	couleur = v
	_reconstruire()


func _set_longueur(v: float) -> void:
	longueur = v
	_reconstruire()


func _reconstruire() -> void:
	if is_node_ready() and Engine.is_editor_hint():
		construire()


## Éclats pointus de Lumérite.
func _cristal(ou: Vector3, r: float) -> void:
	for i: int in 3:
		_a.pousser(ou, Vector3(_alea.randf_range(-0.6, 0.6), _alea.randf() * TAU, _alea.randf_range(-0.6, 0.6)))
		var k := r * [1.0, 0.7, 0.55][i] as float
		_b.tour(_lueur, Vector3.ZERO, [Vector2(k * 0.22, -k * 0.3), Vector2(k * 0.3, k * 0.5), Vector2(0, k)], 5, LUMERITE.darkened(0.08 + 0.12 * i))
		_a.tirer()


## Locomotive tournée vers +X : chaudière cerclée, boîte à fumée, dôme, bielles, cabine.
func _locomotive() -> void:
	var bleu := Color("35507c")
	var noir := Color("34363f")
	var laiton := A.C_LAITON
	_a.piece(A.METAL, 0, 0.22, 0, 3.4, 0.12, 0.7, noir, 0.015)
	_a.piece(A.METAL, 0, 0.34, 0, 3.36, 0.045, 1.06, noir.lightened(0.06), 0.01)
	_a.piece(A.METAL, 0, 0.325, 0, 3.38, 0.02, 1.08, Color("a83a30"))
	# chaudière couchée : corps, cercles de laiton, boîte à fumée et sa porte
	_a.pousser(Vector3(-0.72, 0.78, 0), Vector3(0, 0, -PI / 2))
	_a.tour(A.METAL, Vector3.ZERO, [Vector2(0.4, 0), Vector2(0.4, 1.84)], bleu, 16)
	for y: float in [0.03, 0.62, 1.21, 1.79]:
		_a.cercle(A.METAL, 0, y, 0, 0.398, 0.045, laiton, 16, 0.012)
	_a.tour(A.METAL, Vector3(0, 1.84, 0), [Vector2(0.43, 0), Vector2(0.43, 0.46), Vector2(0.4, 0.49), Vector2(0.33, 0.49), Vector2(0.31, 0.53), Vector2(0.16, 0.57), Vector2(0, 0.58)], noir, 16)
	for i: int in 16:
		var a := TAU * (i + 0.5) / 16
		_a.piece(A.METAL, sin(a) * 0.37, 2.325, cos(a) * 0.37, 0.022, 0.02, 0.022, A.C_ACIER)
	_a.tirer()
	var avant := 1.69
	# volant, pentures et fanal de Lumérite
	_a.pousser(Vector3(avant + 0.02, 0.78, 0), Vector3(0, 0, -PI / 2))
	_a.tour(A.METAL, Vector3.ZERO, [Vector2(0.06, 0), Vector2(0.08, 0), Vector2(0.08, 0.02), Vector2(0.06, 0.02), Vector2(0.06, 0)], laiton, 10)
	_a.tirer()
	_a.barre(A.METAL, Vector3(avant + 0.03, 0.78, -0.08), Vector3(avant + 0.03, 0.78, 0.08), 0.018, laiton)
	for y: float in [0.66, 0.9]:
		_a.piece(A.METAL, avant - 0.045, y, 0.17, 0.03, 0.035, 0.28, noir.lightened(0.2))
	_a.pousser(Vector3(1.5, 1.2, 0), Vector3(0, 0, -PI / 2))
	_a.tour(A.METAL, Vector3.ZERO, [Vector2(0, 0), Vector2(0.11, 0), Vector2(0.12, 0.14), Vector2(0.1, 0.14)], laiton, 10)
	_a.tirer()
	_b.boule(_lueur, 1.62, 1.2, 0, 0.1, LUMERITE, 8)
	_a.piece(A.METAL, 1.53, 1.17, 0, 0.08, 0.05, 0.08, noir)
	# cheminée évasée, dôme de vapeur, sifflet, tuyaux
	_a.tour(A.METAL, Vector3(1.3, 1.14, 0), [Vector2(0.17, 0), Vector2(0.13, 0.07), Vector2(0.11, 0.1), Vector2(0.11, 0.36), Vector2(0.17, 0.5), Vector2(0.19, 0.52), Vector2(0.19, 0.57), Vector2(0.13, 0.57), Vector2(0.09, 0.4)], noir, 12)
	_a.cercle(A.METAL, 1.3, 1.64, 0, 0.185, 0.04, laiton, 12)
	_fumee(Vector3(1.3, 1.75, 0), Color(0.85, 0.85, 0.88, 0.5), 8, 0.35)
	_a.tour(A.METAL, Vector3(0.45, 1.13, 0), [Vector2(0.21, 0), Vector2(0.17, 0.06), Vector2(0.17, 0.2), Vector2(0.12, 0.28), Vector2(0, 0.31)], laiton, 12)
	_a.tour(A.METAL, Vector3(-0.3, 1.14, 0), [Vector2(0.15, 0), Vector2(0.13, 0.12), Vector2(0.07, 0.17), Vector2(0, 0.18)], bleu.darkened(0.2), 10)
	_a.tour(A.METAL, Vector3(-0.58, 1.14, 0.1), [Vector2(0.025, 0), Vector2(0.025, 0.08), Vector2(0.035, 0.1), Vector2(0.03, 0.18), Vector2(0, 0.2)], laiton, 7)
	# ligne de Lumérite : deux tubes lumineux le long de la chaudière
	for s: int in [-1, 1]:
		_b.boite(_lueur, 0.2, 0.9, s * 0.4, 1.5, 0.035, 0.03, LUMERITE)
		for k: int in 4:
			_a.piece(A.METAL, -0.5 + k * 0.47, 0.88, s * 0.4, 0.05, 0.075, 0.05, laiton)
		_a.fil(A.METAL, [Vector3(1.5, 1.08, s * 0.37), Vector3(-0.6, 1.08, s * 0.37)], 0.012, A.C_ACIER, 5)
		for k: int in 5:
			_a.barre(A.METAL, Vector3(-0.5 + k * 0.48, 1.0, s * 0.32), Vector3(-0.5 + k * 0.48, 1.08, s * 0.37), 0.014, A.C_ACIER)
		# cylindre, piston, roues et bielles
		_a.pousser(Vector3(1.05, 0.3, s * 0.5), Vector3(0, 0, -PI / 2))
		_a.tour(A.METAL, Vector3.ZERO, [Vector2(0, 0), Vector2(0.11, 0), Vector2(0.11, 0.38), Vector2(0, 0.38)], bleu.darkened(0.15), 10)
		for y: float in [0.0, 0.34]:
			_a.cercle(A.METAL, 0, y, 0, 0.11, 0.035, laiton, 10)
		_a.tirer()
		for rx: float in [-0.75, -0.1, 0.55]:
			_a.roue_fer(Vector3(rx, 0.28, s * 0.42), 0.25, s, Color("a83a30"), 10)
			_a.piece(A.METAL, rx, 0.14, s * 0.53, 0.07, 0.07, 0.04, A.C_ACIER)
		for rx: float in [1.15, 1.45]:
			_a.roue_fer(Vector3(rx, 0.16, s * 0.42), 0.13, s, Color("a83a30"), 7)
		_a.roue_fer(Vector3(-1.3, 0.18, s * 0.42), 0.15, s, Color("a83a30"), 7)
		_a.barre(A.METAL, Vector3(-0.8, 0.175, s * 0.555), Vector3(0.6, 0.175, s * 0.555), 0.045, A.C_ACIER, 0.022)
		_a.barre(A.METAL, Vector3(-0.1, 0.175, s * 0.58), Vector3(1.08, 0.3, s * 0.58), 0.035, A.C_ACIER.lightened(0.15), 0.02)
		# garde-boue des roues motrices
		for rx: float in [-0.75, -0.1, 0.55]:
			_a.anse(A.METAL, Vector3(rx, 0.3, s * 0.5), 0.3, 0.35, PI - 0.35, 0.018, bleu.darkened(0.2), 7)
		# tampons et marchepied
		_a.tube(A.METAL, Vector3(1.72, 0.32, s * 0.36), Vector3(1.86, 0.32, s * 0.36), 0.035, 0.035, GRIS, 8)
		_a.tube(A.METAL, Vector3(1.86, 0.32, s * 0.36), Vector3(1.89, 0.32, s * 0.36), 0.085, 0.08, A.C_ACIER.darkened(0.2), 10)
		for k: int in 2:
			_a.piece(A.METAL, -1.2, 0.1 + k * 0.12, s * 0.56, 0.3, 0.02, 0.12, noir.lightened(0.12))
			_a.piece(A.METAL, -1.34 + k * 0.28, 0.1, s * 0.51, 0.02, 0.26, 0.02, noir)
	# traverse avant et chasse-pierres
	_a.piece(A.PEINT, 1.7, 0.2, 0, 0.07, 0.24, 1.12, Color("b53a33"), 0.01)
	_a.anse(A.METAL, Vector3(1.78, 0.24, 0), 0.05, 0, TAU, 0.014, A.C_ACIER, 8)
	for i: int in 7:
		var z := -0.39 + i * 0.13
		_a.barre(A.METAL, Vector3(1.72, 0.21, z), Vector3(1.94 - absf(z) * 0.4, 0.04, z * 0.9), 0.03, noir.lightened(0.15))
	_a.barre(A.METAL, Vector3(1.79, 0.04, -0.37), Vector3(1.94, 0.04, 0), 0.03, noir.lightened(0.15))
	_a.barre(A.METAL, Vector3(1.79, 0.04, 0.37), Vector3(1.94, 0.04, 0), 0.03, noir.lightened(0.15))
	# cabine : tôle rivetée, hublots, toit bombé, charbonnier
	_a.piece(A.METAL, -1.15, 0.38, 0, 0.9, 0.52, 1.02, bleu, 0.01)
	for sx: int in [-1, 1]:
		for sz: int in [-1, 1]:
			_a.piece(A.METAL, -1.15 + sx * 0.42, 0.88, sz * 0.48, 0.07, 0.62, 0.07, bleu.darkened(0.12), 0.008)
	_a.piece(A.METAL, -1.15, 0.9, 0, 0.84, 0.58, 0.9, Color("23262f"))
	for s: int in [-1, 1]:
		_b.boite(_lueur, -1.15, 1.0, s * 0.452, 0.6, 0.38, 0.01, Color("ffe2a0"))
		_a.piece(A.METAL, -1.15, 0.97, s * 0.465, 0.8, 0.035, 0.03, laiton)
		_a.piece(A.METAL, -1.15, 1.0, s * 0.465, 0.03, 0.4, 0.02, bleu.darkened(0.12))
		_a.piece(A.METAL, -1.15, 1.38, s * 0.47, 0.84, 0.1, 0.05, bleu, 0.006)
		_a.piece(A.METAL, -1.15, 0.5, s * 0.514, 0.6, 0.26, 0.008, bleu.lightened(0.1))
		_a.piece(A.METAL, -1.15, 0.56, s * 0.52, 0.34, 0.13, 0.008, laiton)
		for k: int in 3:
			_a.piece(A.UNI, -1.24 + k * 0.09, 0.585, s * 0.526, 0.05, 0.08, 0.004, Color("2a2a34"))
		for k: int in 8:
			_a.piece(A.METAL, -1.55 + k * 0.115, 0.85, s * 0.515, 0.016, 0.016, 0.01, A.C_ACIER)
	_toit_bombe(-1.15, 1.48, 1.14, 1.16, 0.12, noir)
	_roues_attelage(-1.72)


## Toit bombé, courbé dans la largeur ; x : centre, l : longueur, p : largeur, f : flèche.
func _toit_bombe(x: float, y: float, l: float, p: float, f: float, c: Color, g: int = A.METAL) -> void:
	var n := 8
	var pts: Array[Vector2] = []
	for i: int in n + 1:
		var t := float(i) / n
		pts.append(Vector2((t - 0.5) * p, y + sin(t * PI) * f))
	for i: int in n:
		var a := pts[i]
		var d := pts[i + 1]
		_a.poly(g, [Vector3(x - l / 2, a.y, a.x), Vector3(x + l / 2, a.y, a.x), Vector3(x + l / 2, d.y, d.x), Vector3(x - l / 2, d.y, d.x)], c.lightened(0.05 * (i % 2)), Vector3.RIGHT, Vector3(0, 1, (a.x + d.x)))
	for s: int in [-1, 1]:
		var bout: Array[Vector3] = []
		for q: Vector2 in pts:
			bout.append(Vector3(x + s * l / 2, q.y, q.x))
		_a.poly(g, bout, c.darkened(0.2), Vector3.BACK, Vector3(s, 0, 0))
		_a.piece(g, x, y - 0.03, s * p / 2, l + 0.02, 0.045, 0.03, c.darkened(0.2))
	_a.piece(g, x, y - 0.02, 0, l, 0.02, p, c.darkened(0.3))


## Crochet et chaîne entre deux véhicules.
func _roues_attelage(x: float) -> void:
	_a.fil(A.METAL, [Vector3(x, 0.28, 0), Vector3(x - 0.12, 0.22, 0), Vector3(x - 0.25, 0.22, 0), Vector3(x - 0.38, 0.28, 0)], 0.022, A.C_ACIER.darkened(0.3), 5)


## Voiture de 3,6 de long, centrée. Planches peintes et vitres, ou tôle grise et barreaux.
func _wagon(i: int, gris: bool) -> void:
	var c: Color = Color("8a8d95") if gris else [Color("8a3a34"), Color("3f6650"), Color("4a5282")][i % 3]
	var noir := Color("34363f")
	_a.piece(A.METAL, 0, 0.2, 0, 3.6, 0.1, 0.8, noir, 0.012)
	_a.piece(A.ROUILLE if gris else A.PEINT, 0, 0.3, 0, 3.56, 0.9, 0.98, c)
	# frise de planches verticales ou plaques rivetées
	for s: int in [-1, 1]:
		if gris:
			for k: int in 7:
				_a.piece(A.METAL, -1.74 + k * 0.58, 0.3, s * 0.495, 0.05, 0.9, 0.02, c.darkened(0.25))
				for q: int in 5:
					_a.piece(A.METAL, -1.74 + k * 0.58, 0.36 + q * 0.19, s * 0.508, 0.018, 0.018, 0.01, A.C_ACIER)
		else:
			for k: int in 23:
				_a.piece(A.BOIS, -1.71 + k * 0.1555, 0.32, s * 0.492, 0.148, 0.27, 0.016, _a.varier(c, 0.08))
			_a.piece(A.METAL, 0, 0.585, s * 0.5, 3.58, 0.028, 0.022, A.C_LAITON)
			_a.piece(A.METAL, 0, 1.08, s * 0.5, 3.58, 0.022, 0.022, A.C_LAITON)
		_a.piece(A.METAL, 0, 0.29, s * 0.5, 3.6, 0.035, 0.03, noir)
		_a.piece(A.BOIS, 0, 1.15, s * 0.5, 3.6, 0.05, 0.035, c.darkened(0.3))
	var m := VilleMatieres.fenetre("window_square_pane") if not gris else VilleMatieres.texture("window_square_metal")
	for k: int in 4:
		for s: int in [-1, 1]:
			var x := -1.2 + k * 0.8
			_a.pousser(Vector3(x, 0, 0), Vector3(0, 0.0 if s > 0 else PI, 0))
			_b.panneau(m, 0, 0.64, 0.506, 0.44, 0.38)
			for q: int in [-1, 1]:
				_a.piece(A.BOIS, q * 0.24, 0.62, 0.505, 0.04, 0.42, 0.03, c.lightened(0.16) if not gris else noir)
			for y: float in [0.605, 1.02]:
				_a.piece(A.BOIS, 0, y, 0.507, 0.54, 0.035, 0.035, c.lightened(0.16) if not gris else noir)
			if gris:
				for q: int in 4:
					_a.piece(A.METAL, -0.135 + q * 0.09, 0.64, 0.52, 0.02, 0.38, 0.02, noir.lightened(0.15))
			else:
				# rideau tiré sur un côté
				_a.feuille(A.TOILE, [Vector3(-0.2, 1.0, 0.509), Vector3(-0.2, 0.68, 0.509), Vector3(-0.13, 0.7, 0.509), Vector3(-0.06, 1.0, 0.509)], Color("e6d7b0"))
			_a.tirer()
	for s: int in [-1, 1]:
		# portes de bout, mains courantes, tampons, marchepieds
		_a.pousser(Vector3(s * 1.78, 0, 0), Vector3(0, s * PI / 2, 0))
		_a.piece(A.BOIS, 0, 0.32, 0.008, 0.4, 0.8, 0.02, c.lightened(0.1) if not gris else noir.lightened(0.12), 0.006)
		_b.panneau(m, 0, 0.72, 0.022, 0.24, 0.3)
		_a.boule(A.METAL, 0.15, 0.66, 0.03, 0.02, A.C_LAITON, 6)
		for q: int in [-1, 1]:
			_a.fil(A.METAL, [Vector3(q * 0.3, 0.42, 0.01), Vector3(q * 0.3, 0.45, 0.05), Vector3(q * 0.3, 0.92, 0.05), Vector3(q * 0.3, 0.95, 0.01)], 0.011, A.C_LAITON, 5)
			_a.tube(A.METAL, Vector3(q * 0.3, 0.26, 0), Vector3(q * 0.3, 0.26, 0.1), 0.03, 0.03, GRIS, 7)
			_a.tube(A.METAL, Vector3(q * 0.3, 0.26, 0.1), Vector3(q * 0.3, 0.26, 0.125), 0.07, 0.065, A.C_ACIER.darkened(0.25), 9)
		_a.tirer()
		for z: int in [-1, 1]:
			_a.piece(A.METAL, s * 1.5, 0.08, z * 0.54, 0.34, 0.02, 0.13, noir.lightened(0.15))
			for q: int in [-1, 1]:
				_a.piece(A.METAL, s * 1.5 + q * 0.15, 0.08, z * 0.5, 0.02, 0.24, 0.02, noir)
			# bogies
			for q: int in [-1, 1]:
				_a.roue_fer(Vector3(s * 1.05 + q * 0.22, 0.18, z * 0.42), 0.15, z, noir, 7)
			_a.piece(A.METAL, s * 1.05, 0.14, z * 0.51, 0.62, 0.05, 0.03, noir.lightened(0.1), 0.006)
			for q: int in 3:
				_a.piece(A.METAL, s * 1.05, 0.19 + q * 0.025, z * 0.51, 0.3 - q * 0.07, 0.02, 0.04, A.C_ACIER.darkened(0.3))
	# caisson sous plancher, toit bombé et ses aérateurs
	_a.piece(A.METAL, 0, 0.08, 0.2, 0.6, 0.14, 0.3, noir.lightened(0.08), 0.015)
	_toit_bombe(0, 1.21, 3.72, 1.1, 0.13, c.darkened(0.45))
	for k: int in 3:
		_a.tour(A.METAL, Vector3(-1.1 + k * 1.1, 1.32, 0), [Vector2(0.05, 0), Vector2(0.05, 0.06), Vector2(0.1, 0.07), Vector2(0.06, 0.12), Vector2(0, 0.13)], noir.lightened(0.15), 9)
	_roues_attelage(-1.82)
