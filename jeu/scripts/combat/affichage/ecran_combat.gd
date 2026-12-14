class_name EcranCombat
extends Node2D
## Fait jouer un combat : le joueur tient le camp 0, l'IA le camp 1.
## Les règles sont dans MoteurCombat ; ici, on choisit, on prévoit sur une copie, puis on montre.

enum Phase { PLACEMENT, PERSO, ACTION, VISEE, ANIMATION, FIN }

const SCENE_COUR := "res://scenes/cour/cour.tscn"
const SCENE_PERSO := preload("res://scenes/combat/vue_perso.tscn")
const SCENE_MUR := preload("res://scenes/combat/vue_mur.tscn")
const NULLE_PART := Vector2i(-1, -1)
const ROUGE := Color("ff6b5e")
const VERT := Color("8be38b")
const BLEU := Color("8fd0ff")

@export var format: String = "2-contre-2"
@export var equipe_joueur: Array[String] = ["maewa", "kaio"]
@export var equipe_adverse: Array[String] = ["sixtine", "jordan"]
@export_group("Rythme (secondes)")
@export var pause_avant_coup: float = 0.7
@export var pause_coup: float = 0.45

var combat: MoteurCombat
var phase: Phase = Phase.ANIMATION

## Camp dont c'est le tour.
var _camp: int = -1
var _ia: IaCombat
var _vues: Array[VuePerso] = []
var _vues_murs: Dictionary[Vector2i, VueMur] = {}
## Personnage en train de jouer, -1 si aucun.
var _choisi: int = -1
## Copies du combat : au début du tour du personnage, puis après le déplacement envisagé.
var _base: MoteurCombat
var _essai: MoteurCombat
var _chemin: Array[Vector2i] = []
var _accessibles: Dictionary[Vector2i, Array] = {}
## Vrai si le déplacement est déjà joué pour de bon (il a traversé du feu).
var _deplacement_fait: bool
var _visees: Array[ViseePossible] = []
var _visee: int = -1
## Tâche de fond de l'IA, -1 si aucune.
var _reflexion: int = -1

@onready var _grille: VueGrille = %Grille
@onready var _acteurs: Node2D = %Acteurs
@onready var _menu: MenuActions = %MenuActions
@onready var _fiches: HBoxContainer = %Fiches
@onready var _bandeau: Label = %Bandeau
@onready var _aide: Label = %Aide
@onready var _fin: Control = %Fin
@onready var _titre_fin: Label = %TitreFin


func _ready() -> void:
	_menu.action_choisie.connect(_sur_action)
	_menu.action_survolee.connect(_decrire)
	(%Commencer as Button).pressed.connect(_commencer)
	(%Recommencer as Button).pressed.connect(
		func() -> void: get_tree().reload_current_scene())
	(%Retour as Button).pressed.connect(
		func() -> void: get_tree().change_scene_to_file(SCENE_COUR))
	(%Quitter as Button).pressed.connect(_quitter)
	_installer()


func _installer() -> void:
	var ids: Array[String] = equipe_joueur + equipe_adverse
	var donnees := DonneesCombat.new(ids)
	combat = MoteurCombat.new(donnees, format, equipe_joueur, equipe_adverse)
	combat.enregistrer = true
	_ia = IaAnticipation.new(donnees, randi())
	_grille.dimensions = Vector2i(combat.colonnes, combat.lignes)
	for camp: int in 2:
		var cases := _ia.placer(combat, camp)
		for i: int in cases:
			combat.poser(combat.persos[i], cases[i])
	for p: PersoCombat in combat.persos:
		var vue: VuePerso = SCENE_PERSO.instantiate()
		_acteurs.add_child(vue)
		vue.preparer(p)
		vue.position = _grille.point(p.pos)
		_vues.append(vue)
		(_fiches.get_child(p.indice) as FicheCombattant).preparer(p)
	phase = Phase.PLACEMENT
	_bandeau.text = "Placement"
	_rafraichir_placement()


# --------------------------------------------------------------- placement

func _rafraichir_placement() -> void:
	_grille.effacer_surlignage()
	for l: int in combat.lignes:
		_grille.deplacements.append(Vector2i(combat.colonne_bord(0), l))
	_aide.text = "Clique sur un personnage, puis sur sa ligne de départ." if _choisi < 0 else \
		"Où placer %s ?" % combat.persos[_choisi].fiche.nom
	_marquer_choisi()


