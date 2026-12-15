extends Node
## Joue la scène de test dans une vraie fenêtre, avec un clavier simulé (et un peu de souris), et
## prend des captures à regarder. À lancer sans --headless :
## godot --path jeu res://tests/parcours.tscn -- <dossier de captures, hors du dépôt>
## Code de sortie 1 si le parcours se bloque ou constate un écart.

## Au-delà, le parcours est considéré comme bloqué.
var _limite_secondes := 420.0

var _dossier: String
var _numero: int
var _debut: int
var _ecarts: int


func _ready() -> void:
	_dossier = OS.get_cmdline_user_args()[0]
	_debut = Time.get_ticks_msec()
	_jouer.call_deferred()


func _process(_delta: float) -> void:
	if Time.get_ticks_msec() - _debut > _limite_secondes * 1000.0:
		print("BLOQUE : limite de temps atteinte")
		get_tree().quit(1)


func _jouer() -> void:
	# reste en vie pendant les changements de scène
	get_tree().current_scene = null
	get_tree().change_scene_to_file("res://scenes/cour/cour.tscn")
	await _attendre(0.6)
	await _capture("cour")
	await _tenir("haut", 1.15)
	await _capture("cour_pres_des_jumeaux")
	await _appuyer("valider")
	await _attendre(0.3)
	var boite: BoiteDialogue = get_tree().current_scene.get_node("%BoiteDialogue")
	if not boite.visible:
		print("BLOQUE : le dialogue ne s'ouvre pas")
		get_tree().quit(1)
		return
	for i: int in 40:
		var choix := boite.get_node("%Choix")
		if i == 1:
			await _attendre(1.5)
			await _capture("dialogue")
		if choix.get_child_count() > 0:
			await _capture("choix")
		await _appuyer("valider")
		await _attendre(0.12)
		if get_tree().current_scene is EcranCombat:
			break
	while not get_tree().current_scene is EcranCombat:
		await _attendre(0.1)
	await _combattre(get_tree().current_scene as EcranCombat)
	await _attendre(1.2)
	await _capture("retour_cour")
	await _vitrine()
	print("PARCOURS TERMINE, %d écarts" % _ecarts)
	get_tree().quit(1 if _ecarts > 0 else 0)


