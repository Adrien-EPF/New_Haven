class_name PersoCombat
extends RefCounted
## État d'un combattant. `indice` l'identifie dans le combat et dans toutes ses copies.

var fiche: FichePerso
var indice: int
var camp: int
var puissance: float
var resistance: float
var pvmax: int
var pv: int
var nrjmax: int
var nrj: int
var depl: int
var pos: Vector2i = Vector2i(-1, -1)
## Tours encore perdus.
var fige: int
var prepare: bool
var couvre: bool
var a_joue: bool
## Défense active, jusqu'au prochain tour ou jusqu'à une esquive.
var posture: VarianteAttaque
## Défense prise au dernier tour, gardée pour le remboursement.
var posture_prise: VarianteAttaque
var vise: bool
## Tours de suite sans attaque offensive (pour l'IA).
var passif: int


func _init(f: FichePerso = null, un_indice: int = 0, un_camp: int = 0, regles: Dictionary = {}) -> void:
	if f == null:
		return
	fiche = f
	indice = un_indice
	camp = un_camp
	var ref := float(regles["degats_reference"])
	puissance = float(regles["degats_coefficient"]) * pow(
		f.attaque / ref, float(regles["degats_exposant_attaque"]))
	resistance = f.defense / ref
	pvmax = int(regles["pv_base"]) + f.pv * int(regles["pv_par_point"])
	pv = pvmax
	nrjmax = int(f.energie * float(regles["energie_par_point"]))
	nrj = nrjmax
	depl = ceili(f.vitesse / float(regles["deplacement_diviseur"]))


func vivant() -> bool:
	return pv > 0


func cloner() -> PersoCombat:
	var p := PersoCombat.new()
	p.fiche = fiche
	p.indice = indice
	p.camp = camp
	p.puissance = puissance
	p.resistance = resistance
	p.pvmax = pvmax
	p.pv = pv
	p.nrjmax = nrjmax
	p.nrj = nrj
	p.depl = depl
	p.pos = pos
	p.fige = fige
	p.prepare = prepare
	p.couvre = couvre
	p.a_joue = a_joue
	p.posture = posture
	p.posture_prise = posture_prise
	p.vise = vise
	p.passif = passif
	return p
