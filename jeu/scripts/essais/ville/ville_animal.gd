@tool
class_name VilleAnimal
extends Node3D
## Animal en sprite : montre, parmi 8 directions, celle qui correspond à son orientation (+Z)
## vue par la caméra. Planche de assets/carte/animaux/, même ordre que les habitants.

const DIRECTIONS := 8
const PIXEL := 0.0115

## Sous-dossier de assets/carte/ : « animaux », ou « pnj » pour un personnage assis.
@export var dossier: String = "animaux"
@export var sprite: String = "cheval_bai"
## Agrandit le sprite par rapport aux habitants (1 : pixels de la même taille).
@export var echelle: float = 1.0
## Lignes de pixels cachées en bas de la planche (jambes d'un personnage assis).
@export var coupe: int = 0
## Hauteur des brancards entre lesquels se tient l'animal (0 : aucun). Le sprite, penché vers la
## caméra, est avancé pour que la tige du fond passe derrière lui et celle de devant, devant.
@export var brancards: float = 0.0
## Longueur de l'ombre, le long de Z (0 : pas d'ombre).
@export var longueur: float = 0.62

var _sprite: Sprite3D
var _avant: Vector3
var _temps: float


static func existe(nom: String, ou: String = "animaux") -> bool:
	return Planches.texture("carte/%s/%s.png" % [ou, nom]) != null


func _ready() -> void:
	var planche := Planches.texture("carte/%s/%s.png" % [dossier, sprite])
	if planche == null:
		return
	_sprite = Sprite3D.new()
	_sprite.texture = planche
	_sprite.pixel_size = PIXEL * echelle
	_sprite.hframes = DIRECTIONS
	_sprite.region_enabled = true
	_sprite.region_rect = Rect2(0, 0, planche.get_width(), planche.get_height() - coupe)
	_sprite.offset = Vector2(0, _sprite.region_rect.size.y / 2.0)
	_sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sprite, false, Node.INTERNAL_MODE_BACK)
	_avant = global_position
	if longueur <= 0.0:
		return
	var ombre := VilleBatisseur.new()
	ombre.cylindre(VilleMatieres.uni_sol(), 0, 0, 0, 0.5, 0.5, 0.004, Color(0.2, 0.19, 0.24), 12)
	var vue := ombre.poser_dans(self, false)
	vue.position.y = 0.014
	vue.scale = Vector3(0.3, 1.0, longueur)


func _process(delta: float) -> void:
	if _sprite == null:
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var vers := global_basis.z.rotated(Vector3.UP, -camera.global_rotation.y)
	_sprite.frame = posmod(roundi(atan2(vers.x, vers.z) / (TAU / DIRECTIONS)), DIRECTIONS)
	if brancards > 0.0:
		var ecart := camera.global_position - global_position
		var part := brancards * camera.global_basis.z.y / maxf(ecart.dot(camera.global_basis.z), 0.1)
		# avancé vers l'œil et réduit d'autant : à l'écran, rien ne bouge
		_sprite.global_position = global_position + ecart * part
		_sprite.pixel_size = PIXEL * echelle * (1.0 - part)
	if coupe > 0:
		return
	# pas de planche de marche : un petit rebond en tient lieu
	var avance := Vector2(global_position.x - _avant.x, global_position.z - _avant.z).length() > 0.0005
	_avant = global_position
	_temps = _temps + delta if avance else 0.0
	_sprite.offset.y = _sprite.texture.get_height() / 2.0 + (1.0 if int(_temps * 7.0) % 2 == 1 else 0.0)
