class_name VilleHabits
extends RefCounted
## Dessine les habitants pixel par pixel : planche 4 × 4 d'images 32 × 48, comme celle de Maewa
## (lignes : face, gauche, droite, dos). Rien n'est enregistré sur le disque.

const L := 32
const H := 48
const CONTOUR := Color("17111a")
const PEAUX: Array[Color] = [Color("f1c9a5"), Color("e3b088"), Color("c98f68"), Color("a06a48"), Color("7a4e38"), Color("f5d6bd")]
const CHEVEUX: Array[Color] = [Color("2c2026"), Color("5a3a28"), Color("8a5a34"), Color("c79a55"), Color("a8452c"), Color("9a98a0"), Color("d9d6d2")]
const SOMBRES: Array[Color] = [Color("3a4358"), Color("4a3a34"), Color("33433f"), Color("58504a"), Color("2f3346"), Color("5a3f48")]
const CLAIRES: Array[Color] = [Color("8fa6bd"), Color("b98a78"), Color("7f9a82"), Color("c7a86a"), Color("a3707c"), Color("6f8aa0"), Color("cdbfa8")]

## haut, bas : couleurs (null : tirée au sort). jupe, long (manteau), tablier, chapeau, barbe…
const MODELES: Dictionary[String, Dictionary] = {
	"bourgeois": {"chapeau": "haut", "long": true, "chemise": true, "barbe": 0.5},
	"bourgeoise": {"jupe": true, "clair": true, "chapeau": "capeline", "coiffure": "chignon"},
	"ouvrier": {"chapeau": "casquette", "bretelles": true, "clair": true, "barbe": 0.4},
	"ouvriere": {"jupe": true, "tablier": Color("d9d0bf"), "chapeau": "foulard"},
	"bleu": {"haut": Color("27386a"), "bas": Color("1f2a4d"), "chapeau": "casque", "boutons": true, "ceinture": Color("d8d8dc")},
	"garde": {"haut": Color("e8e6e2"), "bas": Color("2a3f74"), "chapeau": "bonnet", "boutons": true, "ceinture": Color("2a3f74"), "epaulettes": true},
	"soldat": {"haut": Color("c2a878"), "bas": Color("8a7654"), "chapeau": "casquette", "boutons": true, "ceinture": Color("5a4030"), "accent": Color("24427a")},
	"pretre": {"haut": Color("8b8b92"), "bas": Color("6d6d75"), "jupe": true, "etole": Color("c79a4b"), "chapeau": "", "coiffure": "court"},
	"enfant": {"enfant": true, "chapeau": "casquette", "clair": true, "bretelles": true},
	"fillette": {"enfant": true, "jupe": true, "clair": true, "coiffure": "queue", "chapeau": ""},
	"industriel": {"haut": Color("ddd2ba"), "bas": Color("cbbfa5"), "long": true, "chemise": true, "chapeau": "melon", "barbe": 1.0},
	"marchand": {"tablier": Color("54705a"), "clair": true, "chapeau": "", "barbe": 0.6},
	"marchande": {"jupe": true, "tablier": Color("e3dccb"), "clair": true, "chapeau": "", "coiffure": "chignon"},
	"aubergiste": {"haut": Color("a34a3c"), "tablier": Color("d9d0bf"), "chapeau": "", "barbe": 1.0},
	"serveuse": {"jupe": true, "haut": Color("2c2c38"), "bas": Color("2c2c38"), "tablier": Color("efeae0"), "chapeau": "coiffe", "coiffure": "chignon"},
	"forgeron": {"haut": Color("b98d68"), "bas": Color("3a3434"), "tablier": Color("5a3d2c"), "chapeau": "", "barbe": 1.0, "coiffure": "chauve"},
	"facteur": {"haut": Color("3c5a74"), "bas": Color("2c3c50"), "chapeau": "casquette", "boutons": true, "sac": Color("8a5a34")},
	"mineur": {"haut": Color("6a625a"), "bas": Color("4a443f"), "chapeau": "lampe", "barbe": 0.7},
	"guilde": {"haut": Color("7a3c3c"), "rayures": Color("d9c9a5"), "bas": Color("2c2c38"), "chapeau": "melon", "barbe": 0.8},
	"combattant": {"haut": Color("8a5a3c"), "bas": Color("4a3a34"), "chapeau": "", "epaulettes": true, "ceinture": Color("c79a4b"), "coiffure": "court", "accent": Color("b9c2d0")},
	"combattante": {"haut": Color("7a3f34"), "bas": Color("3c3438"), "chapeau": "", "epaulettes": true, "ceinture": Color("c79a4b"), "coiffure": "queue", "accent": Color("b9c2d0")},
	"savant": {"haut": Color("5f83a5"), "bas": Color("46637f"), "jupe": true, "chapeau": "toque", "lunettes": true},
	"etrangere": {"haut": Color("a9763c"), "bas": Color("6d4a34"), "jupe": true, "chapeau": "", "coiffure": "queue", "peau": Color("6a4668")},
	"etranger": {"haut": Color("5f6f58"), "bas": Color("4a4038"), "chapeau": "", "coiffure": "court", "peau": Color("6a4668")},
	"musicien": {"haut": Color("a3343a"), "bas": Color("24304f"), "chapeau": "casquette", "boutons": true, "epaulettes": true},
}

