class_name MoteurCombat
extends RefCounted
## Règles du combat, sans aucun affichage. Portage de outils/simulateur-combat/simulateur/moteur.py,
## sauf le banc libre du 4 contre 4 : ici, chaque remplaçant est face à une ligne.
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
## En dessous, un remplaçant entre au début du tour de son camp ; 0 : jamais.
var combattants_minimum: int
## Groupes de départ : {colonne comptée depuis le bord, nombre}.
var formation: Array = []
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
	if f["banc"] and not f.get("banc_par_ligne", false):
		push_error("Le banc libre n'est pas encore porté dans le jeu")
	lignes = int(f["lignes"])
	colonnes = int(f["colonnes"])
	formation = f["formation"]
	combattants_minimum = int(f.get("combattants_minimum", 0))
	objets = [int(f["objets"]), int(f["objets"])]
	var equipes: Array[Array] = [equipe_0, equipe_1]
	for camp: int in 2:
		for i: int in equipes[camp].size():
			var p := PersoCombat.new(donnees.fiches[equipes[camp][i]], persos.size(), camp, regles)
			persos.append(p)
			if f["banc"] and i >= int(f["combattants"]):     # les derniers de la liste sont remplaçants
				p.au_banc = true
				p.pos = Vector2i(colonne_banc(camp), i - int(f["combattants"]))


func cloner() -> MoteurCombat:
	var m := MoteurCombat.new()
	m.donnees = donnees
	m.regles = regles
	m.lignes = lignes
	m.colonnes = colonnes
	m.formation = formation
	m.combattants_minimum = combattants_minimum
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
		if not p.au_banc:
			v[p.camp] += p.fiche.vitesse
	if v[0] == v[1]:
		return -1
	return 1 if v[1] > v[0] else 0


func poser(p: PersoCombat, pos: Vector2i) -> void:
	if occupants.get(p.pos, -1) == p.indice:
		occupants.erase(p.pos)
	p.pos = pos
	occupants[pos] = p.indice


## Colonne hors de la grille où attendent les remplaçants.
func colonne_banc(camp: int) -> int:
	return -1 if camp == 0 else colonnes


## Remplaçant qui attend sur cette case hors de la grille, ou null.
func au_banc(c: Vector2i) -> PersoCombat:
	for p: PersoCombat in persos:
		if p.au_banc and p.pos == c:
			return p
	return null


func banc(camp: int) -> Array[PersoCombat]:
	var r: Array[PersoCombat] = []
	for p: PersoCombat in persos:
		if p.au_banc and p.camp == camp:
			r.append(p)
	return r


## Celui qui remplacerait p s'il sortait depuis `pos`, ou null si la sortie est impossible.
func remplacant(p: PersoCombat, pos: Vector2i) -> PersoCombat:
	if pos.x != colonne_bord(p.camp) or regle_effet(pos, "interdit_entree") > 0:
		return null
	return au_banc(Vector2i(colonne_banc(p.camp), pos.y))


## Placement de départ : pose un personnage sur une case ou au banc, ou le retire (case hors de la grille).
func placer(p: PersoCombat, pos: Vector2i) -> void:
	if occupants.get(p.pos, -1) == p.indice:
		occupants.erase(p.pos)
	p.pos = pos
	p.au_banc = not dans(pos)
	if not p.au_banc:
		occupants[pos] = p.indice


func colonne_bord(camp: int) -> int:
	return colonne_depart(camp, 0)


## Colonne d'un groupe de la formation, comptée depuis le bord de l'équipe.
func colonne_depart(camp: int, profondeur: int) -> int:
	return profondeur if camp == 0 else colonnes - 1 - profondeur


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


## Case sans personnage (sauf `sauf`) ni mur.
func libre(c: Vector2i, sauf: int = -1) -> bool:
	return dans(c) and not murs.has(c) and occupants.get(c, sauf) == sauf


## Case où l'on peut s'arrêter : libre et sans ronces.
func entrable(c: Vector2i, sauf: int = -1) -> bool:
	return libre(c, sauf) and regle_effet(c, "interdit_entree") == 0


## Pris dans des ronces : il ne peut pas en sortir pendant ce tour.
func retenu(p: PersoCombat) -> bool:
	var e: EffetCombat = effets.get(p.pos)
	return e != null and p.indice in e.retenus


