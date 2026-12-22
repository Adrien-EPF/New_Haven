class_name VilleLieu
extends Node3D
## Un endroit où se promener : caméra, lumière du moment, interactions, portes et discussions.
## Touches provisoires : C et V tournent la caméra, N change l'heure, M ouvre le plan,
## I ouvre le sac. E maintenu : courir.

@export var nom_lieu: String = ""
@export var exterieur: bool = true
@export_group("Caméra")
## Valeurs de référence (petite ville, 18 décembre 2026) : 40 et 6 dehors, 50 et 6,5 à l'intérieur.
@export_range(15.0, 80.0, 1.0) var plongee: float = 40.0
@export_range(3.0, 30.0, 0.1) var distance: float = 6.0
@export var hauteur_visee: float = 0.35
@export var vitesse_suivi: float = 6.0
@export var rotation_permise: bool = true
@export_group("Maewa")
@export var marche: float = 2.3
@export var course: float = 4.2
## Images par seconde de l'animation, en marchant puis en courant.
@export var images_marche: float = 8.5
@export var images_course: float = 12.0
@export_group("Transparence")
## Rayon du trou tramé dans ce qui cache Maewa, mesuré à sa hauteur (0 : pas de trou).
@export_range(0.0, 3.0, 0.05) var rayon_percee: float = 0.0
## Demi-largeur de la bande, autour de Maewa, où un bâtiment qui gêne s'efface en entier (0 : jamais).
@export_range(0.0, 8.0, 0.1) var largeur_effacement: float = 0.0
@export_group("Rendu")
## Dessine la 3D en 640 × 360 puis l'agrandit, comme les autres essais.
@export var gros_pixels: bool = false
@export var ambiance_interieure: Color = Color("f0d8b8")
@export var force_interieure: float = 0.6
@export_group("Plan et discussions")
## Partie du monde (x, z) que montre le plan (touche M).
@export var bornes_plan: Rect2 = Rect2(-50, -38, 104, 70)
@export_file("*.json") var fichier_dialogues: String = DIALOGUES

const DIALOGUES := "res://donnees/dialogues/essai-ville.json"
const COMBAT := "res://scenes/combat/combat.tscn"
## Soleil (couleur, force, hauteur, lacet), ambiance (couleur, force), ciel, nuit.
const MOMENTS: Array[Dictionary] = [
	{"nom": "Jour", "soleil": Color(1.0, 0.94, 0.8), "force": 0.82, "angle": Vector2(-52, -38), "ambiance": Color(0.74, 0.79, 0.92), "fond": 0.5, "ciel": Color("9cc0d8"), "nuit": 0.0},
	{"nom": "Soir", "soleil": Color(1.0, 0.8, 0.55), "force": 0.6, "angle": Vector2(-30, -58), "ambiance": Color(0.62, 0.62, 0.85), "fond": 0.5, "ciel": Color("d8916a"), "nuit": 0.6},
	{"nom": "Nuit", "soleil": Color(0.5, 0.62, 1.0), "force": 0.32, "angle": Vector2(-58, 30), "ambiance": Color(0.36, 0.44, 0.74), "fond": 0.62, "ciel": Color("141a33"), "nuit": 1.0},
]

var occupe: bool
var _donnees: Dictionary
var _lacet: float
var _lacet_voulu: float
var _plongee: float
var _distance: float
var _champ: float = 30.0
var _cible: Vector3
var _zone: VilleZone
var _proche: VilleInteractif
var _interactifs: Array[VilleInteractif] = []
var _nuit: float

@onready var maewa: Maewa3D = %Maewa
@onready var interface: VilleInterface = %Interface
@onready var _camera: Camera3D = %Camera
@onready var _soleil: DirectionalLight3D = %Soleil
@onready var _monde: WorldEnvironment = %Monde


func _ready() -> void:
	_donnees = DonneesCombat.lire_json(fichier_dialogues)
	maewa.add_to_group("ville_joueur")
	var repere := get_node_or_null("Arrivees/" + VilleEtat.arrivee) as Node3D if VilleEtat.arrivee != "" else null
	if repere != null:
		maewa.global_position = repere.global_position
		maewa.regarder_vers(repere.global_position + repere.global_basis.z)
	VilleEtat.arrivee = ""
	for n: Node in get_tree().get_nodes_in_group("ville_interactif"):
		_interactifs.append(n as VilleInteractif)
	_plongee = plongee
	_distance = distance
	_cible = maewa.global_position
	VilleMatieres.regler_rayon(rayon_percee)
	interface.agir = _agir
	_regler_moment(false)
	_regler_rendu()
	_changer_zone(true)
	_placer_camera()
	if not exterieur or _zone == null:
		interface.annoncer(nom_lieu)
	interface.eclairer()
	if Partie.dernier_resultat != "":
		var resultat := Partie.dernier_resultat
		Partie.dernier_resultat = ""
		Partie.scene_retour = Partie.COUR
		parler("gala_" + resultat, null)


