class_name IaCombat
extends RefCounted
## IA « protectrice mixte », portée de outils/simulateur-combat/simulateur/ia.py : note chaque couple
## (case d'arrivée, action) sans regarder plus loin que son propre coup.
## Les poids viennent de donnees/combat/ia.json. 1 point = environ 1 % des PV d'une cible × 0,6.

## Coup proposé : personnage, chemin, action et note.
class Plan:
	extends RefCounted
	var perso: int
	var chemin: Array[Vector2i] = []
	var action: ActionCombat
	var note: float


## Départage les notes presque égales sans toujours préférer la même case (0 : déterministe).
var bruit: float = 0.05
var poids: Dictionary
var roles: Dictionary
var alea := RandomNumberGenerator.new()
## Fragile adverse à concentrer, -1 si aucun.
var _cible: int = -1
## Propositions du personnage en cours : [note, case, action].
var _propositions: Array[Array] = []


func _init(donnees: DonneesCombat, graine: int = 0) -> void:
	poids = donnees.ia["poids"]
	roles = donnees.ia["roles"]
	alea.seed = graine


# --------------------------------------------------------------- interface

## Meilleur plan parmi les personnages du camp qui n'ont pas joué.
func choisir(m: MoteurCombat, camp: int) -> Plan:
	var meilleur: Plan = null
	for p: PersoCombat in m.a_jouer(camp):
		var plan: Plan = meilleurs_plans(m, p, 1)[0]
		if meilleur == null or plan.note > meilleur.note:
			meilleur = plan
	return meilleur


## Les `nombre` meilleurs plans d'un personnage, du meilleur au moins bon.
func meilleurs_plans(m: MoteurCombat, p: PersoCombat, nombre: int) -> Array[Plan]:
	_cible = _fragile_expose(m, p.camp)
	_propositions.clear()
	var att := _evaluer(m, p)
	var choisis: Array[Array] = []
	for prop: Array in _propositions:
		if choisis.size() < nombre or prop[0] > choisis[-1][0]:
			var i := choisis.size()
			while i > 0 and choisis[i - 1][0] < prop[0]:
				i -= 1
			choisis.insert(i, prop)
			if choisis.size() > nombre:
				choisis.pop_back()
	var plans: Array[Plan] = []
	for prop: Array in choisis:
		var plan := Plan.new()
		plan.perso = p.indice
		plan.note = prop[0]
		plan.chemin.assign(att[prop[1]][1])
		plan.action = prop[2]
		plans.append(plan)
	return plans


## Comme `choisir`, mais refait le plan quand commencer le tour du personnage change le terrain
## (Cercle de couteaux qui tombe, Ailes qui disparaissent). Ne modifie pas `m`.
func choisir_a_jour(m: MoteurCombat, camp: int) -> Plan:
	var plan := choisir(m, camp)
	if not m.debut_change_le_terrain(m.persos[plan.perso]):
		return plan
	var suite := m.cloner()
	suite.debuter(suite.persos[plan.perso])
	return plan if suite.fini else meilleurs_plans(suite, suite.persos[plan.perso], 1)[0]


## Renfort : le plus résistant dans son état actuel.
func choisir_entrant(options: Array[PersoCombat]) -> PersoCombat:
	var choix := options[0]
	for q: PersoCombat in options:
		if q.pv * q.fiche.defense > choix.pv * choix.fiche.defense:
			choix = q
	return choix


## Placement de départ : {indice: case} dans la formation du format. Les plus résistants devant, les
## plus fragiles derrière eux, lignes au hasard.
func placer(m: MoteurCombat, camp: int) -> Dictionary[int, Vector2i]:
	var equipe := m.debout(camp)
	equipe.sort_custom(func(a: PersoCombat, b: PersoCombat) -> bool:
		return a.pvmax * a.fiche.defense > b.pvmax * b.fiche.defense)
	var groupes := m.formation.duplicate()
	groupes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["colonne"] > b["colonne"])
	var cases: Dictionary[int, Vector2i] = {}
	var gardees: Array[int] = []
	for g: Dictionary in groupes:
		var libres: Array[int] = []
		for l: int in m.lignes:
			libres.append(l)
		var premier := gardees.is_empty()
		var abritees := gardees.duplicate()
		for i: int in mini(int(g["nombre"]), equipe.size()):
			# le premier groupe prend les plus résistants, les suivants les plus fragiles d'abord
			var p: PersoCombat = equipe.pop_front() if premier else equipe.pop_back()
			var choix: Array[int] = libres.filter(func(l: int) -> bool: return l in abritees)
			if choix.is_empty():
				choix = libres
			var ligne := choix[alea.randi_range(0, choix.size() - 1)]
			libres.erase(ligne)
			cases[p.indice] = Vector2i(m.colonne_depart(camp, int(g["colonne"])), ligne)
			if premier:
				gardees.append(ligne)
	return cases


