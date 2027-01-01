class_name VilleMatieres
extends RefCounted
## Matières partagées du décor de la ville. Une matière par texture, gardée d'une scène à l'autre.
## Sans assets/, les textures manquantes deviennent des couleurs unies.

const DOSSIER := "essai_3d/retro_textures/"
const DECOR: Shader = preload("res://scripts/essais/ville/decor.gdshader")
const HALO: Shader = preload("res://scripts/essais/ville/halo.gdshader")
const RAYON_PERCEE := 0.0

## Couleur de secours quand la texture manque.
const SECOURS: Dictionary[String, Color] = {
	"floor_ground_grass": Color("4c7a45"), "floor_ground_dirt": Color("6b4a35"),
	"floor_ground_sand": Color("c8b496"), "floor_ground_water": Color("3f6486"),
	"floor_stone": Color("7f8494"), "floor_wood": Color("6a4634"), "floor_tiles": Color("b5a694"),
	"wall_brick_sand": Color("b99a82"), "wall_brick_small_sand": Color("a98671"),
	"wall_brick": Color("8089a0"), "wall_timber": Color("b3a08e"), "wall_stone": Color("7d8498"),
	"roof_clay_grey": Color("6a7184"), "roof_clay_red": Color("8e4641"), "roof_thatch": Color("b59652"),
	"window": Color("3a4358"), "door": Color("5d3c29"),
	"wall_tole_rouille": Color("9a6248"), "wall_tole_verte": Color("7d9a72"), "wall_tole_bleue": Color("7088a0"),
	"wall_planches_grises": Color("9a948a"), "wall_planches": Color("8a6448"),
	"roof_tole_rouille": Color("6e4434"), "roof_tole": Color("858890"), "roof_clay_blue": Color("4a6a9a"),
	"floor_terre_battue": Color("c2905a"), "floor_terre_sombre": Color("7a5a40"),
}

static var _toutes: Dictionary[String, ShaderMaterial] = {}
static var _blanc: ImageTexture
static var _nuit: float
static var _rayon: float = RAYON_PERCEE


## Couleurs unies, données par les sommets.
static func uni() -> ShaderMaterial:
	return _matiere("uni", null, null, 0.0, 0.0)


## Toutes les matières de VilleAtelier (bois, fer, pierre, toile…) en une seule surface.
## au_sol : pour ce qu'on foule (bordures, pavés), sans trou devant Maewa.
static func atelier(au_sol: bool = false) -> ShaderMaterial:
	var cle := "atelier_sol" if au_sol else "atelier"
	var nouvelle := not _toutes.has(cle)
	var m := _matiere(cle, null, null, 0.0, 0.0)
	if nouvelle:
		m.set_shader_parameter("grains", VilleGrains.tableau())
		m.set_shader_parameter("a_grains", 1.0)
		if au_sol:
			m.set_shader_parameter("rayon_percee", 0.0)
			m.set_meta("sans_percee", true)
	return m


## Verre, braises, lanternes : brille un peu le jour, beaucoup la nuit.
static func lueur() -> ShaderMaterial:
	return _matiere("lueur", null, null, 0.15, 0.75)


## Couleur unie qui ne se troue pas devant Maewa (sols, marches).
static func uni_sol() -> ShaderMaterial:
	var m := _matiere("uni_sol", null, null, 0.0, 0.0)
	m.set_shader_parameter("rayon_percee", 0.0)
	m.set_meta("sans_percee", true)
	return m


static func texture(nom: String) -> ShaderMaterial:
	return _matiere(nom, _image(nom), null, 0.0, 0.0)


static func sol(nom: String) -> ShaderMaterial:
	var m := _matiere("sol:" + nom, _image(nom), null, 0.0, 0.0)
	m.set_shader_parameter("rayon_percee", 0.0)
	m.set_meta("sans_percee", true)
	return m


static func eau() -> ShaderMaterial:
	var m := _matiere("eau", _image("floor_ground_water"), null, 0.12, 0.2)
	m.set_shader_parameter("rayon_percee", 0.0)
	m.set_meta("sans_percee", true)
	m.set_shader_parameter("defilement", Vector2(0.035, 0.05))
	return m


## Fenêtre éteinte le jour, allumée la nuit.
static func fenetre(nom: String) -> ShaderMaterial:
	return _matiere("nuit:" + nom, _image(nom), _image(nom + "_lit"), 0.0, 0.95)


## Fenêtre allumée même le jour (vitrines, pub).
static func vitrine(nom: String) -> ShaderMaterial:
	return _matiere("jour:" + nom, _image(nom + "_lit"), null, 0.3, 0.95)


static func halo() -> ShaderMaterial:
	if not _toutes.has("halo"):
		var m := ShaderMaterial.new()
		m.shader = HALO
		m.set_shader_parameter("nuit", _nuit)
		_toutes["halo"] = m
	return _toutes["halo"]


## 0 : plein jour, 1 : nuit.
static func regler_nuit(valeur: float) -> void:
	_nuit = valeur
	for m: ShaderMaterial in _toutes.values():
		m.set_shader_parameter("nuit", valeur)


## Taille du trou devant Maewa, propre à chaque lieu. Les sols, sans trou, restent sans trou.
static func regler_rayon(valeur: float) -> void:
	_rayon = valeur
	for m: ShaderMaterial in _toutes.values():
		if m.shader == DECOR and not m.has_meta("sans_percee"):
			m.set_shader_parameter("rayon_percee", valeur)


## À appeler à chaque image : ce qui est entre « oeil » et « joueur » se troue.
static func regler_percee(joueur: Vector3, oeil: Vector3) -> void:
	for m: ShaderMaterial in _toutes.values():
		m.set_shader_parameter("joueur", joueur)
		m.set_shader_parameter("oeil", oeil)


static func _matiere(cle: String, image: Texture2D, image_nuit: Texture2D, jour: float, nuit: float) -> ShaderMaterial:
	if _toutes.has(cle):
		return _toutes[cle]
	var m := ShaderMaterial.new()
	m.shader = DECOR
	m.set_shader_parameter("image", image if image != null else _uni_blanc())
	m.set_shader_parameter("image_nuit", image_nuit if image_nuit != null else _uni_blanc())
	m.set_shader_parameter("a_image_nuit", 1.0 if image_nuit != null else 0.0)
	m.set_shader_parameter("lueur_jour", jour)
	m.set_shader_parameter("lueur_nuit", nuit)
	m.set_shader_parameter("nuit", _nuit)
	m.set_shader_parameter("rayon_percee", _rayon)
	_toutes[cle] = m
	return m


static func _image(nom: String) -> Texture2D:
	var trouvee := Planches.texture(DOSSIER + nom + ".png")
	if trouvee != null:
		return trouvee
	for debut: String in SECOURS:
		if nom.begins_with(debut):
			var c: Color = Color("ffd890") if nom.ends_with("_lit") else SECOURS[debut]
			return _aplat(c)
	return _aplat(Color.GRAY)


static func _aplat(c: Color) -> ImageTexture:
	var image := Image.create_empty(2, 2, false, Image.FORMAT_RGBA8)
	image.fill(c)
	return ImageTexture.create_from_image(image)


static func _uni_blanc() -> ImageTexture:
	if _blanc == null:
		_blanc = _aplat(Color.WHITE)
	return _blanc