func _liberer(p: PersoCombat) -> void:
	var e: EffetCombat = effets.get(p.pos)
	if e != null:
		e.retenus.erase(p.indice)


func debout(camp: int) -> Array[PersoCombat]:
	var r: Array[PersoCombat] = []
	for p: PersoCombat in persos:
		if p.camp == camp and p.pv > 0 and not p.au_banc:
			r.append(p)
	return r


func a_jouer(camp: int) -> Array[PersoCombat]:
	var r: Array[PersoCombat] = []
	for p: PersoCombat in persos:
		if p.camp == camp and p.pv > 0 and not p.a_joue and not p.au_banc:
			r.append(p)
	return r


func _noter(type: String, details: Dictionary) -> void:
	if enregistrer:
		details["type"] = type
		evenements.append(details)


# --------------------------------------------------------------- déplacement

func budget(p: PersoCombat) -> int:
	if p.fige > 0 or retenu(p):
		return 0
	if p.forme != null and p.forme.deplacement_max >= 0:
		return mini(p.depl, p.forme.deplacement_max)
	return p.depl


## 1 tout droit, 2 en diagonale ; une case gelée coûte 1 de plus.
func cout_pas(de: Vector2i, vers: Vector2i) -> int:
	var cout: int = 1 if de.x == vers.x or de.y == vers.y else int(regles["cout_diagonale"])
	var entree := regle_effet(vers, "cout_entree")
	return cout + (entree - 1 if entree > 0 else 0)


## {case: [risque, chemin]}. Avec `prudent`, préfère le chemin qui évite les dégâts d'entrée
## et les lignes surveillées par un tir de couverture (compté à chaque case, donc surestimé).
func atteignables(p: PersoCombat, prudent: bool = false) -> Dictionary[Vector2i, Array]:
	var maximum := budget(p)
	var tirs: Dictionary[int, int] = {}     # ligne surveillée -> dégâts
	if prudent:
		for e: PersoCombat in debout(1 - p.camp):
			if e.attente != null:
				tirs[e.attente_ligne] = degats(e, p, e.attente)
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
				var r: int = etat[0] + (regle_effet(n, "degats_entree") + tirs.get(n.y, 0) if prudent else 0)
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


## On traverse ses alliés, jamais un ennemi, un mur ou des ronces.
func _traversable(p: PersoCombat, c: Vector2i) -> bool:
	if not dans(c) or murs.has(c) or regle_effet(c, "interdit_entree") > 0:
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
		_liberer(p)
		occupants.erase(p.pos)
	var depart := p.pos
	p.pos = c
	if not occupants.has(c):     # sinon : simple passage sur un allié
		occupants[c] = p.indice
	_noter("pousse" if force else "pas", {"perso": p.indice, "de": depart, "vers": c})
	var degats_case := regle_effet(c, "degats_entree")
	if degats_case > 0:
		_blesser(p, degats_case, effets[c].type)
	if p.vivant():
		_tirs_en_attente(p)
	return p.vivant()


## Tirs de couverture déclenchés par l'entrée de p sur sa case. Le tir part de la colonne du tireur,
## dans la ligne surveillée : un mur l'arrête, un ennemi sur le trajet le prend.
func _tirs_en_attente(p: PersoCombat) -> void:
	for tireur: PersoCombat in debout(1 - p.camp):
		if not p.vivant() or tireur.attente == null or tireur.attente_ligne != p.pos.y:
			continue
		var v := tireur.attente
		tireur.attente = null
		tireur.attente_ligne = -1
		_noter("declenche", {"perso": tireur.indice, "nom": v.nom, "case": p.pos})
		var sens := 1 if p.pos.x >= tireur.pos.x else -1
		var cible := p
		var x := tireur.pos.x
		while x != p.pos.x + sens:
			var c := Vector2i(x, p.pos.y)
			x += sens
			if murs.has(c):
				cible = null
				_toucher_mur(tireur, murs[c], v)
				break
			var o := p if c == p.pos else occupant(c)
			if o == null or o == tireur:
				continue
			if o.camp != tireur.camp:
				cible = o
				break
			if o.est_mur():
				cible = null
				break
		if cible != null:
			_toucher(tireur, cible, v)


# --------------------------------------------------------------- zones d'attaque

