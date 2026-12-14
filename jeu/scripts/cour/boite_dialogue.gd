class_name BoiteDialogue
extends CanvasLayer
## Affiche une suite de répliques et de choix. Format : voir donnees/dialogues/.

signal suite_demandee
signal choix_fait(indice: int)

const NOMS: Dictionary[String, String] = {
	"maewa": "Maewa", "kaio": "Kaïo", "sixtine": "Sixtine", "jordan": "Jordan"}

@export var caracteres_par_seconde: float = 60.0

var _choix_ouvert: bool

@onready var _portrait: TextureRect = %Portrait
@onready var _cadre: ColorRect = %CadrePortrait
@onready var _nom: Label = %Nom
@onready var _texte: Label = %Texte
@onready var _indice: Label = %Indice
@onready var _choix: VBoxContainer = %Choix


func _ready() -> void:
	hide()


func _process(delta: float) -> void:
	if visible and _texte.visible_ratio < 1.0:
		var longueur := maxi(1, _texte.text.length())
		_texte.visible_ratio = minf(1.0, _texte.visible_ratio + caracteres_par_seconde * delta / longueur)
	_indice.visible = not _choix_ouvert and _texte.visible_ratio >= 1.0


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if _choix_ouvert:
		_naviguer(event)
		return
	var clic := event as InputEventMouseButton
	var clique := clic != null and clic.pressed and clic.button_index == MOUSE_BUTTON_LEFT
	if clique or event.is_action_pressed("valider"):
		get_viewport().set_input_as_handled()
		if _texte.visible_ratio < 1.0:
			_texte.visible_ratio = 1.0
		else:
			suite_demandee.emit()


## Les boutons gèrent déjà la souris, les flèches et Entrée ; ici, les touches du jeu (E, Z, S).
func _naviguer(event: InputEvent) -> void:
	var bouton := get_viewport().gui_get_focus_owner() as Button
	if bouton == null or bouton.get_parent() != _choix:
		return
	if event.is_action_pressed("valider"):
		get_viewport().set_input_as_handled()
		choix_fait.emit(bouton.get_index())
		return
	for action: String in ["haut", "bas"]:
		if event.is_action_pressed(action):
			var rang := bouton.get_index() + (1 if action == "bas" else -1)
			(_choix.get_child(posmod(rang, _choix.get_child_count())) as Button).grab_focus()


## Joue les répliques et rend ce que demande la dernière ligne « lancer », ou "".
func jouer(lignes: Array) -> String:
	show()
	var a_lancer := ""
	for ligne: Dictionary in lignes:
		if ligne.has("lancer"):
			a_lancer = ligne["lancer"]
		elif ligne.has("choix"):
			await _proposer(ligne["choix"])
		else:
			await _dire(ligne["qui"], ligne["texte"])
	hide()
	return a_lancer


func _dire(qui: String, texte: String) -> void:
	_nom.text = NOMS.get(qui, qui)
	_portrait.texture = Planches.texture("portraits/%s.png" % qui)
	_cadre.color = Planches.couleur(qui).darkened(0.45)
	_texte.text = texte
	_texte.visible_ratio = 0.0
	await suite_demandee


func _proposer(options: Array) -> void:
	_choix_ouvert = true
	for i: int in options.size():
		var bouton := Button.new()
		bouton.text = "%s   (%s)" % [options[i]["texte"], options[i]["effet"]]
		bouton.alignment = HORIZONTAL_ALIGNMENT_LEFT
		bouton.pressed.connect(func() -> void: choix_fait.emit(i))
		_choix.add_child(bouton)
		if i == 0:
			bouton.grab_focus()
	var choisi: int = await choix_fait
	for enfant: Node in _choix.get_children():
		enfant.queue_free()
	_choix_ouvert = false
	for ligne: Dictionary in options[choisi]["reponse"]:
		await _dire(ligne["qui"], ligne["texte"])
