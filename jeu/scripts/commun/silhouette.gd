@tool
class_name Silhouette
extends Node2D
## Personnage provisoire, dessiné les pieds sur l'origine du nœud.

@export var couleur: Color = Color.GRAY:
	set(valeur):
		couleur = valeur
		queue_redraw()
@export var taille: Vector2 = Vector2(22, 46):
	set(valeur):
		taille = valeur
		queue_redraw()


func _draw() -> void:
	var l := taille.x
	var h := taille.y
	var tete := l * 0.34
	var corps := PackedVector2Array([
		Vector2(-l * 0.5, -h * 0.58), Vector2(-l * 0.3, -h * 0.68), Vector2(l * 0.3, -h * 0.68),
		Vector2(l * 0.5, -h * 0.58), Vector2(l * 0.34, 0), Vector2(-l * 0.34, 0)])
	draw_colored_polygon(corps, couleur)
	corps.append(corps[0])
	draw_polyline(corps, couleur.darkened(0.6), 1.0)
	draw_circle(Vector2(0, -h + tete), tete, couleur.lightened(0.25))
	draw_arc(Vector2(0, -h + tete), tete, 0.0, TAU, 20, couleur.darkened(0.6), 1.0)
