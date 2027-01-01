class_name BoutonAction
extends Button
## Un choix des menus de combat : une action et son coût en pierre (grise si l'énergie manque),
## ou un personnage et sa place.

## Place réservée au coût, à droite du nom.
const PLACE_COUT := 20.0

## 0 : gratuit, rien ne s'affiche.
var cout: int
## Petit mot à droite, à la place du coût.
var note: String:
	set(valeur):
		note = valeur
		(%Nombre as Label).text = valeur
		(%Cout as Control).visible = valeur != ""


func _ready() -> void:
	note = str(cout) if cout > 0 else ""
	(%Pierre as Control).visible = cout > 0
	(%Pierre as JaugeInterface).valeur = 0 if disabled else 1
	_reserver()


## Petits caractères, quand il y a beaucoup d'actions.
func serrer(oui: bool) -> void:
	theme_type_variation = &"ActionSerree" if oui else &"Action"
	_reserver()


func _reserver() -> void:
	custom_minimum_size.x = 0.0
	if cout > 0:
		custom_minimum_size.x = get_minimum_size().x + PLACE_COUT
