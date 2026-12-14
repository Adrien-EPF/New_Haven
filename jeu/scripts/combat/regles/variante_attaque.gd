class_name VarianteAttaque
extends RefCounted
## Une attaque telle qu'on la joue. Une attaque à plusieurs visées (Rafale) donne une variante par visée.
## Tout vient de donnees/combat/personnages/*.json ; une mécanique non portée est refusée au chargement.

const GENRES: Array[String] = ["frappe", "posture", "couverture", "murs", "deplacement"]
const FORMES_FRAPPE: Array[String] = [
	"voisine", "ligne", "ligne-voisine", "croix", "colonne", "avant-arriere", "avant-cotes"]

var id: String
var nom: String
var categorie: String
var genre: String
var cout: int
## Dégâts de base ; -1 pour une attaque sans dégâts.
var degats: int = -1
var coups: int = 1
var forme: String
## 0 : toute la ligne.
var portee: int
var distance: int = 1
var direct: bool
var corps_a_corps: bool
var touche_allies: bool
var explosion: bool
## [{type, ou, duree}]
var effets: Array[Dictionary] = []
var poussee_cases: int
var poussee_sens: String
var fige: int
var elan: int
var reduction: float
var renvoi: float
var esquive: bool
var rembourse_si_non_cible: bool
var mur_pv: int
var mur_duree: int
var deplacement_cases: int


static func depuis_fiche(attaque: Dictionary) -> Array[VarianteAttaque]:
	var resultat: Array[VarianteAttaque] = []
	for visee: Dictionary in attaque.get("visees", [{}]):
		var brut: Dictionary = attaque.duplicate(true)
		brut.merge(visee, true)
		resultat.append(_lire(brut))
	return resultat


func offensive() -> bool:
	return degats >= 0


func magique() -> bool:
	return categorie == "magique"


static func _lire(d: Dictionary) -> VarianteAttaque:
	var v := VarianteAttaque.new()
	v.id = d["id"]
	v.nom = d["nom"]
	v.categorie = d["categorie"]
	v.genre = d["genre"]
	v.cout = int(d["cout"])
	v.degats = int(d.get("degats", -1))
	v.coups = int(d.get("coups", 1))
	var zone: Dictionary = d.get("zone", {})
	v.forme = zone.get("forme", "")
	v.portee = 0 if zone.get("portee") == null else int(zone["portee"])
	v.distance = int(zone.get("distance", 1))
	v.direct = d.get("trajectoire", "") == "direct"
	v.corps_a_corps = d.get("corps_a_corps", false)
	v.touche_allies = d.get("touche_allies", false)
	v.explosion = d.has("explosion")
	var effets_ok := true
	for e: Dictionary in d.get("effets", []):
		effets_ok = effets_ok and e["ou"] in ["cible", "centre"]
		v.effets.append(e)
	var poussee: Dictionary = d.get("poussee", {})
	v.poussee_cases = int(poussee.get("cases", 0))
	v.poussee_sens = poussee.get("sens", "")
	# "fige": true vaut 1 tour, "fige": n vaut n tours
	v.fige = int(d.get("fige", 0))
	v.elan = int(d.get("elan", 0))
	var posture: Dictionary = d.get("posture", {})
	v.reduction = float(posture.get("reduction", 0.0))
	v.renvoi = float(posture.get("renvoi", 0.0))
	v.esquive = posture.get("esquive", false)
	v.rembourse_si_non_cible = d.get("rembourse_si_non_cible", false)
	var mur: Dictionary = d.get("mur", {})
	v.mur_pv = int(mur.get("pv", 0))
	v.mur_duree = 0 if mur.get("duree") is String else int(mur.get("duree", 0))
	var deplacement: Dictionary = d.get("deplacement", {})
	v.deplacement_cases = int(deplacement.get("cases", 0))
	var portee_dans_le_jeu: bool = (
		effets_ok
		and v.genre in GENRES
		and (v.genre != "frappe" or v.forme in FORMES_FRAPPE)
		and not posture.get("durable", false)
		and not d.has("brise_mur") and not d.has("repli")
		and v.poussee_sens != "attire"
		and (mur.is_empty() or v.mur_duree > 0)
		and (deplacement.is_empty() or deplacement["mode"] == "ligne"))
	if not portee_dans_le_jeu:
		push_error("%s : mécanique pas encore portée dans le jeu" % v.id)
	return v
