class_name DonneesCombat
extends RefCounted
## Lecture de donnees/combat : seule source des chiffres d'équilibrage.

const DOSSIER := "res://donnees/combat/"

var regles: Dictionary
var effets: Dictionary
var formats: Dictionary
var objets: Dictionary
var ia: Dictionary
var fiches: Dictionary[String, FichePerso] = {}


func _init(ids: Array[String]) -> void:
	regles = lire_json(DOSSIER + "regles.json")
	formats = lire_json(DOSSIER + "formats.json")
	ia = lire_json(DOSSIER + "ia.json")
	effets = _sans_commentaires(lire_json(DOSSIER + "effets.json"))
	objets = _sans_commentaires(lire_json(DOSSIER + "objets.json"))
	for id: String in ids:
		if not fiches.has(id):
			fiches[id] = FichePerso.depuis_json(lire_json(DOSSIER + "personnages/%s.json" % id))


static func lire_json(chemin: String) -> Dictionary:
	var lu: Variant = JSON.parse_string(FileAccess.get_file_as_string(chemin))
	if not lu is Dictionary:
		push_error("JSON illisible : " + chemin)
		return {}
	return lu


static func _sans_commentaires(d: Dictionary) -> Dictionary:
	var resultat := {}
	for cle: String in d:
		if d[cle] is Dictionary:
			resultat[cle] = d[cle]
	return resultat
