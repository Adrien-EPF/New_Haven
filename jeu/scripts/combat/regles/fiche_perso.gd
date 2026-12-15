class_name FichePerso
extends RefCounted
## Fiche d'un personnage (donnees/combat/personnages/<id>.json).

var id: String
var nom: String
var attaque: int
var defense: int
var pv: int
var vitesse: int
var energie: int
## Ses attaques attachent un fil à ceux qu'elles touchent (Lily).
var laisse_un_fil: bool
var variantes: Array[VarianteAttaque] = []


static func depuis_json(d: Dictionary) -> FichePerso:
	var f := FichePerso.new()
	f.id = d["id"]
	f.nom = d["nom"]
	f.laisse_un_fil = d.get("laisse_un_fil", false)
	var stats: Dictionary = d["stats"]
	f.attaque = int(stats["attaque"])
	f.defense = int(stats["defense"])
	f.pv = int(stats["pv"])
	f.vitesse = int(stats["vitesse"])
	f.energie = int(stats["energie"])
	for attaque_brute: Dictionary in d["attaques"]:
		f.variantes.append_array(VarianteAttaque.depuis_fiche(attaque_brute))
	return f


func variante(id_variante: String) -> VarianteAttaque:
	for v: VarianteAttaque in variantes:
		if v.id == id_variante:
			return v
	push_error("%s n'a pas l'attaque %s" % [id, id_variante])
	return null
