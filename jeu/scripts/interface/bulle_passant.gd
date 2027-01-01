class_name BullePassant
extends CanvasLayer
## Bulle discrète au-dessus d'un passant. Suit son parent à l'écran ; ne bloque rien.

## Au-delà, la phrase passe à la ligne.
@export var largeur_max: float = 150.0
## Hauteur de la pointe au-dessus des pieds du passant.
@export var hauteur: float = 0.88

var texte: String = ""

@onready var _cadre: PanelContainer = %Cadre
@onready var _phrase: Label = %Phrase


func _ready() -> void:
	_phrase.text = texte
	if _phrase.get_minimum_size().x > largeur_max:
		_phrase.custom_minimum_size.x = largeur_max
		_phrase.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hide()


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if not visible or camera == null:
		return
	var tete := (get_parent() as Node3D).global_position + Vector3.UP * hauteur
	_cadre.visible = not camera.is_position_behind(tete)
	_cadre.reset_size()
	# la queue dépasse de 4 pixels sous le cadre
	_cadre.position = (camera.unproject_position(tete) - Vector2(_cadre.size.x / 2, _cadre.size.y + 4)).round()