func _placer(c: Vector2i) -> void:
	var occupant := combat.occupant(c)
	if _choisi < 0:
		if occupant != null and occupant.camp == 0:
			_choisi = occupant.indice
	elif c in _grille.deplacements:
		var p := combat.persos[_choisi]
		var ancienne := p.pos
		combat.occupants.erase(ancienne)
		if occupant != null and occupant != p:
			combat.poser(occupant, ancienne)
			_vues[occupant.indice].aller_a(_grille.point(ancienne))
		combat.poser(p, c)
		_vues[p.indice].aller_a(_grille.point(c))
		_choisi = -1
	_rafraichir_placement()


func _commencer() -> void:
	if phase != Phase.PLACEMENT:
		return
	(%Commencer as Button).hide()
	_choisi = -1
	_grille.effacer_surlignage()
	_marquer_choisi()
	_aide.text = ""
	var camp := combat.camp_le_plus_rapide()
	if camp < 0:
		camp = randi_range(0, 1)
	phase = Phase.ANIMATION
	_tour_de(camp)


# --------------------------------------------------------------- déroulement

func _tour_de(camp: int) -> void:
	phase = Phase.ANIMATION
	_camp = camp
	_bandeau.text = "À toi de jouer" if camp == 0 else "Tour adverse"
	combat.debut_camp(camp)
	_synchroniser()
	await _montrer()
	await _pause(pause_coup)
	_continuer(camp)


## Après chaque coup : fin du combat, personnage suivant, ou changement de camp.
func _continuer(camp: int) -> void:
	if not is_inside_tree():
		return
	combat.passer_les_figes(camp)
	await _montrer()
	if combat.fini:
		_terminer()
	elif combat.a_jouer(camp).is_empty():
		_tour_de(1 - camp)
	elif camp == 0:
		_attendre_joueur()
	else:
		_jouer_ia()


func _jouer_ia() -> void:
	_bandeau.text = "Tour adverse : réflexion…"
	var copie := combat.cloner()
	var resultat: Array[IaCombat.Plan] = []
	_reflexion = WorkerThreadPool.add_task(
		func() -> void: resultat.append(_ia.choisir(copie, 1)))
	while not WorkerThreadPool.is_task_completed(_reflexion):
		await get_tree().process_frame
		if not is_inside_tree():
			return     # le joueur a quitté le combat pendant la réflexion
	_finir_reflexion()
	var plan := resultat[0]
	_bandeau.text = "Tour adverse"
	combat.jouer(combat.persos[plan.perso], plan.chemin, plan.action)
	await _montrer()
	await _pause(pause_coup)
	_continuer(1)


func _finir_reflexion() -> void:
	if _reflexion >= 0:
		WorkerThreadPool.wait_for_task_completion(_reflexion)
		_reflexion = -1


func _exit_tree() -> void:
	_finir_reflexion()


func _terminer() -> void:
	phase = Phase.FIN
	var resultat := "nul" if combat.gagnant < 0 else ("victoire" if combat.gagnant == 0 else "defaite")
	Partie.dernier_resultat = resultat
	_titre_fin.text = {"nul": "Match nul", "victoire": "Victoire !", "defaite": "Défaite"}[resultat]
	_bandeau.text = "Combat terminé"
	_aide.text = ""
	(%Quitter as Button).hide()
	_fin.show()


func _quitter() -> void:
	Partie.dernier_resultat = "abandon"
	get_tree().change_scene_to_file(SCENE_COUR)


# --------------------------------------------------------------- tour du joueur

func _attendre_joueur() -> void:
	_choisi = -1
	_deplacement_fait = false
	var attente := combat.a_jouer(0)
	if attente.size() == 1:
		_choisir_perso(attente[0].indice)
		return
	phase = Phase.PERSO
	_aide.text = "Choisis un personnage."
	_grille.effacer_surlignage()
	for p: PersoCombat in attente:
		_grille.deplacements.append(p.pos)
	_marquer_choisi()


func _choisir_perso(i: int) -> void:
	_choisi = i
	_base = combat.cloner()
	if not _deplacement_fait:
		_base.debuter(_base.persos[i])
	_accessibles = _base.atteignables(_base.persos[i], true)
	if _deplacement_fait:
		_accessibles.clear()
	_envisager([] as Array[Vector2i])


