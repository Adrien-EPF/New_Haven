extends Suite
## Règles validées de histoire/systeme-combat/, sur de petites situations lisibles.

const PORTES: Array[String] = ["maewa", "kaio", "sixtine", "jordan", "tess", "lily", "ezra", "mark"]

var donnees := DonneesCombat.new(PORTES)


## Maewa (0), Kaïo (1) contre Sixtine (2), Jordan (3), aux cases données.
func _combat(maewa: Vector2i, kaio: Vector2i, sixtine: Vector2i, jordan: Vector2i) -> MoteurCombat:
	var m := MoteurCombat.new(donnees, "2-contre-2", ["maewa", "kaio"], ["sixtine", "jordan"])
	var cases: Array[Vector2i] = [maewa, kaio, sixtine, jordan]
	for i: int in 4:
		m.poser(m.persos[i], cases[i])
	return m


func _attaquer(m: MoteurCombat, i: int, id: String, visee: Variant = null) -> void:
	var sur_place: Array[Vector2i] = []
	m.jouer(m.persos[i], sur_place, ActionCombat.attaque(m.persos[i].fiche.variante(id), visee))


func test_pv_et_deplacement() -> void:
	var m := _combat(Vector2i(0, 0), Vector2i(0, 1), Vector2i(4, 0), Vector2i(4, 1))
	egal(m.persos[0].pv, 72, "PV de Maewa (30 + 7 × 6)")
	egal(m.persos[1].depl, 5, "déplacement de Kaïo (9 ÷ 2 arrondi au-dessus)")
	egal(m.camp_le_plus_rapide(), 0, "l'équipe la plus rapide commence")


func test_direct_protege_derriere_percant_traverse() -> void:
	var m := _combat(Vector2i(0, 1), Vector2i(0, 0), Vector2i(2, 1), Vector2i(1, 1))
	_attaquer(m, 0, "coup-de-lance", 1)
	egal(m.persos[2].pv, m.persos[2].pvmax, "Sixtine est protégée par Jordan")
	verifier(m.persos[3].pv < m.persos[3].pvmax, "Jordan prend le coup direct")
	_attaquer(m, 0, "decharge", 1)
	verifier(m.persos[2].pv < m.persos[2].pvmax, "la Décharge perçante touche Sixtine")


func test_un_bloc_de_glace_arrete_un_tir_percant() -> void:
	var m := _combat(Vector2i(0, 1), Vector2i(0, 0), Vector2i(2, 1), Vector2i(4, 1))
	_attaquer(m, 3, "mur-de-glace", Vector2i(1, 1))
	_attaquer(m, 0, "decharge", 1)
	egal(m.persos[2].pv, m.persos[2].pvmax, "Sixtine est derrière le bloc")
	verifier(m.murs[Vector2i(1, 1)].pv < 30, "le bloc encaisse")


func test_boule_de_feu_touche_les_allies_et_brule_le_centre() -> void:
	var m := _combat(Vector2i(1, 1), Vector2i(0, 0), Vector2i(3, 1), Vector2i(1, 2))
	_attaquer(m, 2, "boule-de-feu", -1)
	verifier(m.persos[3].pv < m.persos[3].pvmax, "Jordan est dans l'explosion")
	egal(m.effets.keys(), [Vector2i(1, 1)], "seule la case du centre brûle")


func test_brulure_a_l_entree_et_en_fin_de_tour() -> void:
	var m := _combat(Vector2i(0, 1), Vector2i(0, 0), Vector2i(4, 1), Vector2i(4, 2))
	m.effets[Vector2i(1, 1)] = EffetCombat.new("brulure", 1, 2)
	var chemin: Array[Vector2i] = [Vector2i(1, 1)]
	m.jouer(m.persos[0], chemin, ActionCombat.preparer())
	egal(m.persos[0].pv, 72 - 4 - 4, "4 à l'entrée et 4 en fin de tour")


func test_pousse_bloquee_au_bord() -> void:
	var m := _combat(Vector2i(0, 2), Vector2i(3, 0), Vector2i(4, 0), Vector2i(4, 2))
	_attaquer(m, 1, "rastelha", Vector2i(1, 0))
	egal(m.persos[2].pos, Vector2i(4, 0), "Sixtine ne sort pas de la grille")


func test_fige_fait_perdre_un_tour() -> void:
	var m := _combat(Vector2i(3, 1), Vector2i(0, 0), Vector2i(4, 0), Vector2i(4, 1))
	_attaquer(m, 3, "poing-de-glace", Vector2i(-1, 0))
	m.debut_camp(0)
	m.passer_les_figes(0)
	egal(m.a_jouer(0), [m.persos[1]], "Maewa a perdu son tour")
	egal(m.persos[0].fige, 0, "elle rejouera au tour suivant")