func _exit_tree() -> void:
	get_viewport().scaling_3d_scale = 1.0
	get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR


func _unhandled_input(event: InputEvent) -> void:
	if occupe:
		return
	if event.is_action_pressed("valider") and _proche != null:
		get_viewport().set_input_as_handled()
		_utiliser(_proche)
		return
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_suspendre(interface.ouvrir_aide)
		return
	var clic := event as InputEventMouseButton
	if clic != null and clic.pressed and clic.button_index == MOUSE_BUTTON_LEFT and _proche != null:
		_utiliser(_proche)
		return
	var touche := event as InputEventKey
	if touche == null or not touche.pressed or touche.echo:
		return
	match touche.keycode:
		KEY_C when rotation_permise:
			_lacet_voulu -= PI / 4
		KEY_V when rotation_permise:
			_lacet_voulu += PI / 4
		KEY_N:
			VilleEtat.moment = (VilleEtat.moment + 1) % MOMENTS.size()
			_regler_moment(true)
			interface.annoncer(MOMENTS[VilleEtat.moment]["nom"])
		KEY_M when exterieur:
			_suspendre(interface.ouvrir_plan.bind(maewa, get_tree()))
		KEY_I:
			_suspendre(interface.ouvrir_sac)


func _physics_process(delta: float) -> void:
	maewa.vitesse = course if Input.is_action_pressed("accelerer") else marche
	maewa.images_par_seconde = images_course if Input.is_action_pressed("accelerer") else images_marche
	var k := 1.0 - exp(-vitesse_suivi * delta)
	_lacet = lerpf(_lacet, _lacet_voulu, 1.0 - exp(-8.0 * delta))
	_cible = _cible.lerp(maewa.global_position, k)
	_plongee = lerpf(_plongee, _zone.plongee if _zone != null else plongee, 1.0 - exp(-1.6 * delta))
	_distance = lerpf(_distance, _zone.distance if _zone != null else distance, 1.0 - exp(-1.6 * delta))
	_champ = lerpf(_champ, _zone.champ if _zone != null else 30.0, 1.0 - exp(-1.6 * delta))
	_placer_camera()
	_regler_rendu()
	_degager_vue(delta)
	_changer_zone(false)
	_chercher_proche()


func _placer_camera() -> void:
	var base := Basis.from_euler(Vector3(-deg_to_rad(_plongee), _lacet, 0.0))
	var vise := _cible + Vector3.UP * hauteur_visee
	_camera.global_transform = Transform3D(base, vise + base.z * _distance)
	_camera.fov = _champ
	VilleMatieres.regler_percee(maewa.global_position + Vector3.UP * 0.3, _camera.global_position)


## Efface les bâtiments qui se dressent entre la caméra et les abords de Maewa.
func _degager_vue(delta: float) -> void:
	var oeil := _camera.global_position
	var cote := _camera.global_basis.x
	for n: Node in get_tree().get_nodes_in_group("ville_batiment"):
		var b := n as VilleBatiment
		var cache := false
		if largeur_effacement > 0.0 and b.global_position.distance_to(maewa.global_position) < 18.0:
			for k: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
				var ecart := cote * k * largeur_effacement
				if b.cache(oeil + ecart * 0.5, maewa.global_position + ecart + Vector3.UP * 0.35):
					cache = true
					break
		b.fondre(1.0 if cache else 0.0, delta)


func _changer_zone(debut: bool) -> void:
	var meilleure: VilleZone = null
	for n: Node in get_tree().get_nodes_in_group("ville_zone"):
		var z := n as VilleZone
		if z.contient(maewa.global_position) and (meilleure == null or z.priorite > meilleure.priorite):
			meilleure = z
	if meilleure == _zone:
		return
	var ancien := _zone.nom if _zone != null else ""
	_zone = meilleure
	if _zone == null:
		return
	if debut:
		_plongee = _zone.plongee
		_distance = _zone.distance
		_champ = _zone.champ
	if _zone.nom != ancien and _zone.nom != "":
		interface.annoncer(_zone.nom)


func _chercher_proche() -> void:
	_proche = null
	if not occupe:
		var minimum := INF
		for i: VilleInteractif in _interactifs:
			var d := i.global_position.distance_to(maewa.global_position)
			if d < i.rayon and d < minimum and i.disponible():
				minimum = d
				_proche = i
	if _proche == null:
		interface.inviter("", Vector2.ZERO)
	else:
		var ou := _camera.unproject_position(_proche.global_position + Vector3.UP * 1.15)
		interface.inviter(_proche.invite(), ou)


func _utiliser(i: VilleInteractif) -> void:
	if i.scene != "":
		aller(i.scene, i.arrivee)
	elif i.dialogue != "":
		maewa.regarder_vers(i.global_position)
		parler(i.dialogue, i)


func aller(chemin: String, repere: String) -> void:
	occupe = true
	maewa.active = false
	VilleEtat.arrivee = repere
	await interface.obscurcir()
	get_tree().change_scene_to_file(chemin)