## Toutes les visées possibles de p depuis `pos`, hors élan.
func visees(p: PersoCombat, pos: Vector2i, v: VarianteAttaque) -> Array:
	match v.forme:
		"ligne", "colonne", "avant-cotes", "charge":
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
		"cloche":
			var r := []
			for q: PersoCombat in cibles_a_portee(p, pos, v):
				r.append(q.pos)
			return r
	return [null]


## Ennemis entre la portée minimale et la portée maximale, obstacles ignorés.
func cibles_a_portee(p: PersoCombat, pos: Vector2i, v: VarianteAttaque) -> Array[PersoCombat]:
	var r: Array[PersoCombat] = []
	for q: PersoCombat in debout(1 - p.camp):
		if a_portee(pos, q.pos, v):
			r.append(q)
	return r


static func a_portee(de: Vector2i, vers: Vector2i, v: VarianteAttaque) -> bool:
	var d := distance(de, vers)
	return v.portee_min <= d and d <= v.portee


## Cases visables par une attaque en cloche qui pose un effet (Flèche médicinale).
func visees_case(pos: Vector2i, v: VarianteAttaque) -> Array:
	var r := []
	for l: int in lignes:
		for x: int in colonnes:
			var c := Vector2i(x, l)
			if a_portee(pos, c, v) and not murs.has(c):
				r.append(c)
	return r


## Ennemis liés par un fil que p peut rejoindre depuis `pos`.
func visees_fil(p: PersoCombat, pos: Vector2i) -> Array:
	var r := []
	for i: int in p.fils:
		var q := persos[i]
		if not q.vivant() or q.au_banc:
			continue
		for d: Vector2i in ORTHO:
			if q.pos + d == pos or entrable(q.pos + d, p.indice):
				r.append(i)
				break
	return r


## Case voisine de la cible où Fil-éclair amène p, de préférence sans feu ; (-1, -1) si aucune.
func case_fil(p: PersoCombat, cible: PersoCombat) -> Vector2i:
	var mieux := Vector2i(-1, -1)
	var minimum := Vector3i.ZERO
	for d: Vector2i in ORTHO:
		var c := cible.pos + d
		if c == p.pos:
			return c
		if entrable(c):
			var rang := Vector3i(regle_effet(c, "degats_entree"), c.y, c.x)
			if mieux.x < 0 or rang < minimum:
				mieux = c
				minimum = rang
	return mieux


## Visées d'une attaque avec élan : [case d'arrivée, direction] vers chaque ennemi ou mur adverse.
func visees_elan(p: PersoCombat, pos: Vector2i, v: VarianteAttaque) -> Array:
	var departs: Array[Vector2i] = [pos]
	if not retenu(p):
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
		"ligne", "ligne-voisine", "charge":
			_tirer(sortie, p, pos, v, visee)
		"cloche":
			var x := _lire(p, pos, visee) as PersoCombat
			if x != null and x.camp != p.camp:
				sortie.append([x, Vector2i(1 if visee.x > pos.x else -1, 0)])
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
	var charge := v.forme == "charge"
	for i: int in range(1, (v.portee if v.portee > 0 else colonnes) + 1):
		var c := Vector2i(pos.x + sens * i, ligne)
		if not dans(c):
			break
		var x := _lire(p, pos, c)
		if x == null:
			if charge and c != p.pos and not entrable(c):
				break     # des ronces arrêtent la charge
			continue
		if x is MurCombat:
			sortie.append([x, d])
			break
		var q: PersoCombat = x
		if q.camp != p.camp or v.touche_allies:
			sortie.append([q, d])
			if q.est_mur() or v.direct or charge:
				break
		elif q.est_mur() or charge or (v.direct and regles["allies_bloquent_tirs_directs"]):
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
		"cloche":
			r.append(visee)
			if v.effets.any(func(e: Dictionary) -> bool: return e["ou"] == "croix"):
				for d: Vector2i in ORTHO:
					r.append(visee + d)
		"ligne", "ligne-voisine", "charge":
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
				var q := x as PersoCombat
				if q != null and (q.est_mur() or v.forme == "charge"):
					break
				if q == null and v.forme == "charge" and c != p.pos and not entrable(c):
					break
				if q != null and v.direct and (q.camp != p.camp or v.touche_allies):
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
	if action.type in [ActionCombat.Type.OBJET, ActionCombat.Type.SORTIR]:
		r.append(persos[action.cible].pos)
	elif action.type in [ActionCombat.Type.PREPARER, ActionCombat.Type.QUITTER] \
			or v.genre in ["posture", "couverture"]:
		r.append(p.pos)
	elif v.genre == "murs":
		r = cases_murs(v, action.visee)
	elif v.genre == "deplacement":
		r.assign(action.visee[1])
	elif v.genre == "case":
		r.append(action.visee)
	elif v.genre in ["differee", "fil"]:
		r.append(persos[action.visee].pos)
	elif v.genre == "attente":
		for x: int in colonnes:
			r.append(Vector2i(x, action.visee))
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
	if cible.forme != null:
		x *= 1.0 - cible.forme.reduction
		if cible.est_mur() and v.brise_mur:
			x *= float(regles["mur_brise_multiplicateur"])
	if cible.posture != null:
		x *= 1.0 - cible.posture.reduction
	if cible.prepare:
		x *= 1.0 - float(regles["preparer_reduction"])
	return maxi(int(regles["degats_minimum"]), arrondi(x))


