class_name MenuPause
extends CanvasLayer
## Menu ouvert avec Échap : met le combat en pause et rappelle les touches.

signal recommencer_demande
signal quitter_demande

## Bouton sélectionné avant l'ouverture, à retrouver en fermant.
var _avant: Control

@onready var _reprendre: Button = %Reprendre


func _ready() -> void:
	hide()
	_reprendre.pressed.connect(fermer)
	(%RecommencerCombat as Button).pressed.connect(func() -> void:
		fermer()
		recommencer_demande.emit())
	(%QuitterCombat as Button).pressed.connect(func() -> void:
		fermer()
		quitter_demande.emit())


func ouvrir() -> void:
	_avant = get_viewport().gui_get_focus_owner()
	get_tree().paused = true
	show()
	_reprendre.grab_focus()


func fermer() -> void:
	get_tree().paused = false
	hide()
	if is_instance_valid(_avant) and _avant.is_visible_in_tree():
		_avant.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("pause") or event.is_action_pressed("annuler")):
		get_viewport().set_input_as_handled()
		fermer()