func _w(cle: String) -> float:
	return poids.get(cle, 0.0)


# --------------------------------------------------------------- rôles

func _est(p: PersoCombat, role: String) -> bool:
	return p.fiche.id in roles[role]


func _insistance(q: PersoCombat) -> float:
	return 1.0 + _w("cible_fragile") if q.indice == _cible else 1.0


## Un allié se tient devant cette case, sur la même ligne, sans ennemi entre les deux.
func _devant(m: MoteurCombat, p: PersoCombat, pos: Vector2i) -> bool:
	var sens := 1 if p.camp == 0 else -1
	var c := pos.x + sens
	while c >= 0 and c < m.colonnes:
		var o := m.occupant(Vector2i(c, pos.y))
		if o != null and o != p:
			return o.camp == p.camp
		c += sens
	return false


## À quel point un bloqueur sur cette case se tient entre l'ennemi et les fragiles.
func _escorte(m: MoteurCombat, p: PersoCombat, pos: Vector2i, ennemis: Array[PersoCombat]) -> float:
	var sens := 1 if p.camp == 0 else -1
	var total := 0.0
	var allies := m.debout(p.camp)
	for q: PersoCombat in allies:
		var avance := (pos.x - q.pos.x) * sens
		if q == p or avance <= 0 or not _est(q, "fragiles"):
			continue
		var ennemi_plus_loin := false
		for e: PersoCombat in ennemis:
			ennemi_plus_loin = ennemi_plus_loin or (e.pos.x - pos.x) * sens > 0
		if not ennemi_plus_loin:
			continue
		var ecart := absi(pos.y - q.pos.y)
		var x := (1.0 if ecart == 0 else (0.5 if ecart == 1 else 0.2)) / (1.0 + 0.5 * (avance - 1))
		if ecart == 0:
			for b: PersoCombat in allies:
				if b != p and _est(b, "bloqueurs") and b.pos.y == q.pos.y \
						and (b.pos.x - q.pos.x) * sens > 0:
					x *= 0.3     # cette ligne est déjà gardée
					break
		total += x
	return total


## Fragile adverse le plus exposé : dégâts possibles rapportés à ses PV.
func _fragile_expose(m: MoteurCombat, camp: int) -> int:
	if _w("cible_fragile") == 0.0:
		return -1
	var meilleur: PersoCombat = null
	var maximum := 0.0
	var menaces: Array = []
	for q: PersoCombat in m.debout(1 - camp):
		if not _est(q, "fragiles"):
			continue
		if menaces.is_empty():
			menaces = _menaces(m, 1 - camp)
		var brut := 0.0
		for e: Array in menaces:
			brut += e[1][MoteurCombat.distance(e[0], q.pos)]
		var x := brut / q.resistance / q.pv * (0.6 if _devant(m, q, q.pos) else 1.0)
		if meilleur == null or x > maximum or (x == maximum and q.fiche.id > meilleur.fiche.id):
			meilleur = q
			maximum = x
	return -1 if meilleur == null else meilleur.indice


# --------------------------------------------------------------- menaces

func _coups_possibles(e: PersoCombat) -> Array[VarianteAttaque]:
	var r: Array[VarianteAttaque] = []
	for v: VarianteAttaque in e.fiche.variantes:
		if v.offensive() and v.cout <= e.nrj and v.genre != "attente":
			r.append(v)
	return r


## Dégâts bruts d'un coup ; une attaque différée compte moins, car on peut l'annuler.
static func _force(e: PersoCombat, v: VarianteAttaque) -> float:
	return v.degats * v.coups * e.puissance * (0.6 if v.genre == "differee" else 1.0)


