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

const BOIS := Color("5a3f2c")
const BOIS_CLAIR := Color("8a6a4a")
const FER := Color("34363e")
const ROUILLE := Color("8a4a30")
const PIERRE := Color("b9b2a6")
const GRIS := Color("6e7078")
const LUMERITE := Color("8fd0ff")
const LINGE: Array[Color] = [Color("d8d0bc"), Color("8fa3b8"), Color("b8644a"), Color("6f8a5a"), Color("c9a64a"), Color("7a5a8a")]

var _b: VilleBatisseur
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

## Tente en toile : deux pans et deux pignons. longueur : profondeur.
func _tente() -> void:
	var l := 1.5
	var p := 1.6 * longueur
	var h := 1.05
	var c := couleur
	for s: int in [-1, 1]:
		var a := Vector3(s * l / 2, 0.02, p / 2)
		var b := Vector3(s * l / 2, 0.02, -p / 2)
		var haut_avant := Vector3(0, h, p / 2)
		var haut_arriere := Vector3(0, h, -p / 2)
		if s > 0:
			_b.quad(_uni, a, b, haut_arriere, haut_avant, c.darkened(0.1))
		else:
			_b.quad(_uni, b, a, haut_avant, haut_arriere, c)
	# pignon arrière plein, pignon avant ouvert sur l'ombre de l'entrée
	_b.face(_uni, [Vector3(l / 2, 0.02, -p / 2), Vector3(-l / 2, 0.02, -p / 2), Vector3(0, h, -p / 2)], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], c.darkened(0.05))
	_b.face(_uni, [Vector3(-l / 2, 0.02, p / 2), Vector3(l / 2, 0.02, p / 2), Vector3(0, h, p / 2)], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], c.lightened(0.05))
	_b.face(_uni, [Vector3(-0.28, 0.03, p / 2 + 0.01), Vector3(0.28, 0.03, p / 2 + 0.01), Vector3(0, 0.62, p / 2 + 0.01)], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], Color("2a221c"))
	_bo(0, h - 0.02, 0, 0.04, 0.04, p + 0.3, BOIS)
	for s: int in [-1, 1]:
		_bo(0, 0, s * (p / 2 + 0.1), 0.04, h + 0.05, 0.04, BOIS)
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


## Corde à linge entre deux perches, longueur : écart entre les perches.
func _linge() -> void:
	var l := longueur
	for s: int in [-1, 1]:
		_bo(s * l / 2, 0, 0, 0.05, 1.25, 0.05, BOIS)
	_bo(0, 1.18, 0, l, 0.015, 0.015, Color("d8d0bc"))
	var x := -l / 2 + 0.2
	while x < l / 2 - 0.3:
		var large := _alea.randf_range(0.2, 0.42)
		var haut := _alea.randf_range(0.25, 0.5)
		var c: Color = LINGE[_alea.randi() % LINGE.size()]
		_bo(x + large / 2, 1.18 - haut, 0, large, haut, 0.015, c)
		x += large + _alea.randf_range(0.06, 0.22)
	solide = false


## Tas de ferraille : tôles, tonneaux percés, roues, tuyaux.
func _ferraille() -> void:
	var e := longueur
	for i: int in 14:
		var x := _alea.randf_range(-0.8, 0.8) * e
		var z := _alea.randf_range(-0.55, 0.55) * e
		var y := maxf(0.0, (1.0 - Vector2(x / e, z / e).length()) * 0.5 * e) * _alea.randf()
		var c: Color = [ROUILLE, FER, GRIS, Color("5d6a58"), ROUILLE.darkened(0.3)][_alea.randi() % 5]
		match i % 4:
			0:
				var r := _b.repere
				_b.repere = Transform3D(Basis(Vector3(_alea.randf(), 0.4, _alea.randf()).normalized(), _alea.randf_range(0.3, 1.2)), Vector3(x, y, z))
				_bo(0, 0, 0, _alea.randf_range(0.5, 0.9) * e, 0.03, _alea.randf_range(0.4, 0.7) * e, c)
				_b.repere = r
			1:
				_cy(x, y, z, 0.18 * e, 0.18 * e, 0.42 * e, c, 8)
			2:
				var r := _b.repere
				_b.repere = Transform3D(Basis(Vector3.RIGHT, PI / 2 + _alea.randf_range(-0.4, 0.4)), Vector3(x, y + 0.2 * e, z))
				_b.cylindre(_uni, 0, -0.03, 0, 0.22 * e, 0.22 * e, 0.06, FER, 10)
				_b.repere = r
			3:
				var r := _b.repere
				_b.repere = Transform3D(Basis(Vector3.FORWARD, PI / 2 + _alea.randf_range(-0.5, 0.5)), Vector3(x, y + 0.05, z))
				_b.cylindre(_uni, 0, -0.4 * e, 0, 0.05, 0.05, 0.8 * e, GRIS, 6)
				_b.repere = r
	_b.tour(_uni, Vector3.ZERO, [Vector2(0.9 * e, 0), Vector2(0.55 * e, 0.3 * e), Vector2(0, 0.45 * e)], 9, Color("4a3a30"))
	_emprise = Vector2(1.7, 1.2) * e


