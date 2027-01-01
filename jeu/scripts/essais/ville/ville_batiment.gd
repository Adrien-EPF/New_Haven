@tool
class_name VilleBatiment
extends Node3D
## Bâtiment de Highcrown fabriqué d'après ses réglages. L'origine est au centre, au niveau du sol ;
## la façade regarde +Z.

@export var taille: Vector2 = Vector2(5, 4): set = _set_taille
@export_range(1, 6) var etages: int = 2: set = _set_etages
@export var hauteur_etage: float = 1.15
@export_enum("wall_brick_small_sand", "wall_brick_sand_center", "wall_brick_small_stone", "wall_brick_stone_center",
	"wall_stone", "wall_timber_structure_cross", "wall_timber_structure_horizontal", "wall_timber") var mur: String = "wall_brick_small_sand": set = _set_mur
@export var teinte: Color = Color.WHITE: set = _set_teinte
@export_enum("mansarde", "deux_pans", "croupe", "plat") var toit: String = "mansarde": set = _set_toit
@export_enum("roof_clay_grey_center", "roof_clay_red_center", "roof_thatch_center", "roof_clay_blue_center", "roof_tole_center") var tuiles: String = "roof_clay_grey_center": set = _set_tuiles
@export_enum("window_tall_divided", "window_tall_rounded", "window_square_divided", "window_tall_vertical", "window_square_vertical") var fenetre: String = "window_tall_divided"
@export var graine: int = 1
@export_range(0, 4) var cheminees: int = 1

@export_group("Rez-de-chaussée")
## Devanture de commerce : boiserie peinte, vitrines éclairées, bandeau d'enseigne.
@export var devanture: bool = false: set = _set_devanture
@export var couleur_devanture: Color = Color("2f4a52")
@export var enseigne: String = "": set = _set_enseigne
@export var couleur_enseigne: Color = Color("f2cf6b")
## Transparent : pas d'auvent.
@export var auvent: Color = Color(0, 0, 0, 0)
@export var porte: bool = true
## Décalage de la porte par rapport au milieu de la façade.
@export var porte_x: float = 0.0

@export_group("Monument")
@export var portique: bool = false
@export var clocher: bool = false
@export var horloge: bool = false
@export var bannieres: bool = false
## Mur plein, sans fenêtre (la Muraille).
@export var aveugle: bool = false

const PIERRE := Color("cfc4b4")
const BOIS := Color("4a3327")


var _vue: MeshInstance3D
var _efface: float


func _ready() -> void:
	add_to_group("ville_batiment")
	construire()


## Vrai si le bâtiment coupe la ligne de vue entre « oeil » et « point ».
func cache(oeil: Vector3, point: Vector3) -> bool:
	var h := etages * hauteur_etage + (1.2 if toit != "plat" else 0.2)
	var boite := AABB(Vector3(-taille.x / 2, 0.2, -taille.y / 2), Vector3(taille.x, h, taille.y))
	return boite.intersects_segment(to_local(oeil), to_local(point)) != null


## Fond peu à peu vers l'invisible (1) ou le plein (0).
func fondre(but: float, delta: float) -> void:
	if _efface == but:
		return
	_efface = move_toward(_efface, but, delta * 4.0)
	_vue.set_instance_shader_parameter("efface", _efface)
	for n: Node in get_children(true):
		if n is Label3D:
			(n as Label3D).visible = _efface < 0.5