## Situation montée à la main pour vérifier chaque commande.
func _vitrine() -> void:
	get_tree().change_scene_to_file("res://scenes/combat/combat.tscn")
	await _attendre(0.5)
	var ecran := get_tree().current_scene as EcranCombat
	var m := ecran.combat
	var grille: VueGrille = ecran.get_node("%Grille")
	var maewa := m.persos[0]
	var kaio := m.persos[1]
	var cases: Array[Vector2i] = [Vector2i(2, 1), Vector2i(0, 2), Vector2i(1, 1), Vector2i(4, 2)]
	for p: PersoCombat in m.persos:
		if p.camp == 0:
			m.placer(p, cases[p.indice])
		else:
			ecran._cases_adverses[p.indice] = cases[p.indice]
	m.effets[Vector2i(1, 2)] = EffetCombat.new("brulure", 0, 9)
	m.effets[Vector2i(4, 1)] = EffetCombat.new("gel", 0, 9)
	m.murs[Vector2i(2, 0)] = MurCombat.new(Vector2i(2, 0), 30, 1, 9)
	m.persos[3].posture = m.persos[2].fiche.variante("garde")
	(ecran.get_node("%Commencer") as Button).pressed.emit()
	while ecran.phase != EcranCombat.Phase.PERSO:
		await _attendre(0.05)

	# choix du personnage
	_verifier(grille.curseur == maewa.pos, "le curseur commence sur un personnage à jouer")
	await _appuyer("autre_visee")
	_verifier(grille.curseur == kaio.pos, "Tab passe au personnage suivant")
	await _appuyer("autre_visee")
	await _amener(ecran, m.persos[2].pos)
	_verifier(not grille.zone_danger.is_empty() and not grille.zone_deplacement.is_empty(), "zones de l'ennemi survolé")
	await _capture("vitrine_ennemi_survole")

	# rester sur place, viser derrière soi
	await _amener(ecran, maewa.pos)
	await _appuyer("valider")
	_verifier(ecran.phase == EcranCombat.Phase.DEPLACEMENT, "Entrée choisit le personnage")
	await _capture("vitrine_deplacement")
	await _appuyer("danger")
	_verifier(not grille.zone_danger.is_empty(), "F montre la zone de danger")
	await _capture("vitrine_danger")
	await _appuyer("danger")
	_verifier(grille.zone_danger.is_empty(), "F la masque")
	await _appuyer("valider")
	_verifier(ecran.phase == EcranCombat.Phase.ACTION, "Entrée sur sa case : rester sur place")
	await _capture("vitrine_menu")
	await _appuyer("droite")
	await _appuyer("gauche")
	_verifier(ecran.phase == EcranCombat.Phase.ACTION and grille.curseur == maewa.pos, "les flèches parcourent le menu")
	await _choisir_action(ecran, "Parade")
	_verifier(ecran.phase == EcranCombat.Phase.VISEE and not maewa.a_joue, "choisir Parade ne la confirme pas")
	if ecran.phase != EcranCombat.Phase.VISEE:
		return
	await _appuyer("annuler")
	await _choisir_action(ecran, "Coup de lance")
	_verifier(ecran.phase == EcranCombat.Phase.VISEE and grille.curseur == maewa.pos, "la visée part du personnage")
	_verifier(ecran._visee < 0, "pas d'aperçu hors des cases orange")
	await _appuyer("valider")
	_verifier(ecran.phase == EcranCombat.Phase.VISEE, "Entrée hors de portée ne joue rien")
	await _capture("vitrine_hors_portee")
	await _appuyer("droite")
	_verifier(ecran._vues[0].sens == 1, "Maewa vise à droite")
	await _appuyer("valider")
	_verifier(ecran.phase == EcranCombat.Phase.VISEE, "une attaque dans le vide est refusée")
	await _capture("vitrine_dans_le_vide")
	await _appuyer("gauche")
	await _appuyer("gauche")
	_verifier(ecran._vues[0].sens == -1, "Maewa se retourne dès la visée")
	await _capture("vitrine_derriere_soi")
	await _appuyer("annuler")
	_verifier(ecran.phase == EcranCombat.Phase.ACTION and ecran._vues[0].sens == 1, "Espace : retour au menu, sens rendu")
	await _appuyer("annuler")
	_verifier(ecran.phase == EcranCombat.Phase.DEPLACEMENT, "Espace : retour au déplacement")

	# pause
	await _appuyer("pause")
	_verifier(get_tree().paused, "Échap met en pause")
	await _capture("vitrine_pause")
	for i: int in 3:
		await _appuyer("bas")
	_verifier(get_viewport().gui_get_focus_owner().name == "Reprendre", "les flèches font le tour du menu pause")
	await _appuyer("pause")
	_verifier(not get_tree().paused and ecran.phase == EcranCombat.Phase.DEPLACEMENT, "Échap reprend")

	# attaque derrière soi, jouée pour de bon et accélérée
	await _appuyer("valider")
	await _choisir_action(ecran, "Coup de lance")
	await _appuyer("gauche")
	_touche("accelerer", true)
	await _appuyer("valider")
	await get_tree().process_frame
	_verifier(Engine.time_scale == ecran.acceleration, "E accélère les animations")
	await _capture("vitrine_attaque_derriere")
	await _fin_animation(ecran)
	_touche("accelerer", false)
	await get_tree().process_frame
	await get_tree().process_frame
	_verifier(Engine.time_scale == 1.0, "relâcher E rend la vitesse normale")
	_verifier(ecran._vues[0].sens == -1, "Maewa garde son sens après l'attaque")
	_verifier(m.persos[2].pv < m.persos[2].pvmax, "Sixtine est touchée dans le dos")

	# Kaïo, seul à jouer : traverser le feu reste annulable
	_verifier(ecran._choisi == 1 and ecran.phase == EcranCombat.Phase.DEPLACEMENT, "le dernier est choisi d'office")
	await _amener(ecran, Vector2i(1, 2))
	await _capture("vitrine_avertissement_feu")
	await _appuyer("valider")
	await _attendre(0.3)
	_verifier(kaio.pv == kaio.pvmax and ecran._essai.persos[1].pv == kaio.pvmax - 4, "le feu est annoncé, pas encore pris")
	await _capture("vitrine_feu_annonce")
	await _choisir_action(ecran, "Rafale, visée latérale")
	await _amener(ecran, Vector2i(2, 1))
	await _capture("vitrine_rafale_laterale")
	var visee := ecran._visee
	await _appuyer("autre_visee")
	_verifier(ecran._visee != visee, "Tab change de visée sur la même case")
	await _appuyer("annuler")
	await _choisir_action(ecran, "Vent porteur")
	await _capture("vitrine_vent_porteur")
	await _appuyer("annuler")
	await _appuyer("annuler")
	await _attendre(0.3)
	_verifier(ecran._vues[1].position == grille.point(Vector2i(0, 2)), "le déplacement dans le feu s'annule")

	# la souris marche toujours
	await _cliquer_case(ecran, Vector2i(1, 2))
	_verifier(ecran.phase == EcranCombat.Phase.ACTION, "cliquer une case bleue y déplace")
	await _attendre(0.3)
	await _appuyer("attendre")
	_verifier(kaio.prepare and kaio.a_joue, "R : se prépare et finit le tour")
	_verifier(kaio.pv == kaio.pvmax - 8, "brûlure à l'entrée et en fin de tour")
	await _attendre(0.5)
	await _capture("vitrine_apres_feu")