## Four de briques rond avec sa cheminée, braises et fumée (forge du bidonville).
func _four() -> void:
	var m := VilleMatieres.texture("wall_brick_small_stone")
	_b.tour(m, Vector3.ZERO, [Vector2(0.62, 0), Vector2(0.62, 0.7), Vector2(0.5, 0.95), Vector2(0.2, 1.1), Vector2(0, 1.12)], 10, Color(0.8, 0.62, 0.55), 4.0)
	_b.boite(_lueur, 0, 0.12, 0.56, 0.4, 0.34, 0.12, Color("ff7a2c"))
	_bo(0, 0.48, 0.6, 0.52, 0.06, 0.08, Color("5a4a40"))
	_cy(0.28, 1.0, -0.2, 0.1, 0.1, 1.1, Color("3a3a40"), 6)
	_cy(0.28, 2.1, -0.2, 0.15, 0.15, 0.06, Color("2a2a30"), 6)
	_fumee(Vector3(0.28, 2.3, -0.2), Color(0.55, 0.55, 0.58, 0.6), 12, 0.4)
	_lumiere(Color("ff9a4a"), 1.2, 3.0, Vector3(0, 0.4, 0.9))
	# tas de bois
	for i: int in 6:
		var r := _b.repere
		_b.repere = Transform3D(Basis(Vector3.FORWARD, PI / 2), Vector3(-0.95, 0.07 + (i / 3) * 0.12, -0.25 + (i % 3) * 0.14 + (i / 3) * 0.07))
		_b.cylindre(_uni, 0, -0.3, 0, 0.06, 0.06, 0.6, BOIS_CLAIR.darkened(_alea.randf() * 0.2), 6)
		_b.repere = r
	_emprise = Vector2(1.3, 1.3)


## Chevalement de mine : pylônes en treillis, poulies, bâtiment de machine. Décor lointain.
func _chevalement() -> void:
	var e := longueur
	var h := 6.5 * e
	var c := Color("3e3a3c")
	for sx: int in [-1, 1]:
		for sz: int in [-1, 1]:
			var r := _b.repere
			var bas := Vector3(sx * 1.1 * e, 0, sz * 1.1 * e)
			var haut := Vector3(sx * 0.35 * e, h, sz * 0.35 * e)
			var d := haut - bas
			_b.repere = Transform3D(Basis(d.cross(Vector3.UP).normalized() if d.cross(Vector3.UP).length() > 0.01 else Vector3.RIGHT, -Vector3.UP.angle_to(d)), bas)
			_bo(0, 0, 0, 0.14 * e, d.length(), 0.14 * e, c)
			_b.repere = r
	for i: int in 6:
		var y := h * (i + 1) / 7.0
		var demi := lerpf(1.1, 0.35, y / h) * e
		for k: int in 4:
			var rb := Basis(Vector3.UP, k * PI / 2)
			_b.repere = Transform3D(rb, Vector3.ZERO)
			_bo(0, y, demi, demi * 2, 0.07 * e, 0.07 * e, c)
		_b.repere = Transform3D.IDENTITY
	_bo(0, h, 0, 1.0 * e, 0.16 * e, 1.0 * e, c)
	for s: int in [-1, 1]:
		var r := _b.repere
		_b.repere = Transform3D(Basis(Vector3.FORWARD, PI / 2), Vector3(0, h + 0.55 * e, s * 0.25 * e))
		_b.cylindre(_uni, 0, -0.06 * e, 0, 0.55 * e, 0.55 * e, 0.12 * e, Color("5a5458"), 12)
		_b.repere = r
	_bo(0, 0, 2.6 * e, 2.6 * e, 2.2 * e, 2.2 * e, Color("6a5a52"))
	_b.tronc(VilleMatieres.texture("roof_tole_center"), 2.2 * e, 2.8 * e, 2.9 * e, 2.5 * e, 2.9 * e, 0.1)
	_b.boite(_lueur, 0, 1.0 * e, 3.71 * e, 0.6 * e, 0.5 * e, 0.02, LUMERITE)
	_fumee(Vector3(0.8 * e, 3.0 * e, 2.6 * e), Color(0.5, 0.5, 0.52, 0.55), 10, 0.7)
	_emprise = Vector2(2.6, 6.0) * e
	_hauteur_obstacle = 3.0