func construire() -> void:
	VilleBatisseur.vider(self)
	var b := VilleBatisseur.new()
	var h := etages * hauteur_etage
	var alea := RandomNumberGenerator.new()
	alea.seed = graine * 7919
	var m_mur := VilleMatieres.texture(mur)
	var uni := VilleMatieres.uni()
	for cote: int in 4:
		var long := cote % 2 == 0
		var l := taille.x if long else taille.y
		var d := taille.y / 2 if long else taille.x / 2
		var r := Basis(Vector3.UP, cote * PI / 2)
		b.repere = Transform3D(r, r * Vector3(0, 0, d))
		b.panneau(m_mur, 0, 0, 0, l, h, teinte, Vector2(l, h))
		if not aveugle:
			_fenetres(b, l, cote, alea)
		# chaînes d'angle
		for s: int in [-1, 1]:
			b.boite(uni, s * l / 2, 0, 0, 0.14, h, 0.1, PIERRE)
	b.repere = Transform3D.IDENTITY
	b.boite(uni, 0, 0, 0, taille.x + 0.12, 0.16, taille.y + 0.12, PIERRE.darkened(0.35))
	for e: int in range(1, etages + 1):
		var saillie := 0.26 if e == etages else 0.12
		b.boite(uni, 0, e * hauteur_etage - 0.06, 0, taille.x + saillie, 0.1, taille.y + saillie, PIERRE if e == etages else PIERRE.darkened(0.12))
	if devanture:
		_devanture(b)
	elif porte:
		_porte(b, porte_x, taille.y / 2 + 0.02, "door_wood_window")
		b.boite(uni, porte_x, 0, taille.y / 2 + 0.16, 0.8, 0.07, 0.3, PIERRE.darkened(0.15))
	_toiture(b, h, alea)
	if portique:
		_portique(b, h)
	if clocher:
		_clocher(b, h)
	if horloge:
		_cadran(b, Vector3(0, h - 0.5, taille.y / 2 + (1.22 if portique else 0.03)), 0.42)
	if bannieres:
		for x: float in [-taille.x * 0.32, taille.x * 0.32]:
			_banniere(b, x, h - 0.35, taille.y / 2 + 0.06, 0.6, minf(1.9, h * 0.55))
	_vue = b.poser_dans(self)
	_efface = 0.0
	if enseigne != "" and not devanture:
		_ecrire(enseigne, Vector3(0, hauteur_etage + 0.06, taille.y / 2 + (1.3 if portique else 0.1)), 0.0062)
	VilleBatisseur.obstacle(self, Vector3(0, 1.5, 0), Vector3(taille.x + 0.1, 3, taille.y + 0.1))
	if portique and not Engine.is_editor_hint():
		var n := maxi(2, int(taille.x * 0.55 / 1.1))
		for i: int in n + 1:
			VilleBatisseur.obstacle(self, Vector3(-taille.x * 0.28 + taille.x * 0.56 * i / n, 0.8, taille.y / 2 + 1.0), Vector3(0.3, 1.6, 0.3))


func _fenetres(b: VilleBatisseur, l: float, cote: int, alea: RandomNumberGenerator) -> void:
	var uni := VilleMatieres.uni()
	var n := maxi(1, int((l - 0.3) / 1.05))
	var pas := l / n
	var haute := fenetre.contains("tall")
	for e: int in etages:
		if e == 0 and cote == 0 and devanture:
			continue
		for i: int in n:
			var x := -l / 2 + pas * (i + 0.5)
			if e == 0 and cote == 0 and porte and absf(x - porte_x) < 0.62:
				continue
			if portique and cote == 0 and absf(x) < taille.x * 0.3 and e == 0:
				continue
			var lf := 0.46 if haute else 0.56
			var hf := 0.68 if haute else 0.56
			var y := e * hauteur_etage + 0.28
			# deux fenêtres sur trois s'allument la nuit
			var m := VilleMatieres.fenetre(fenetre) if alea.randf() < 0.65 else VilleMatieres.texture(fenetre)
			b.panneau(m, x, y, 0.025, lf, hf)
			b.boite(uni, x, y - 0.06, 0.05, lf + 0.14, 0.06, 0.12, PIERRE)
			b.boite(uni, x, y + hf, 0.04, lf + 0.12, 0.07, 0.08, PIERRE.darkened(0.08))
			if e > 0 and cote == 0 and alea.randf() < 0.3:
				var a := VilleAtelier.neuf(b, graine * 31 + i)
				a.piece(VilleAtelier.BOIS, x, y - 0.03, 0.14, lf, 0.1, 0.14, VilleAtelier.C_BOIS, 0.01)
				a.piece(VilleAtelier.TERRE, x, y + 0.06, 0.14, lf - 0.04, 0.015, 0.1, Color("5f4230"))
				for k: int in 4:
					var fleur: Color = [Color("d05a5a"), Color("e8b84a"), Color("d98aa8"), Color("5d8f4c")][alea.randi() % 4]
					var pied := Vector3(x - lf / 2 + lf * (k + 0.5) / 4, y + 0.07, 0.15)
					a.touffe(pied, 0.075, Color("4d7f45"), 5)
					a.fleur(pied, 0.09 + 0.03 * (k % 2), 0.05, fleur)