## Montre le personnage au bout du chemin, sans rien jouer.
func _envisager(chemin: Array[Vector2i]) -> void:
	phase = Phase.ACTION
	_chemin = chemin
	_essai = _base.cloner()
	var p := _essai.persos[_choisi]
	_essai.agir(p, chemin, null)
	_visees.clear()
	_visee = -1
	_effacer_apercu()
	_grille.effacer_surlignage()
	_grille.deplacements.assign(_accessibles.keys())
	_marquer_choisi()
	_menu.montrer(_essai, p)
	_aide.text = "%s : choisis une action." % p.fiche.nom if _deplacement_fait else \
		"%s : clique une case bleue pour bouger, puis choisis une action." % p.fiche.nom
	(_fiches.get_child(_choisi) as FicheCombattant).actualiser(p)
	_vues[_choisi].aller_a(_grille.point(p.pos), not chemin.is_empty())


func _bouger_vers(c: Vector2i) -> void:
	if not _accessibles.has(c):
		return
	var chemin: Array[Vector2i] = []
	chemin.assign(_accessibles[c][1])
	if int(_accessibles[c][0]) == 0:
		_envisager(chemin)
		return
	# le chemin traverse du feu : les dégâts sont pris tout de suite, plus de retour possible
	phase = Phase.ANIMATION
	_menu.hide()
	_grille.effacer_surlignage()
	var p := combat.persos[_choisi]
	_vues[_choisi].position = _grille.point(p.pos)
	combat.debuter(p)
	combat.agir(p, chemin, null)
	await _montrer()
	if p.vivant():
		_deplacement_fait = true
		_choisir_perso(_choisi)
	else:
		combat.finir(p)
		_choisi = -1
		_continuer(0)


func _sur_action(choix: MenuActions.Choix) -> void:
	if phase != Phase.ACTION and phase != Phase.VISEE:
		return
	var p := _essai.persos[_choisi]
	match choix.type:
		ActionCombat.Type.ATTAQUE:
			_visees = ViseePossible.pour_attaque(_essai, p, choix.variante)
		ActionCombat.Type.OBJET:
			_visees = ViseePossible.pour_objet(_essai, p, choix.objet)
		ActionCombat.Type.PREPARER:
			_visees = [ViseePossible.creer(_essai, p, ActionCombat.preparer())]
	_effacer_apercu()
	_grille.effacer_surlignage()
	if _visees.is_empty():
		phase = Phase.ACTION
		_grille.deplacements.assign(_accessibles.keys())
		_aide.text = "%s : aucune cible à portée d'ici." % choix.nom
		return
	phase = Phase.VISEE
	for x: ViseePossible in _visees:
		for c: Vector2i in x.clic:
			if not c in _grille.cibles_possibles:
				_grille.cibles_possibles.append(c)
	var mieux := 0
	for i: int in _visees.size():
		if _visees[i].interet(_essai, 0) > _visees[mieux].interet(_essai, 0):
			mieux = i
	_montrer_visee(mieux)


func _montrer_visee(i: int) -> void:
	_visee = i
	var x := _visees[i]
	_grille.cibles = x.cases
	_grille.fleches.clear()
	_effacer_apercu()
	for q: PersoCombat in x.apres.persos:
		var avant := _essai.persos[q.indice]
		var textes: Array[String] = []
		var couleur := ROUGE
		if q.pv < avant.pv:
			textes.append("KO !" if q.pv <= 0 else "−%d" % (avant.pv - q.pv))
		elif q.pv > avant.pv:
			textes.append("+%d PV" % (q.pv - avant.pv))
			couleur = VERT
		if q.nrj > avant.nrj:
			textes.append("+%d énergie" % (q.nrj - avant.nrj))
			couleur = BLEU
		if q.fige > avant.fige:
			textes.append("figé")
		if avant.posture != null and avant.posture.esquive and q.posture == null and q.vivant():
			textes.append("esquive")
		_vues[q.indice].montrer_apercu(" ".join(textes), couleur)
		if q.pos != avant.pos and q.vivant():
			_grille.fleches.append([avant.pos, q.pos])
	for c: Vector2i in _essai.murs:
		if x.apres.murs.has(c) and x.apres.murs[c].pv == _essai.murs[c].pv:
			continue
		var reste := x.apres.murs[c].pv if x.apres.murs.has(c) else 0
		_vues_murs[c].montrer_apercu("−%d" % (_essai.murs[c].pv - reste))
	_grille.queue_redraw()
	_aide.text = "Clique une case orange pour confirmer. Clic droit : annuler."
	if _visees_sous_curseur().size() > 1:
		_aide.text += " Molette ou Tab : autre visée."


## Visées possibles sous le curseur, ou toutes s'il est ailleurs.
func _visees_sous_curseur() -> Array[int]:
	var r: Array[int] = []
	for i: int in _visees.size():
		if _grille.curseur in _visees[i].clic:
			r.append(i)
	if r.is_empty():
		r.assign(range(_visees.size()))
	return r