func degats_mur(p: PersoCombat, v: VarianteAttaque) -> int:
	var solidite: float = float(regles["mur_defense"]) / float(regles["degats_reference"])
	var x := v.degats * p.puissance / solidite
	if v.brise_mur:
		x *= float(regles["mur_brise_multiplicateur"])
	return maxi(int(regles["degats_minimum"]), arrondi(x))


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
	if cible.camp != p.camp:
		if cible.differee != null:
			_noter("annule", {"perso": cible.indice, "nom": cible.differee.nom})
			cible.differee = null
			cible.differee_cible = -1
		if p.fiche.laisse_un_fil and not cible.indice in p.fils:
			p.fils.append(cible.indice)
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
	_liberer(p)
	p.forme = null
	p.attente = null
	p.attente_ligne = -1
	p.differee = null
	p.differee_cible = -1
	p.posture = null
	p.posture_prise = null
	p.fige = 0
	p.couvre = false
	p.prepare = false
	_noter("ko", {"perso": p.indice})


# --------------------------------------------------------------- effets, poussées

func _poser_effet(c: Vector2i, effet: Dictionary, camp: int) -> void:
	if dans(c):
		var e := EffetCombat.new(effet["type"], camp, int(effet["duree"]))
		if donnees.effets[e.type].get("retient", false) and occupants.has(c):
			e.retenus.append(occupants[c])
		effets[c] = e
		_noter("effet_pose", {"case": c, "effet": effet["type"]})


## Pousse p de n cases ; une case gelée traversée le fait glisser plus loin.
func _pousser(p: PersoCombat, d: Vector2i, n: int, glisse: bool = true) -> void:
	var reste := n
	while reste > 0 and p.vivant():
		var c := p.pos + d
		if not entrable(c):
			break
		reste -= 1
		_arriver(p, c, true)
		if glisse:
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
			if v.durable:
				p.forme = v
			else:
				p.posture = v
				p.posture_prise = v
				p.vise = false
			_noter("posture", {"perso": p.indice, "nom": v.nom})
		"couverture":
			p.couvre = true
			_noter("posture", {"perso": p.indice, "nom": v.nom})
		"murs":
			for c: Vector2i in cases_murs(v, visee):
				murs[c] = MurCombat.new(c, v.mur_pv, p.camp, v.mur_duree, p.indice)
				_noter("mur_pose", {"case": c})
		"deplacement":
			var allie := persos[visee[0]]
			for c: Vector2i in visee[1]:
				if not _arriver(allie, c, true):
					break
		"case":
			for e: Dictionary in v.effets:
				_poser_effet(visee, e, p.camp)
		"attente":
			p.attente = v
			p.attente_ligne = visee
			_noter("posture", {"perso": p.indice, "nom": v.nom})
		"differee":
			p.differee = v
			p.differee_cible = visee
			_noter("posture", {"perso": p.indice, "nom": v.nom})
		"fil":
			_suivre_le_fil(p, v, persos[visee])