## Terril : colline grise de pierre épuisée. Décor lointain.
func _terril() -> void:
	var e := longueur
	var pts: Array[Vector2] = [Vector2(6.0 * e, 0), Vector2(4.6 * e, 1.6 * e), Vector2(2.8 * e, 3.4 * e), Vector2(1.2 * e, 4.6 * e), Vector2(0.4 * e, 5.0 * e), Vector2(0, 5.05 * e)]
	_b.tour(VilleMatieres.texture("wall_rock"), Vector3.ZERO, pts, 11, Color(0.62, 0.62, 0.66), 14.0)
	_emprise = Vector2(9.0, 9.0) * e
	_hauteur_obstacle = 3.0


## Poteau d'entraînement : pieu planté avec une traverse et des cordes.
func _poteau() -> void:
	_bo(0, 0, 0, 0.12, 1.15, 0.12, BOIS)
	_bo(0, 0.72, 0, 0.6, 0.09, 0.09, BOIS_CLAIR)
	_bo(0, 0.35, 0.065, 0.14, 0.2, 0.02, Color("c9bfa4"))
	_bo(0, 0.55, 0.065, 0.14, 0.04, 0.02, Color("8a7a5a"))
	for i: int in 3:
		_b.boule(_uni, _alea.randf_range(-0.3, 0.3), 0.04, _alea.randf_range(0.1, 0.3), 0.05, Color("7a7470"), 5)
	_emprise = Vector2(0.3, 0.3)


## Palissade de planches de hauteurs inégales, longueur le long de X.
func _palissade() -> void:
	var l := longueur
	var n := maxi(1, int(l / 0.17))
	for i: int in n:
		var x := -l / 2 + l * (i + 0.5) / n
		var h := _alea.randf_range(0.8, 1.05)
		_bo(x, 0, 0, l / n - 0.02, h, 0.05, BOIS_CLAIR.darkened(_alea.randf() * 0.35))
	for y: float in [0.25, 0.7]:
		_bo(0, y, -0.04, l, 0.08, 0.04, BOIS)
	_emprise = Vector2(l, 0.12)


## Mur qui sépare le bidonville de la ville : pierre, pointes de fer, longueur le long de X.
func _muraille() -> void:
	var l := longueur
	var h := 2.6
	_b.boite(VilleMatieres.texture("wall_stone"), 0, 0, 0, l, h, 0.7, Color(0.78, 0.78, 0.8))
	_bo(0, h, 0, l + 0.1, 0.12, 0.85, PIERRE.darkened(0.2))
	var n := int(l / 0.25)
	for i: int in n:
		var x := -l / 2 + l * (i + 0.5) / n
		_b.tour(_uni, Vector3(x, h + 0.12, 0), [Vector2(0.025, 0), Vector2(0.025, 0.3), Vector2(0, 0.42)], 4, FER)
	_bo(0, h + 0.32, 0, l, 0.03, 0.03, FER)
	_emprise = Vector2(l, 0.75)
	_hauteur_obstacle = 3.0


## Pompe à eau en fonte, sur une dalle.
func _pompe() -> void:
	_bo(0, 0, 0, 0.7, 0.06, 0.7, PIERRE)
	_cy(0, 0.06, 0, 0.1, 0.08, 0.85, Color("2e3a34"), 8)
	_b.boule(_uni, 0, 0.95, 0, 0.11, Color("2e3a34"), 7)
	_bo(0.0, 0.62, 0.14, 0.06, 0.06, 0.26, Color("2e3a34"))
	_bo(0, 0.84, -0.2, 0.04, 0.04, 0.44, Color("2e3a34"))
	_cy(0, 0.06, 0.32, 0.16, 0.18, 0.14, Color("6a6c72"), 8)
	_emprise = Vector2(0.5, 0.5)