func _visee_suivante(pas: int) -> void:
	var possibles := _visees_sous_curseur()
	var rang := possibles.find(_visee)
	_montrer_visee(possibles[posmod(rang + pas, possibles.size())])


func _confirmer() -> void:
	phase = Phase.ANIMATION
	var action := _visees[_visee].action
	var p := combat.persos[_choisi]
	_menu.hide()
	_effacer_apercu()
	_grille.effacer_surlignage()
	_aide.text = ""
	if not _deplacement_fait:
		combat.debuter(p)
	combat.agir(p, _chemin, action)
	combat.finir(p)
	# le personnage est déjà affiché au bout de son chemin
	combat.evenements = _sans_premiers_pas(_chemin.size())
	_choisi = -1
	_marquer_choisi()
	await _montrer()
	await _pause(pause_coup)
	_continuer(0)


func _sans_premiers_pas(nombre: int) -> Array[Dictionary]:
	var r: Array[Dictionary] = []
	var reste := nombre
	for e: Dictionary in combat.evenements:
		if reste > 0 and e["type"] == "pas":
			reste -= 1
		else:
			r.append(e)
	return r


func _annuler() -> void:
	match phase:
		Phase.PLACEMENT:
			_choisi = -1
			_rafraichir_placement()
		Phase.VISEE:
			_envisager(_chemin)
		Phase.ACTION:
			if not _chemin.is_empty():
				_envisager([] as Array[Vector2i])
			elif not _deplacement_fait and combat.a_jouer(0).size() > 1:
				_menu.hide()
				_synchroniser()
				_attendre_joueur()


# --------------------------------------------------------------- entrées

func _unhandled_input(event: InputEvent) -> void:
	if phase == Phase.ANIMATION or phase == Phase.FIN:
		return
	var souris := event as InputEventMouseMotion
	var bouton := event as InputEventMouseButton
	if souris != null:
		_deplacer_curseur(_grille.case_sous((make_input_local(event) as InputEventMouse).position))
	elif bouton != null and bouton.pressed:
		match bouton.button_index:
			MOUSE_BUTTON_LEFT:
				_deplacer_curseur(_grille.case_sous((make_input_local(event) as InputEventMouse).position))
				_valider()
			MOUSE_BUTTON_RIGHT:
				_annuler()
			MOUSE_BUTTON_WHEEL_DOWN when phase == Phase.VISEE:
				_visee_suivante(1)
			MOUSE_BUTTON_WHEEL_UP when phase == Phase.VISEE:
				_visee_suivante(-1)
	elif event.is_action_pressed("valider"):
		_valider()
	elif event.is_action_pressed("annuler"):
		_annuler()
	elif event.is_action_pressed("autre_visee") and phase == Phase.VISEE:
		_visee_suivante(1)
	else:
		for nom: String in ["gauche", "droite", "haut", "bas"]:
			if event.is_action_pressed(nom):
				var d: Vector2i = {"gauche": Vector2i.LEFT, "droite": Vector2i.RIGHT,
					"haut": Vector2i.UP, "bas": Vector2i.DOWN}[nom]
				var depart := _grille.curseur if _grille.contient(_grille.curseur) else Vector2i(0, 1) - d
				_deplacer_curseur((depart + d).clamp(Vector2i.ZERO, _grille.dimensions - Vector2i.ONE))


func _deplacer_curseur(c: Vector2i) -> void:
	if c == _grille.curseur:
		return
	_grille.curseur = c
	_grille.queue_redraw()
	if phase == Phase.VISEE:
		for i: int in _visees.size():
			if c in _visees[i].clic:
				if not c in _visees[_visee].clic:
					_montrer_visee(i)
				else:
					_montrer_visee(_visee)
				return
	elif phase == Phase.ACTION and _accessibles.has(c) and int(_accessibles[c][0]) > 0:
		_aide.text = "Ce chemin traverse le feu : −%d PV, sans retour possible." % int(_accessibles[c][0])


func _valider() -> void:
	var c := _grille.curseur
	if not _grille.contient(c):
		return
	match phase:
		Phase.PLACEMENT:
			_placer(c)
		Phase.PERSO:
			var p := combat.occupant(c)
			if p != null and p.camp == 0 and not p.a_joue:
				_choisir_perso(p.indice)
		Phase.ACTION:
			var autre := combat.occupant(c)
			if autre != null and autre.camp == 0 and autre.indice != _choisi and not autre.a_joue \
					and not _deplacement_fait:
				_vues[_choisi].position = _grille.point(combat.persos[_choisi].pos)
				_synchroniser()
				_choisir_perso(autre.indice)
			else:
				_bouger_vers(c)
		Phase.VISEE:
			if c in _visees[_visee].clic:
				_confirmer()


