extends "res://tests/parcours.gd"
## Joue le combat fictif 8 contre 8 jusqu'au bout, au clavier simulé, captures à l'appui :
## godot --path jeu res://tests/parcours_8_contre_8.tscn -- <dossier de captures, hors du dépôt>


func _jouer() -> void:
	_limite_secondes = 1500.0
	get_tree().current_scene = null
	get_tree().change_scene_to_file("res://scenes/combat/combat_8_contre_8.tscn")
	await _attendre(0.8)
	var ecran := get_tree().current_scene as EcranCombat
	var m := ecran.combat
	_verifier(m.persos.size() == 16, "16 personnages")
	await _placer_equipe(ecran)
	(ecran.get_node("%Commencer") as Button).pressed.emit()
	while m.debout(1).size() + m.banc(1).filter(
			func(p: PersoCombat) -> bool: return p.pos != EcranCombat.NULLE_PART).size() < 8:
		await _attendre(0.05)
	var places: Dictionary[Vector2i, bool] = {}
	for p: PersoCombat in m.persos:
		places[p.pos] = true
		_verifier(ecran._vues[p.indice]._icone.visible == (p.camp == 1), "%s, camp %d : sprite ou pion" % [p.fiche.nom, p.camp])
	_verifier(places.size() == 16, "une case par personnage")
	_verifier(m.lignes == 3 and m.colonnes == 8, "grille 3 × 8")
	for camp: int in 2:
		_verifier(m.debout(camp).size() == 5 and m.banc(camp).size() == 3, "5 combattants et 3 remplaçants")
	await _capture("equipes_placees")
	var guide := IaCombat.new(m.donnees, 7)
	var coups := 0
	var sorties := 0
	var renforts := 0
	var reflexion := 0
	var attente := Time.get_ticks_msec()
	_touche("accelerer", true)
	while ecran.phase != EcranCombat.Phase.FIN:
		await get_tree().process_frame
		if ecran._reflexion < 0:
			attente = Time.get_ticks_msec()
		reflexion = maxi(reflexion, Time.get_ticks_msec() - attente)
		if ecran.phase == EcranCombat.Phase.RENFORT:
			await _capture("renfort")
			var debout := m.debout(0).size()
			await _appuyer("bas")
			var q := m.au_banc((ecran.get_node("%Grille") as VueGrille).curseur)
			await _appuyer("valider")
			_verifier(q != null and not q.au_banc and m.debout(0).size() <= debout + 1, "renfort choisi au clavier")
			renforts += 1
			continue
		if ecran.phase != EcranCombat.Phase.PERSO and ecran.phase != EcranCombat.Phase.DEPLACEMENT:
			continue
		coups += 1
		if coups % 9 == 1:
			await _capture("tour_%03d" % coups)
		if coups == 2:
			await _amener(ecran, m.debout(1)[0].pos)
			await _capture("ennemi_survole")
			var debut := Time.get_ticks_msec()
			await _appuyer("danger")
			print("zone de danger : %d ms" % (Time.get_ticks_msec() - debut))
			await _capture("danger")
			await _appuyer("danger")
		var plan := guide.choisir_a_jour(m, 0)
		var p := m.persos[plan.perso]
		# le premier remplacement est provoqué, au cas où l'IA n'en ferait pas
		if sorties == 0 and coups > 2:
			for q: PersoCombat in m.a_jouer(0):
				if m.remplacant(q, q.pos) != null and not m.debut_change_le_terrain(q):
					p = q
					plan.perso = q.indice
					plan.chemin.clear()
					plan.action = ActionCombat.sortir(m.remplacant(q, q.pos).indice)
					break
		var sort := plan.action.type == ActionCombat.Type.SORTIR
		await _jouer_un_coup(ecran, plan, coups)
		if sort:
			sorties += 1
			_verifier(p.au_banc and not m.persos[plan.action.cible].au_banc, "remplacement joué")
			if sorties == 1:
				await _attendre(0.6)
				await _capture("apres_remplacement")
	_touche("accelerer", false)
	await _attendre(1.0)
	await _capture("fin")
	print("Combat fini en %d coups du joueur, gagnant : %d, réflexion la plus longue : %d ms" % [
		coups, m.gagnant, reflexion])
	print("%d remplacements et %d renforts choisis par le joueur, banc final : %d contre %d" % [
		sorties, renforts, m.banc(0).size(), m.banc(1).size()])
	print("PARCOURS TERMINE, %d écarts" % _ecarts)
	get_tree().quit(1 if _ecarts > 0 else 0)


## Pose les 8 équipiers depuis une grille vide : 3 au bord, 2 devant, 3 au banc.
func _placer_equipe(ecran: EcranCombat) -> void:
	var m := ecran.combat
	var bouton: Button = ecran.get_node("%Commencer")
	await _capture("placement_vide")
	var cases: Array[Vector2i] = [Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2),
		Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(-1, 2)]
	for i: int in 8:
		_verifier(not bouton.visible, "Commencer attend toute l'équipe")
		await _poser_perso(ecran, i, cases[i])
		if i == 1:
			_verifier(not Vector2i(1, 2) in ecran._cases_de_depart(), "pas plus de 2 devant")
			await _capture("placement_en_cours")
	_verifier(bouton.visible, "équipe placée : Commencer apparaît")
	await _appuyer("gauche")
	_verifier(not bouton.has_focus(), "gauche : de Commencer à la liste")
	for i: int in 4:
		await _appuyer("droite")
	_verifier(bouton.has_focus(), "droite : de la liste à Commencer")
	# un combattant s'échange avec un remplaçant
	await _poser_perso(ecran, 3, Vector2i(-1, 1))
	_verifier(m.occupant(Vector2i(0, 1)) == m.persos[6] and m.persos[3].au_banc, "échange avec le banc")
	await _capture("placement")