## Voie ferrée : traverses, deux rails, ballast. longueur le long de X.
func _rails() -> void:
	var l := longueur
	_b.dalle(VilleMatieres.sol("floor_stone_sand_random"), 0, 0.012, 0, l, 1.5, Color(0.55, 0.53, 0.52), Vector2(l, 1.5))
	var n := int(l / 0.45)
	for i: int in n:
		_bo(-l / 2 + (i + 0.5) * l / n, 0.012, 0, 0.16, 0.05, 1.3, BOIS.darkened(0.2))
	for s: int in [-1, 1]:
		_bo(0, 0.06, s * 0.43, l, 0.06, 0.06, Color("8a8c94"))
	solide = false


## Train arrêté : locomotive à Lumérite et wagons ; longueur = nombre de wagons. Le wagon gris
## (contenu « gris ») est celui des porteurs de permis.
func _train() -> void:
	var nb := maxi(1, int(longueur))
	var x := 0.0
	# locomotive, tournée vers +X
	_bo(x, 0.1, 0, 3.4, 0.2, 1.0, FER)
	_cy(x + 0.2, 0.3, 0, 0.42, 0.42, 0.01, FER)
	var r := _b.repere
	_b.repere = Transform3D(Basis(Vector3.FORWARD, PI / 2), Vector3(x - 0.3, 0.75, 0))
	_b.cylindre(_uni, 0, -0.5, 0, 0.42, 0.42, 2.3, Color("2a3a5a"), 12)
	# boîte à fumée et sa porte ronde, à l'avant
	_b.cylindre(_uni, 0, 1.45, 0, 0.45, 0.45, 0.4, FER, 12)
	_b.cylindre(_uni, 0, 1.85, 0, 0.3, 0.26, 0.05, Color("4a4d58"), 12)
	_b.repere = r
	_cy(x + 1.4, 1.1, 0, 0.12, 0.16, 0.5, FER, 8)
	_fumee(Vector3(x + 1.4, 1.7, 0), Color(0.85, 0.85, 0.88, 0.5), 8, 0.35)
	_b.boule(_lueur, x + 1.68, 0.75, 0, 0.14, LUMERITE)
	# traverse avant et tampons
	_bo(x + 1.72, 0.2, 0, 0.1, 0.22, 1.1, Color("8a2a24"))
	for s: int in [-1, 1]:
		_bo(x + 1.84, 0.27, s * 0.36, 0.16, 0.1, 0.1, GRIS)
	_bo(x - 1.2, 0.3, 0, 1.0, 1.2, 1.0, Color("2a3a5a"))
	_bo(x - 1.2, 1.5, 0, 1.15, 0.08, 1.15, FER)
	_b.boite(_lueur, x - 1.2, 0.95, 0.51, 0.5, 0.3, 0.01, Color("ffe2a0"))
	_bo(x, 0.58, 0, 3.0, 0.04, 1.02, Color("c79a4b"))
	_roues(x, 3.0, 3)
	x -= 2.2
	for i: int in nb:
		x -= 2.0
		var gris := contenu == "gris" and i == nb - 1
		var c: Color = Color("7c7e84") if gris else [Color("6a2e2a"), Color("2f4a3a"), Color("3a3f5a")][i % 3]
		_bo(x, 0.14, 0, 3.6, 0.16, 0.96, FER)
		_bo(x, 0.3, 0, 3.6, 0.9, 1.0, c)
		_bo(x, 1.2, 0, 3.7, 0.1, 1.06, c.darkened(0.4))
		var m := VilleMatieres.fenetre("window_square_pane") if not gris else VilleMatieres.texture("window_square_metal")
		for k: int in 4:
			for s: int in [-1, 1]:
				var r2 := _b.repere
				_b.repere = Transform3D(Basis(Vector3.UP, 0.0 if s > 0 else PI), Vector3(x - 1.2 + k * 0.8, 0, 0))
				_b.panneau(m, 0, 0.62, 0.505, 0.44, 0.36)
				_b.repere = r2
		_roues(x, 2.8, 2)
		x -= 2.0
	_emprise = Vector2(0, 0)
	if solide and not Engine.is_editor_hint():
		var centre := (2.0 + x) / 2
		VilleBatisseur.obstacle(self, Vector3(centre, 0.8, 0), Vector3(2.0 - x, 1.6, 1.1))