func test_parade_chargee_remboursee_si_personne_ne_vise() -> void:
	var m := _combat(Vector2i(0, 1), Vector2i(0, 0), Vector2i(4, 0), Vector2i(4, 1))
	_attaquer(m, 0, "parade-chargee")
	egal(m.persos[0].nrj, 7, "la parade coûte 3")
	m.debuter(m.persos[0])
	egal(m.persos[0].nrj, 10, "remboursée au tour suivant")


func test_couverture() -> void:
	var m := _combat(Vector2i(3, 0), Vector2i(0, 0), Vector2i(4, 0), Vector2i(4, 1))
	_attaquer(m, 3, "couverture")
	_attaquer(m, 0, "coup-de-lance", 1)
	egal(m.persos[2].pv, m.persos[2].pvmax, "Sixtine est couverte")
	verifier(m.persos[3].pv < m.persos[3].pvmax, "Jordan prend le coup")


func test_une_copie_ne_touche_pas_l_original() -> void:
	var m := _combat(Vector2i(3, 1), Vector2i(0, 0), Vector2i(4, 0), Vector2i(4, 1))
	m.murs[Vector2i(2, 2)] = MurCombat.new(Vector2i(2, 2), 30, 1, 2)
	var copie := m.cloner()
	_attaquer(copie, 0, "surcharge", Vector2i(1, 0))
	copie.debut_camp(1)
	egal(m.persos[3].pv, m.persos[3].pvmax, "PV de l'original")
	egal(m.persos[0].nrj, 10, "énergie de l'original")
	egal(m.murs[Vector2i(2, 2)].restant, 2, "mur de l'original")


func test_l_anticipation_rend_un_coup_valable() -> void:
	var m := _combat(Vector2i(1, 1), Vector2i(1, 0), Vector2i(4, 0), Vector2i(3, 1))
	m.debut_camp(1)
	var plan := IaAnticipation.new(donnees).choisir(m, 1)
	verifier(m.chemin_valide(m.persos[plan.perso], plan.chemin), "chemin valable")
	m.jouer(m.persos[plan.perso], plan.chemin, plan.action)
	verifier(m.persos[plan.perso].a_joue, "le coup est joué")


## Deux contre deux au choix, aux cases données.
func _duo(eq_0: Array[String], eq_1: Array[String], cases: Array[Vector2i]) -> MoteurCombat:
	var m := MoteurCombat.new(donnees, "2-contre-2", eq_0, eq_1)
	for i: int in 4:
		m.poser(m.persos[i], cases[i])
	return m


func test_ezra_en_pierre_arrete_un_tir_percant() -> void:
	var m := _duo(["maewa", "kaio"], ["ezra", "sixtine"],
		[Vector2i(0, 1), Vector2i(0, 0), Vector2i(2, 1), Vector2i(3, 1)])
	_attaquer(m, 2, "forme-de-pierre")
	_attaquer(m, 0, "decharge", 1)
	verifier(m.persos[2].pv < m.persos[2].pvmax, "Ezra encaisse")
	egal(m.persos[3].pv, m.persos[3].pvmax, "Sixtine est protégée")
	m.debuter(m.persos[2])
	egal(m.budget(m.persos[2]), 1, "la pierre dure, et limite le déplacement à 1")


func test_ronces_retiennent_un_tour_et_interdisent_la_case() -> void:
	var m := _duo(["tess", "maewa"], ["kaio", "jordan"],
		[Vector2i(0, 1), Vector2i(0, 0), Vector2i(3, 1), Vector2i(4, 2)])
	_attaquer(m, 0, "fleche-de-ronces", Vector2i(3, 1))
	egal(m.atteignables(m.persos[2]).size(), 1, "Kaïo ne peut pas sortir")
	m.jouer(m.persos[2], [], ActionCombat.preparer())
	verifier(m.atteignables(m.persos[2]).size() > 1, "il peut sortir au tour suivant")
	verifier(not m.entrable(Vector2i(3, 1)), "personne ne peut y entrer")