## Pour chaque ennemi : {case: plus gros coup possible à son prochain tour}, trajectoires exactes.
## p est retiré de la grille, puisqu'il cherche une case.
func _carte_menace(m: MoteurCombat, p: PersoCombat) -> Array[Dictionary]:
	var present: bool = m.occupants.get(p.pos, -1) == p.indice
	if present:
		m.occupants.erase(p.pos)
	var cartes: Array[Dictionary] = []
	for e: PersoCombat in m.debout(1 - p.camp):
		if e.fige > 0:
			continue
		var carte := {}
		var coups := _coups_possibles(e)
		for pos: Vector2i in m.atteignables(e):
			for v: VarianteAttaque in coups:
				if v.genre == "fil" and not p.indice in e.fils:
					continue
				var f := _force(e, v)
				for c: Vector2i in _portee_exacte(m, e, pos, v):
					if carte.get(c, 0.0) < f:
						carte[c] = f
		cartes.append(carte)
	if present:
		m.occupants[p.pos] = p.indice
	return cartes


## Cases que e peut frapper à son prochain tour, avec l'énergie qu'il a. Sert à l'affichage.
func zone_danger(m: MoteurCombat, e: PersoCombat) -> Array[Vector2i]:
	var r: Array[Vector2i] = []
	if e.fige > 0:
		return r
	var vues: Dictionary[Vector2i, bool] = {}
	for pos: Vector2i in m.atteignables(e):
		for v: VarianteAttaque in _coups_possibles(e):
			if v.genre == "fil":
				for i: int in m.visees_fil(e, pos):
					vues[m.persos[i].pos] = true
				continue
			for c: Vector2i in _portee_exacte(m, e, pos, v):
				if m.dans(c):
					vues[c] = true
	r.assign(vues.keys())
	return r


## Cases que l'attaque v de e peut toucher depuis pos.
func _portee_exacte(m: MoteurCombat, e: PersoCombat, pos: Vector2i, v: VarianteAttaque) -> Array[Vector2i]:
	var r: Array[Vector2i] = []
	if v.genre == "fil":
		for l: int in m.lignes:
			for x: int in m.colonnes:
				r.append(Vector2i(x, l))
		return r
	match v.forme:
		"cloche":
			for dl: int in range(-v.portee, v.portee + 1):
				var reste := v.portee - absi(dl)
				for dx: int in range(-reste, reste + 1):
					var c := pos + Vector2i(dx, dl)
					if absi(dx) + absi(dl) >= v.portee_min and m.dans(c):
						r.append(c)
		"ligne", "ligne-voisine", "charge":
			var ecarts: Array[int] = [0]
			if v.forme == "ligne-voisine":
				ecarts = [-1, 1]
			for dl: int in ecarts:
				for s: int in MoteurCombat.SENS:
					_portee_ligne(m, e, Vector2i(pos.x, pos.y + dl), s, v, r)
		"colonne":
			for s: int in MoteurCombat.SENS:
				for l: int in m.lignes:
					r.append(Vector2i(pos.x + s * v.distance, l))
		"voisine", "croix":
			var n := 1 + v.elan
			for a: int in range(-n, n + 1):
				for b: int in range(-n, n + 1):
					if absi(a) + absi(b) > 0 and absi(a) + absi(b) <= n:
						r.append(pos + Vector2i(b, a))
		"avant-arriere":
			r.append(pos + Vector2i(1, 0))
			r.append(pos + Vector2i(-1, 0))
		"avant-cotes":
			for d: Vector2i in MoteurCombat.ORTHO:
				r.append(pos + d)
	return r


func _portee_ligne(m: MoteurCombat, e: PersoCombat, depart: Vector2i, s: int, v: VarianteAttaque,
		r: Array[Vector2i]) -> void:
	var charge := v.forme == "charge"
	for i: int in range(1, (v.portee if v.portee > 0 else m.colonnes) + 1):
		var c := Vector2i(depart.x + s * i, depart.y)
		if not m.dans(c) or m.murs.has(c):
			return
		r.append(c)
		var o := m.occupant(c)
		if o == null or o == e:
			if charge and not m.entrable(c, e.indice):
				return
			continue
		if o.camp == e.camp:
			if o.est_mur() or charge:
				return
			if v.direct and m.regles["allies_bloquent_tirs_directs"]:
				return
			continue
		if v.explosion:
			for d: Vector2i in MoteurCombat.ORTHO:
				r.append(c + d)
		if v.direct or charge or o.est_mur():
			return