func _roues(x: float, entraxe: float, n: int) -> void:
	for i: int in n:
		var rx := x - entraxe / 2 + entraxe * i / maxf(1.0, n - 1)
		for s: int in [-1, 1]:
			var r := _b.repere
			_b.repere = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(rx, 0.22, s * 0.47))
			_b.cylindre(_uni, 0, -0.03, 0, 0.2, 0.2, 0.06, Color("2a2a30"), 10)
			_b.repere = r


## Marquise de quai : poteaux de fonte et toit de verre et de fer, longueur le long de X.
func _marquise() -> void:
	var l := longueur
	var h := 2.3
	var n := maxi(2, int(l / 3.0))
	for i: int in n + 1:
		var x := -l / 2 + l * i / n
		_cy(x, 0, 0.9, 0.06, 0.05, h, Color("2e3a34"), 8)
		_bo(x, h - 0.3, 0.3, 0.06, 0.06, 1.3, Color("2e3a34"))
		if solide and not Engine.is_editor_hint():
			VilleBatisseur.obstacle(self, Vector3(x, 0.6, 0.9), Vector3(0.18, 1.2, 0.18))
	_b.quad(VilleMatieres.texture("roof_tole_center"), Vector3(-l / 2, h - 0.05, 1.3), Vector3(l / 2, h - 0.05, 1.3), Vector3(l / 2, h + 0.35, -0.9), Vector3(-l / 2, h + 0.35, -0.9), Color(0.75, 0.82, 0.85), Vector2(l, 2.3))
	_bo(0, h - 0.18, 1.3, l + 0.1, 0.14, 0.05, Color("2e3a34"))
	for i: int in int(l / 0.4):
		_bo(-l / 2 + 0.2 + i * 0.4, h - 0.3, 1.32, 0.06, 0.12, 0.03, Color("c9bfa4"))
	solide = false


## Lanterne sur perche de bois.
func _lanterne() -> void:
	_bo(0, 0, 0, 0.07, 1.6, 0.07, BOIS)
	_bo(0.15, 1.5, 0, 0.36, 0.05, 0.05, BOIS)
	_bo(0.3, 1.25, 0, 0.12, 0.18, 0.12, FER)
	_b.boite(_lueur, 0.3, 1.28, 0, 0.09, 0.12, 0.13, Color("ffc76a"))
	_lumiere(Color("ffc27a"), 0.7, 3.2, Vector3(0.3, 1.2, 0))
	_emprise = Vector2(0.12, 0.12)


## Wagonnet de mine chargé de pierre, sur deux bouts de rail.
func _wagonnet() -> void:
	_b.tronc(_uni, 0.15, 0.6, 0.7, 0.5, 0.9, 0.62, ROUILLE)
	_b.boule(_uni, 0, 0.6, 0, 0.3, Color("7a7a80"), 6)
	_b.boule(_lueur, 0.12, 0.72, 0.08, 0.06, LUMERITE.darkened(0.3), 5)
	for sx: int in [-1, 1]:
		for sz: int in [-1, 1]:
			var r := _b.repere
			_b.repere = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(sx * 0.25, 0.1, sz * 0.27))
			_b.cylindre(_uni, 0, -0.02, 0, 0.1, 0.1, 0.04, FER, 8)
			_b.repere = r
	_emprise = Vector2(0.9, 0.65)


## Bord de quai peint, longueur le long de X ; on ne descend pas sur les voies.
func _bordure_quai() -> void:
	var l := longueur
	_b.boite(VilleMatieres.uni_sol(), 0, 0, 0, l, 0.06, 0.25, PIERRE)
	_b.boite(VilleMatieres.uni_sol(), 0, 0.06, 0.04, l, 0.005, 0.1, Color("e0c050"))
	_emprise = Vector2(l, 0.3)
	_hauteur_obstacle = 2.0


## Butoir en bout de voie.
func _butoir() -> void:
	for s: int in [-1, 1]:
		_bo(0, 0, s * 0.43, 0.3, 0.6, 0.12, FER)
	_bo(0.05, 0.45, 0, 0.2, 0.3, 1.2, Color("8a2a24"))
	_bo(0.05, 0.55, 0, 0.21, 0.08, 1.21, Color("e0c050"))
	_emprise = Vector2(0.4, 1.3)


