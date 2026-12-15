class_name BarresPerso
extends Node2D
## Petites barres de PV et d'énergie sous un combattant.

@export var largeur: float = 44.0

var couleur: Color = Color.WHITE
var pv: int = 1:
	set(valeur):
		pv = valeur
		queue_redraw()
var _pvmax: int = 1
var _nrj: int
var _nrjmax: int = 1


func actualiser(des_pv: int, pvmax: int, nrj: int, nrjmax: int) -> void:
	pv = des_pv
	_pvmax = pvmax
	_nrj = nrj
	_nrjmax = nrjmax
	queue_redraw()


func _draw() -> void:
	_barre(0, 4, pv / float(_pvmax), couleur)
	_barre(5, 3, _nrj / float(_nrjmax), Color("b58cff"))


func _barre(y: float, hauteur: float, part: float, teinte: Color) -> void:
	draw_rect(Rect2(-largeur / 2 - 1, y - 1, largeur + 2, hauteur + 1), Color(0.05, 0.05, 0.08, 0.9))
	draw_rect(Rect2(-largeur / 2, y, largeur * part, hauteur - 1), teinte)