func test_cercle_de_couteaux_tombe_au_tour_suivant_ou_s_annule() -> void:
	for touchee: bool in [false, true]:
		var m := _duo(["lily", "maewa"], ["jordan", "mark"],
			[Vector2i(0, 1), Vector2i(0, 0), Vector2i(3, 1), Vector2i(4, 1)])
		_attaquer(m, 0, "cercle-de-couteaux", 2)
		egal(m.persos[2].pv, m.persos[2].pvmax, "rien tout de suite")
		if touchee:
			_attaquer(m, 3, "tir-de-fusil", -1)
		m.debuter(m.persos[0])
		egal(m.persos[2].pv < m.persos[2].pvmax, not touchee, "annulé seulement si Lily est touchée")


func test_tir_de_couverture() -> void:
	var m := _duo(["mark", "maewa"], ["kaio", "jordan"],
		[Vector2i(0, 1), Vector2i(0, 0), Vector2i(4, 0), Vector2i(4, 2)])
	_attaquer(m, 0, "tir-de-couverture", 1)
	m.jouer(m.persos[2], [Vector2i(4, 1)], ActionCombat.preparer())
	verifier(m.persos[2].pv < m.persos[2].pvmax, "Kaïo est touché en entrant dans la ligne")
	egal(m.persos[0].attente, null, "un seul tir")


func test_fil_eclair_frappe_et_revient() -> void:
	var m := _duo(["lily", "maewa"], ["jordan", "mark"],
		[Vector2i(0, 1), Vector2i(0, 0), Vector2i(3, 1), Vector2i(4, 2)])
	egal(m.visees_fil(m.persos[0], Vector2i(0, 1)), [], "pas de fil au départ")
	_attaquer(m, 0, "fil-de-retour", 1)
	var avant := m.persos[2].pv
	_attaquer(m, 0, "fil-eclair", 2)
	verifier(m.persos[2].pv < avant, "Jordan est frappé")
	egal(m.persos[0].pos, Vector2i(0, 1), "Lily est revenue")


func test_fleche_medicinale_ne_soigne_que_son_camp() -> void:
	var m := _duo(["tess", "maewa"], ["kaio", "jordan"],
		[Vector2i(0, 1), Vector2i(2, 1), Vector2i(4, 0), Vector2i(4, 2)])
	m.persos[1].pv = 50
	_attaquer(m, 0, "fleche-medicinale", Vector2i(2, 1))
	m.jouer(m.persos[1], [], ActionCombat.preparer())
	egal(m.persos[1].pv, 58, "8 PV en fin de tour")


func test_ailes_protectrices_tombent_au_tour_de_mark() -> void:
	var m := _duo(["mark", "maewa"], ["kaio", "jordan"],
		[Vector2i(0, 1), Vector2i(0, 0), Vector2i(4, 0), Vector2i(4, 2)])
	_attaquer(m, 0, "ailes-protectrices", Vector2i(2, 1))
	m.debut_camp(0)
	verifier(m.murs.has(Vector2i(2, 1)), "encore là au début du tour de l'équipe")
	m.debuter(m.persos[0])
	verifier(m.murs.is_empty(), "tombées au tour de Mark")


func test_placement_8_contre_8() -> void:
	var m := MoteurCombat.new(donnees, "8-contre-8", PORTES, PORTES)
	for camp: int in 2:
		var cases := IaCombat.new(donnees, 3).placer(m, camp)
		egal(cases.size(), 5, "5 combattants placés")
		egal(m.banc(camp).size(), 3, "3 remplaçants, un par ligne")
		for i: int in cases:
			verifier(m.entrable(cases[i]), "une case libre chacun")
			m.poser(m.persos[i], cases[i])


func test_placer_et_retirer() -> void:
	var m := MoteurCombat.new(donnees, "8-contre-8", PORTES, PORTES)
	var p := m.persos[0]
	m.placer(p, Vector2i(1, 2))
	egal(m.occupant(Vector2i(1, 2)), p, "posé sur le terrain")
	verifier(not p.au_banc, "il combat")
	m.placer(p, Vector2i(-1, -1))
	egal(m.occupant(Vector2i(1, 2)), null, "retiré, sa case se libère")
	m.placer(m.persos[5], Vector2i(-1, -1))
	m.placer(p, Vector2i(-1, 0))
	egal(m.au_banc(Vector2i(-1, 0)), p, "posé au banc")
	verifier(not p in m.debout(0), "il attend")