func _porte(b: VilleBatisseur, x: float, z: float, texture: String) -> void:
	b.panneau(VilleMatieres.fenetre(texture), x, 0.07, z, 0.5, 0.78)
	var uni := VilleMatieres.uni()
	for s: int in [-1, 1]:
		b.boite(uni, x + s * 0.3, 0, z, 0.1, 0.9, 0.1, PIERRE)
	# sous un auvent, le linteau traverserait la toile
	if auvent.a <= 0.1:
		b.boite(uni, x, 0.87, z, 0.78, 0.1, 0.16, PIERRE)


func _devanture(b: VilleBatisseur) -> void:
	var uni := VilleMatieres.uni()
	var z := taille.y / 2
	var l := taille.x - 0.24
	var h := hauteur_etage
	b.boite(uni, 0, 0, z + 0.04, l, h - 0.04, 0.08, couleur_devanture)
	b.boite(uni, 0, 0, z + 0.07, l + 0.04, 0.2, 0.1, couleur_devanture.darkened(0.3))
	b.boite(uni, 0, h - 0.3, z + 0.1, l + 0.1, 0.3, 0.12, couleur_devanture.darkened(0.18))
	b.boite(uni, 0, h - 0.02, z + 0.13, l + 0.2, 0.06, 0.2, couleur_devanture.lightened(0.18))
	_porte(b, porte_x, z + 0.1, "door_wood_window")
	for zone: Vector2 in [Vector2(-l / 2, porte_x - 0.42), Vector2(porte_x + 0.42, l / 2)]:
		var large := zone.y - zone.x
		if large < 0.5:
			continue
		var n := maxi(1, int(large / 0.85))
		for i: int in n:
			var x := zone.x + large * (i + 0.5) / n
			b.panneau(VilleMatieres.vitrine("window_square_divided"), x, 0.24, z + 0.09, large / n - 0.1, 0.58)
			b.boite(uni, x - large / n / 2, 0, z + 0.09, 0.07, h - 0.1, 0.06, couleur_devanture.lightened(0.12))
	if auvent.a > 0.1:
		# toile rayée un peu détendue, lambrequin à festons, barre et bras de fer
		var bandes := int(l / 0.22)
		var a := VilleAtelier.neuf(b, graine)
		var rayure := func(u: float) -> Color: return auvent if int(u * bandes) % 2 == 0 else Color("efe6d4")
		a.toile(func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * l, lerpf(h - 0.28, h - 0.5, v) - sin(v * PI) * 0.025, z + lerpf(0.14, 0.75, v)), bandes, 3, rayure)
		for i: int in bandes:
			var x0 := -l / 2 + l * i / bandes
			var x1 := -l / 2 + l * (i + 1) / bandes
			var y := h - 0.5
			a.feuille(VilleAtelier.TOILE, [Vector3(x0, y, z + 0.75), Vector3(x0, y - 0.07, z + 0.755), Vector3((x0 + x1) / 2, y - 0.125, z + 0.76), Vector3(x1, y - 0.07, z + 0.755), Vector3(x1, y, z + 0.75)], (rayure.call((i + 0.5) / bandes) as Color).darkened(0.1))
		a.tube(VilleAtelier.METAL, Vector3(-l / 2, h - 0.505, z + 0.74), Vector3(l / 2, h - 0.505, z + 0.74), 0.012, 0.012, VilleAtelier.C_FER, 5)
		for s: int in [-1, 1]:
			a.barre(VilleAtelier.METAL, Vector3(s * (l / 2 - 0.03), h - 0.62, z + 0.12), Vector3(s * (l / 2 - 0.03), h - 0.51, z + 0.73), 0.018, VilleAtelier.C_FER)
	if enseigne != "":
		_ecrire(enseigne, Vector3(0, h - 0.15, z + 0.175), 0.0056)


