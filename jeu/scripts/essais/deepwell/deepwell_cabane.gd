@tool
class_name DeepwellCabane
extends Node3D
## Cabane du bidonville : murs de tôle et de planches rapiécés, toit de tôle en pente (plus haut
## devant), auvent de toile facultatif. L'origine est au centre, au sol ; la façade regarde +Z.

const MURS: Array[String] = ["wall_tole_rouille", "wall_tole_verte", "wall_tole_bleue", "wall_planches", "wall_planches_grises"]
const BOIS := Color("5a3f2c")
const TOILES: Array[Color] = [Color("8a9a6a"), Color("6f8fa8"), Color("b8a27a"), Color("a3664a"), Color("c9bfa4")]

@export var taille: Vector2 = Vector2(2.4, 2.0): set = _set_taille
@export var hauteur: float = 1.1: set = _set_hauteur
## Différence de hauteur entre l'avant et l'arrière du toit.
@export var pente: float = 0.35
@export_enum("wall_tole_rouille", "wall_tole_verte", "wall_tole_bleue", "wall_planches", "wall_planches_grises") var mur: String = "wall_planches": set = _set_mur
@export_enum("roof_tole_center", "roof_tole_rouille") var toit: String = "roof_tole_rouille": set = _set_toit
@export var teinte: Color = Color.WHITE
@export var graine: int = 1: set = _set_graine
## Nombre de portes sur la façade (0 : aucune ; plusieurs : baraquement).
@export_range(0, 4) var portes: int = 1
## Toile tendue devant la porte ; transparent : pas d'auvent.
@export var auvent: Color = Color(0, 0, 0, 0)
## Tuyau de poêle qui fume sur le toit.
@export var poele: bool = false
## Morceaux de tôle d'une autre couleur sur les murs.
@export_range(0.0, 1.0) var rapiecage: float = 0.45

var _b: VilleBatisseur
var _alea: RandomNumberGenerator


func _ready() -> void:
	add_to_group("ville_plan_bloc")
	construire()


func construire() -> void:
	VilleBatisseur.vider(self)
	_b = VilleBatisseur.new()
	_alea = RandomNumberGenerator.new()
	_alea.seed = graine * 6151
	var l := taille.x
	var p := taille.y
	var hf := hauteur + pente
	var hb := hauteur
	var uni := VilleMatieres.uni()
	# murs : la façade et l'arrière en plusieurs morceaux, les côtés en trapèze
	_facade(l, p / 2, hf, true)
	_facade(l, -p / 2, hb, false)
	_cote(l / 2, p, hf, hb, 1)
	_cote(-l / 2, p, hf, hb, -1)
	# poteaux d'angle et lisse basse
	for sx: int in [-1, 1]:
		for sz: int in [-1, 1]:
			_b.boite(uni, sx * (l / 2 - 0.03), 0, sz * (p / 2 - 0.03), 0.09, (hf if sz > 0 else hb) + 0.02, 0.09, BOIS)
	_b.boite(uni, 0, 0, 0, l + 0.04, 0.08, p + 0.04, Color("3b2e26"))
	_toiture(l, p, hf, hb)
	_ouvertures(l, p, hf)
	if auvent.a > 0.1:
		_toile(l, p, hf)
	if poele:
		_tuyau(l, p, hf, hb)
	_b.poser_dans(self)
	VilleBatisseur.obstacle(self, Vector3(0, 0.8, 0), Vector3(l + 0.06, 1.6, p + 0.06))


func _matiere_au_hasard() -> String:
	return mur if _alea.randf() > rapiecage else MURS[_alea.randi() % MURS.size()]