# --------------------------------------------------------------- affichage

func _decrire(choix: MenuActions.Choix) -> void:
	_aide.text = choix.description


func _marquer_choisi() -> void:
	for i: int in _vues.size():
		(_fiches.get_child(i) as FicheCombattant).choisie = i == _choisi
	_grille.queue_redraw()


func _effacer_apercu() -> void:
	for vue: VuePerso in _vues:
		vue.montrer_apercu("")
	for mur: VueMur in _vues_murs.values():
		mur.montrer_apercu("")


func _pause(duree: float) -> void:
	if is_inside_tree():
		await get_tree().create_timer(duree).timeout


## Joue à l'écran ce que le moteur vient de noter, puis recopie son état exact.
func _montrer() -> void:
	var liste := combat.evenements
	combat.evenements = []
	for e: Dictionary in liste:
		await _montrer_un(e)
	_synchroniser()


func _montrer_un(e: Dictionary) -> void:
	var vue: VuePerso = _vues[e["perso"]] if e.has("perso") else null
	match e["type"]:
		"pas":
			await vue.aller_a(_grille.point(e["vers"]))
		"pousse":
			await vue.aller_a(_grille.point(e["vers"]), false)
		"action":
			await _montrer_action(vue, e)
		"degats":
			vue.changer_pv(e["pv"])
			vue.flotter("−%d" % e["n"], ROUGE)
			vue.encaisser()
			await _pause(pause_coup)
		"ko":
			vue.tomber()
			await _pause(pause_coup)
		"esquive":
			vue.flotter("Esquive", BLEU)
			await _pause(pause_coup)
		"couvert":
			vue.flotter("Couvre !", BLEU)
			await _pause(pause_coup)
		"fige":
			vue.flotter("Figé", BLEU)
		"tour_perdu":
			vue.flotter("Figé : tour perdu", BLEU)
			await _pause(pause_avant_coup)
		"posture":
			vue.flotter(e["nom"], VERT)
			await _pause(pause_coup)
		"soin":
			vue.flotter(combat.donnees.objets[e["objet"]]["nom"], VERT)
			await _pause(pause_coup)
		"effet_pose":
			_grille.effets[e["case"]] = e["effet"]
			_grille.queue_redraw()
		"mur_pose":
			_poser_mur(e["case"])
			await _pause(0.15)
		"mur_degats":
			_vues_murs[e["case"]].encaisser(e["n"], e["pv"])
			await _pause(pause_coup)


func _montrer_action(vue: VuePerso, e: Dictionary) -> void:
	var action: ActionCombat = e["action"]
	var p := combat.persos[e["perso"]]
	var nom := "Se préparer"
	if action.type == ActionCombat.Type.ATTAQUE:
		nom = action.variante.nom
	elif action.type == ActionCombat.Type.OBJET:
		nom = combat.donnees.objets[action.objet]["nom"]
	_aide.text = "%s : %s" % [p.fiche.nom, nom]
	_grille.cibles = e["cases"]
	_grille.queue_redraw()
	if p.camp == 1:
		await _pause(pause_avant_coup)
	if action.type == ActionCombat.Type.ATTAQUE:
		await vue.attaquer(action.variante.id)
	_grille.effacer_surlignage()


func _poser_mur(c: Vector2i) -> void:
	if _vues_murs.has(c):
		return
	var mur: VueMur = SCENE_MUR.instantiate()
	mur.position = _grille.point(c)
	_acteurs.add_child(mur)
	_vues_murs[c] = mur


func _synchroniser() -> void:
	for p: PersoCombat in combat.persos:
		if p.vivant():
			_vues[p.indice].position = _grille.point(p.pos)
			_vues[p.indice].actualiser(p, p.a_joue and p.camp == _camp)
		(_fiches.get_child(p.indice) as FicheCombattant).actualiser(p)
	_grille.effets.clear()
	for c: Vector2i in combat.effets:
		_grille.effets[c] = combat.effets[c].type
	for c: Vector2i in _vues_murs.keys():
		if not combat.murs.has(c):
			_vues_murs[c].queue_free()
			_vues_murs.erase(c)
	for c: Vector2i in combat.murs:
		_poser_mur(c)
		_vues_murs[c].actualiser(combat.murs[c])
	_grille.queue_redraw()
