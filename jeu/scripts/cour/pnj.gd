@tool
class_name Pnj
extends StaticBody2D
## Personnage immobile à qui on peut parler.

@export var nom: String = "Nom":
	set(valeur):
		nom = valeur
		_actualiser()
@export var couleur: Color = Color.GRAY:
	set(valeur):
		couleur = valeur
		_actualiser()
## Clé du dialogue dans le fichier de la scène.
@export var dialogue: String = ""


func _ready() -> void:
	_actualiser()


func _actualiser() -> void:
	if is_node_ready():
		($Nom as Label).text = nom
		($Silhouette as Silhouette).couleur = couleur
