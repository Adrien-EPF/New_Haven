extends Node2D
## Cour de la caserne : scène de test, hors histoire.

const DIALOGUES := "res://donnees/dialogues/test-cour-caserne.json"
const SCENE_COMBAT := "res://scenes/combat/combat.tscn"

@export var distance_parole: float = 46.0

var _dialogues: Dictionary
var _occupe: bool

@onready var _maewa: MaewaCarte = %Maewa
@onready var _boite: BoiteDialogue = %BoiteDialogue
@onready var _invite: Label = %Invite


func _ready() -> void:
	_dialogues = DonneesCombat.lire_json(DIALOGUES)
	var resultat := Partie.dernier_resultat
	if resultat != "":
		Partie.dernier_resultat = ""
		_maewa.position = (%RetourCombat as Marker2D).position
		_maewa.regarder_vers(_maewa.position + Vector2.UP)
		_parler(resultat)


func _process(_delta: float) -> void:
	var pnj := _pnj_proche()
	_invite.visible = pnj != null and not _occupe
	if pnj != null:
		_invite.text = "Entrée : parler à %s" % pnj.nom
		_invite.position = pnj.position + Vector2(-_invite.size.x / 2.0, -72)


func _unhandled_input(event: InputEvent) -> void:
	if _occupe or not event.is_action_pressed("valider"):
		return
	var pnj := _pnj_proche()
	if pnj != null:
		get_viewport().set_input_as_handled()
		_maewa.regarder_vers(pnj.global_position)
		_parler(pnj.dialogue)


func _pnj_proche() -> Pnj:
	var proche: Pnj = null
	var minimum := distance_parole
	for noeud: Node in get_tree().get_nodes_in_group("pnj"):
		var pnj := noeud as Pnj
		var d := pnj.position.distance_to(_maewa.position)
		if d < minimum:
			minimum = d
			proche = pnj
	return proche


func _parler(cle: String) -> void:
	_occupe = true
	_maewa.active = false
	var a_lancer := await _boite.jouer(_dialogues[cle])
	if a_lancer == "combat":
		get_tree().change_scene_to_file(SCENE_COMBAT)
		return
	_maewa.active = true
	_occupe = false