## Pour chaque ennemi du camp : [case, [meilleur coup possible à distance d]].
func _menaces(m: MoteurCombat, camp: int) -> Array:
	var r := []
	for e: PersoCombat in m.debout(1 - camp):
		if e.fige > 0:
			continue
		var table := PackedFloat64Array()
		table.resize(m.lignes + m.colonnes)
		for v: VarianteAttaque in _coups_possibles(e):
			var portee := v.portee
			if v.genre == "fil":
				if e.fils.is_empty():
					continue
				portee = table.size()
			elif portee == 0:
				portee = m.colonnes if v.forme == "ligne" else v.distance + (1 if v.forme == "colonne" else 0)
			var f := _force(e, v)
			for d: int in mini(table.size(), portee + m.budget(e) + v.elan + 1):
				if f > table[d]:
					table[d] = f
		r.append([e.pos, table])
	return r


## (somme, maximum) des PV que l'ennemi pourrait enlever à p sur cette case.
func _menace(menaces: Array, p: PersoCombat, pos: Vector2i) -> PackedFloat64Array:
	var somme := 0.0
	var maxi_coup := 0.0
	for e: Array in menaces:
		var f: float = e[1][MoteurCombat.distance(e[0], pos)] / p.resistance
		somme += f
		maxi_coup = maxf(maxi_coup, f)
	if p.forme != null:
		somme *= 1.0 - p.forme.reduction
		maxi_coup *= 1.0 - p.forme.reduction
	return PackedFloat64Array([minf(somme, p.pv), minf(maxi_coup, p.pv)])


# --------------------------------------------------------------- évaluation

func _proposer(note: float, pos: Vector2i, action: ActionCombat) -> void:
	_propositions.append([note + (alea.randf() * bruit if bruit > 0.0 else 0.0), pos, action])


func _permises(p: PersoCombat) -> Array[VarianteAttaque]:
	var r: Array[VarianteAttaque] = []
	for v: VarianteAttaque in p.fiche.variantes:
		if v.cout <= p.nrj:
			r.append(v)
	return r