static var _planches: Dictionary[String, ImageTexture] = {}


## Même modèle et même graine : même personne, d'une scène à l'autre.
static func planche(modele: String, graine: int, accent: Color = Color(0, 0, 0, 0)) -> ImageTexture:
	var cle := "%s:%d:%s" % [modele, graine, accent.to_html()]
	if not _planches.has(cle):
		_planches[cle] = ImageTexture.create_from_image(dessiner(modele, graine, accent))
	return _planches[cle]


static func est_enfant(modele: String) -> bool:
	return modele in ["enfant", "fillette"]


static func dessiner(modele: String, graine: int, accent: Color) -> Image:
	if modele in ["chat", "chien"]:
		return _animal(modele, graine)
	var alea := RandomNumberGenerator.new()
	alea.seed = hash(modele) + graine * 6151
	var m: Dictionary = MODELES.get(modele, MODELES["ouvrier"]).duplicate()
	var reserve: Array[Color] = CLAIRES if m.get("clair", false) else SOMBRES
	if not m.has("haut"):
		m["haut"] = reserve[alea.randi() % reserve.size()]
	if not m.has("bas"):
		m["bas"] = (m["haut"] as Color).darkened(0.12) if m.get("jupe", false) else SOMBRES[alea.randi() % SOMBRES.size()]
	if accent.a > 0.1:
		m["haut"] = accent
		if m.get("jupe", false):
			m["bas"] = accent.darkened(0.1)
	if not m.has("peau"):
		m["peau"] = PEAUX[alea.randi() % PEAUX.size()]
	m["cheveux"] = CHEVEUX[alea.randi() % CHEVEUX.size()]
	if not m.has("coiffure"):
		m["coiffure"] = ["court", "court", "boucle", "chauve"][alea.randi() % 4] if not m.get("jupe", false) else ["chignon", "long", "queue"][alea.randi() % 3]
	m["barbu"] = alea.randf() < (m.get("barbe", 0.0) as float)
	m["moustache"] = alea.randf() < 0.6
	var tout := Image.create_empty(L * 4, H * 4, false, Image.FORMAT_RGBA8)
	var cadre := Rect2i(0, 0, L, H)
	for pas: int in 4:
		for ligne: int in [0, 1, 3]:
			if pas == 2:     # même image que l'arrêt
				tout.blit_rect(tout, Rect2i(0, ligne * H, L, H), Vector2i(2 * L, ligne * H))
				continue
			var im := Image.create_empty(L, H, false, Image.FORMAT_RGBA8)
			if ligne == 1:
				_profil(im, m, pas)
			else:
				_face(im, m, pas, ligne == 3)
			_contour(im)
			tout.blit_rect(im, cadre, Vector2i(pas * L, ligne * H))
		# la droite est le miroir de la gauche
		var droite := tout.get_region(Rect2i(pas * L, H, L, H))
		droite.flip_x()
		tout.blit_rect(droite, cadre, Vector2i(pas * L, 2 * H))
	return tout


