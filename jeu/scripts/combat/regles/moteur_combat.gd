class_name MoteurCombat
extends RefCounted
## Règles du combat, sans aucun affichage. Portage de outils/simulateur-combat/simulateur/moteur.py,
## limité aux mécaniques de Maewa, Kaïo, Sixtine et Jordan, sans banc.
##
## Cases : Vector2i(colonne, ligne). Le camp 0 part à gauche, le camp 1 à droite.
## Un tour de personnage = debuter(p), agir(p, chemin, action), finir(p).
## Si `enregistrer` est vrai, chaque changement est ajouté à `evenements` pour l'affichage.

const ORTHO: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const DIAGO: Array[Vector2i] = [Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]
const SENS: Array[int] = [1, -1]

var donnees: DonneesCombat
var regles: Dictionary
var lignes: int
var colonnes: int
var persos: Array[PersoCombat] = []
## Case -> indice du personnage debout qui l'occupe.
var occupants: Dictionary[Vector2i, int] = {}
var murs: Dictionary[Vector2i, MurCombat] = {}
var effets: Dictionary[Vector2i, EffetCombat] = {}
var objets: Array[int] = [0, 0]
var fini: bool
## -1 : combat en cours ou nul.
var gagnant: int = -1
var enregistrer: bool
var evenements: Array[Dictionary] = []


func _init(des_donnees: DonneesCombat = null, format: String = "", equipe_0: Array[String] = [],
		equipe_1: Array[String] = []) -> void:
	if des_donnees == null:
		return
	donnees = des_donnees
	regles = donnees.regles
	var f: Dictionary = donnees.formats[format]
	if f["banc"]:
		push_error("Le banc n'est pas encore porté dans le jeu")
	lignes = int(f["lignes"])
	colonnes = int(f["colonnes"])
	objets = [int(f["objets"]), int(f["objets"])]
	for id: String in equipe_0:
		persos.append(PersoCombat.new(donnees.fiches[id], persos.size(), 0, regles))
	for id: String in equipe_1:
		persos.append(PersoCombat.new(donnees.fiches[id], persos.size(), 1, regles))


func cloner() -> MoteurCombat:
	var m := MoteurCombat.new()
	m.donnees = donnees
	m.regles = regles
	m.lignes = lignes
	m.colonnes = colonnes
	for p: PersoCombat in persos:
		m.persos.append(p.cloner())
	m.occupants = occupants.duplicate()
	for c: Vector2i in murs:
		m.murs[c] = murs[c].cloner()
	for c: Vector2i in effets:
		m.effets[c] = effets[c].cloner()
	m.objets = objets.duplicate()
	m.fini = fini
	m.gagnant = gagnant
	return m


# --------------------------------------------------------------- mise en place

## Meilleure Vitesse globale ; -1 en cas d'égalité (tirage au sort).
func camp_le_plus_rapide() -> int:
	var v: Array[int] = [0, 0]
	for p: PersoCombat in persos:
		v[p.camp] += p.fiche.vitesse
	if v[0] == v[1]:
		return -1
	return 1 if v[1] > v[0] else 0


func poser(p: PersoCombat, pos: Vector2i) -> void:
	if occupants.get(p.pos, -1) == p.indice:
		occupants.erase(p.pos)
	p.pos = pos
	occupants[pos] = p.indice


func colonne_bord(camp: int) -> int:
	return 0 if camp == 0 else colonnes - 1


# --------------------------------------------------------------- outils

static func distance(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)


## La marge absorbe les erreurs de flottants sur les demis exacts.
static func arrondi(x: float) -> int:
	return int(x + 0.5 + 1e-9)