func test_remplacement_par_celui_de_sa_ligne() -> void:
	var m := MoteurCombat.new(donnees, "8-contre-8", PORTES, PORTES)
	for camp: int in 2:
		var cases := IaCombat.new(donnees, 3).placer(m, camp)
		for i: int in cases:
			m.poser(m.persos[i], cases[i])
	var p := m.occupant(Vector2i(0, 1))
	var q := m.au_banc(Vector2i(-1, 1))
	egal(m.remplacant(p, Vector2i(1, 1)), null, "il faut être au bord")
	egal(m.remplacant(p, Vector2i(0, 1)), q, "celui qui est face à la ligne")
	m.jouer(p, [], ActionCombat.sortir(q.indice))
	egal(m.occupant(Vector2i(0, 1)), q, "le remplaçant entre par la même case")
	egal(m.au_banc(Vector2i(-1, 1)), p, "l'autre prend sa place au banc")
	verifier(not q in m.a_jouer(0), "il ne joue qu'au tour suivant")
	m.debut_camp(0)
	verifier(q in m.a_jouer(0) and not p in m.a_jouer(0), "puis il joue")


func test_renforts_sous_3_combattants() -> void:
	var m := MoteurCombat.new(donnees, "8-contre-8", PORTES, PORTES)
	for camp: int in 2:
		var cases := IaCombat.new(donnees, 3).placer(m, camp)
		for i: int in cases:
			m.poser(m.persos[i], cases[i])
	var equipe := m.debout(0)
	for i: int in 2:
		m._blesser(equipe[i], 999, "test")
	verifier(not m.doit_renforcer(0), "à 3 combattants, personne n'entre")
	for i: int in [2, 3, 4]:
		m._blesser(equipe[i], 999, "test")
	m._verifier_fin()
	verifier(not m.fini, "tous KO, mais le banc est plein")
	egal(IaCombat.new(donnees).choisir(m, 1).action.type, ActionCombat.Type.PREPARER, "l'IA attend les renforts")
	m.debut_camp(0)
	for n: int in 3:
		verifier(m.doit_renforcer(0), "il en manque encore")
		var q := m.entrants(0)[0]
		var ligne := q.pos.y
		m.entrer(q)
		egal(q.pos, Vector2i(0, ligne), "au bord, face à sa ligne")
		verifier(q in m.a_jouer(0), "il joue dès ce tour")
	verifier(not m.doit_renforcer(0) and m.banc(0).is_empty(), "banc vide")
	for q: PersoCombat in m.debout(0):
		m._blesser(q, 999, "test")
	m._verifier_fin()
	verifier(m.fini and m.gagnant == 1, "banc vide et tous KO : battu")


func test_sens_d_une_action() -> void:
	var m := _combat(Vector2i(2, 1), Vector2i(2, 0), Vector2i(1, 1), Vector2i(4, 1))
	var lance := m.persos[0].fiche.variante("coup-de-lance")
	egal(ActionCombat.attaque(lance, -1).sens(Vector2i(2, 1)), -1, "ligne vers la gauche")
	var poing := m.persos[1].fiche.variante("rastelha")
	egal(ActionCombat.attaque(poing, Vector2i(1, 0)).sens(Vector2i(2, 0)), 1, "case voisine à droite")
	egal(ActionCombat.attaque(poing, Vector2i(0, 1)).sens(Vector2i(2, 0)), 0, "vers le bas : sens inchangé")
	var mur := m.persos[3].fiche.variante("mur-de-glace")
	egal(ActionCombat.attaque(mur, Vector2i(2, 2)).sens(Vector2i(4, 1)), -1, "mur posé à gauche")
	egal(ActionCombat.preparer().sens(Vector2i(2, 1)), 0, "se préparer : sens inchangé")


func test_zone_danger_contient_tout_ce_qui_peut_etre_touche() -> void:
	var ia := IaCombat.new(donnees, 1)
	var m := _combat(Vector2i(1, 1), Vector2i(0, 2), Vector2i(3, 1), Vector2i(4, 2))
	for e: PersoCombat in m.debout(1):
		var zone := ia.zone_danger(m, e)
		for c: Vector2i in m.atteignables(e):
			var essai := m.cloner()
			var q := essai.persos[e.indice]
			essai.poser(q, c)
			for v: VarianteAttaque in q.fiche.variantes:
				if not v.offensive() or v.cout > q.nrj:
					continue
				for visee: Variant in essai.visees_elan(q, c, v) if v.elan > 0 else essai.visees(q, c, v):
					var depart: Vector2i = visee[0] if v.elan > 0 else c
					for x: Array in essai.impacts(q, depart, v, visee[1] if v.elan > 0 else visee):
						verifier(x[0].pos in zone, "%s peut toucher %s hors de sa zone" % [v.id, x[0].pos])
	m.persos[2].fige = 1
	egal(ia.zone_danger(m, m.persos[2]).size(), 0, "un personnage figé ne menace rien")
