extends Suite
## Rejoue coup par coup les combats du simulateur Python (outils/simulateur-combat/exporter_parite.py)
## et compare l'état complet après chaque coup, puis les notes de l'IA avant chaque coup.

const FICHIER := "res://tests/donnees/parite.json"
const PORTES: Array[String] = ["maewa", "kaio", "sixtine", "jordan", "tess", "lily", "ezra", "mark"]


func test_meme_reglages_d_ia_que_le_simulateur() -> void:
	var attendu: Dictionary = DonneesCombat.lire_json(FICHIER)["ia"]
	var ia: Dictionary = DonneesCombat.new(PORTES).ia
	for cle: String in ia["poids"]:
		egal(ia["poids"][cle], attendu["poids"].get(cle), "poids " + cle)
	egal(ia["roles"], attendu["roles"], "rôles")


func test_memes_combats_que_le_simulateur() -> void:
	_rejouer(false)


func test_memes_notes_d_ia_que_le_simulateur() -> void:
	_rejouer(true)


func _rejouer(avec_ia: bool) -> void:
	var donnees := DonneesCombat.new(PORTES)
	for combat: Dictionary in DonneesCombat.lire_json(FICHIER)["combats"]:
		var eq_0: Array[String] = []
		var eq_1: Array[String] = []
		eq_0.assign(combat["equipes"][0])
		eq_1.assign(combat["equipes"][1])
		var m := MoteurCombat.new(donnees, combat["format"], eq_0, eq_1)
		for i: int in m.persos.size():
			if m.persos[i].au_banc:
				egal(m.persos[i].pos, _case(combat["depart"][i]), "place au banc")
			else:
				m.poser(m.persos[i], _case(combat["depart"][i]))
		for e: Array in combat["effets"]:
			m.effets[_case(e)] = EffetCombat.new(e[2], int(e[3]), int(e[4]))
		if m.camp_le_plus_rapide() >= 0:
			egal(m.camp_le_plus_rapide(), int(combat["premier"]), "premier camp")
		var ou := ""
		for n: int in combat["etapes"].size():
			var e: Dictionary = combat["etapes"][n]
			ou = "%s %d, étape %d" % [combat["format"], int(combat["graine"]), n]
			if avec_ia and e.has("notes"):
				_comparer_notes(m, donnees, e["notes"], ou)
			_appliquer(m, e)
			if not avec_ia and not _comparer(m, e["etat"], ou):
				break     # la suite du combat serait faussée
		if not m.fini and combat["fini"]:     # battu faute d'entrée libre au début de son tour
			m.finir_renforts(1 - int(combat["gagnant"]))
		if not avec_ia:
			egal(m.fini, combat["fini"], ou + " fini")


func _comparer_notes(m: MoteurCombat, donnees: DonneesCombat, notes: Dictionary, ou: String) -> void:
	var ia := IaCombat.new(donnees)
	ia.bruit = 0.0
	for i: String in notes:
		var plan: IaCombat.Plan = ia.meilleurs_plans(m, m.persos[int(i)], 1)[0]
		verifier(absf(plan.note - float(notes[i])) < 1e-6,
			"%s, %s : note %f au lieu de %f" % [ou, m.persos[int(i)].fiche.id, plan.note, notes[i]])


func _appliquer(m: MoteurCombat, e: Dictionary) -> void:
	if e.has("debut"):
		m.debut_camp(int(e["debut"]))
	elif e.has("entre"):
		m.entrer(m.persos[int(e["entre"])])
	elif e.has("fige"):
		# un seul personnage figé à la fois, comme dans le fichier
		var p := m.persos[int(e["fige"])]
		m.debuter(p)
		p.fige -= 1
		if not m.fini:
			m.finir(p)
	else:
		var p := m.persos[int(e["perso"])]
		var chemin: Array[Vector2i] = []
		for c: Array in e["chemin"]:
			chemin.append(_case(c))
		m.jouer(p, chemin, _action(p, e["action"]))


func _action(p: PersoCombat, a: Dictionary) -> ActionCombat:
	match a["type"]:
		"preparer":
			return ActionCombat.preparer()
		"sortir":
			return ActionCombat.sortir(int(a["cible"]))
		"quitter-posture":
			return ActionCombat.quitter_posture()
		"objet":
			return ActionCombat.utiliser(a["id"], int(a["cible"]))
	var v := p.fiche.variante(a["id"])
	return ActionCombat.attaque(v, _visee(v, a["visee"]))


func _visee(v: VarianteAttaque, brut: Variant) -> Variant:
	if brut == null:
		return null
	if v.genre == "deplacement":
		var chemin: Array[Vector2i] = []
		for c: Array in brut[1]:
			chemin.append(_case(c))
		return [int(brut[0]), chemin]
	if v.elan > 0:
		return [_case(brut[0]), _case(brut[1])]
	if v.forme == "ligne-voisine":
		return [int(brut[0]), int(brut[1]), int(brut[2])]
	if brut is Array:
		return _case(brut)
	return int(brut)


func _case(c: Array) -> Vector2i:
	return Vector2i(int(c[0]), int(c[1]))


func _comparer(m: MoteurCombat, etat: Dictionary, ou: String) -> bool:
	var avant := echecs.size()
	for i: int in m.persos.size():
		var p := m.persos[i]
		var obtenu: Array = [p.pv, p.nrj, p.pos.x, p.pos.y, p.fige, int(p.prepare), int(p.couvre),
			"" if p.posture_prise == null else p.posture_prise.id, int(p.posture != null),
			int(p.vise), p.passif, int(p.forme != null), p.attente_ligne, p.differee_cible, _tries(p.fils)]
		_egal_listes(obtenu, etat["persos"][i], "%s, %s" % [ou, p.fiche.id])
	var murs := []
	for c: Vector2i in m.murs:
		murs.append([c.x, c.y, m.murs[c].pv, m.murs[c].camp, m.murs[c].restant])
	murs.sort()
	_egal_listes(murs, etat["murs"], ou + ", murs")
	var effets := []
	for c: Vector2i in m.effets:
		effets.append([c.x, c.y, m.effets[c].type, m.effets[c].camp, m.effets[c].restant,
			_tries(m.effets[c].retenus)])
	effets.sort()
	_egal_listes(effets, etat["effets"], ou + ", effets")
	_egal_listes(m.objets, etat["objets"], ou + ", objets")
	return echecs.size() == avant


func _tries(indices: Array[int]) -> Array:
	var r := Array(indices, TYPE_NIL, "", null)
	r.sort()
	return r


## Compare en ignorant la différence entier/flottant du JSON.
func _egal_listes(obtenu: Array, attendu: Array, message: String) -> void:
	egal(_normaliser(obtenu), _normaliser(attendu), message)


func _normaliser(x: Variant) -> Variant:
	if x is Array:
		return (x as Array).map(_normaliser)
	return int(x) if x is float else x