## Remplit `_propositions` et rend les cases atteignables.
func _evaluer(m: MoteurCombat, p: PersoCombat) -> Dictionary[Vector2i, Array]:
	if m.debout(1 - p.camp).is_empty():     # tous KO, leurs renforts entreront à leur tour
		_propositions.append([0.0, p.pos, ActionCombat.preparer()])
		return {p.pos: [0, []]}
	var menaces := _menaces(m, p.camp)
	# lassitude : plus il attend sans attaquer, moins la défense et le danger pèsent
	var lasse := pow(_w("lassitude"), maxi(0, p.passif - 1))
	var w_danger := _w("danger") * lasse
	var w_defense := _w("defense") * lasse
	var w_abri := _w("abri") * lasse
	var w_derriere := _w("derriere") * lasse
	var w_escorte := _w("escorte") * lasse
	var w_recul := _w("recul") * lasse
	var fragile := _est(p, "fragiles")
	var bloqueur := _est(p, "bloqueurs")
	var cartes: Array[Dictionary] = []
	if fragile and w_abri > 0.0:
		cartes = _carte_menace(m, p)
	var ennemis := m.debout(1 - p.camp)
	var par_pv := 60.0 / p.pvmax
	var att := m.atteignables(p, true)
	var permises := _permises(p)
	var portee := _portee_preferee(p)
	var ratio := p.pv / float(p.pvmax)
	var blesse := ratio < 0.35
	var banc := m.banc(p.camp)
	# à bout de forces : il rejoint le bord pour laisser sa place à un équipier en meilleur état
	var repli := ratio < _w("seuil_sortie") and banc.any(
		func(b: PersoCombat) -> bool: return b.pv / float(b.pvmax) > ratio + 0.25)

	var notes: Dictionary[Vector2i, float] = {}
	var sommes: Dictionary[Vector2i, PackedFloat64Array] = {}
	for pos: Vector2i in att:
		var menace := _menace(menaces, p, pos)
		var note := -_w("risque") * float(att[pos][0]) * par_pv
		note -= w_danger * menace[0] * par_pv * (1.5 if blesse else 1.0)
		note -= m.regle_effet(pos, "degats_fin_tour") * par_pv
		var soin := m.regle_effet(pos, "soin_fin_tour")
		if soin > 0 and m.effets[pos].camp == p.camp:
			note += mini(soin, p.pvmax - p.pv) * par_pv
		var proche := 99
		for q: PersoCombat in ennemis:
			proche = mini(proche, MoteurCombat.distance(pos, q.pos))
		if repli:
			note -= 2.0 * absi(pos.x - m.colonne_bord(p.camp))
		else:
			note -= _w("approche") * maxi(0, proche - portee)
			if proche > portee + p.depl:
				note -= _w("approche") * (proche - portee - p.depl) * 0.5
			if w_recul != 0.0 and portee >= 2:
				note += w_recul * mini(proche, portee)
			if _cible >= 0:
				note -= _w("approche_cible") * maxi(
					0, MoteurCombat.distance(pos, m.persos[_cible].pos) - portee)
			if not cartes.is_empty():
				var expose := 0.0
				for carte: Dictionary in cartes:
					expose += carte.get(pos, 0.0)
				note -= w_abri * minf(p.pv, expose / p.resistance) * par_pv
			if fragile and w_derriere != 0.0 and _devant(m, p, pos):
				note += w_derriere
			if bloqueur and w_escorte != 0.0:
				note += w_escorte * _escorte(m, p, pos, ennemis)
		notes[pos] = note
		sommes[pos] = menace

	for pos: Vector2i in notes:
		for v: VarianteAttaque in permises:
			if v.genre != "frappe":
				continue
			var cout := v.cout * _w("prix_energie")
			for visee: Variant in (m.visees_elan(p, pos, v) if v.elan > 0 else m.visees(p, pos, v)):
				var note := _noter_frappe(m, p, pos, v, visee)
				if not is_nan(note):
					_proposer(notes[pos] + note - cout, pos, ActionCombat.attaque(v, visee))
		_actions_de_case(m, p, pos, notes[pos], sommes[pos], permises, menaces, w_defense)
		var b := m.remplacant(p, pos)
		if b != null:
			_remplacement(m, p, b, pos, notes[pos], portee, ennemis)
	_actions_libres(m, p, notes, permises, menaces, w_defense)
	return att


## Remplacement logique : à bout de forces, épuisé ou mal placé.
func _remplacement(m: MoteurCombat, p: PersoCombat, b: PersoCombat, pos: Vector2i, base: float,
		portee: int, ennemis: Array[PersoCombat]) -> void:
	var proche := 99
	for q: PersoCombat in ennemis:
		proche = mini(proche, MoteurCombat.distance(pos, q.pos))
	var ratio := p.pv / float(p.pvmax)
	var ratio_b := b.pv / float(b.pvmax)
	var epuise := p.nrj / float(p.nrjmax) < 0.15 and p.nrjmax >= 12
	var mal_place := proche > portee + 2 * maxi(1, m.budget(p))
	if not (ratio < _w("seuil_sortie") or (epuise and ratio < 0.6) or mal_place):
		return
	if ratio_b > ratio + 0.25 or (mal_place and b.depl > p.depl and ratio_b >= ratio):
		_proposer(base + 14.0 + 20.0 * (ratio_b - ratio), pos, ActionCombat.sortir(b.indice))


## Plus longue portée offensive utilisable : sert à décider de s'approcher.
func _portee_preferee(p: PersoCombat) -> int:
	var r := 1
	for v: VarianteAttaque in _permises(p):
		if v.genre == "frappe" or v.genre == "differee":
			if v.forme == "ligne" and v.portee == 0:
				r = maxi(r, 4)
			else:
				r = maxi(r, v.portee if v.portee > 0 else v.distance)
	return r if r <= 2 else r - 1


