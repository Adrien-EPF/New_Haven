class_name VilleInteractif
extends Node3D
## Ce devant quoi on peut appuyer sur Entrée : porte, panneau, personnage.

@export var nom: String = ""
@export var verbe: String = "Entrer"
@export var rayon: float = 0.75
## Scène à ouvrir, et repère où y apparaître.
@export_file("*.tscn") var scene: String = ""
@export var arrivee: String = ""
## Clé de la discussion dans donnees/dialogues/essai-ville.json.
@export var dialogue: String = ""


func _ready() -> void:
	add_to_group("ville_interactif")


func invite() -> String:
	return "%s : %s" % [verbe, nom] if nom != "" else verbe


func disponible() -> bool:
	return is_visible_in_tree()