## Façade (avant = true, en +Z) ou arrière, découpée en bandes de matières différentes.
func _facade(l: float, z: float, h: float, avant: bool) -> void:
	var n := maxi(1, int(l / 1.1))
	var largeur := l / n
	for i: int in n:
		var x0 := -l / 2 + i * largeur
		var x1 := x0 + largeur
		var m := VilleMatieres.texture(_matiere_au_hasard())
		var c := teinte.darkened(_alea.randf() * 0.12)
		if avant:
			_b.quad(m, Vector3(x0, 0, z), Vector3(x1, 0, z), Vector3(x1, h, z), Vector3(x0, h, z), c, Vector2(largeur, h))
		else:
			_b.quad(m, Vector3(x1, 0, z), Vector3(x0, 0, z), Vector3(x0, h, z), Vector3(x1, h, z), c, Vector2(largeur, h))
	# une plaque clouée de travers, de temps en temps
	if _alea.randf() < rapiecage:
		var x := _alea.randf_range(-l / 2 + 0.4, l / 2 - 0.4)
		var y := _alea.randf_range(0.15, h * 0.4)
		var s := 1.0 if avant else -1.0
		var m := VilleMatieres.texture(MURS[_alea.randi() % 3])
		var r := _b.repere
		_b.repere = Transform3D(Basis(Vector3.BACK, _alea.randf_range(-0.12, 0.12)), Vector3(x, y, z + s * 0.015))
		if avant:
			_b.panneau(m, 0, 0, 0, 0.55, 0.45, Color.WHITE, Vector2(0.55, 0.45))
		else:
			_b.quad(m, Vector3(0.27, 0, 0), Vector3(-0.27, 0, 0), Vector3(-0.27, 0.45, 0), Vector3(0.27, 0.45, 0), Color.WHITE, Vector2(0.55, 0.45))
		_b.repere = r


## Côté en trapèze, à l'abscisse x ; s = 1 : côté droit (+X), -1 : gauche.
func _cote(x: float, p: float, hf: float, hb: float, s: int) -> void:
	var m := VilleMatieres.texture(_matiere_au_hasard())
	var c := teinte.darkened(_alea.randf() * 0.15)
	var z := p / 2
	if s > 0:
		_b.face(m, [Vector3(x, 0, z), Vector3(x, 0, -z), Vector3(x, hb, -z), Vector3(x, hf, z)],
			[Vector2(0, hf), Vector2(p, hf), Vector2(p, hf - hb), Vector2(0, 0)], c)
	else:
		_b.face(m, [Vector3(x, 0, -z), Vector3(x, 0, z), Vector3(x, hf, z), Vector3(x, hb, -z)],
			[Vector2(0, hf), Vector2(p, hf), Vector2(p, 0), Vector2(0, hf - hb)], c)


func _sur_le_toit(x: float, z: float, l: float, p: float, hf: float, hb: float) -> Vector3:
	var t := (z + p / 2) / p
	return Vector3(x, lerpf(hb, hf, t) + 0.03, z)


func _toiture(l: float, p: float, hf: float, hb: float) -> void:
	var m := VilleMatieres.texture(toit)
	var o := 0.22
	var s := (hf - hb) / p
	var x := l / 2 + o * 0.6
	var zf := p / 2 + o
	var zb := -p / 2 - o * 0.5
	var yf := hf + s * o + 0.02
	var yb := hb - s * o * 0.5 + 0.02
	var long := Vector2(zf - zb, yf - yb).length()
	_b.quad(m, Vector3(-x, yf, zf), Vector3(x, yf, zf), Vector3(x, yb, zb), Vector3(-x, yb, zb), Color.WHITE, Vector2(2 * x, long))
	# dessous, visible quand la caméra tourne
	_b.quad(VilleMatieres.uni(), Vector3(x, yf - 0.02, zf), Vector3(-x, yf - 0.02, zf), Vector3(-x, yb - 0.02, zb), Vector3(x, yb - 0.02, zb), Color("2e2620"))
	# rebord avant
	_b.boite(VilleMatieres.uni(), 0, yf - 0.06, zf - 0.02, 2 * x, 0.06, 0.04, Color("4a4038"))
	# plaques d'une autre couleur et pierres qui tiennent la tôle
	var autre := VilleMatieres.texture("roof_tole_center" if toit == "roof_tole_rouille" else "roof_tole_rouille")
	for i: int in _alea.randi_range(0, 2):
		var cx := _alea.randf_range(-l / 2 + 0.35, l / 2 - 0.35)
		var cz := _alea.randf_range(-p / 2 + 0.3, p / 2 - 0.3)
		var a := _sur_le_toit(cx - 0.3, cz + 0.32, l, p, hf, hb)
		var b := _sur_le_toit(cx + 0.3, cz + 0.32, l, p, hf, hb)
		var c := _sur_le_toit(cx + 0.3, cz - 0.32, l, p, hf, hb)
		var d := _sur_le_toit(cx - 0.3, cz - 0.32, l, p, hf, hb)
		_b.quad(autre, a, b, c, d, Color.WHITE, Vector2(0.6, 0.64))
	var uni := VilleMatieres.uni()
	for i: int in _alea.randi_range(1, 4):
		var q := _sur_le_toit(_alea.randf_range(-l / 2 + 0.2, l / 2 - 0.2), _alea.randf_range(-p / 2 + 0.2, p / 2 - 0.2), l, p, hf, hb)
		_b.boule(uni, q.x, q.y + 0.04, q.z, _alea.randf_range(0.06, 0.1), Color("8a8780").darkened(_alea.randf() * 0.3), 5)