func _ecrire(texte: String, ou: Vector3, pixel: float) -> void:
	var t := Label3D.new()
	t.text = texte
	t.font_size = 40
	t.pixel_size = minf(pixel, (taille.x - 0.5) / maxf(1.0, texte.length() * 24.0))
	t.modulate = couleur_enseigne
	t.outline_modulate = Color(0.08, 0.06, 0.08)
	t.outline_size = 10
	t.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	t.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	t.position = ou
	add_child(t, false, Node.INTERNAL_MODE_BACK)


func _toiture(b: VilleBatisseur, h: float, alea: RandomNumberGenerator) -> void:
	var m := VilleMatieres.texture(tuiles)
	var uni := VilleMatieres.uni()
	var l := taille.x
	var p := taille.y
	var sommet := h
	match toit:
		"mansarde":
			var r := minf(0.45, p * 0.18)
			b.tronc(m, h, h + 0.95, l + 0.06, p + 0.06, l - 2 * r, p - 2 * r)
			b.boite(uni, 0, h + 0.93, 0, l - 2 * r + 0.1, 0.07, p - 2 * r + 0.1, PIERRE.darkened(0.45))
			b.tronc(m, h + 1.0, h + 1.35, l - 2 * r, p - 2 * r, maxf(0.1, l - p * 0.9), 0.05, Color(0.8, 0.8, 0.86))
			sommet = h + 1.2
			var n := maxi(1, int(l / 2.1))
			for i: int in n:
				var x := -l / 2 + l * (i + 0.5) / n
				b.boite(uni, x, h + 0.12, p / 2 - 0.16, 0.6, 0.66, 0.5, PIERRE.darkened(0.1))
				b.panneau(VilleMatieres.fenetre("window_square_divided") if alea.randf() < 0.7 else VilleMatieres.texture("window_square_divided"), x, h + 0.2, p / 2 + 0.1, 0.44, 0.46)
				b.boite(uni, x, h + 0.78, p / 2 - 0.13, 0.74, 0.08, 0.62, Color("5a6074"))
		"croupe":
			sommet = h + p * 0.42
			b.tronc(m, h, sommet, l + 0.3, p + 0.3, maxf(0.05, l - p * 0.85), 0.05)
		"deux_pans":
			sommet = h + p * 0.45
			var z := p / 2 + 0.16
			var y := h - 0.1
			var x := l / 2 + 0.14
			var t := Vector2(2 * x, Vector2(z, sommet - y).length())
			b.quad(m, Vector3(-x, y, z), Vector3(x, y, z), Vector3(x, sommet, 0), Vector3(-x, sommet, 0), Color.WHITE, t)
			b.quad(m, Vector3(x, y, -z), Vector3(-x, y, -z), Vector3(-x, sommet, 0), Vector3(x, sommet, 0), Color.WHITE, t)
			var pignon := VilleMatieres.texture(mur)
			var pp := p / 2
			b.face(pignon, [Vector3(l / 2, h, pp), Vector3(l / 2, h, -pp), Vector3(l / 2, sommet - 0.1, 0)], [Vector2(0, 1), Vector2(p, 1), Vector2(pp, -pp)], teinte)
			b.face(pignon, [Vector3(-l / 2, h, -pp), Vector3(-l / 2, h, pp), Vector3(-l / 2, sommet - 0.1, 0)], [Vector2(0, 1), Vector2(p, 1), Vector2(pp, -pp)], teinte)
			b.boite(uni, 0, sommet - 0.04, 0, 2 * x, 0.08, 0.12, Color("4e5366"))
		"plat":
			b.dalle(VilleMatieres.texture("floor_stone"), 0, h + 0.02, 0, l, p, Color(0.75, 0.75, 0.8), taille)
			for cote: int in 4:
				var long := cote % 2 == 0
				var ll := l if long else p
				var d := p / 2 if long else l / 2
				var r := Basis(Vector3.UP, cote * PI / 2)
				b.repere = Transform3D(r, r * Vector3(0, 0, d))
				b.boite(uni, 0, h + 0.34, 0, ll + 0.16, 0.08, 0.16, PIERRE)
				var n := int(ll / 0.3)
				for i: int in n + 1:
					b.boite(uni, -ll / 2 + ll * i / n, h, 0, 0.09 if i % 5 else 0.2, 0.36, 0.1, PIERRE.darkened(0.08))
			b.repere = Transform3D.IDENTITY
			sommet = h + 0.1
	for i: int in cheminees:
		var x := l * (alea.randf_range(0.1, 0.42)) * (1 if i % 2 == 0 else -1)
		var z := -p * 0.16
		b.boite(VilleMatieres.texture("wall_brick_small_sand"), x, h, z, 0.36, sommet - h + 0.45, 0.36, Color(0.85, 0.7, 0.66), 0.8)
		b.boite(uni, x, sommet + 0.45, z, 0.44, 0.07, 0.44, PIERRE.darkened(0.3))
		for s: int in [-1, 1]:
			b.cylindre(uni, x + s * 0.09, sommet + 0.5, z, 0.06, 0.05, 0.16, Color("a35c44"), 6)
		if i == 0 and not Engine.is_editor_hint():
			var fumee := VilleAccessoire.fumee(Color(0.75, 0.75, 0.8, 0.55))
			fumee.position = Vector3(x, sommet + 0.7, z)
			add_child(fumee, false, Node.INTERNAL_MODE_BACK)