func _verifier(condition: bool, quoi: String) -> void:
	if condition:
		print("ok      ", quoi)
	else:
		_ecarts += 1
		print("ECART   ", quoi)


func _fin_animation(ecran: EcranCombat) -> void:
	while ecran.phase == EcranCombat.Phase.ANIMATION:
		await _attendre(0.05)


## Amène le curseur sur une case avec les flèches.
func _amener(ecran: EcranCombat, c: Vector2i) -> void:
	var grille: VueGrille = ecran.get_node("%Grille")
	for i: int in 20:
		var d := c - grille.curseur
		if d == Vector2i.ZERO:
			return
		if d.x != 0:
			await _appuyer("droite" if d.x > 0 else "gauche")
		else:
			await _appuyer("bas" if d.y > 0 else "haut")
	_verifier(false, "curseur impossible à amener en %s" % c)


## Parcourt le menu aux flèches jusqu'à l'action voulue, puis Entrée.
func _choisir_action(ecran: EcranCombat, nom: String) -> void:
	var menu: GridContainer = ecran.get_node("%GrilleActions")
	var voulu := -1
	for bouton: Button in menu.get_children():
		if bouton.text.split("  [")[0] == nom:
			voulu = bouton.get_index()
	for i: int in 12:
		var ici := get_viewport().gui_get_focus_owner()
		if ici == null or ici.get_parent() != menu:
			break
		var d := Vector2i(voulu % menu.columns, voulu / menu.columns) \
			- Vector2i(ici.get_index() % menu.columns, ici.get_index() / menu.columns)
		if d == Vector2i.ZERO:
			await _appuyer("valider")
			return
		# les colonnes d'abord, sauf depuis une dernière ligne incomplète
		if d.y < 0 or d.x == 0:
			await _appuyer("bas" if d.y > 0 else "haut")
		else:
			await _appuyer("droite" if d.x > 0 else "gauche")
	_verifier(false, "action introuvable aux flèches : " + nom)