func parler(cle: String, i: VilleInteractif) -> void:
	if not _donnees.has(cle):
		push_warning("Discussion absente : " + cle)
		return
	occupe = true
	maewa.active = false
	var pnj := i as VillePnj
	if pnj != null:
		pnj.en_discussion = true
	# plusieurs discussions : une à chaque fois, puis la dernière en boucle
	var tours: Array = _donnees[cle]
	var numero: int = VilleEtat.parles.get(cle, 0)
	VilleEtat.parles[cle] = numero + 1
	var lignes: Array = tours[mini(numero, tours.size() - 1)]
	var nom := i.nom if i != null else ""
	var suite: String = await interface.discuter(lignes, nom, pnj.portrait() if pnj != null else null)
	if pnj != null:
		pnj.en_discussion = false
	for n: VilleInteractif in _interactifs:
		if n is VillePnj:
			(n as VillePnj).actualiser()
	if suite == "combat":
		Partie.scene_retour = scene_file_path
		VilleEtat.arrivee = "Centre"
		await interface.obscurcir()
		get_tree().change_scene_to_file(COMBAT)
		return
	if suite.begins_with("boutique:"):
		await interface.ouvrir_boutique(_donnees["_boutiques"][suite.substr(9)])
	_liberer()


func _suspendre(ouvrir: Callable) -> void:
	occupe = true
	maewa.active = false
	await ouvrir.call()
	_liberer()


func _liberer() -> void:
	maewa.active = true
	# l'appui qui ferme ne doit pas rouvrir aussitôt
	await get_tree().process_frame
	occupe = false


## Effets des discussions : « drapeau:x », « gagner:5 », « payer:3 », « objet:x », « donner:x », « pari:camp:mise ».
func _agir(action: String) -> void:
	var morceaux := action.split(":")
	match morceaux[0]:
		"drapeau":
			VilleEtat.drapeaux[morceaux[1]] = true
		"oublier":
			VilleEtat.drapeaux.erase(morceaux[1])
		"gagner":
			VilleEtat.argent += morceaux[1].to_int()
			interface.prevenir("+ %s couronnes" % morceaux[1])
		"payer":
			VilleEtat.argent = maxi(0, VilleEtat.argent - morceaux[1].to_int())
			interface.prevenir("− %s couronnes" % morceaux[1])
		"objet":
			VilleEtat.ajouter(morceaux[1])
			interface.prevenir("Obtenu : " + morceaux[1])
		"donner":
			VilleEtat.ajouter(morceaux[1], -1)
			interface.prevenir("Donné : " + morceaux[1])
		"pari":
			# cote : 2 contre 1 pour le favori, 5 contre 1 pour l'autre
			var mise := morceaux[2].to_int()
			var favori := morceaux[1] == "favori"
			VilleEtat.argent -= mise
			var gagne := randf() < (0.46 if favori else 0.18)
			VilleEtat.drapeaux["pari_gagne"] = gagne
			if gagne:
				VilleEtat.argent += mise * (2 if favori else 5)
		_:
			push_warning("Action inconnue : " + action)
	interface.actualiser()


func _regler_moment(doux: bool) -> void:
	var m := MOMENTS[VilleEtat.moment]
	var env := _monde.environment
	var nuit: float = m["nuit"] if exterieur else 1.0
	var ambiance: Color = m["ambiance"] if exterieur else ambiance_interieure
	var fond: float = m["fond"] if exterieur else force_interieure
	var force: float = m["force"] if exterieur else 0.3
	var ciel: Color = m["ciel"] if exterieur else Color("0d0b10")
	var angle: Vector2 = m["angle"] if exterieur else Vector2(-60, -25)
	var duree := 1.6 if doux else 0.0
	var t := create_tween().set_parallel()
	t.tween_property(env, "ambient_light_color", ambiance, duree)
	t.tween_property(env, "ambient_light_energy", fond, duree)
	t.tween_property(env, "background_color", ciel, duree)
	t.tween_property(env, "fog_light_color", ciel, duree)
	t.tween_property(_soleil, "light_color", m["soleil"] if exterieur else Color(1, 0.9, 0.75), duree)
	t.tween_property(_soleil, "light_energy", force, duree)
	t.tween_property(_soleil, "rotation_degrees", Vector3(angle.x, angle.y, 0), duree)
	t.tween_method(_changer_nuit, _nuit, nuit, duree)
	if not doux:
		t.custom_step(0.01)


func _changer_nuit(v: float) -> void:
	_nuit = v
	VilleMatieres.regler_nuit(v)


func _regler_rendu() -> void:
	var vue := get_viewport()
	var agrandissement := maxf(get_tree().root.get_final_transform().get_scale().x, 1.0)
	vue.scaling_3d_mode = Viewport.SCALING_3D_MODE_NEAREST if gros_pixels else Viewport.SCALING_3D_MODE_BILINEAR
	vue.scaling_3d_scale = 1.0 / agrandissement if gros_pixels else 1.0