func _portique(b: VilleBatisseur, h: float) -> void:
	var uni := VilleMatieres.uni()
	var l := taille.x * 0.6
	var z := taille.y / 2
	var n := maxi(2, int(taille.x * 0.55 / 1.1))
	var hc := h - 0.5
	for k: int in 3:
		b.boite(VilleMatieres.uni_sol(), 0, 0, z + 0.65, l + 0.6 - k * 0.2, 0.05 * (k + 1), 1.5 - k * 0.2, PIERRE.darkened(0.12 - 0.04 * k))
	for i: int in n + 1:
		var x := -taille.x * 0.28 + taille.x * 0.56 * i / n
		b.boite(uni, x, 0.15, z + 1.0, 0.36, 0.12, 0.36, PIERRE)
		b.cylindre(uni, x, 0.27, z + 1.0, 0.14, 0.115, hc - 0.4, PIERRE.lightened(0.15), 10)
		b.boite(uni, x, hc - 0.14, z + 1.0, 0.36, 0.14, 0.36, PIERRE)
	b.boite(uni, 0, hc, z + 0.6, l, 0.42, 1.2, PIERRE)
	b.boite(uni, 0, hc + 0.42, z + 0.6, l + 0.2, 0.08, 1.36, PIERRE.lightened(0.1))
	var y := hc + 0.5
	var pointe := y + l * 0.16
	b.face(uni, [Vector3(-l / 2 - 0.1, y, z + 1.2), Vector3(l / 2 + 0.1, y, z + 1.2), Vector3(0, pointe, z + 1.2)], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], PIERRE.darkened(0.08))
	var toiture := VilleMatieres.texture(tuiles)
	for s: int in [-1, 1]:
		var a := Vector3(s * (l / 2 + 0.16), y, z + 1.3)
		var fond := Vector3(0, 0, -1.4)
		var c := Vector3(0, pointe + 0.06, z + 1.3)
		if s > 0:
			b.quad(toiture, a, a + fond, c + fond, c, Color.WHITE, Vector2(1.4, l / 2))
		else:
			b.quad(toiture, a + fond, a, c, c + fond, Color.WHITE, Vector2(1.4, l / 2))
	_porte(b, 0, z + 0.03, "door_wood_window")
	if not horloge:
		b.cylindre(uni, 0, 0, 0, 0.01, 0.01, 0.01, PIERRE)