## Fil-éclair : rejoint un ennemi lié, le frappe, puis revient.
func _suivre_le_fil(p: PersoCombat, v: VarianteAttaque, cible: PersoCombat) -> void:
	var depart := p.pos
	var arrivee := case_fil(p, cible)
	assert(cible.indice in p.fils and arrivee.x >= 0, "fil impossible")
	if arrivee == depart:
		_toucher(p, cible, v)
	elif _arriver(p, arrivee):
		_toucher(p, cible, v)
		if p.vivant() and not occupants.has(depart):
			_arriver(p, depart)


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
	if v.forme == "charge" and not liste.is_empty():
		var d: Vector2i = liste[0][1]
		while p.pos + d != liste[0][0].pos:
			if not _arriver(p, p.pos + d):
				return
	for i: int in liste.size():
		if liste[i][0] is MurCombat:
			_toucher_mur(p, liste[i][0], v)
			continue
		var reel := _toucher(p, liste[i][0], v)
		if reel != null:
			zones.append([i, reel.pos])
			_inserer_par_avancee(touches, reel, -liste[i][1] if v.poussee_sens == "attire" else liste[i][1])
	for e: Dictionary in v.effets:
		for z: Array in zones:
			if e["ou"] != "centre" or z[0] == 0:
				_poser_effet(z[1], e, p.camp)
				if e["ou"] == "croix":
					for o: Vector2i in ORTHO:
						_poser_effet(z[1] + o, e, p.camp)
	if v.poussee_cases > 0:
		var vus: Array[int] = []
		for t: Array in touches:
			var q: PersoCombat = t[0]
			if q.vivant() and not vus.has(q.indice):
				vus.append(q.indice)
				_pousser(q, t[1], v.poussee_cases)
	if v.repli > 0 and p.vivant() and not retenu(p):
		_pousser(p, -visee, v.repli, false)     # recul volontaire : pas de glissade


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
		if libre(c):
			r.append(c)
	return r


## Visées possibles d'une pose de mur, p se tenant en `pos`.
func visees_murs(p: PersoCombat, pos: Vector2i, v: VarianteAttaque) -> Array:
	var r := []
	if v.forme == "case":
		for l: int in lignes:
			for c: int in colonnes:
				var x := Vector2i(c, l)
				if x != pos and distance(pos, x) <= v.portee and libre(x, p.indice):
					r.append(x)
	else:
		for c: int in colonnes:
			if c != pos.x and absi(c - pos.x) <= v.portee and not cases_murs(v, c).is_empty():
				r.append(c)
	return r


## {case d'arrivée: chemin} pour Vent porteur (en ligne) et Envol (vol), l'allié partant de `depuis`.
func destinations(v: VarianteAttaque, depuis: Vector2i) -> Dictionary[Vector2i, Array]:
	var r: Dictionary[Vector2i, Array] = {}
	if v.vol:
		for l: int in lignes:
			for x: int in colonnes:
				var c := Vector2i(x, l)
				if distance(depuis, c) <= v.deplacement_cases and entrable(c):
					var droit: Array[Vector2i] = [c]
					r[c] = droit
		return r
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
		if murs[c].camp != camp:
			continue
		if murs[c].restant == MurCombat.JUSQU_AU_TOUR:
			var i := murs[c].proprio
			if i < 0 or not persos[i].vivant() or persos[i].au_banc:
				_retirer_mur(c)
		else:
			murs[c].restant -= 1
			if murs[c].restant <= 0:
				_retirer_mur(c)
	for p: PersoCombat in persos:
		if p.camp == camp:
			p.a_joue = false


func _retirer_mur(c: Vector2i) -> void:
	murs.erase(c)
	_noter("mur_fin", {"case": c})


## Vrai si commencer son tour change la situation des autres : attaque différée, mur qui tombe.
func debut_change_le_terrain(p: PersoCombat) -> bool:
	if p.differee != null:
		return true
	for m: MurCombat in murs.values():
		if m.proprio == p.indice and m.restant == MurCombat.JUSQU_AU_TOUR:
			return true
	return false