## Rectangle ombré : clair en haut à gauche, sombre à droite.
static func _r(im: Image, x: int, y: int, l: int, h: int, c: Color) -> void:
	for j: int in range(maxi(y, 0), mini(y + h, H)):
		for i: int in range(maxi(x, 0), mini(x + l, L)):
			var t := c
			if l > 3 and i >= x + l - maxi(1, l / 4):
				t = c.darkened(0.22)
			elif l > 4 and i == x:
				t = c.lightened(0.1)
			if h > 5 and j == y + h - 1:
				t = t.darkened(0.15)
			im.set_pixel(i, j, t)


static func _p(im: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and x < L and y >= 0 and y < H:
		im.set_pixel(x, y, c)


static func _face(im: Image, m: Dictionary, pas: int, dos: bool) -> void:
	var peau: Color = m["peau"]
	var haut: Color = m["haut"]
	var bas: Color = m["bas"]
	var ch: Color = m["cheveux"]
	var saut := pas % 2
	var y := 0 + saut
	var cote := 1 if pas == 1 else -1
	# jambes
	var bottes := Color("3a2a24")
	if not m.get("jupe", false):
		for s: int in [0, 1]:
			var leve := 2 if saut == 1 and (s == 0) == (cote == 1) else 0
			_r(im, 11 + s * 6, 33, 4, 10 - leve, bas)
			_r(im, 11 + s * 6 - (1 - s), 42 - leve, 5, 5, bottes)
	else:
		for s: int in [0, 1]:
			var leve := 1 if saut == 1 and (s == 0) == (cote == 1) else 0
			_r(im, 12 + s * 5, 43 - leve, 4, 4, bottes)
		for j: int in 13:
			var e := j / 3
			_r(im, 10 - e, 31 + j + y, 12 + e * 2, 1, bas.darkened(0.1 if j % 4 == 3 else 0.0))
		_r(im, 6, 43 + y, 20, 1, bas.darkened(0.25))
	# bras
	var balance := cote if saut == 1 else 0
	for s: int in [0, 1]:
		var dy := balance if s == 0 else -balance
		_r(im, 7 + s * 15, 21 + y + dy, 3, 10, haut.darkened(0.12))
		_r(im, 7 + s * 15, 31 + y + dy, 3, 2, peau)
		if m.get("epaulettes", false):
			_r(im, 6 + s * 15, 20 + y, 5, 2, m.get("accent", Color("d9b25a")))
	# buste
	_r(im, 10, 20 + y, 12, 13, haut)
	if m.get("long", false):
		_r(im, 9, 32 + y, 14, 7, haut)
		if not dos:
			_r(im, 14, 33 + y, 4, 6, bas.darkened(0.2))
	if m.has("rayures"):
		for i: int in [11, 14, 17, 20]:
			for j: int in 12:
				_p(im, i, 20 + y + j, m["rayures"])
	if not dos:
		if m.get("chemise", false):
			_r(im, 14, 20 + y, 4, 8, Color("efe9dc"))
			_r(im, 15, 20 + y, 2, 5, Color("7a2f36") if haut.v < 0.5 else Color("2f4468"))
		if m.get("boutons", false):
			for j: int in 4:
				_p(im, 15, 22 + y + j * 3, Color("e0b95c"))
				_p(im, 16, 22 + y + j * 3, Color("b08a3c"))
	if m.get("bretelles", false):
		for i: int in [12, 19]:
			_r(im, i, 20 + y, 1, 12, Color("4a3328"))
	if m.has("ceinture"):
		_r(im, 10, 30 + y, 12, 2, m["ceinture"])
	if m.has("tablier"):
		var t: Color = m["tablier"]
		if dos:
			_r(im, 10, 30 + y, 12, 1, t)
		else:
			_r(im, 12, 23 + y, 8, 8, t)
			_r(im, 10, 31 + y, 12, 9, t)
	if m.has("etole"):
		for i: int in [12, 18]:
			_r(im, i, 20 + y, 2, 18, m["etole"])
	if m.has("sac"):
		for j: int in 10:
			_p(im, 11 + j, 20 + y + j, m["sac"])
		_r(im, 20, 29 + y, 5, 6, m["sac"])
	# tête
	_r(im, 13, 18 + y, 6, 3, peau.darkened(0.2))
	_r(im, 10, 8 + y, 12, 11, peau)
	_r(im, 11, 7 + y, 10, 1, peau)
	_p(im, 10, 18 + y, Color(0, 0, 0, 0))
	_p(im, 21, 18 + y, Color(0, 0, 0, 0))
	if not dos:
		for x: int in [12, 18]:
			_r(im, x, 12 + y, 2, 3, Color("2a2030"))
			_p(im, x, 12 + y, Color("f4f0ea"))
		if m.get("lunettes", false):
			for x: int in [11, 17]:
				for i: int in 4:
					_p(im, x + i, 11 + y, Color("c79a4b"))
					_p(im, x + i, 15 + y, Color("c79a4b"))
			_p(im, 15, 13 + y, Color("c79a4b"))
			_p(im, 16, 13 + y, Color("c79a4b"))
		_p(im, 15, 17 + y, peau.darkened(0.4))
		_p(im, 16, 17 + y, peau.darkened(0.4))
		if m["barbu"]:
			if m["moustache"]:
				_r(im, 13, 15 + y, 6, 1, ch)
				_p(im, 12, 16 + y, ch)
				_p(im, 19, 16 + y, ch)
			else:
				_r(im, 10, 15 + y, 12, 5, ch)
				_r(im, 14, 16 + y, 4, 1, peau.darkened(0.4))
	_cheveux_face(im, m["coiffure"], ch, y, dos)
	_chapeau(im, m, y, 10, 12)


static func _cheveux_face(im: Image, coiffure: String, c: Color, y: int, dos: bool) -> void:
	if coiffure == "chauve":
		_r(im, 9, 12 + y, 1, 4, c)
		_r(im, 22, 12 + y, 1, 4, c)
		return
	_r(im, 10, 5 + y, 12, 3, c)
	_r(im, 9, 7 + y, 14, 2, c)
	_r(im, 9, 8 + y, 2, 6, c)
	_r(im, 21, 8 + y, 2, 6, c)
	if dos:
		_r(im, 10, 8 + y, 12, 9, c)
	match coiffure:
		"boucle":
			for i: int in 5:
				_r(im, 8 + i * 3, 4 + y + (i % 2), 3, 3, c.lightened(0.06 * (i % 2)))
			_r(im, 8, 8 + y, 2, 8, c)
			_r(im, 22, 8 + y, 2, 8, c)
		"chignon":
			_r(im, 13, 1 + y, 6, 5, c.lightened(0.08))
		"long":
			_r(im, 8, 9 + y, 2, 15, c)
			_r(im, 22, 9 + y, 2, 15, c)
			if dos:
				_r(im, 9, 9 + y, 14, 17, c)
		"queue":
			if dos:
				_r(im, 14, 8 + y, 4, 18, c.lightened(0.08))
			else:
				_r(im, 22, 7 + y, 3, 10, c.lightened(0.08))


static func _chapeau(im: Image, m: Dictionary, y: int, x: int, l: int) -> void:
	var type: String = m.get("chapeau", "")
	var haut: Color = m["haut"]
	var sombre := Color("26222c")
	match type:
		"haut":
			_r(im, x, 0 + y, l, 7, sombre)
			_r(im, x, 5 + y, l, 1, Color("7a6a5a"))
			_r(im, x - 3, 7 + y, l + 6, 2, sombre)
		"melon":
			_r(im, x + 1, 2 + y, l - 2, 2, sombre.lightened(0.1))
			_r(im, x, 4 + y, l, 3, sombre.lightened(0.1))
			_r(im, x - 2, 7 + y, l + 4, 1, sombre)
		"casquette":
			var c := haut.darkened(0.25)
			_r(im, x - 1, 4 + y, l + 2, 4, c)
			_r(im, x + 1, 3 + y, l - 2, 1, c)
			_r(im, x - 2, 8 + y, l + 2, 1, c.darkened(0.35))
		"capeline":
			var c := haut.lightened(0.3)
			_r(im, x + 1, 3 + y, l - 2, 4, c)
			_r(im, x - 5, 7 + y, l + 10, 2, c)
			_r(im, x + 1, 6 + y, l - 2, 1, haut.darkened(0.3))
			_r(im, x + l - 3, 3 + y, 3, 3, Color("c2505a"))
		"casque":
			_r(im, x + 2, 1 + y, l - 4, 2, haut)
			_r(im, x, 3 + y, l, 5, haut)
			_r(im, x - 1, 8 + y, l + 2, 1, haut.darkened(0.4))
			_r(im, x + l / 2 - 1, 4 + y, 2, 3, Color("e0d8b8"))
		"bonnet":
			_r(im, x, 0 + y, l, 8, Color("2a2c3a"))
			_r(im, x, 7 + y, l, 1, Color("d9b25a"))
			_r(im, x + l / 2 - 1, 2 + y, 2, 3, VilleAtelier.C_LUMERITE)
		"lampe":
			_r(im, x, 3 + y, l, 5, Color("8a7a52"))
			_r(im, x - 1, 8 + y, l + 2, 1, Color("6a5c3c"))
			_r(im, x + l / 2 - 1, 4 + y, 3, 3, Color("dff2ff"))
		"toque":
			_r(im, x, 3 + y, l, 5, haut.darkened(0.3))
			_r(im, x - 2, 2 + y, l + 4, 2, haut.darkened(0.4))
		"coiffe":
			_r(im, x, 4 + y, l, 3, Color("f4f0e6"))
		"foulard":
			_r(im, x - 1, 4 + y, l + 2, 5, haut.lightened(0.2))
			_r(im, x - 1, 8 + y, 2, 6, haut.lightened(0.2))
			_r(im, x + l - 1, 8 + y, 2, 6, haut.lightened(0.1))


## Profil tourné vers la gauche.
static func _profil(im: Image, m: Dictionary, pas: int) -> void:
	var peau: Color = m["peau"]
	var haut: Color = m["haut"]
	var bas: Color = m["bas"]
	var ch: Color = m["cheveux"]
	var y := pas % 2
	var bottes := Color("3a2a24")
	if not m.get("jupe", false):
		if y == 0:
			_r(im, 13, 33, 7, 10, bas)
			_r(im, 12, 42, 7, 5, bottes)
		else:
			for j: int in 9:
				_r(im, 15 + j / 2, 33 + j, 4, 1, bas.darkened(0.25))
				_r(im, 13 - j / 2, 33 + j, 4, 1, bas)
			_r(im, 18, 41, 6, 4, bottes.darkened(0.2))
			_r(im, 7, 42, 6, 5, bottes)
	else:
		_r(im, 12 - y * 2, 43, 6, 4, bottes)
		if y == 1:
			_r(im, 17, 42, 5, 4, bottes)
		for j: int in 13:
			var e := j / 4
			_r(im, 11 - e, 31 + j + y, 10 + e * 2, 1, bas.darkened(0.1 if j % 4 == 3 else 0.0))
		_r(im, 8, 43 + y, 16, 1, bas.darkened(0.25))
	_r(im, 11, 20 + y, 10, 13, haut)
	_r(im, 18, 22 + y, 3, 11, haut.darkened(0.12))
	if m.get("long", false):
		_r(im, 11, 32 + y, 11, 7, haut)
	if m.get("chemise", false):
		_r(im, 11, 20 + y, 2, 8, Color("efe9dc"))
	if m.has("rayures"):
		for j: int in 12:
			_p(im, 14, 20 + y + j, m["rayures"])
			_p(im, 18, 20 + y + j, m["rayures"])
	if m.get("boutons", false):
		for j: int in 4:
			_p(im, 12, 22 + y + j * 3, Color("e0b95c"))
	if m.has("ceinture"):
		_r(im, 11, 30 + y, 10, 2, m["ceinture"])
	if m.has("tablier"):
		_r(im, 11, 24 + y, 4, 15, m["tablier"])
	if m.has("etole"):
		_r(im, 12, 20 + y, 2, 18, m["etole"])
	if m.has("sac"):
		_r(im, 15, 29 + y, 6, 6, m["sac"])
	var avance := [0, -3, 0, 3][pas] as int
	_r(im, 14 + avance / 2, 21 + y, 4, 5, haut.darkened(0.16))
	_r(im, 14 + avance, 26 + y, 4, 5, haut.darkened(0.16))
	_r(im, 14 + avance, 31 + y, 3, 2, peau)
	if m.get("epaulettes", false):
		_r(im, 13, 20 + y, 6, 2, m.get("accent", Color("d9b25a")))
	_r(im, 14, 18 + y, 5, 3, peau.darkened(0.2))
	_r(im, 10, 8 + y, 11, 11, peau)
	_p(im, 9, 14 + y, peau)
	_r(im, 11, 12 + y, 2, 3, Color("2a2030"))
	_p(im, 12, 12 + y, Color("f4f0ea"))
	_p(im, 10, 17 + y, peau.darkened(0.4))
	if m.get("lunettes", false):
		for i: int in 8:
			_p(im, 10 + i, 11 + y, Color("c79a4b"))
	if m["barbu"]:
		if m["moustache"]:
			_r(im, 9, 15 + y, 4, 1, ch)
		else:
			_r(im, 10, 16 + y, 8, 4, ch)
	var coiffure: String = m["coiffure"]
	if coiffure == "chauve":
		_r(im, 17, 11 + y, 4, 5, ch)
	else:
		_r(im, 10, 5 + y, 12, 3, ch)
		_r(im, 15, 8 + y, 8, 4, ch)
		_r(im, 17, 11 + y, 6, 6, ch)
		match coiffure:
			"chignon": _r(im, 19, 2 + y, 6, 6, ch.lightened(0.08))
			"long": _r(im, 18, 10 + y, 6, 15, ch)
			"queue":
				_r(im, 22, 6 + y, 4, 5, ch.lightened(0.08))
				_r(im, 23, 10 + y, 4, 10, ch)
			"boucle":
				for i: int in 4:
					_r(im, 11 + i * 3, 4 + y + (i % 2), 3, 3, ch.lightened(0.06 * (i % 2)))
				_r(im, 21, 8 + y, 3, 9, ch)
	_chapeau(im, m, y, 10, 11)


static func _contour(im: Image) -> void:
	var avant := im.duplicate() as Image
	for j: int in H:
		for i: int in L:
			if avant.get_pixel(i, j).a > 0.5:
				continue
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var p := Vector2i(i, j) + d
				if p.x >= 0 and p.x < L and p.y >= 0 and p.y < H and avant.get_pixelv(p).a > 0.5:
					im.set_pixel(i, j, CONTOUR)
					break


static func _animal(modele: String, graine: int) -> Image:
	var c: Color = [Color("33303a"), Color("c98a4a"), Color("d9d2c8"), Color("8a6a4c")][graine % 4]
	var chien := modele == "chien"
	var tout := Image.create_empty(L * 4, H * 4, false, Image.FORMAT_RGBA8)
	for ligne: int in 4:
		for pas: int in 4:
			var im := Image.create_empty(L, H, false, Image.FORMAT_RGBA8)
			var k := pas % 2
			if ligne == 1 or ligne == 2:
				var g := 2 if chien else 0
				_r(im, 10, 34 - g, 13, 6 + g, c)
				for x: int in [10, 13, 18, 21]:
					_r(im, x + (k if x % 2 == 0 else -k), 40, 2, 6, c.darkened(0.15))
				_r(im, 5, 28 - g, 8, 8, c)
				_r(im, 6, 26 - g, 2, 3, c.darkened(0.2))
				_r(im, 10, 26 - g, 2, 3, c.darkened(0.2))
				_r(im, 23, 26 + k * 2, 2, 10, c)
				_p(im, 7, 31 - g, Color("e8d34a") if not chien else Color.BLACK)
				if chien:
					_r(im, 3, 32 - g, 3, 3, c.lightened(0.2))
				if ligne == 2:
					im.flip_x()
			else:
				_r(im, 11, 34, 10, 9, c)
				for x: int in [11, 18]:
					_r(im, x, 42 - (k if x == 11 else 0), 3, 4, c.darkened(0.15))
				_r(im, 10, 26, 12, 9, c)
				_r(im, 10, 23, 3, 4, c.darkened(0.2))
				_r(im, 19, 23, 3, 4, c.darkened(0.2))
				if ligne == 0:
					for x: int in [13, 18]:
						_r(im, x, 29, 1, 2, Color("e8d34a") if not chien else Color.BLACK)
					_p(im, 15, 32, Color("d98a8a"))
					_p(im, 16, 32, Color("d98a8a"))
				else:
					_r(im, 15, 30 - k, 2, 12, c.darkened(0.25))
			_contour(im)
			tout.blit_rect(im, Rect2i(0, 0, L, H), Vector2i(pas * L, ligne * H))
	return tout