func _clocher(b: VilleBatisseur, h: float) -> void:
	var uni := VilleMatieres.uni()
	var m := VilleMatieres.texture(mur)
	var z := taille.y / 2 - 0.7
	var t := 1.9
	var haut := h + 3.2
	b.boite(m, 0, 0, z, t, haut, t, teinte)
	for y: float in [h * 0.5, h, h + 1.7, haut]:
		b.boite(uni, 0, y, z, t + 0.2, 0.12, t + 0.2, PIERRE)
	for cote: int in 4:
		var r := Basis(Vector3.UP, cote * PI / 2)
		b.repere = Transform3D(r, Vector3(0, 0, z) + r * Vector3(0, 0, t / 2))
		for x: float in [-0.38, 0.38]:
			b.panneau(VilleMatieres.fenetre("window_tall_rounded"), x, h + 2.0, 0.02, 0.5, 0.95)
		if cote != 2:
			_cadran(b, Vector3(0, h + 1.1, 0.03), 0.46)
		for s: int in [-1, 1]:
			b.boite(uni, s * t / 2, 0, 0, 0.2, haut, 0.14, PIERRE)
	b.repere = Transform3D(Basis.IDENTITY, Vector3(0, 0, z))
	b.tronc(VilleMatieres.texture(tuiles), haut + 0.12, haut + 3.4, t + 0.2, t + 0.2, 0.02, 0.02)
	b.boite(uni, 0, haut + 3.2, 0, 0.05, 0.8, 0.05, Color("d9b25a"))
	b.boule(VilleMatieres.lueur(), 0, haut + 3.95, 0, 0.16, VilleAtelier.C_LUMERITE)
	b.repere = Transform3D.IDENTITY
	# rosace et grand portail
	b.panneau(VilleMatieres.fenetre("window_round_divided"), 0, h * 0.5 + 0.2, taille.y / 2 + 0.28, 0.95, 0.95)
	b.arche(VilleMatieres.texture("wall_stone"), 0, 0, taille.y / 2 + 0.55, 1.5, 1.75, 0.95, 0.85, 0.3, PIERRE)
	_porte(b, 0, taille.y / 2 + 0.3, "door_wood_window")


func _cadran(b: VilleBatisseur, ou: Vector3, r: float) -> void:
	var avant := b.repere
	b.repere = avant * Transform3D(Basis(Vector3.RIGHT, PI / 2), ou)
	b.cylindre(VilleMatieres.uni(), 0, -0.02, 0, r + 0.07, r + 0.07, 0.04, Color("b08a45"), 14)
	b.cylindre(VilleMatieres.lueur(), 0, 0.02, 0, r, r, 0.02, Color("f3e8c8"), 14)
	b.repere = avant * Transform3D(Basis.IDENTITY, ou + Vector3(0, 0, 0.06))
	for i: int in 12:
		var a := TAU * i / 12
		b.boite(VilleMatieres.uni(), sin(a) * r * 0.82, cos(a) * r * 0.82 - 0.02, 0, 0.04, 0.04, 0.01, Color("2a2430"))
	b.boite(VilleMatieres.uni(), 0, 0, 0, 0.04, r * 0.7, 0.02, Color("2a2430"))
	b.boite(VilleMatieres.uni(), r * 0.22, -0.02, 0, r * 0.45, 0.04, 0.02, Color("2a2430"))
	b.repere = avant


func _banniere(b: VilleBatisseur, x: float, y: float, z: float, l: float, h: float) -> void:
	var uni := VilleMatieres.uni()
	var bleu := Color("24427a")
	b.boite(uni, x, y, z + 0.03, l + 0.2, 0.05, 0.05, Color("c79a4b"))
	b.panneau(uni, x, y - h, z + 0.02, l, h, bleu)
	b.panneau(uni, x, y - h + 0.1, z + 0.03, l * 0.8, 0.05, Color("e0b95c"))
	b.panneau(uni, x, y - h * 0.55, z + 0.03, l * 0.36, l * 0.36, Color("e0b95c"))
	b.panneau(uni, x, y - h * 0.55 + l * 0.1, z + 0.035, l * 0.16, l * 0.16, VilleAtelier.C_LUMERITE.lightened(0.3))


func _refaire() -> void:
	if is_node_ready() and Engine.is_editor_hint():
		construire()


func _set_taille(v: Vector2) -> void:
	taille = v
	_refaire()


func _set_etages(v: int) -> void:
	etages = v
	_refaire()


func _set_mur(v: String) -> void:
	mur = v
	_refaire()


func _set_teinte(v: Color) -> void:
	teinte = v
	_refaire()


func _set_toit(v: String) -> void:
	toit = v
	_refaire()


func _set_tuiles(v: String) -> void:
	tuiles = v
	_refaire()


func _set_devanture(v: bool) -> void:
	devanture = v
	_refaire()


func _set_enseigne(v: String) -> void:
	enseigne = v
	_refaire()