func dans(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < colonnes and c.y < lignes


func occupant(c: Vector2i) -> PersoCombat:
	var i: int = occupants.get(c, -1)
	return null if i < 0 else persos[i]


func regle_effet(c: Vector2i, cle: String) -> int:
	var e: EffetCombat = effets.get(c)
	if e == null:
		return 0
	return int(donnees.effets[e.type].get(cle, 0))


## Case où l'on peut s'arrêter : dans la grille et vide (ou occupée par `sauf`).
func entrable(c: Vector2i, sauf: int = -1) -> bool:
	return dans(c) and not murs.has(c) and occupants.get(c, sauf) == sauf


func debout(camp: int) -> Array[PersoCombat]:
	var r: Array[PersoCombat] = []
	for p: PersoCombat in persos:
		if p.camp == camp and p.pv > 0:
			r.append(p)
	return r


func a_jouer(camp: int) -> Array[PersoCombat]:
	var r: Array[PersoCombat] = []
	for p: PersoCombat in persos:
		if p.camp == camp and p.pv > 0 and not p.a_joue:
			r.append(p)
	return r


func _noter(type: String, details: Dictionary) -> void:
	if enregistrer:
		details["type"] = type
		evenements.append(details)


# --------------------------------------------------------------- déplacement

func budget(p: PersoCombat) -> int:
	return 0 if p.fige > 0 else p.depl


## 1 tout droit, 2 en diagonale ; une case gelée coûte 1 de plus.
func cout_pas(de: Vector2i, vers: Vector2i) -> int:
	var cout: int = 1 if de.x == vers.x or de.y == vers.y else int(regles["cout_diagonale"])
	var entree := regle_effet(vers, "cout_entree")
	return cout + (entree - 1 if entree > 0 else 0)


## {case: [risque, chemin]}. Avec `prudent`, préfère le chemin qui évite les dégâts d'entrée.
func atteignables(p: PersoCombat, prudent: bool = false) -> Dictionary[Vector2i, Array]:
	var maximum := budget(p)
	var vide: Array[Vector2i] = []
	var etats: Dictionary[Vector2i, Dictionary] = {p.pos: {0: [0, vide]}}
	var files: Array[Array] = []
	for i: int in maximum + 1:
		files.append([])
	files[0].append(p.pos)
	var pas: Array[Vector2i] = ORTHO + DIAGO
	for cout: int in maximum + 1:
		for c: Vector2i in files[cout]:
			var etat: Array = etats[c][cout]
			for d: Vector2i in pas:
				var n := c + d
				if not _traversable(p, n):
					continue
				var nc := cout + cout_pas(c, n)
				if nc > maximum:
					continue
				var r: int = etat[0] + (regle_effet(n, "degats_entree") if prudent else 0)
				if not etats.has(n):
					etats[n] = {}
				var ens: Dictionary = etats[n]
				var domine := false
				for k: int in ens:
					if k <= nc and ens[k][0] <= r:
						domine = true
						break
				if domine:
					continue
				if not ens.has(nc):
					files[nc].append(n)
				var chemin: Array[Vector2i] = etat[1].duplicate()
				chemin.append(n)
				ens[nc] = [r, chemin]
	var resultat: Dictionary[Vector2i, Array] = {}
	for c: Vector2i in etats:
		if occupants.get(c, p.indice) != p.indice:
			continue
		var ens: Dictionary = etats[c]
		var mieux := -1
		for k: int in ens:
			if mieux < 0 or ens[k][0] < ens[mieux][0] or (ens[k][0] == ens[mieux][0] and k < mieux):
				mieux = k
		resultat[c] = ens[mieux]
	return resultat


## On traverse ses alliés, jamais un ennemi ni un mur.
func _traversable(p: PersoCombat, c: Vector2i) -> bool:
	if not dans(c) or murs.has(c):
		return false
	var o := occupant(c)
	return o == null or o.camp == p.camp


func chemin_valide(p: PersoCombat, chemin: Array[Vector2i]) -> bool:
	var c := p.pos
	var cout := 0
	for n: Vector2i in chemin:
		if maxi(absi(c.x - n.x), absi(c.y - n.y)) != 1 or not _traversable(p, n):
			return false
		cout += cout_pas(c, n)
		c = n
	return cout <= budget(p) and occupants.get(c, p.indice) == p.indice


## Entrée sur une case, effets compris. Faux si le personnage tombe KO.
func _arriver(p: PersoCombat, c: Vector2i, force: bool = false) -> bool:
	if occupants.get(p.pos, -1) == p.indice:
		occupants.erase(p.pos)
	var depart := p.pos
	p.pos = c
	if not occupants.has(c):     # sinon : simple passage sur un allié
		occupants[c] = p.indice
	_noter("pousse" if force else "pas", {"perso": p.indice, "de": depart, "vers": c})
	var degats_case := regle_effet(c, "degats_entree")
	if degats_case > 0:
		_blesser(p, degats_case, effets[c].type)
	return p.vivant()


# --------------------------------------------------------------- zones d'attaque

## Toutes les visées possibles depuis `pos`, hors élan.
func visees(pos: Vector2i, v: VarianteAttaque) -> Array:
	match v.forme:
		"ligne", "colonne", "avant-cotes":
			return SENS
		"voisine":
			return ORTHO
		"ligne-voisine":
			var r := []
			for s: int in SENS:
				for dl: int in SENS:
					if pos.y + dl >= 0 and pos.y + dl < lignes:
						for pousse: int in SENS:
							r.append([s, dl, pousse])
			return r
	return [null]


## Visées d'une attaque avec élan : [case d'arrivée, direction] vers chaque ennemi ou mur adverse.
func visees_elan(p: PersoCombat, pos: Vector2i, v: VarianteAttaque) -> Array:
	var departs: Array[Vector2i] = [pos]
	for d: Vector2i in ORTHO:
		var c := pos + d
		if cout_pas(pos, c) <= v.elan and entrable(c, p.indice):
			departs.append(c)
	var cases: Array[Vector2i] = []
	for q: PersoCombat in debout(1 - p.camp):
		cases.append(q.pos)
	for m: MurCombat in murs.values():
		if m.camp != p.camp:
			cases.append(m.pos)
	var r := []
	for depart: Vector2i in departs:
		for c: Vector2i in cases:
			if distance(c, depart) == 1:
				r.append([depart, c - depart])
	return r


## PersoCombat, MurCombat ou null, en supposant que p se tient en `pos`.
func _lire(p: PersoCombat, pos: Vector2i, c: Vector2i) -> RefCounted:
	if murs.has(c):
		return murs[c]
	if c == pos:
		return p
	var o := occupant(c)
	return null if o == p else o


## [[cible, direction de poussée]] dans l'ordre de la trajectoire, sans rien modifier.
func impacts(p: PersoCombat, pos: Vector2i, v: VarianteAttaque, visee: Variant) -> Array:
	var sortie := []
	match v.forme:
		"voisine":
			_ajouter(sortie, p, pos, v, pos + visee, visee)
		"croix":
			for d: Vector2i in ORTHO:
				_ajouter(sortie, p, pos, v, pos + d, d)
		"avant-arriere":
			for s: int in SENS:
				_ajouter(sortie, p, pos, v, pos + Vector2i(s, 0), Vector2i(s, 0))
		"avant-cotes":
			for d: Vector2i in [Vector2i(visee, 0), Vector2i(0, -1), Vector2i(0, 1)]:
				_ajouter(sortie, p, pos, v, pos + d, d)
		"colonne":
			for l: int in lignes:
				var c := Vector2i(pos.x + int(visee) * v.distance, l)
				_ajouter(sortie, p, pos, v, c, Vector2i(visee, 0))
		"ligne", "ligne-voisine":
			_tirer(sortie, p, pos, v, visee)
	return sortie


func _ajouter(sortie: Array, p: PersoCombat, pos: Vector2i, v: VarianteAttaque, c: Vector2i,
		d: Vector2i) -> void:
	var x := _lire(p, pos, c)
	if x != null and (x.get("camp") != p.camp or v.touche_allies):
		sortie.append([x, d])


func _tirer(sortie: Array, p: PersoCombat, pos: Vector2i, v: VarianteAttaque, visee: Variant) -> void:
	var ligne := pos.y
	var sens: int
	var d: Vector2i
	if v.forme == "ligne-voisine":
		sens = visee[0]
		ligne += int(visee[1])
		d = Vector2i(0, visee[2])
	else:
		sens = visee
		d = Vector2i(sens, 0)
	for i: int in range(1, (v.portee if v.portee > 0 else colonnes) + 1):
		var c := Vector2i(pos.x + sens * i, ligne)
		if not dans(c):
			break
		var x := _lire(p, pos, c)
		if x == null:
			continue
		if x is MurCombat:
			sortie.append([x, d])
			break
		if x.get("camp") != p.camp or v.touche_allies:
			sortie.append([x, d])
			if v.direct:
				break
		elif v.direct and regles["allies_bloquent_tirs_directs"]:
			break
	if v.explosion and not sortie.is_empty() and sortie[0][0] is PersoCombat:
		var centre: Vector2i = sortie[0][0].pos
		for o: Vector2i in ORTHO:
			_ajouter(sortie, p, pos, v, centre + o, o)


## Cases couvertes par une frappe, pour l'affichage.
func cases_frappe(p: PersoCombat, pos: Vector2i, v: VarianteAttaque, visee: Variant) -> Array[Vector2i]:
	var r: Array[Vector2i] = []
	match v.forme:
		"voisine":
			r.append(pos + visee)
		"croix":
			for d: Vector2i in ORTHO:
				r.append(pos + d)
		"avant-arriere":
			for s: int in SENS:
				r.append(pos + Vector2i(s, 0))
		"avant-cotes":
			for d: Vector2i in [Vector2i(visee, 0), Vector2i(0, -1), Vector2i(0, 1)]:
				r.append(pos + d)
		"colonne":
			for l: int in lignes:
				r.append(Vector2i(pos.x + int(visee) * v.distance, l))
		"ligne", "ligne-voisine":
			var sens: int = visee[0] if visee is Array else visee
			var ligne: int = pos.y + (int(visee[1]) if visee is Array else 0)
			for i: int in range(1, (v.portee if v.portee > 0 else colonnes) + 1):
				var c := Vector2i(pos.x + sens * i, ligne)
				if not dans(c):
					break
				r.append(c)
				var x := _lire(p, pos, c)
				if x is MurCombat:
					break
				if x != null and v.direct and (x.get("camp") != p.camp or v.touche_allies):
					if v.explosion:
						for o: Vector2i in ORTHO:
							if not r.has(c + o):
								r.append(c + o)
					break
	return r.filter(dans)


## Cases concernées par une action de p depuis sa case actuelle, pour l'affichage.
func cases_action(p: PersoCombat, action: ActionCombat) -> Array[Vector2i]:
	var r: Array[Vector2i] = []
	var v := action.variante
	if action.type == ActionCombat.Type.OBJET:
		r.append(persos[action.cible].pos)
	elif action.type == ActionCombat.Type.PREPARER or v.genre in ["posture", "couverture"]:
		r.append(p.pos)
	elif v.genre == "murs":
		r = cases_murs(v, action.visee)
	elif v.genre == "deplacement":
		r.assign(action.visee[1])
	elif v.elan > 0:
		r.append(action.visee[0] + action.visee[1])
	else:
		r = cases_frappe(p, p.pos, v, action.visee)
	return r


# --------------------------------------------------------------- dégâts

## Couverture : un voisin qui couvre prend le coup d'un ennemi à la place.
func cible_effective(p: PersoCombat, cible: PersoCombat) -> PersoCombat:
	if cible.camp != p.camp:
		for d: Vector2i in ORTHO:
			var q := occupant(cible.pos + d)
			if q != null and q.couvre and q.camp == cible.camp:
				return q
	return cible


## Dégâts d'un coup, défenses comprises (esquive exclue).
func degats(p: PersoCombat, cible: PersoCombat, v: VarianteAttaque) -> int:
	var x := v.degats * p.puissance / cible.resistance
	if cible.posture != null:
		x *= 1.0 - cible.posture.reduction
	if cible.prepare:
		x *= 1.0 - float(regles["preparer_reduction"])
	return maxi(int(regles["degats_minimum"]), arrondi(x))


func degats_mur(p: PersoCombat, v: VarianteAttaque) -> int:
	var solidite: float = float(regles["mur_defense"]) / float(regles["degats_reference"])
	return maxi(int(regles["degats_minimum"]), arrondi(v.degats * p.puissance / solidite))


func _toucher_mur(p: PersoCombat, mur: MurCombat, v: VarianteAttaque) -> void:
	var n := mini(mur.pv, degats_mur(p, v) * v.coups)
	mur.pv -= n
	_noter("mur_degats", {"case": mur.pos, "n": n, "pv": mur.pv})
	if mur.pv <= 0:
		murs.erase(mur.pos)
		_noter("mur_fin", {"case": mur.pos})


## Applique une attaque. Rend le personnage réellement touché, ou null.
func _toucher(p: PersoCombat, visee: PersoCombat, v: VarianteAttaque) -> PersoCombat:
	if not visee.vivant():
		return null
	var cible := cible_effective(p, visee)
	if cible != visee:
		_noter("couvert", {"perso": cible.indice, "allie": visee.indice})
	cible.vise = true
	if cible.posture != null and cible.posture.esquive:
		_noter("esquive", {"perso": cible.indice})
		cible.posture = null
		return null
	for i: int in v.coups:
		if not cible.vivant():
			break
		var inflige := mini(cible.pv, degats(p, cible, v))
		var renvoi := 0.0 if cible.posture == null else cible.posture.renvoi
		_blesser(cible, inflige, v.id)
		if renvoi > 0.0 and v.corps_a_corps and p.vivant():
			_blesser(p, arrondi(inflige * renvoi), "renvoi")
	if v.fige > 0 and cible.vivant():
		cible.fige = maxi(cible.fige, v.fige)
		_noter("fige", {"perso": cible.indice})
	return cible


func _blesser(cible: PersoCombat, voulu: int, source: String) -> void:
	var n := mini(voulu, cible.pv)
	if n <= 0:
		return
	cible.pv -= n
	_noter("degats", {"perso": cible.indice, "n": n, "pv": cible.pv, "source": source})
	if cible.pv <= 0:
		_ko(cible)


func _ko(p: PersoCombat) -> void:
	if occupants.get(p.pos, -1) == p.indice:
		occupants.erase(p.pos)
	p.posture = null
	p.posture_prise = null
	p.fige = 0
	p.couvre = false
	p.prepare = false
	_noter("ko", {"perso": p.indice})


# --------------------------------------------------------------- effets, poussées

func _poser_effet(c: Vector2i, effet: Dictionary, camp: int) -> void:
	if dans(c):
		effets[c] = EffetCombat.new(effet["type"], camp, int(effet["duree"]))
		_noter("effet_pose", {"case": c, "effet": effet["type"]})


## Pousse p de n cases ; une case gelée traversée le fait glisser plus loin.
func _pousser(p: PersoCombat, d: Vector2i, n: int) -> void:
	var reste := n
	while reste > 0 and p.vivant():
		var c := p.pos + d
		if not entrable(c):
			break
		reste -= 1
		_arriver(p, c, true)
		reste += regle_effet(c, "glisse")


# --------------------------------------------------------------- actions

func _executer(p: PersoCombat, v: VarianteAttaque, visee: Variant) -> void:
	assert(v.cout <= p.nrj, "énergie insuffisante")
	p.nrj -= v.cout
	_noter("energie", {"perso": p.indice, "nrj": p.nrj})
	match v.genre:
		"frappe":
			_frapper(p, v, visee)
		"posture":
			p.posture = v
			p.posture_prise = v
			p.vise = false
			_noter("posture", {"perso": p.indice, "nom": v.nom})
		"couverture":
			p.couvre = true
			_noter("posture", {"perso": p.indice, "nom": v.nom})
		"murs":
			for c: Vector2i in cases_murs(v, visee):
				murs[c] = MurCombat.new(c, v.mur_pv, p.camp, v.mur_duree)
				_noter("mur_pose", {"case": c})
		"deplacement":
			var allie := persos[visee[0]]
			for c: Vector2i in visee[1]:
				if not _arriver(allie, c, true):
					break


func _frapper(p: PersoCombat, v: VarianteAttaque, visee_complete: Variant) -> void:
	var visee: Variant = visee_complete
	if v.elan > 0:
		var avance: Vector2i = visee_complete[0]
		visee = visee_complete[1]
		if avance != p.pos and not _arriver(p, avance):
			return
	var touches := []
	var zones := []
	var liste := impacts(p, p.pos, v, visee)
	for i: int in liste.size():
		if liste[i][0] is MurCombat:
			_toucher_mur(p, liste[i][0], v)
			continue
		var reel := _toucher(p, liste[i][0], v)
		if reel != null:
			zones.append([i, reel.pos])
			_inserer_par_avancee(touches, reel, liste[i][1])
	for e: Dictionary in v.effets:
		for z: Array in zones:
			if e["ou"] != "centre" or z[0] == 0:
				_poser_effet(z[1], e, p.camp)
	if v.poussee_cases > 0:
		var vus: Array[int] = []
		for t: Array in touches:
			var q: PersoCombat = t[0]
			if q.vivant() and not vus.has(q.indice):
				vus.append(q.indice)
				_pousser(q, t[1], v.poussee_cases)


## Tri stable : les plus avancés dans le sens de la poussée bougent d'abord.
func _inserer_par_avancee(touches: Array, q: PersoCombat, d: Vector2i) -> void:
	var avancee := q.pos.x * d.x + q.pos.y * d.y
	var i := touches.size()
	while i > 0 and touches[i - 1][2] < avancee:
		i -= 1
	touches.insert(i, [q, d, avancee])


## Cases où les blocs apparaissent vraiment (une case occupée n'en reçoit pas).
func cases_murs(v: VarianteAttaque, visee: Variant) -> Array[Vector2i]:
	var voulues: Array[Vector2i] = []
	if v.forme == "case":
		voulues.append(visee)
	else:
		for l: int in lignes:
			voulues.append(Vector2i(visee, l))
	var r: Array[Vector2i] = []
	for c: Vector2i in voulues:
		if entrable(c):
			r.append(c)
	return r


## Visées possibles d'une pose de mur, p se tenant en `pos`.
func visees_murs(p: PersoCombat, pos: Vector2i, v: VarianteAttaque) -> Array:
	var r := []
	if v.forme == "case":
		for l: int in lignes:
			for c: int in colonnes:
				var x := Vector2i(c, l)
				if x != pos and distance(pos, x) <= v.portee and entrable(x, p.indice):
					r.append(x)
	else:
		for c: int in colonnes:
			if c != pos.x and absi(c - pos.x) <= v.portee and not cases_murs(v, c).is_empty():
				r.append(c)
	return r


## {case d'arrivée: chemin} pour Vent porteur, l'allié partant de `depuis`.
func destinations(v: VarianteAttaque, depuis: Vector2i) -> Dictionary[Vector2i, Array]:
	var r: Dictionary[Vector2i, Array] = {}
	for d: Vector2i in ORTHO:
		var chemin: Array[Vector2i] = []
		for i: int in range(1, v.deplacement_cases + 1):
			var c := depuis + d * i
			if not entrable(c):
				break
			chemin.append(c)
			r[c] = chemin.duplicate()
	return r


# --------------------------------------------------------------- tours

func debut_camp(camp: int) -> void:
	for c: Vector2i in effets.keys():
		if effets[c].camp == camp:
			effets[c].restant -= 1
			if effets[c].restant <= 0:
				effets.erase(c)
				_noter("effet_fin", {"case": c})
	for c: Vector2i in murs.keys():
		if murs[c].camp == camp:
			murs[c].restant -= 1
			if murs[c].restant <= 0:
				murs.erase(c)
				_noter("mur_fin", {"case": c})
	for p: PersoCombat in persos:
		if p.camp == camp:
			p.a_joue = false


## Début du tour d'un personnage : ses défenses tombent, remboursées si personne ne l'a visé.
func debuter(p: PersoCombat) -> void:
	if p.posture_prise != null and p.posture_prise.rembourse_si_non_cible and not p.vise:
		p.nrj = mini(p.nrjmax, p.nrj + p.posture_prise.cout)
		_noter("energie", {"perso": p.indice, "nrj": p.nrj})
	p.posture = null
	p.posture_prise = null
	p.couvre = false
	p.prepare = false
	p.vise = false
	_noter("posture_fin", {"perso": p.indice})


## Déplacement puis action (null : aucune). À appeler après debuter(p).
func agir(p: PersoCombat, chemin: Array[Vector2i], action: ActionCombat) -> void:
	assert(chemin_valide(p, chemin), "chemin invalide")
	for c: Vector2i in chemin:
		if not _arriver(p, c):
			return
	if action == null:
		return
	var offensif := action.type == ActionCombat.Type.ATTAQUE and action.variante.offensive()
	p.passif = 0 if offensif else p.passif + 1
	if enregistrer:
		_noter("action", {"perso": p.indice, "de": p.pos, "action": action,
			"cases": cases_action(p, action)})
	match action.type:
		ActionCombat.Type.ATTAQUE:
			_executer(p, action.variante, action.visee)
		ActionCombat.Type.PREPARER:
			p.prepare = true
			_noter("posture", {"perso": p.indice, "nom": "Prêt"})
		ActionCombat.Type.OBJET:
			var cible := persos[action.cible]
			assert(objets[p.camp] > 0 and distance(p.pos, cible.pos) <= 1, "objet impossible")
			var o: Dictionary = donnees.objets[action.objet]
			objets[p.camp] -= 1
			cible.pv = mini(cible.pvmax, cible.pv + int(o.get("pv", 0)))
			cible.nrj = mini(cible.nrjmax, cible.nrj + int(o.get("energie", 0)))
			_noter("soin", {"perso": cible.indice, "pv": cible.pv, "nrj": cible.nrj, "objet": action.objet})


func finir(p: PersoCombat) -> void:
	p.a_joue = true
	if p.vivant():
		var degats_case := regle_effet(p.pos, "degats_fin_tour")
		if degats_case > 0:
			_blesser(p, degats_case, effets[p.pos].type)
	_verifier_fin()


func _verifier_fin() -> void:
	var reste_0 := not debout(0).is_empty()
	var reste_1 := not debout(1).is_empty()
	if reste_0 and reste_1:
		return
	fini = true
	gagnant = 0 if reste_0 else (1 if reste_1 else -1)


## Les personnages figés perdent leur tour, qui commence et finit quand même.
func passer_les_figes(camp: int) -> void:
	while not fini:
		var fige: PersoCombat = null
		for p: PersoCombat in a_jouer(camp):
			if p.fige > 0:
				fige = p
				break
		if fige == null:
			return
		debuter(fige)
		fige.fige -= 1
		_noter("tour_perdu", {"perso": fige.indice, "reste": fige.fige})
		finir(fige)


## Tour complet d'un personnage.
func jouer(p: PersoCombat, chemin: Array[Vector2i], action: ActionCombat) -> void:
	debuter(p)
	agir(p, chemin, action)
	finir(p)
