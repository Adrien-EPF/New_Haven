extends Node
## Joue la scène de test dans une vraie fenêtre, avec un clavier et une souris simulés, et prend des
## captures à regarder. À lancer sans --headless :
## godot --path jeu res://tests/parcours.tscn -- <dossier de captures, hors du dépôt>
## Code de sortie 1 si le parcours se bloque.

const LIMITE_SECONDES := 420.0

var _dossier: String
var _numero: int
var _debut: int


func _ready() -> void:
	_dossier = OS.get_cmdline_user_args()[0]
	_debut = Time.get_ticks_msec()
	_jouer.call_deferred()


func _process(_delta: float) -> void:
	if Time.get_ticks_msec() - _debut > LIMITE_SECONDES * 1000.0:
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
	print("PARCOURS TERMINE")
	get_tree().quit()


## Situation montée à la main pour voir ce qu'un combat ne montre pas toujours.
func _vitrine() -> void:
	get_tree().change_scene_to_file("res://scenes/combat/combat.tscn")
	await _attendre(0.5)
	var ecran := get_tree().current_scene as EcranCombat
	var m := ecran.combat
	var cases: Array[Vector2i] = [Vector2i(1, 1), Vector2i(0, 2), Vector2i(3, 1), Vector2i(4, 2)]
	for p: PersoCombat in m.persos:
		m.occupants.erase(p.pos)
	for p: PersoCombat in m.persos:
		m.poser(p, cases[p.indice])
	m.effets[Vector2i(2, 1)] = EffetCombat.new("brulure", 0, 9)
	m.effets[Vector2i(4, 1)] = EffetCombat.new("gel", 0, 9)
	m.murs[Vector2i(2, 0)] = MurCombat.new(Vector2i(2, 0), 30, 1, 9)
	m.persos[3].posture = m.persos[2].fiche.variante("garde")
	(ecran.get_node("%Commencer") as Button).pressed.emit()
	while ecran.phase != EcranCombat.Phase.PERSO:
		await _attendre(0.05)
	await _cliquer_case(ecran, cases[0])
	await _attendre(0.3)
	await _capture("vitrine_menu")
	await _viser(ecran, "Décharge", "vitrine_decharge")
	await _appuyer("annuler")
	await _appuyer("annuler")
	await _cliquer_case(ecran, cases[1])
	await _attendre(0.3)
	await _viser(ecran, "Rafale, visée latérale", "vitrine_rafale_laterale")
	await _viser(ecran, "Vent porteur", "vitrine_vent_porteur")
	await _appuyer("annuler")
	# traverser le feu : les dégâts sont pris tout de suite
	await _survoler_case(ecran, Vector2i(2, 1))
	await _capture("vitrine_avertissement_feu")
	await _cliquer_case(ecran, Vector2i(2, 1))
	while ecran.phase == EcranCombat.Phase.ANIMATION:
		await _attendre(0.05)
	if m.persos[1].pv != m.persos[1].pvmax - 4:
		print("ECART : la brûlure d'entrée n'a pas été prise")
	await _appuyer("annuler")
	if m.persos[1].pos != Vector2i(2, 1) or ecran._choisi != 1:
		print("ECART : le déplacement dans le feu a été annulé")
	await _capture("vitrine_apres_feu")


func _viser(ecran: EcranCombat, nom: String, capture: String) -> void:
	for enfant: Node in ecran.get_node("%GrilleActions").get_children():
		var bouton := enfant as Button
		if bouton.text.begins_with(nom):
			bouton.pressed.emit()
			break
	await _attendre(0.1)
	await _capture(capture)


func _combattre(ecran: EcranCombat) -> void:
	await _attendre(0.5)
	await _capture("placement")
	# échange de place : Maewa va sur la ligne de Kaïo
	await _cliquer_case(ecran, ecran.combat.persos[0].pos)
	await _cliquer_case(ecran, ecran.combat.persos[1].pos)
	await _attendre(0.4)
	(ecran.get_node("%Commencer") as Button).pressed.emit()
	var guide := IaCombat.new(ecran.combat.donnees, 7)
	var coups := 0
	while ecran.phase != EcranCombat.Phase.FIN:
		await _attendre(0.05)
		if ecran.phase == EcranCombat.Phase.PERSO or ecran.phase == EcranCombat.Phase.ACTION:
			coups += 1
			await _jouer_un_coup(ecran, guide.choisir(ecran.combat, 0), coups)
	await _attendre(0.8)
	await _capture("fin")
	print("Combat fini en %d coups du joueur, gagnant : %d" % [coups, ecran.combat.gagnant])
	(ecran.get_node("%Retour") as Button).pressed.emit()


## Joue le plan avec l'interface, et vérifie que l'aperçu annonçait le bon résultat.
func _jouer_un_coup(ecran: EcranCombat, plan: IaCombat.Plan, n: int) -> void:
	var p := ecran.combat.persos[plan.perso]
	if ecran.phase == EcranCombat.Phase.PERSO:
		await _cliquer_case(ecran, p.pos)
	if n == 1:
		await _capture("menu")
	if not plan.chemin.is_empty():
		await _cliquer_case(ecran, plan.chemin[-1])
		while ecran.phase == EcranCombat.Phase.ANIMATION:
			await _attendre(0.05)
		await _attendre(0.25)
		if not p.vivant() or ecran.phase != EcranCombat.Phase.ACTION:
			return
	for enfant: Node in ecran.get_node("%GrilleActions").get_children():
		var bouton := enfant as Button
		if bouton.text.split("  [")[0] == _nom(ecran, plan.action):
			bouton.pressed.emit()
			break
	if ecran.phase != EcranCombat.Phase.VISEE:
		print("BLOQUE : pas de visée pour ", _nom(ecran, plan.action))
		get_tree().quit(1)
		return
	var visees := ecran._visees
	for i: int in visees.size():
		var a := visees[i].action
		if a.visee == plan.action.visee and a.cible == plan.action.cible:
			await _survoler_case(ecran, visees[i].clic[0])
			while ecran._visee != i:
				await _appuyer("autre_visee")
			await _attendre(0.1)
			if n <= 14:
				await _capture("visee_%02d" % n)
			var prevu := visees[i].apres.persos.map(func(q: PersoCombat) -> Array: return [q.pv, q.nrj, q.pos])
			await _cliquer_case(ecran, visees[i].clic[0])
			var obtenu := ecran.combat.persos.map(func(q: PersoCombat) -> Array: return [q.pv, q.nrj, q.pos])
			if prevu != obtenu:
				print("ECART entre l'aperçu et le résultat : ", prevu, " / ", obtenu)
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
