class_name VilleEtat
extends RefCounted
## Ce que l'essai retient d'un lieu à l'autre, tant que le jeu tourne. Rien n'est sauvegardé.

static var argent: int = 60
## Objet -> quantité.
static var sac: Dictionary[String, int] = {}
static var drapeaux: Dictionary[String, bool] = {}
## Nombre de fois où l'on a parlé à chacun.
static var parles: Dictionary[String, int] = {}
static var moment: int = 0
## Nom du repère où apparaître dans le prochain lieu ; vide : position de la scène.
static var arrivee: String = ""
static var derniere_mise: int = 0


static func ajouter(objet: String, combien: int = 1) -> void:
	sac[objet] = sac.get(objet, 0) + combien
	if sac[objet] <= 0:
		sac.erase(objet)


## « drapeau », « !drapeau », « objet:nom », « argent:12 ».
static func verifie(condition: String) -> bool:
	if condition.begins_with("!"):
		return not verifie(condition.substr(1))
	if condition.begins_with("objet:"):
		return sac.get(condition.substr(6), 0) > 0
	if condition.begins_with("argent:"):
		return argent >= condition.substr(7).to_int()
	return drapeaux.get(condition, false)
