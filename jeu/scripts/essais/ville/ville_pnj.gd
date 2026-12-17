@tool
class_name VillePnj
extends VilleInteractif
## Habitant : se promène le long de son parcours, se tourne vers Maewa et lui parle.

@export_enum("bourgeois", "bourgeoise", "ouvrier", "ouvriere", "bleu", "garde", "soldat", "pretre", "enfant", "fillette",
	"industriel", "marchand", "marchande", "aubergiste", "serveuse", "forgeron", "facteur", "mineur", "guilde", "combattant",
	"combattante", "savant", "etrangere", "etranger", "musicien", "chat", "chien") var modele: String = "bourgeois"
## Planche de assets/carte/pnj/ (sans .png) : 8 directions de 48 × 64. Vide ou absente : habitant
## dessiné par le code d'après « modele ».
@export var sprite: String = ""
## Change la personne : peau, cheveux, couleurs.
@export var graine: int = 1
## Couleur du haut ; transparent : celle du modèle.
@export var couleur: Color = Color(0, 0, 0, 0)
@export_enum("face", "gauche", "droite", "dos") var regard: int = 0
## Points de passage autour de la position de départ ; vide : reste sur place.
@export var parcours: PackedVector2Array = PackedVector2Array()
@export var vitesse: float = 0.75
@export var pause: float = 1.6
## Phrase dite tout haut au passage de Maewa.
@export var bulle: String = ""
## N'apparaît que si la condition est vraie (voir VilleEtat.verifie).
@export var condition: String = ""

const COTES: Array[Vector3] = [Vector3.BACK, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD]
const PIXEL := 0.0115

## Colonne de la planche selon l'angle vu par la caméra, de face puis en tournant vers la droite.
const DIRECTIONS := 8

var en_discussion: bool
var _planche: Texture2D
var _sprite: Sprite3D
var _bulle: Label3D
var _depart: Vector3
var _etape: int
var _attente: float
var _temps: float
var _direction: Vector3
var _joueur: Node3D


func _ready() -> void:
	if not Engine.is_editor_hint():
		super()
	if verbe == "Entrer":
		verbe = "Parler"
	_depart = position
	_direction = COTES[regard]
	_attente = fposmod(graine * 0.37, 1.0) * pause
	_sprite = Sprite3D.new()
	_planche = Planches.texture("carte/pnj/%s.png" % sprite) if sprite != "" else null
	_sprite.pixel_size = PIXEL * (0.78 if VilleHabits.est_enfant(modele) else (0.7 if modele in ["chat", "chien"] else 1.0))
	_sprite.hframes = 4
	_sprite.vframes = 4
	_sprite.offset = Vector2(0, 24)
	_sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _planche != null:
		_sprite.texture = _planche
		_sprite.pixel_size = PIXEL
		_sprite.hframes = DIRECTIONS
		_sprite.vframes = 1
		_sprite.offset = Vector2(0, 32)
		# plan face à la caméra : ne penche pas sur les bords de l'écran
		_sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	else:
		_sprite.texture = VilleHabits.planche(modele, graine, couleur)
	add_child(_sprite, false, Node.INTERNAL_MODE_BACK)
	var ombre := VilleBatisseur.new()
	ombre.cylindre(VilleMatieres.uni_sol(), 0, 0.012, 0, 0.13, 0.13, 0.004, Color(0.2, 0.19, 0.24), 10)
	ombre.poser_dans(self, false)
	if bulle != "":
		_bulle = Label3D.new()
		_bulle.text = bulle
		_bulle.font_size = 32
		_bulle.pixel_size = 0.0042
		_bulle.outline_size = 12
		_bulle.width = 420
		_bulle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_bulle.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_bulle.no_depth_test = true
		_bulle.render_priority = 3
		_bulle.outline_render_priority = 2
		_bulle.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		_bulle.position.y = 0.95
		_bulle.visible = false
		add_child(_bulle, false, Node.INTERNAL_MODE_BACK)
	if Engine.is_editor_hint():
		return
	if modele not in ["chat", "chien"]:
		var corps := AnimatableBody3D.new()
		corps.sync_to_physics = false
		var forme := CollisionShape3D.new()
		var cylindre := CylinderShape3D.new()
		cylindre.radius = 0.12
		cylindre.height = 0.6
		forme.shape = cylindre
		forme.position.y = 0.3
		corps.add_child(forme)
		add_child(corps, false, Node.INTERNAL_MODE_BACK)
	actualiser()


