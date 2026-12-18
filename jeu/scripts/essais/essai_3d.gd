@tool
extends Node3D
## Essai visuel jetable : décor 3D basse résolution et personnage en sprite, façon Inazuma Eleven DS.
## Les réglages s'appliquent aussi dans l'éditeur. C et V tournent la caméra (touches provisoires).

@export_group("Caméra")
@export_range(20.0, 80.0, 1.0, "degrees") var plongee: float = 40.0
@export_range(2.0, 20.0, 0.1) var distance: float = 6.0
@export_range(10.0, 75.0, 1.0, "degrees") var champ_de_vision: float = 30.0
@export var orthogonale: bool = false
## Hauteur visible en vue orthogonale, en unités.
@export_range(1.0, 12.0, 0.1) var hauteur_orthogonale: float = 4.1
## Point visé au-dessus des pieds de Maewa.
@export var hauteur_visee: float = 0.3
## Plus c'est grand, plus la caméra colle à Maewa.
@export var vitesse_suivi: float = 6.0
@export var vitesse_rotation: float = 8.0
@export_range(-180.0, 180.0, 45.0, "degrees") var angle_de_depart: float = 0.0

@export_group("Rendu")
## Textures au plus proche (pixels nets). Décocher pour comparer avec des textures lissées.
@export var textures_nettes: bool = true
## Dessine la 3D en 640 × 360 puis l'agrandit. Décocher : 3D à la résolution de la fenêtre.
@export var gros_pixels: bool = true
## Éclaircit ou teinte la terre du chemin, pour que le bois s'en détache.
@export var teinte_terre: Color = Color(1.15, 1.12, 1.08)
@export_range(0.0, 3.0, 0.05) var saturation: float = 1.3
@export_range(0.0, 3.0, 0.05) var luminosite: float = 1.1
@export_range(0.0, 3.0, 0.05) var contraste: float = 1.05
@export_range(0.0, 4.0, 0.05) var force_soleil: float = 1.2
@export var couleur_soleil: Color = Color(1.0, 0.93, 0.78)
@export_range(0.0, 4.0, 0.05) var force_ambiante: float = 0.7
@export var couleur_ambiante: Color = Color(0.72, 0.78, 0.95)
@export var couleur_fond: Color = Color(0.47, 0.66, 0.78)

## Aucune action du projet n'utilise ces touches.
const TOUCHE_GAUCHE := KEY_C
const TOUCHE_DROITE := KEY_V
const PAS := PI / 4.0
## Murs et charpentes à cacher quand ils passent entre la caméra et Maewa.
## Leur axe Z doit pointer vers l'intérieur du lieu.
const GROUPE_CLOISONS := "essai_cloison"

var _lacet_voulu: float
var _lacet: float
var _cible: Vector3
var _filtre_applique: int = -1
var _teinte_appliquee: Color = Color.WHITE

@onready var _camera: Camera3D = %Camera
@onready var _soleil: DirectionalLight3D = %Soleil
@onready var _monde: WorldEnvironment = %Monde
@onready var _maewa: Node3D = %Maewa


func _ready() -> void:
	_lacet_voulu = deg_to_rad(angle_de_depart)
	recaler()


func _exit_tree() -> void:
	if not Engine.is_editor_hint():
		get_viewport().scaling_3d_scale = 1.0
		get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR


func _unhandled_key_input(event: InputEvent) -> void:
	var touche := event as InputEventKey
	if Engine.is_editor_hint() or not touche.pressed or touche.echo:
		return
	if touche.keycode == TOUCHE_GAUCHE:
		tourner(-1)
	elif touche.keycode == TOUCHE_DROITE:
		tourner(1)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		_lacet_voulu = deg_to_rad(angle_de_depart)
		recaler()
		return
	_lacet = lerpf(_lacet, _lacet_voulu, 1.0 - exp(-vitesse_rotation * delta))
	_cible = _cible.lerp(_maewa.global_position, 1.0 - exp(-vitesse_suivi * delta))
	_placer_camera()
	_regler_rendu()
	_cacher_cloisons()


## Tourne la caméra d'un nombre de pas de 45°.
func tourner(pas: int) -> void:
	_lacet_voulu += pas * PAS


## Place la caméra tout de suite, sans glissement.
func recaler() -> void:
	_lacet = _lacet_voulu
	_cible = _maewa.global_position
	_placer_camera()
	_regler_rendu()


func _placer_camera() -> void:
	var base := Basis.from_euler(Vector3(-deg_to_rad(plongee), _lacet, 0.0))
	var vise := _cible + Vector3.UP * hauteur_visee
	_camera.global_transform = Transform3D(base, vise + base.z * distance)
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL if orthogonale else Camera3D.PROJECTION_PERSPECTIVE
	_camera.fov = champ_de_vision
	_camera.size = hauteur_orthogonale


func _cacher_cloisons() -> void:
	var vers_camera := Vector3.BACK.rotated(Vector3.UP, _lacet)
	for noeud: Node in get_tree().get_nodes_in_group(GROUPE_CLOISONS):
		var cloison := noeud as Node3D
		cloison.visible = cloison.global_basis.z.normalized().dot(vers_camera) > -0.3


func _regler_rendu() -> void:
	var env := _monde.environment
	env.adjustment_enabled = true
	env.adjustment_saturation = saturation
	env.adjustment_brightness = luminosite
	env.adjustment_contrast = contraste
	env.background_color = couleur_fond
	env.ambient_light_color = couleur_ambiante
	env.ambient_light_energy = force_ambiante
	_soleil.light_energy = force_soleil
	_soleil.light_color = couleur_soleil
	if teinte_terre != _teinte_appliquee:
		_teinte_appliquee = teinte_terre
		_teinter_terre(teinte_terre)
	if _filtre_applique != int(textures_nettes):
		_filtre_applique = int(textures_nettes)
		_filtrer(textures_nettes)
	if not Engine.is_editor_hint():
		var vue := get_viewport()
		var agrandissement := maxf(get_tree().root.get_final_transform().get_scale().x, 1.0)
		vue.scaling_3d_mode = Viewport.SCALING_3D_MODE_NEAREST if gros_pixels else Viewport.SCALING_3D_MODE_BILINEAR
		vue.scaling_3d_scale = 1.0 / agrandissement if gros_pixels else 1.0


## Les modèles Kenney arrivent avec des textures lissées : on change le filtre de leurs matériaux.
func _filtrer(net: bool) -> void:
	for noeud: Node in $Decor.find_children("*", "MeshInstance3D", true, false):
		var modele := noeud as MeshInstance3D
		for i: int in modele.mesh.get_surface_count():
			var matiere := modele.get_active_material(i) as BaseMaterial3D
			if matiere == null:
				continue
			matiere.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST if net \
				else BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			if matiere.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				matiere.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR


## Toutes les dalles de terre partagent la même matière : il suffit de changer la première.
func _teinter_terre(teinte: Color) -> void:
	var dalle := get_node_or_null("Decor/Sol/Terre")
	if dalle == null:
		return
	for noeud: Node in dalle.find_children("*", "MeshInstance3D", true, false):
		var matiere := (noeud as MeshInstance3D).get_active_material(0) as BaseMaterial3D
		if matiere != null:
			matiere.albedo_color = teinte