## Tas de pierre triée (minerai gris aux éclats bleus).
func _tas_pierres() -> void:
	var e := longueur
	_b.tour(_uni, Vector3.ZERO, [Vector2(0.8 * e, 0), Vector2(0.5 * e, 0.3 * e), Vector2(0.15 * e, 0.5 * e), Vector2(0, 0.52 * e)], 8, Color("6e6e74"))
	for i: int in 8:
		var a := _alea.randf() * TAU
		var d := _alea.randf_range(0.2, 0.7) * e
		_b.boule(_uni, cos(a) * d, (0.8 * e - d) * 0.5, sin(a) * d, _alea.randf_range(0.06, 0.12), Color("5a5a60").lightened(_alea.randf() * 0.2), 5)
	for i: int in 3:
		var a := _alea.randf() * TAU
		_b.boule(_lueur, cos(a) * 0.3 * e, 0.3 * e, sin(a) * 0.3 * e, 0.04, LUMERITE.darkened(0.25), 4)
	_emprise = Vector2(1.3, 1.3) * e


## Bassine de lessive sur un tréteau.
func _bassine() -> void:
	for s: int in [-1, 1]:
		_bo(s * 0.3, 0, 0, 0.05, 0.45, 0.4, BOIS)
	_bo(0, 0.42, 0, 0.75, 0.04, 0.45, BOIS_CLAIR)
	_b.tour(_uni, Vector3(0, 0.46, 0), [Vector2(0.2, 0), Vector2(0.3, 0.16), Vector2(0.27, 0.16), Vector2(0, 0.06)], 10, Color("8a8c94"))
	_b.dalle(VilleMatieres.eau(), 0, 0.58, 0, 0.42, 0.42)
	_emprise = Vector2(0.75, 0.45)


func _seau() -> void:
	_cy(0, 0, 0, 0.12, 0.15, 0.26, Color("7a7c84"), 8)
	_emprise = Vector2.ZERO


## Panneau suspendu de gare (nom de la ville ou du quai).
func _panneau_gare() -> void:
	for s: int in [-1, 1]:
		_bo(s * 0.8, 0, 0, 0.06, 2.0, 0.06, Color("2e3a34"))
	_bo(0, 1.55, 0, 1.8, 0.42, 0.06, Color("1e3550"))
	_bo(0, 1.52, 0, 1.86, 0.48, 0.04, Color("e8dcc0"))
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
	_bo(0, 0, 0, 0.09, 1.75, 0.09, BOIS)
	var y := 1.48
	for ligne: String in contenu.split("|", false):
		var s := -1.0 if ligne.begins_with("<") else 1.0
		var texte := ligne.trim_prefix("<").trim_prefix(">")
		var l := maxf(0.7, texte.length() * 0.085 + 0.2)
		var x := s * (l / 2 - 0.12)
		_bo(x, y, 0.06, l, 0.22, 0.04, BOIS_CLAIR)
		var bout := x + s * l / 2
		var pointe: Array[Vector3] = [Vector3(bout, y, 0.08), Vector3(bout + s * 0.15, y + 0.11, 0.08), Vector3(bout, y + 0.22, 0.08)]
		if s < 0:
			pointe.reverse()
		_b.face(_uni, pointe, [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], BOIS_CLAIR)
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


## Clôture basse de piquets et de fil, pour le bord sud des chemins : ne cache pas Maewa.
func _cloture() -> void:
	var l := longueur
	var n := maxi(1, roundi(l / 0.55))
	for i: int in n + 1:
		_bo(-l / 2 + l * i / n, 0, 0, 0.07, _alea.randf_range(0.36, 0.5), 0.07, BOIS.lightened(_alea.randf() * 0.15))
	for y: float in [0.14, 0.3]:
		_bo(0, y, 0, l, 0.05, 0.03, BOIS_CLAIR.darkened(0.15))
	solide = false


## Petit potager : billons de terre, choux et fanes. longueur le long de X.
func _potager() -> void:
	var l := longueur
	for k: int in 3:
		var z := -0.4 + k * 0.4
		_bo(0, 0, z, l, 0.07, 0.24, Color("4a3526"))
		var n := int(l / 0.32)
		for i: int in n:
			if _alea.randf() < 0.15:
				continue
			var vert := Color("6f8f4a").darkened(_alea.randf() * 0.3) if k != 1 else Color("8aa86a")
			_b.boule(_uni, -l / 2 + (i + 0.5) * l / n, 0.12, z, _alea.randf_range(0.06, 0.11), vert, 5)
	_emprise = Vector2(l, 1.1)
	_hauteur_obstacle = 0.5