## Valeur estimée d'une frappe, ou NAN si elle ne touche rien d'utile.
func _noter_frappe(m: MoteurCombat, p: PersoCombat, depart: Vector2i, v: VarianteAttaque,
		visee_complete: Variant) -> float:
	var note := 0.0
	var utile := false
	var pos := depart
	var visee: Variant = visee_complete
	if v.elan > 0:
		pos = visee_complete[0]
		visee = visee_complete[1]
		if pos != depart:
			note -= m.regle_effet(pos, "degats_entree") * 60.0 / p.pvmax
	var liste := m.impacts(p, pos, v, visee)
	for i: int in liste.size():
		var d: Vector2i = liste[i][1]
		if liste[i][0] is MurCombat:
			var mur: MurCombat = liste[i][0]
			if mur.camp != p.camp:
				utile = true
				note += 0.12 * mini(mur.pv, m.degats_mur(p, v) * v.coups)
			continue
		var cible: PersoCombat = liste[i][0]
		var q := m.cible_effective(p, cible)
		var ennemi := q.camp != p.camp
		var signe := 1.0 if ennemi else -_w("tir_ami")
		utile = utile or ennemi
		if q.posture != null and q.posture.esquive:
			note += signe * 6.0
			continue
		var n := mini(q.pv, m.degats(p, q, v) * v.coups)
		var x := n * 60.0 / q.pvmax * _insistance(q)
		if n >= q.pv:
			x += _w("prime_ko")
		elif v.fige > 0 and q.fige == 0:
			x += _w("prime_fige")
		note += signe * x
		if ennemi and v.corps_a_corps and q.posture != null and q.posture.renvoi > 0.0:
			var r := n * q.posture.renvoi
			note -= minf(r, p.pv) * 60.0 / p.pvmax + (40.0 if r >= p.pv else 0.0)
		if ennemi:
			if q.differee != null:
				note += 10.0
			if p.fiche.laisse_un_fil and not q.indice in p.fils:
				note += 2.0
		if n >= q.pv:
			continue
		var ou := pos if cible == p else cible.pos
		if v.poussee_cases > 0:
			var c := ou - d if v.poussee_sens == "attire" else ou + d
			if c != pos and m.entrable(c):
				var feu := m.regle_effet(c, "degats_entree") + m.regle_effet(c, "degats_fin_tour")
				note += signe * (1.5 * v.poussee_cases + feu * 0.7 * 60.0 / q.pvmax)
				if m.effets.has(ou) and q.indice in m.effets[ou].retenus:
					note -= signe * 3.0
		for e: Dictionary in v.effets:
			if e["ou"] == "centre" and i > 0:
				continue
			var regle: Dictionary = m.donnees.effets[e["type"]]
			note += signe * (float(regle.get("degats_fin_tour", 0)) * 1.3 * 60.0 / q.pvmax
				+ (5.0 if regle.has("retient") and q.depl > 0 else 0.0)
				+ (1.5 if regle.has("cout_entree") else 0.0))
			if e["ou"] == "croix":
				for voisin: Vector2i in MoteurCombat.ORTHO:
					var o := m.occupant(ou + voisin)
					if o != null and o != p:
						var y := float(regle.get("degats_fin_tour", 0)) * 1.3 * 60.0 / o.pvmax
						note += y if o.camp != p.camp else -y * _w("tir_ami")
	return note if utile else NAN