## Choisit un équipier dans la liste aux flèches, puis le pose sur la case.
func _poser_perso(ecran: EcranCombat, i: int, c: Vector2i) -> void:
	var liste: GridContainer = ecran.get_node("%GrillePlacement")
	for essai: int in 12:
		var ici := get_viewport().gui_get_focus_owner()
		if ici == null or ici.get_parent() != liste:
			await _appuyer("gauche")     # depuis Commencer
			continue
		var d := Vector2i(i % liste.columns, i / liste.columns) \
			- Vector2i(ici.get_index() % liste.columns, ici.get_index() / liste.columns)
		if d == Vector2i.ZERO:
			break
		if d.x != 0:
			await _appuyer("droite" if d.x > 0 else "gauche")
		else:
			await _appuyer("bas" if d.y > 0 else "haut")
	await _appuyer("valider")
	_verifier(ecran._choisi == i, "personnage %d choisi dans la liste" % i)
	await _amener(ecran, c)
	await _appuyer("valider")


func _combattre(ecran: EcranCombat) -> void:
	await _attendre(0.5)
	await _capture("placement")
	var bouton: Button = ecran.get_node("%Commencer")
	_verifier(not bouton.visible and ecran.combat.debout(0).is_empty(), "le joueur part d'une grille vide")
	_verifier(not ecran._vues[2].visible, "l'adversaire n'est pas encore placé")
	await _poser_perso(ecran, 1, Vector2i(0, 0))
	await _appuyer("annuler")
	_verifier(ecran.combat.debout(0).is_empty(), "Espace annule le dernier placement")
	await _poser_perso(ecran, 0, Vector2i(0, 0))
	_verifier(not bouton.visible, "Commencer attend toute l'équipe")
	await _poser_perso(ecran, 1, Vector2i(0, 2))
	_verifier(bouton.has_focus(), "équipe placée : Commencer est sélectionné")
	await _capture("equipe_placee")
	await _appuyer("valider")
	_verifier(ecran.phase != EcranCombat.Phase.PLACEMENT, "Entrée lance le combat")
	while ecran.phase == EcranCombat.Phase.ANIMATION:
		await _attendre(0.05)
	for p: PersoCombat in ecran.combat.persos:
		_verifier(p.pos != EcranCombat.NULLE_PART and ecran._vues[p.indice].visible, p.fiche.nom + " est placé")
	ecran._recommencer()
	await _attendre(0.5)
	ecran = get_tree().current_scene as EcranCombat
	_verifier((ecran.get_node("%Proposition") as Control).visible, "recommencer propose la formation précédente")
	await _capture("garder_formation")
	await _appuyer("valider")
	_verifier(ecran.combat.persos[0].pos == Vector2i(0, 0) and ecran.combat.persos[1].pos == Vector2i(0, 2),
		"formation gardée")
	await _appuyer("valider")
	_verifier(ecran.phase != EcranCombat.Phase.PLACEMENT, "le combat repart")
	var guide := IaCombat.new(ecran.combat.donnees, 7)
	var coups := 0
	while ecran.phase != EcranCombat.Phase.FIN:
		await _attendre(0.05)
		if ecran.phase == EcranCombat.Phase.PERSO or ecran.phase == EcranCombat.Phase.DEPLACEMENT:
			coups += 1
			await _jouer_un_coup(ecran, guide.choisir(ecran.combat, 0), coups)
	await _attendre(0.8)
	await _capture("fin")
	print("Combat fini en %d coups du joueur, gagnant : %d" % [coups, ecran.combat.gagnant])
	await _appuyer("valider")


