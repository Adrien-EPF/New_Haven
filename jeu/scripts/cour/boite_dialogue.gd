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
@onready var _cadre: Control = %CadrePortrait
@onready var _plaque: Control = %PlaqueNom
@onready var _nom: Label = %Nom
@onready var _texte: Label = %Texte
@onready var _indice: Control = %Indice
@onready var _choix: VBoxContainer = %Choix


func _ready() -> void:
	hide()


func _process(delta: float) -> void:
	if visible and _texte.visible_ratio < 1.0:
		var longueur := maxi(1, _texte.text.length())
		_texte.visible_ratio = minf(1.0, _texte.visible_ratio + caracteres_par_seconde * delta / longueur)
	_indice.visible = not _choix_ouvert and _texte.visible_ratio >= 1.0


func _unhandled_input(event: InputEvent) -> void:
	if not visible or _choix_ouvert:
		return     # les boutons de choix gèrent eux-mêmes la souris et le clavier
	var clic := event as InputEventMouseButton
	var clique := clic != null and clic.pressed and clic.button_index == MOUSE_BUTTON_LEFT
	if clique or event.is_action_pressed("valider"):
		get_viewport().set_input_as_handled()
		if _texte.visible_ratio < 1.0:
			_texte.visible_ratio = 1.0
		else:
			suite_demandee.emit()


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
	_nommer(NOMS.get(qui, qui))
	_portrait.texture = Planches.texture("portraits/%s.png" % qui)
	_cadre.visible = _portrait.texture != null
	_texte.text = texte
	_texte.visible_ratio = 0.0
	await suite_demandee


## La plaque se met à la largeur du nom ; pas de nom, pas de plaque.
func _nommer(nom: String) -> void:
	_nom.text = nom
	_plaque.visible = nom != ""
	_plaque.reset_size()


func _proposer(options: Array) -> void:
	_choix_ouvert = true
	for i: int in options.size():
		var bouton := Button.new()
		bouton.text = "%s   (%s)" % [options[i]["texte"], options[i]["effet"]]
		bouton.alignment = HORIZONTAL_ALIGNMENT_LEFT
		bouton.pressed.connect(func() -> void: choix_fait.emit(i))
		bouton.mouse_entered.connect(bouton.grab_focus)
		_choix.add_child(bouton)
		if i == 0:
			bouton.grab_focus()
	var choisi: int = await choix_fait
	for enfant: Node in _choix.get_children():
		_choix.remove_child(enfant)
		enfant.queue_free()
	_choix.reset_size()
	_choix_ouvert = false
	for ligne: Dictionary in options[choisi]["reponse"]:
		await _dire(ligne["qui"], ligne["texte"])