func invite() -> String:
	return "%s : %s" % [verbe, nom]


func disponible() -> bool:
	return visible and dialogue != ""


## Apparaît ou disparaît selon la condition.
func actualiser() -> void:
	visible = condition == "" or VilleEtat.verifie(condition)
	process_mode = Node.PROCESS_MODE_INHERIT if visible else Node.PROCESS_MODE_DISABLED


func regarder_vers(point: Vector3) -> void:
	_direction = (point - global_position).slide(Vector3.UP).normalized()


func portrait() -> Texture2D:
	var t := AtlasTexture.new()
	if _planche != null:
		var corps := _planche.get_image().get_region(Rect2i(0, 0, 48, 64)).get_used_rect()
		t.atlas = _planche
		t.region = Rect2(clampi(corps.get_center().x - 13, 0, 22), maxi(corps.position.y - 2, 0), 26, 26)
		return t
	t.atlas = VilleHabits.planche(modele, graine, couleur)
	t.region = Rect2(3, 0, 26, 26) if modele not in ["chat", "chien"] else Rect2(6, 22, 20, 20)
	return t


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		_afficher(0.0)
		return
	if _joueur == null:
		_joueur = get_tree().get_first_node_in_group("ville_joueur") as Node3D
	var distance := 99.0 if _joueur == null else global_position.distance_to(_joueur.global_position)
	if _bulle != null:
		_bulle.visible = distance < 2.6 and distance > 0.5 and not en_discussion and not _joueur.get("active") == false
	var marche := false
	if en_discussion:
		regarder_vers(_joueur.global_position)
	elif not parcours.is_empty() and distance > 0.42:
		marche = _avancer(delta)
	elif parcours.is_empty() and dialogue != "" and distance < 0.9:
		regarder_vers(_joueur.global_position)
	elif parcours.is_empty():
		_direction = COTES[regard]
	_temps = _temps + delta if marche else 0.0
	var camera := get_viewport().get_camera_3d()
	if camera != null and distance < 25.0:
		_afficher(camera.global_rotation.y)
		_sprite.scale.y = 1.0 if _planche != null else 1.0 / maxf(cos(camera.global_rotation.x), 0.2)


func _avancer(delta: float) -> bool:
	if _attente > 0.0:
		_attente -= delta
		return false
	var p := parcours[_etape]
	var but := _depart + Vector3(p.x, 0, p.y)
	var reste := but - position
	if reste.length() < 0.04:
		_etape = (_etape + 1) % parcours.size()
		_attente = pause
		return false
	_direction = reste.normalized()
	position += _direction * minf(vitesse * delta, reste.length())
	return true


func _afficher(lacet: float) -> void:
	var vu := _direction.rotated(Vector3.UP, -lacet)
	if _planche != null:
		_sprite.frame = posmod(roundi(atan2(vu.x, vu.z) / (TAU / DIRECTIONS)), DIRECTIONS)
		# pas de planche de marche : un petit rebond en tient lieu
		_sprite.offset.y = 32.0 + (1.0 if int(_temps * 7.0) % 2 == 1 else 0.0)
		return
	var ligne := 0 if vu.z > 0.0 else 3
	if absf(vu.x) >= absf(vu.z) - 0.01:
		ligne = 2 if vu.x > 0.0 else 1
	_sprite.frame_coords = Vector2i(int(_temps * 6.0) % 4, ligne)