## Joue le plan au clavier, et vérifie que l'aperçu annonçait le bon résultat.
func _jouer_un_coup(ecran: EcranCombat, plan: IaCombat.Plan, n: int) -> void:
	var p := ecran.combat.persos[plan.perso]
	if ecran.phase == EcranCombat.Phase.PERSO:
		await _amener(ecran, p.pos)
		await _appuyer("valider")
	await _amener(ecran, p.pos if plan.chemin.is_empty() else plan.chemin[-1])
	await _appuyer("valider")
	await _attendre(0.25)
	if ecran.phase != EcranCombat.Phase.ACTION:
		_verifier(false, "case refusée : %s" % [plan.chemin])
		await _appuyer("attendre")
		return
	if n == 1:
		await _capture("menu")
	if plan.action.type == ActionCombat.Type.PREPARER:
		await _appuyer("attendre")
		return
	if plan.action.type == ActionCombat.Type.QUITTER:
		await _choisir_action(ecran, "Quitter la posture")
		return
	await _choisir_action(ecran, _nom(ecran, plan.action))
	if ecran.phase != EcranCombat.Phase.VISEE:
		print("BLOQUE : pas de visée pour ", _nom(ecran, plan.action))
		get_tree().quit(1)
		return
	var visees := ecran._visees
	for i: int in visees.size():
		var a := visees[i].action
		if a.visee == plan.action.visee and a.cible == plan.action.cible:
			await _amener(ecran, visees[i].clic[-1])
			for essai: int in visees.size():
				if ecran._visee != i:
					await _appuyer("autre_visee")
			_verifier(ecran._visee == i, "coup %d : visée atteinte au clavier" % n)
			await _attendre(0.1)
			if n <= 14:
				await _capture("visee_%02d" % n)
			var prevu := visees[i].apres.persos.map(func(q: PersoCombat) -> Array: return [q.pv, q.nrj, q.pos])
			await _appuyer("valider")
			if ecran.phase == EcranCombat.Phase.VISEE:
				print("coup %d : attaque dans le vide refusée, attente à la place" % n)
				await _appuyer("attendre")
				return
			var obtenu := ecran.combat.persos.map(func(q: PersoCombat) -> Array: return [q.pv, q.nrj, q.pos])
			_verifier(prevu == obtenu, "coup %d : l'aperçu annonçait le résultat" % n)
			if n <= 8:
				await _attendre(0.45)
				await _capture("coup_%02d" % n)
			return
	print("BLOQUE : visée introuvable")
	get_tree().quit(1)


func _nom(ecran: EcranCombat, a: ActionCombat) -> String:
	match a.type:
		ActionCombat.Type.PREPARER:
			return "Se préparer"
		ActionCombat.Type.OBJET:
			return ecran.combat.donnees.objets[a.objet]["nom"]
		ActionCombat.Type.SORTIR:
			return "Remplacer : " + ecran.combat.persos[a.cible].fiche.nom
	return a.variante.nom


func _attendre(duree: float) -> void:
	await get_tree().create_timer(duree).timeout


func _capture(nom: String) -> void:
	await RenderingServer.frame_post_draw
	_numero += 1
	get_tree().root.get_texture().get_image().save_png("%s/%02d_%s.png" % [_dossier, _numero, nom])


func _tenir(action: String, duree: float) -> void:
	_touche(action, true)
	await _attendre(duree)
	_touche(action, false)
	await _attendre(0.1)


func _appuyer(action: String) -> void:
	_touche(action, true)
	await get_tree().process_frame
	_touche(action, false)
	await get_tree().process_frame


func _touche(action: String, enfoncee: bool) -> void:
	var e: InputEventKey = InputMap.action_get_events(action)[0].duplicate()
	e.device = 0
	e.pressed = enfoncee
	Input.parse_input_event(e)


func _ecran_de(ecran: EcranCombat, c: Vector2i) -> Vector2:
	var grille: VueGrille = ecran.get_node("%Grille")
	var point := grille.to_global(grille._centre(c))
	return get_tree().root.get_final_transform() * point


func _survoler_case(ecran: EcranCombat, c: Vector2i) -> void:
	var e := InputEventMouseMotion.new()
	e.position = _ecran_de(ecran, c)
	e.global_position = e.position
	Input.parse_input_event(e)
	await get_tree().process_frame
	await get_tree().process_frame


func _cliquer_case(ecran: EcranCombat, c: Vector2i) -> void:
	await _survoler_case(ecran, c)
	for enfonce: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = _ecran_de(ecran, c)
		e.global_position = e.position
		e.pressed = enfonce
		Input.parse_input_event(e)
		await get_tree().process_frame
	await get_tree().process_frame