func _actions_de_case(m: MoteurCombat, p: PersoCombat, pos: Vector2i, base: float,
		menace: PackedFloat64Array, permises: Array[VarianteAttaque], menaces: Array, w_defense: float) -> void:
	var par_pv := 60.0 / p.pvmax
	var partage := menace[0] * _w("part_visee")      # dégâts attendus sur ce personnage
	_proposer(base + partage * float(m.regles["preparer_reduction"]) * par_pv * w_defense, pos,
		ActionCombat.preparer())
	if p.forme != null:
		var proche := 99
		for q: PersoCombat in m.debout(1 - p.camp):
			proche = mini(proche, MoteurCombat.distance(pos, q.pos))
		_proposer(base + (4.0 if proche > 4 else -4.0), pos, ActionCombat.quitter_posture())
	for v: VarianteAttaque in permises:
		if v.genre == "posture":
			if v.durable and p.forme != null:
				continue
			var note := minf(partage, menace[1]) if v.esquive else partage * (v.reduction + 0.3 * v.renvoi)
			if v.durable:
				note = partage * v.reduction * 1.8 + 0.5 * minf(8.0, partage)
			var cout := v.cout * _w("prix_energie") * (0.6 if v.rembourse_si_non_cible else 1.0)
			_proposer(base + note * par_pv * w_defense - cout, pos, ActionCombat.attaque(v))
		elif v.genre == "couverture":
			var note := 0.0
			for q: PersoCombat in m.debout(p.camp):
				if q != p and MoteurCombat.distance(q.pos, pos) == 1:
					var s := _menace(menaces, q, q.pos)[0] * _w("part_visee")
					var x := s * 60.0 / q.pvmax
					if _est(q, "fragiles"):
						x *= 1.0 + _w("mur_fragile")
					note += x - s * q.fiche.defense / p.fiche.defense * par_pv
			_proposer(base + note * 0.7 * w_defense, pos, ActionCombat.attaque(v))
		elif v.genre != "frappe":
			_actions_speciales(m, p, v, pos, base - v.cout * _w("prix_energie"), menace, w_defense)
	if m.objets[p.camp] <= 0:
		return
	for id: String in m.donnees.objets:
		var o: Dictionary = m.donnees.objets[id]
		for q: PersoCombat in m.debout(p.camp):
			if MoteurCombat.distance(pos, pos if q == p else q.pos) > 1:
				continue
			var note := 0.0
			if o.has("pv") and q.pv < 0.6 * q.pvmax:
				note += minf(float(o["pv"]), q.pvmax - q.pv) * 60.0 / q.pvmax * 0.7
			if o.has("energie") and q.nrjmax >= 8 and q.nrj < 0.25 * q.nrjmax:
				note += minf(float(o["energie"]), q.nrjmax - q.nrj) * 2.0
			if note > 0.0:
				_proposer(base + note, pos, ActionCombat.utiliser(id, q.indice))


## Cercle de couteaux, Fil-éclair, Flèche médicinale et Tir de couverture. `base` : coût déjà retiré.
func _actions_speciales(m: MoteurCombat, p: PersoCombat, v: VarianteAttaque, pos: Vector2i, base: float,
		menace: PackedFloat64Array, w_defense: float) -> void:
	var par_pv := 60.0 / p.pvmax
	match v.genre:
		"differee":
			for q: PersoCombat in m.cibles_a_portee(p, pos, v):
				var n := mini(q.pv, m.degats(p, q, v))
				var note := n * 60.0 / q.pvmax * _insistance(q) + (_w("prime_ko") if n >= q.pv else 0.0)
				_proposer(base + note * 0.6 - menace[0] * par_pv * 0.1, pos, ActionCombat.attaque(v, q.indice))
		"fil":
			for i: int in m.visees_fil(p, pos):
				var q := m.cible_effective(p, m.persos[i])
				var n := mini(q.pv, m.degats(p, q, v))
				var note := n * 60.0 / q.pvmax * _insistance(q) + (_w("prime_ko") if n >= q.pv else 0.0)
				if q.posture != null and q.posture.esquive:
					note = 6.0
				elif q.posture != null and q.posture.renvoi > 0.0:
					note -= minf(p.pv, n * q.posture.renvoi) * par_pv
				_proposer(base + note, pos, ActionCombat.attaque(v, i))
		"case":
			var soin := int(m.donnees.effets[v.effets[0]["type"]].get("soin_fin_tour", 0))
			for q: PersoCombat in m.debout(p.camp):
				var ou := pos if q == p else q.pos
				if not MoteurCombat.a_portee(pos, ou, v) or q.pv >= q.pvmax \
						or m.regle_effet(ou, "soin_fin_tour") > 0:
					continue
				var note := minf(q.pvmax - q.pv, soin * (0.8 if q.a_joue else 1.6)) * 60.0 / q.pvmax
				_proposer(base + note * 0.8 * w_defense, pos, ActionCombat.attaque(v, ou))
		"attente":
			for l: int in m.lignes:
				var note := 0.0
				for q: PersoCombat in m.debout(1 - p.camp):
					if q.fige == 0:
						note = maxf(note, m.degats(p, q, v) * 60.0 / q.pvmax
							* maxf(0.0, 0.6 - 0.2 * absi(q.pos.y - l)))
				_proposer(base + note, pos, ActionCombat.attaque(v, l))


