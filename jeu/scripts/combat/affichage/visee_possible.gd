class_name ViseePossible
extends RefCounted
## Une façon de jouer l'action choisie : où cliquer, ce qui est touché, et ce qui se passera.

var action: ActionCombat
## Cases qui sélectionnent cette visée.
var clic: Array[Vector2i] = []
## Cases concernées, mises en valeur.
var cases: Array[Vector2i] = []
## Résultat exact, joué sur une copie du combat (les règles n'ont pas de hasard).
var apres: MoteurCombat
## Côté vers lequel se tourne le personnage (voir ActionCombat.sens).
var sens: int
## Faux pour une frappe dans le vide : l'écran refuse de la jouer.
var touche: bool = true


static func creer(essai: MoteurCombat, p: PersoCombat, une_action: ActionCombat) -> ViseePossible:
	var x := ViseePossible.new()
	x.action = une_action
	x.cases = essai.cases_action(p, une_action)
	if une_action.type == ActionCombat.Type.ATTAQUE and une_action.variante.genre == "deplacement":
		x.clic.append(x.cases[-1])
	elif une_action.type == ActionCombat.Type.ATTAQUE and une_action.variante.forme == "cloche" \
			and une_action.visee is Vector2i:
		x.clic.append(une_action.visee)
	else:
		x.clic = x.cases.duplicate()
	if une_action.type == ActionCombat.Type.ATTAQUE and une_action.variante.genre == "frappe":
		if une_action.visee == null:
			x.clic.append(p.pos)     # autour de soi : rien à viser, on confirme depuis sa case
		if une_action.variante.elan == 0:
			x.touche = not essai.impacts(p, p.pos, une_action.variante, une_action.visee).is_empty()
	if une_action.type == ActionCombat.Type.SORTIR:
		x.clic.append(p.pos)     # rien à choisir, on confirme depuis sa case
	x.sens = une_action.sens(p.pos, x.cases)
	x.apres = essai.cloner()
	var sur_place: Array[Vector2i] = []
	x.apres.agir(x.apres.persos[p.indice], sur_place, une_action)
	x.apres.finir(x.apres.persos[p.indice])
	return x


## Toutes les visées possibles d'une attaque pour p, depuis sa case dans `essai`.
static func pour_attaque(essai: MoteurCombat, p: PersoCombat, v: VarianteAttaque) -> Array[ViseePossible]:
	var visees := []
	match v.genre:
		"frappe":
			visees = essai.visees_elan(p, p.pos, v) if v.elan > 0 else essai.visees(p, p.pos, v)
		"murs":
			visees = essai.visees_murs(p, p.pos, v)
		"deplacement":
			for q: PersoCombat in essai.debout(p.camp):
				var possibles := essai.destinations(v, q.pos)
				for c: Vector2i in possibles:
					visees.append([q.indice, possibles[c]])
		"case":
			visees = essai.visees_case(p.pos, v)
		"attente":
			visees = range(essai.lignes)
		"differee":
			for q: PersoCombat in essai.cibles_a_portee(p, p.pos, v):
				visees.append(q.indice)
		"fil":
			visees = essai.visees_fil(p, p.pos)
		_:
			visees = [null]
	var r: Array[ViseePossible] = []
	for visee: Variant in visees:
		var x := creer(essai, p, ActionCombat.attaque(v, visee))
		if not x.cases.is_empty():
			r.append(x)
	return r


static func pour_sortie(essai: MoteurCombat, p: PersoCombat) -> Array[ViseePossible]:
	var r: Array[ViseePossible] = []
	var q := essai.remplacant(p, p.pos)
	if q != null:
		r.append(creer(essai, p, ActionCombat.sortir(q.indice)))
	return r


static func pour_objet(essai: MoteurCombat, p: PersoCombat, id: String) -> Array[ViseePossible]:
	var r: Array[ViseePossible] = []
	for q: PersoCombat in essai.debout(p.camp):
		if MoteurCombat.distance(p.pos, q.pos) <= 1:
			r.append(creer(essai, p, ActionCombat.utiliser(id, q.indice)))
	return r


## PV enlevés au camp adverse, moins ceux enlevés au sien : sert à proposer d'abord la visée utile.
func interet(avant: MoteurCombat, camp: int) -> int:
	var total := 0
	for i: int in avant.persos.size():
		var perdu := avant.persos[i].pv - apres.persos[i].pv
		total += perdu if avant.persos[i].camp != camp else -perdu
	return total
