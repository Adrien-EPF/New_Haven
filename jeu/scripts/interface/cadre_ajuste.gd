class_name CadreAjuste
extends PanelContainer
## Cadre toujours à la taille de son texte, centré là où il est posé dans la scène. Vide : caché.

@onready var _centre: float = position.x + size.x / 2
@onready var _texte: Label = get_child(0)


func _ready() -> void:
	minimum_size_changed.connect(_ajuster)
	_ajuster()


func _ajuster() -> void:
	visible = _texte.text != ""
	size = get_combined_minimum_size()
	position.x = roundf(_centre - size.x / 2)