## Actions dont la valeur dépend peu de la case : murs, transports d'alliés.
func _actions_libres(m: MoteurCombat, p: PersoCombat, notes: Dictionary[Vector2i, float],
		permises: Array[VarianteAttaque], menaces: Array, w_defense: float) -> void:
	var meilleures: Array[Vector2i] = []     # tri stable, note décroissante
	for pos: Vector2i in notes:
		var i := meilleures.size()
		while i > 0 and notes[meilleures[i - 1]] < notes[pos]:
			i -= 1
		meilleures.insert(i, pos)
	for v: VarianteAttaque in permises:
		var cout := v.cout * _w("prix_energie")
		if v.genre == "deplacement":
			_transports(m, p, v, meilleures[0], notes[meilleures[0]] - cout, menaces)
		elif v.genre == "murs":
			for pos: Vector2i in meilleures.slice(0, 4):
				for visee: Variant in m.visees_murs(p, pos, v):
					var note := 0.0
					for c: Vector2i in m.cases_murs(v, visee):
						if c != pos:
							note += _valeur_mur(m, p, pos, c)
					if note > 0.0:
						_proposer(notes[pos] + note * w_defense - cout, pos,
							ActionCombat.attaque(v, visee))


func _transports(m: MoteurCombat, p: PersoCombat, v: VarianteAttaque, pos: Vector2i, base: float,
		menaces: Array) -> void:
	var ennemis := m.debout(1 - p.camp)
	for q: PersoCombat in m.debout(p.camp):
		var ou := pos if q == p else q.pos
		var avant := _menace(menaces, q, ou)[0]
		var par_pv := 60.0 / q.pvmax
		var blesse := q.pv < 0.45 * q.pvmax
		var allonge := _portee_preferee(q) + q.depl
		var possibles := m.destinations(v, ou)
		for c: Vector2i in possibles:
			var chemin: Array = possibles[c]
			if q != p and pos in chemin:
				continue
			var note := (avant - _menace(menaces, q, c)[0]) * par_pv * 0.45
			if q != p and not q.a_joue and not blesse:
				# amener au contact un allié lent qui n'a pas encore joué
				var d0 := 99
				var d1 := 99
				for e: PersoCombat in ennemis:
					d0 = mini(d0, MoteurCombat.distance(ou, e.pos) - allonge)
					d1 = mini(d1, MoteurCombat.distance(c, e.pos) - allonge)
				note = 3.0 * (maxi(0, d0) - maxi(0, d1)) - 2.0
			elif blesse and c.x == m.colonne_bord(p.camp) and c.x != ou.x and not m.banc(p.camp).is_empty():
				note += 4.0     # au bord, il pourra sortir
			for x: Vector2i in chemin:
				note -= m.regle_effet(x, "degats_entree") * par_pv
			_proposer(base + note, pos, ActionCombat.attaque(v, [q.indice, chemin]))


## Un mur vaut ce qu'il cache : alliés derrière, ennemis devant, sur la même ligne.
func _valeur_mur(m: MoteurCombat, p: PersoCombat, pos: Vector2i, c: Vector2i) -> float:
	var sens := 1 if p.camp == 0 else -1
	var note := 0.0
	for q: PersoCombat in m.debout(p.camp):
		var ou := pos if q == p else q.pos
		var avance := (c.x - ou.x) * sens
		if ou.y != c.y or avance <= 0 or avance > 2:
			continue
		for e: PersoCombat in m.debout(1 - p.camp):
			if e.fige > 0 or (e.pos.x - c.x) * sens <= 0:
				continue
			var ecart := absi(e.pos.y - c.y)
			if ecart <= 1 and MoteurCombat.distance(e.pos, ou) <= 6:
				var x := (4.0 if ecart == 0 else 1.5) * minf(1.0, 60.0 / q.pvmax * 0.7)
				if _est(q, "fragiles"):
					x *= 1.0 + _w("mur_fragile")
				note += x
				if ecart == 0 and _portee_preferee(q) > 1 and not q.a_joue and not _tire_en_cloche(q):
					note -= 2.0
	return note


static func _tire_en_cloche(p: PersoCombat) -> bool:
	for v: VarianteAttaque in p.fiche.variantes:
		if v.forme == "cloche":
			return true
	return false