## Bidon percé où brûle un feu.
func _brasero() -> void:
	_cy(0, 0, 0, 0.19, 0.21, 0.5, ROUILLE.darkened(0.25), 9)
	_b.cylindre(_lueur, 0, 0.47, 0, 0.17, 0.15, 0.05, Color("ff8a3c"), 8)
	_b.tour(_lueur, Vector3(0, 0.5, 0), [Vector2(0.12, 0), Vector2(0.07, 0.16), Vector2(0, 0.3)], 5, Color("ffc24a"))
	_fumee(Vector3(0, 0.85, 0), Color(0.5, 0.5, 0.52, 0.45), 7, 0.22)
	_lumiere(Color("ff9a4a"), 1.0, 3.0, Vector3(0, 0.8, 0))
	_emprise = Vector2(0.42, 0.42)


## Citerne de tôle sur pilotis, avec son robinet.
func _citerne() -> void:
	for sx: int in [-1, 1]:
		for sz: int in [-1, 1]:
			_bo(sx * 0.42, 0, sz * 0.42, 0.1, 0.9, 0.1, BOIS)
	_bo(0, 0.88, 0, 1.1, 0.07, 1.1, BOIS_CLAIR)
	_cy(0, 0.95, 0, 0.5, 0.5, 0.95, Color("6a7a80"), 12)
	for y: float in [1.1, 1.65]:
		_cy(0, y, 0, 0.52, 0.52, 0.05, ROUILLE, 12)
	_cy(0, 1.9, 0, 0.54, 0.1, 0.16, ROUILLE.darkened(0.2), 12)
	_bo(0, 0.55, 0.5, 0.05, 0.42, 0.05, GRIS)
	_cy(0, 0, 0.55, 0.14, 0.17, 0.24, Color("7a7c84"), 8)
	_emprise = Vector2(1.1, 1.2)


## Bûches empilées, longueur le long de X.
func _tas_bois() -> void:
	var n := maxi(3, int(longueur / 0.17))
	for rang: int in 3:
		for i: int in n - rang:
			var r := _b.repere
			_b.repere = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3((i - (n - rang - 1) / 2.0) * 0.17, 0.08 + rang * 0.145, -0.25))
			_b.cylindre(_uni, 0, 0, 0, 0.08, 0.08, 0.5, BOIS_CLAIR.darkened(_alea.randf() * 0.35), 6)
			_b.repere = r
	_emprise = Vector2(n * 0.17, 0.5)
	_hauteur_obstacle = 0.6


## Planche posée sur deux caisses, pour s'asseoir.
func _banc_planche() -> void:
	for s: int in [-1, 1]:
		_bo(s * 0.4, 0, 0, 0.22, 0.24, 0.24, BOIS)
	_bo(0, 0.24, 0, 1.2, 0.05, 0.28, BOIS_CLAIR)
	_emprise = Vector2(1.2, 0.3)
	_hauteur_obstacle = 0.5


# --- Grand-Rue ---

## Bordure de trottoir, longueur le long de X.
func _bordure_rue() -> void:
	var n := maxi(1, roundi(longueur / 0.9))
	for i: int in n:
		_b.boite(VilleMatieres.uni_sol(), -longueur / 2 + (i + 0.5) * longueur / n, 0, 0, longueur / n - 0.03, 0.06, 0.16, PIERRE.darkened(_alea.randf() * 0.1))
	solide = false


## Passage pavé clair en travers de la chaussée ; longueur : largeur de la chaussée, le long de Z.
func _passage() -> void:
	var n := maxi(1, roundi(longueur / 0.42))
	for i: int in n:
		_b.boite(VilleMatieres.uni_sol(), 0, 0.004, -longueur / 2 + (i + 0.5) * longueur / n, 1.1, 0.008, 0.26, Color("7c7a78"))
	solide = false


## Ardoise de trottoir à deux pans. contenu : texte, lignes séparées par « | ».
func _ardoise() -> void:
	for s: int in [-1, 1]:
		var r := _b.repere
		_b.repere = Transform3D(Basis(Vector3.RIGHT, -s * 0.22), Vector3(0, 0, s * 0.15))
		_bo(0, 0, 0, 0.56, 0.74, 0.04, BOIS)
		_bo(0, 0.1, s * 0.015, 0.46, 0.56, 0.03, Color("23292b"))
		_b.repere = r
	var t := Label3D.new()
	t.text = contenu.replace("|", "\n")
	t.font_size = 32
	t.pixel_size = 0.0027
	t.modulate = Color("f0ead8")
	t.outline_size = 0
	t.position = Vector3(0, 0.38, 0.115)
	t.rotation.x = -0.22
	t.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_interne(t)
	_emprise = Vector2(0.56, 0.4)