## Début du tour d'un personnage : ses défenses tombent, remboursées si personne ne l'a visé, et son
## attaque différée part. Peut finir le combat.
func debuter(p: PersoCombat) -> void:
	if p.posture_prise != null and p.posture_prise.rembourse_si_non_cible and not p.vise:
		p.nrj = mini(p.nrjmax, p.nrj + p.posture_prise.cout)
		_noter("energie", {"perso": p.indice, "nrj": p.nrj})
	p.posture = null
	p.posture_prise = null
	p.couvre = false
	p.prepare = false
	p.vise = false
	p.attente = null
	p.attente_ligne = -1
	_noter("posture_fin", {"perso": p.indice})
	for c: Vector2i in murs.keys():
		if murs[c].proprio == p.indice and murs[c].restant == MurCombat.JUSQU_AU_TOUR:
			_retirer_mur(c)
	if p.differee != null:
		var v := p.differee
		var cible := persos[p.differee_cible]
		p.differee = null
		p.differee_cible = -1
		if cible.vivant() and not cible.au_banc:
			_noter("declenche", {"perso": p.indice, "nom": v.nom, "case": cible.pos})
			_toucher(p, cible, v)
	_verifier_fin()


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
		ActionCombat.Type.QUITTER:
			p.forme = null
			_noter("posture", {"perso": p.indice, "nom": "Posture quittée"})
		ActionCombat.Type.SORTIR:
			_sortir(p, persos[action.cible])
		ActionCombat.Type.OBJET:
			var cible := persos[action.cible]
			assert(objets[p.camp] > 0 and distance(p.pos, cible.pos) <= 1, "objet impossible")
			var o: Dictionary = donnees.objets[action.objet]
			objets[p.camp] -= 1
			cible.pv = mini(cible.pvmax, cible.pv + int(o.get("pv", 0)))
			cible.nrj = mini(cible.nrjmax, cible.nrj + int(o.get("energie", 0)))
			_noter("soin", {"perso": cible.indice, "pv": cible.pv, "nrj": cible.nrj, "objet": action.objet})


## p prend la place de son remplaçant au banc, qui entre sur sa case et jouera au tour suivant.
func _sortir(p: PersoCombat, q: PersoCombat) -> void:
	assert(remplacant(p, p.pos) == q, "sortie impossible")
	var c := p.pos
	occupants.erase(c)
	p.pos = q.pos
	p.au_banc = true
	p.posture = null
	p.posture_prise = null
	p.forme = null
	p.attente = null
	p.attente_ligne = -1
	p.couvre = false
	p.prepare = false
	q.au_banc = false
	q.a_joue = true
	_noter("sort", {"perso": p.indice, "vers": p.pos})
	_arriver(q, c)


func finir(p: PersoCombat) -> void:
	p.a_joue = true
	if p.vivant() and not p.au_banc:
		var degats_case := regle_effet(p.pos, "degats_fin_tour")
		if degats_case > 0:
			_blesser(p, degats_case, effets[p.pos].type)
	if p.vivant() and not p.au_banc and effets.has(p.pos):
		_liberer(p)     # les ronces ne retiennent qu'un tour
		var soin := regle_effet(p.pos, "soin_fin_tour") if effets[p.pos].camp == p.camp else 0
		soin = mini(soin, p.pvmax - p.pv)
		if soin > 0:
			p.pv += soin
			_noter("soigne", {"perso": p.indice, "n": soin, "pv": p.pv})
	_verifier_fin()


## Trop peu de combattants debout, et encore quelqu'un au banc.
func doit_renforcer(camp: int) -> bool:
	return not fini and debout(camp).size() < combattants_minimum and not banc(camp).is_empty()


## Case du bord par laquelle ce remplaçant entre.
func case_entree(q: PersoCombat) -> Vector2i:
	return Vector2i(colonne_bord(q.camp), q.pos.y)


## Remplaçants dont la case d'entrée est libre.
func entrants(camp: int) -> Array[PersoCombat]:
	return banc(camp).filter(func(q: PersoCombat) -> bool: return entrable(case_entree(q)))


## Renfort au début du tour de son camp : il peut jouer tout de suite.
func entrer(q: PersoCombat) -> void:
	assert(q.au_banc and entrable(case_entree(q)), "entrée impossible")
	q.au_banc = false
	q.a_joue = false
	_arriver(q, case_entree(q))


## Personne debout et aucune entrée libre : le camp est battu.
func finir_renforts(camp: int) -> void:
	_verifier_fin()
	if not fini and debout(camp).is_empty():
		fini = true
		gagnant = 1 - camp


func _verifier_fin() -> void:
	var renforts := combattants_minimum > 0
	var reste_0 := not debout(0).is_empty() or (renforts and not banc(0).is_empty())
	var reste_1 := not debout(1).is_empty() or (renforts and not banc(1).is_empty())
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
		if fini:
			return
		_noter("tour_perdu", {"perso": fige.indice, "reste": fige.fige})
		finir(fige)


## Tour complet d'un personnage.
func jouer(p: PersoCombat, chemin: Array[Vector2i], action: ActionCombat) -> void:
	debuter(p)
	if fini:
		return
	agir(p, chemin, action)
	finir(p)