func _ouvertures(l: float, p: float, hf: float) -> void:
	var uni := VilleMatieres.uni()
	var z := p / 2 + 0.012
	var places: Array[float] = []
	for i: int in portes:
		var x := -l / 2 + l * (i + 0.5) / portes + _alea.randf_range(-0.15, 0.15)
		places.append(x)
		if _alea.randf() < 0.35:
			# rideau de toile à la place de la porte
			var toile: Color = TOILES[_alea.randi() % TOILES.size()]
			_b.boite(uni, x, 0.02, z, 0.5, 0.8, 0.02, toile)
			_b.boite(uni, x, 0.8, z, 0.6, 0.04, 0.05, BOIS)
		else:
			_b.panneau(VilleMatieres.fenetre("door_wood"), x, 0.02, z, 0.48, 0.78)
			_b.boite(uni, x, 0.8, z, 0.6, 0.06, 0.06, BOIS)
	# une petite fenêtre, souvent condamnée
	var essais := 0
	while essais < 6:
		essais += 1
		var x := _alea.randf_range(-l / 2 + 0.35, l / 2 - 0.35)
		if places.any(func(a: float) -> bool: return absf(a - x) < 0.6):
			continue
		var nom: String = ["window_square_pane_boarded", "window_square_divided_boarded", "window_square_pane", "window_square_horizontal_boarded"][_alea.randi() % 4]
		var m := VilleMatieres.fenetre(nom) if not nom.ends_with("boarded") else VilleMatieres.texture(nom)
		_b.panneau(m, x, 0.42, z, 0.38, 0.34)
		_b.boite(uni, x, 0.38, z, 0.46, 0.04, 0.06, BOIS)
		break


func _toile(l: float, p: float, hf: float) -> void:
	var uni := VilleMatieres.uni()
	var large := minf(l - 0.2, 1.7)
	var x := 0.0 if portes != 1 else clampf(-l / 2 + l * 0.5, -l / 2 + large / 2, l / 2 - large / 2)
	var z := p / 2
	var y0 := hf - 0.12
	var y1 := 0.92
	var avance := 0.85
	_b.quad(uni, Vector3(x - large / 2, y1, z + avance), Vector3(x + large / 2, y1, z + avance), Vector3(x + large / 2, y0, z), Vector3(x - large / 2, y0, z), auvent)
	_b.quad(uni, Vector3(x + large / 2, y1 - 0.01, z + avance), Vector3(x - large / 2, y1 - 0.01, z + avance), Vector3(x - large / 2, y0 - 0.01, z), Vector3(x + large / 2, y0 - 0.01, z), auvent.darkened(0.35))
	for s: int in [-1, 1]:
		_b.boite(uni, x + s * (large / 2 - 0.03), 0, z + avance, 0.05, y1 + 0.03, 0.05, BOIS)


func _tuyau(l: float, p: float, hf: float, hb: float) -> void:
	var q := _sur_le_toit(l * 0.25, -p * 0.2, l, p, hf, hb)
	var uni := VilleMatieres.uni()
	_b.cylindre(uni, q.x, q.y - 0.05, q.z, 0.06, 0.06, 0.55, Color("3c3c40"), 6)
	_b.cylindre(uni, q.x, q.y + 0.5, q.z, 0.1, 0.1, 0.05, Color("2c2c30"), 6)
	if not Engine.is_editor_hint():
		var fumee := VilleAccessoire.fumee(Color(0.7, 0.7, 0.72, 0.5), 7, 0.24)
		fumee.position = Vector3(q.x, q.y + 0.6, q.z)
		add_child(fumee, false, Node.INTERNAL_MODE_BACK)


func _set_taille(v: Vector2) -> void:
	taille = v
	_reconstruire()


func _set_hauteur(v: float) -> void:
	hauteur = v
	_reconstruire()


func _set_mur(v: String) -> void:
	mur = v
	_reconstruire()


func _set_toit(v: String) -> void:
	toit = v
	_reconstruire()


func _set_graine(v: int) -> void:
	graine = v
	_reconstruire()


func _reconstruire() -> void:
	if is_node_ready() and Engine.is_editor_hint():
		construire()