## Cageots de fruits et légumes sur tréteau incliné, longueur le long de X.
func _cageots() -> void:
	var n := maxi(1, roundi(longueur / 0.42))
	var teintes: Array[Color] = [Color("b8442e"), Color("7d9a4a"), Color("d08a3a"), Color("8a5a72"), Color("c9b25a")]
	for rang: int in 2:
		var y := 0.34 - rang * 0.2
		var z := -0.16 + rang * 0.36
		_bo(0, 0, z, longueur, y, 0.32, BOIS)
		for i: int in n:
			var x := -longueur / 2 + (i + 0.5) * longueur / n
			_bo(x, y, z, longueur / n - 0.04, 0.1, 0.32, BOIS_CLAIR)
			var c: Color = teintes[_alea.randi() % teintes.size()]
			for k: int in 6:
				_b.boule(_uni, x - 0.11 + (k % 3) * 0.11, y + 0.12, z - 0.07 + floorf(k / 3.0) * 0.14, 0.06, c.darkened(_alea.randf() * 0.2), 5)
	_emprise = Vector2(longueur, 0.7)
	_hauteur_obstacle = 0.6


## Présentoir d'outils : pioches, pelles et lampes accrochées à un panneau.
func _outils() -> void:
	var l := maxf(longueur, 1.0)
	_bo(0, 0, -0.1, l, 1.05, 0.06, BOIS)
	_bo(0, 0, 0.05, l, 0.2, 0.3, BOIS_CLAIR.darkened(0.2))
	var n := int(l / 0.26)
	for i: int in n:
		var x := -l / 2 + (i + 0.5) * l / n
		match i % 3:
			0:
				_bo(x, 0.2, -0.03, 0.04, 0.72, 0.04, BOIS_CLAIR)
				_bo(x, 0.86, -0.03, 0.24, 0.05, 0.05, GRIS)
			1:
				_bo(x, 0.34, -0.03, 0.04, 0.6, 0.04, BOIS_CLAIR)
				_bo(x, 0.2, -0.03, 0.15, 0.2, 0.03, GRIS)
			2:
				_cy(x, 0.55, 0.0, 0.06, 0.06, 0.16, FER, 7)
				_b.boite(_lueur, x, 0.59, 0.0, 0.09, 0.07, 0.13, LUMERITE)
	_emprise = Vector2(l, 0.45)


## Borne de fonte au bord du trottoir.
func _borne() -> void:
	_cy(0, 0, 0, 0.09, 0.07, 0.42, Color("2e3038"), 8)
	_cy(0, 0.3, 0, 0.09, 0.09, 0.04, Color("c79a4b"), 8)
	_b.boule(_uni, 0, 0.46, 0, 0.085, Color("2e3038"), 7)
	_emprise = Vector2(0.16, 0.16)
	_hauteur_obstacle = 0.6


## Abreuvoir de pierre pour les chevaux, longueur le long de X.
func _abreuvoir() -> void:
	var l := maxf(longueur, 1.2)
	_b.boite(VilleMatieres.texture("wall_stone"), 0, 0, 0, l, 0.34, 0.5, Color(0.85, 0.85, 0.86))
	_bo(0, 0.34, 0.22, l, 0.05, 0.08, PIERRE)
	_bo(0, 0.34, -0.22, l, 0.05, 0.08, PIERRE)
	for s: int in [-1, 1]:
		_bo(s * (l / 2 - 0.04), 0.34, 0, 0.08, 0.05, 0.5, PIERRE)
	_b.dalle(VilleMatieres.eau(), 0, 0.355, 0, l - 0.14, 0.38)
	_emprise = Vector2(l, 0.5)
	_hauteur_obstacle = 0.6


## Piles de journaux sur une caisse.
func _journaux() -> void:
	_bo(0, 0, 0, 0.7, 0.3, 0.42, BOIS)
	for i: int in 2:
		for k: int in 4:
			_bo(-0.17 + i * 0.34, 0.3 + k * 0.035, _alea.randf_range(-0.015, 0.015), 0.28, 0.03, 0.34, Color("e6dfcc").darkened(k % 2 * 0.1))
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
