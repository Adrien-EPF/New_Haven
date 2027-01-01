extends Node
## Vitrine de la charte d'interface (charte-interface.md) : tous les composants, sur des écrans
## d'exemple, devant la vraie Grand-Rue. 1 à 6 ou Tab : écran ; flèches et Entrée dans les menus.
## Captures : -- <dossier> (temporaire, des sprites sont visibles).

const ECRANS: Array[String] = ["Dialogue", "Rue", "Menu", "Combat", "Ecrits", "Composants"]
const LIEU := "res://scenes/essais/deepwell/rue_principale.tscn"
const MAEWA := Vector3(5.95, 0, 1.85)
const MINUSCULE := preload("res://polices/minuscule_8.ttf")

## Réplique d'exemple (◆ provisoire).
@export_multiline var replique: String = "Les lampes ont encore baissé, ce soir. Celles du palais, elles, ne baissent jamais. Tu ne trouves pas ça étrange ?"
@export var caracteres_par_seconde: float = 45.0

var ecran: int
var _lieu: VilleLieu
var _crieur: VillePnj
var _temps: float

@onready var _racine: Control = %Racine
@onready var _texte: Label = %Texte
@onready var _curseur: Control = %Curseur


func _ready() -> void:
	_preparer_rue()
	%Portrait.texture = Planches.texture("portraits/kaio.png")
	%PortraitFiche.texture = Planches.texture("portraits/maewa.png")
	%Maewa.texture = _premiere_frame("maewa")
	%Jordan.texture = _premiere_frame("jordan")
	_texte.text = replique
	for i: int in ECRANS.size():
		(%Reglette.get_child(i) as Button).pressed.connect(montrer.bind(i))
	for b: Node in %Reglette.get_children():
		var bouton := b as Button
		bouton.add_theme_font_override("font", MINUSCULE)
		bouton.add_theme_font_size_override("font_size", 8)
		for etat: String in ["normal", "hover", "pressed"]:
			bouton.add_theme_stylebox_override(etat, StyleBoxEmpty.new())
		bouton.add_theme_constant_override("outline_size", 3)
		bouton.add_theme_color_override("font_outline_color", Color("15171f"))
	for b: Node in %Choix.get_children():
		(b as Button).pressed.connect(func() -> void: _temps = 0.0)
	montrer(0)
	if not OS.get_cmdline_user_args().is_empty():
		_photographier(OS.get_cmdline_user_args()[0])


func _preparer_rue() -> void:
	_lieu = (load(LIEU) as PackedScene).instantiate() as VilleLieu
	for n: Node in _lieu.find_children("*", "Node3D", true, false):
		if n is VillePnj:
			if n.name == "CrieurDeJournaux":
				_crieur = n
			(n as VillePnj).bulle = ""     # remplacées par la bulle de l'essai
	add_child(_lieu)
	move_child(_lieu, 0)
	_lieu.maewa.global_position = MAEWA
	_lieu.set("_cible", MAEWA)
	_lieu.occupe = true
	_lieu.interface.hide()


func _premiere_frame(id: String) -> Texture2D:
	var planche := Planches.texture("combat/%s/repos.png" % id)
	if planche == null:
		return null
	var frame := AtlasTexture.new()
	frame.atlas = planche
	frame.region = Rect2(0, 0, planche.get_height(), planche.get_height())
	return frame


func _input(event: InputEvent) -> void:
	var touche := event as InputEventKey
	if touche == null or not touche.pressed or touche.echo:
		return
	if touche.is_action("autre_visee"):
		_ecran_suivant()
	elif touche.physical_keycode >= KEY_1 and touche.physical_keycode < KEY_1 + ECRANS.size():
		montrer(touche.physical_keycode - KEY_1)
	else:
		return
	get_viewport().set_input_as_handled()


func _ecran_suivant() -> void:
	montrer((ecran + 1) % ECRANS.size())


func montrer(i: int) -> void:
	ecran = i
	_temps = 0.0
	%Choix.hide()
	for actrice: Node3D in [_lieu.maewa, _crieur]:
		if actrice != null:
			actrice.visible = ECRANS[i] != "Combat"
	for k: int in ECRANS.size():
		(_racine.get_node(ECRANS[k]) as Control).visible = k == i
		(%Reglette.get_child(k) as Button).add_theme_color_override("font_color", Color("ffd98a") if k == i else Color.WHITE)
	get_viewport().gui_release_focus()
	match ECRANS[i]:
		"Menu":
			(%Onglets.get_child(0) as Control).grab_focus()
		"Combat":
			(%Liste.get_child(1) as Control).grab_focus()
		"Composants":
			(%Boutons.get_child(0) as Control).grab_focus()


func _process(delta: float) -> void:
	_temps += delta
	var ecrits := int(_temps * caracteres_par_seconde)
	_texte.visible_characters = ecrits
	var fini := ecrits >= _texte.text.length()
	%Suite.visible = false
	if ECRANS[ecran] == "Dialogue" and %Choix.visible != fini:
		%Choix.visible = fini
		if fini:
			(%Choix.get_child(0) as Control).grab_focus()
	_suivre_passants()
	var choisi := get_viewport().gui_get_focus_owner()
	_curseur.visible = choisi != null and choisi.is_visible_in_tree()
	if _curseur.visible:
		_curseur.global_position = (choisi.global_position + Vector2(4, choisi.size.y / 2 - 4)).round()


func _suivre_passants() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or _crieur == null:
		return
	_poser(%Bulle, camera.unproject_position(_crieur.global_position + Vector3.UP * 0.86))
	_poser(%Invite, camera.unproject_position(_lieu.maewa.global_position) + Vector2(0, 34))


## Centre le panneau au-dessus d'un point.
func _poser(p: Control, ou: Vector2) -> void:
	p.reset_size()
	p.position = (ou - Vector2(p.size.x / 2, p.size.y)).round()


func _photographier(dossier: String) -> void:
	DirAccess.make_dir_recursive_absolute(dossier)
	await get_tree().create_timer(1.0).timeout
	for e: int in ECRANS.size():
		montrer(e)
		_temps = 60.0
		await get_tree().create_timer(0.3).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%d_%s.png" % [dossier, e + 1, ECRANS[e].to_lower()])
	get_tree().quit()
