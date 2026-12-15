class_name EcranCombat
extends Node2D
## Fait jouer un combat : le joueur tient le camp 0, l'IA le camp 1.
## Les règles sont dans MoteurCombat ; ici, on choisit, on prévoit sur une copie, puis on montre.

enum Phase { PLACEMENT, PERSO, DEPLACEMENT, ACTION, VISEE, ANIMATION, FIN }

const SCENE_COUR := "res://scenes/cour/cour.tscn"
const NULLE_PART := Vector2i(-1, -1)
const ROUGE := Color("ff6b5e")
const VERT := Color("8be38b")
const BLEU := Color("8fd0ff")
const DIRECTIONS: Dictionary[String, Vector2i] = {
	"gauche": Vector2i.LEFT, "droite": Vector2i.RIGHT, "haut": Vector2i.UP, "bas": Vector2i.DOWN}

@export var format: String = "2-contre-2"
@export var equipe_joueur: Array[String] = ["maewa", "kaio"]
@export var equipe_adverse: Array[String] = ["sixtine", "jordan"]
## L'IA adverse joue en pensée la suite du combat : trop long au-delà de 3 ou 4 personnages.
@export var ia_anticipe: bool = true
## Vrai si la cour doit commenter le résultat au retour.
@export var compte_dans_l_histoire: bool = true
@export_group("Affichage")
## Une FicheCombattant par personnage, équipe du joueur d'abord.
@export var _fiches: Container
@export var scene_perso: PackedScene
@export var scene_mur: PackedScene
## Les adversaires sont des pions, pour un combat contre sa propre équipe.
@export var icones_adverses: bool
@export_group("Rythme (secondes)")
@export var pause_avant_coup: float = 0.7
@export var pause_coup: float = 0.45
## Vitesse des animations tant que la touche « accelerer » est enfoncée.
@export var acceleration: float = 3.0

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
## Côté regardé au début du tour du personnage, puis au bout du déplacement envisagé.
var _sens_depart: int
var _sens_essai: int
var _visees: Array[ViseePossible] = []
## Visée montrée, -1 si le curseur n'est sur aucune cible possible.
var _visee: int = -1
var _danger_affiche: bool
## Tâche de fond de l'IA, -1 si aucune.
var _reflexion: int = -1

@onready var _grille: VueGrille = %Grille
@onready var _acteurs: Node2D = %Acteurs
@onready var _menu: MenuActions = %MenuActions
@onready var _bandeau: Label = %Bandeau
@onready var _aide: Label = %Aide
@onready var _fin: Control = %Fin
@onready var _titre_fin: Label = %TitreFin
@onready var _bouton_commencer: Button = %Commencer
@onready var _pause_combat: MenuPause = %MenuPause


func _ready() -> void:
	_menu.action_choisie.connect(_sur_action)
	_menu.action_survolee.connect(_decrire)
	_bouton_commencer.pressed.connect(_commencer)
	(%Recommencer as Button).pressed.connect(_recommencer)
	(%Retour as Button).pressed.connect(
		func() -> void: get_tree().change_scene_to_file(SCENE_COUR))
	_pause_combat.recommencer_demande.connect(_recommencer)
	_pause_combat.quitter_demande.connect(_quitter)
	_installer()


func _process(_delta: float) -> void:
	var vite := phase == Phase.ANIMATION and Input.is_action_pressed("accelerer")
	Engine.time_scale = acceleration if vite else 1.0


func _installer() -> void:
	var ids: Array[String] = equipe_joueur + equipe_adverse
	var donnees := DonneesCombat.new(ids)
	combat = MoteurCombat.new(donnees, format, equipe_joueur, equipe_adverse)
	combat.enregistrer = true
	_ia = IaAnticipation.new(donnees, randi()) if ia_anticipe else IaCombat.new(donnees, randi())
	_grille.dimensions = Vector2i(combat.colonnes, combat.lignes)
	for camp: int in 2:
		for p: PersoCombat in combat.banc(camp):
			_grille.cases_banc.append(p.pos)
		var cases := _ia.placer(combat, camp)
		for i: int in cases:
			combat.poser(combat.persos[i], cases[i])
	for p: PersoCombat in combat.persos:
		var vue: VuePerso = scene_perso.instantiate()
		_acteurs.add_child(vue)
		vue.preparer(p, icones_adverses and p.camp == 1)
		vue.position = _grille.point(p.pos)
		_vues.append(vue)
		(_fiches.get_child(p.indice) as FicheCombattant).preparer(p)
	phase = Phase.PLACEMENT
	_bandeau.text = "Placement"
	_grille.curseur = combat.persos[0].pos
	_rafraichir_placement()


# --------------------------------------------------------------- placement

func _rafraichir_placement() -> void:
	_grille.effacer_surlignage()
	for g: Dictionary in combat.formation:
		for l: int in combat.lignes:
			var c := Vector2i(combat.colonne_depart(0, int(g["colonne"])), l)
			# la formation est fixe : vers une case vide, on ne change que de ligne
			if combat.occupant(c) != null or _choisi < 0 or combat.persos[_choisi].pos.x == c.x:
				_grille.deplacements.append(c)
	for p: PersoCombat in combat.banc(0):
		_grille.deplacements.append(p.pos)
	if _choisi >= 0:
		_grille.case_choisie = combat.persos[_choisi].pos
	_marquer_choisi()
	_survoler()


func _placer(c: Vector2i) -> void:
	var occupant := _perso_en(c)
	if _choisi < 0:
		if occupant != null and occupant.camp == 0:
			_choisi = occupant.indice
	elif c in _grille.deplacements:
		var p := combat.persos[_choisi]
		if occupant == null:
			combat.poser(p, c)
		elif occupant != p:
			combat.echanger(p, occupant)
			_vues[occupant.indice].aller_a(_grille.point(occupant.pos))
		_vues[p.indice].aller_a(_grille.point(c))
		for q: PersoCombat in combat.persos:
			(_fiches.get_child(q.indice) as FicheCombattant).actualiser(q)
		_choisi = -1
	_rafraichir_placement()


## Personnage sur cette case, banc compris.
func _perso_en(c: Vector2i) -> PersoCombat:
	var p := combat.occupant(c)
	return p if p != null else combat.au_banc(c)


func _commencer() -> void:
	if phase != Phase.PLACEMENT:
		return
	_bouton_commencer.hide()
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
		func() -> void: resultat.append(_ia.choisir_a_jour(copie, 1)))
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
	Engine.time_scale = 1.0
	_finir_reflexion()


func _terminer() -> void:
	phase = Phase.FIN
	var resultat := "nul" if combat.gagnant < 0 else ("victoire" if combat.gagnant == 0 else "defaite")
	_retenir(resultat)
	_titre_fin.text = {"nul": "Match nul", "victoire": "Victoire !", "defaite": "Défaite"}[resultat]
	_bandeau.text = "Combat terminé"
	_aide.text = ""
	_fin.show()
	(%Retour as Button).grab_focus()


func _retenir(resultat: String) -> void:
	if compte_dans_l_histoire:
		Partie.dernier_resultat = resultat


func _recommencer() -> void:
	get_tree().reload_current_scene()


func _quitter() -> void:
	_retenir("abandon")
	get_tree().change_scene_to_file(SCENE_COUR)


# --------------------------------------------------------------- tour du joueur

## Case, puis action, puis cible : chaque étape s'annule jusqu'à la confirmation de l'action.
func _attendre_joueur(sur: int = -1) -> void:
	_choisi = -1
	var attente := combat.a_jouer(0)
	if attente.size() == 1:
		_choisir_perso(attente[0].indice)
		return
	phase = Phase.PERSO
	_grille.effacer_surlignage()
	for p: PersoCombat in attente:
		_grille.deplacements.append(p.pos)
	_grille.curseur = attente[0].pos if sur < 0 else combat.persos[sur].pos
	_marquer_choisi()
	_survoler()


func _choisir_perso(i: int) -> void:
	_choisi = i
	_sens_depart = _vues[i].sens
	_base = combat.cloner()
	var p := _base.persos[i]
	_base.debuter(p)
	_accessibles = _base.atteignables(p, true)
	for c: Vector2i in _accessibles.keys():
		# pertes exactes du trajet : feu et tirs de couverture
		var essai := _base.cloner()
		essai.agir(essai.persos[i], _typer(_accessibles[c][1]), null)
		_accessibles[c][0] = p.pv - essai.persos[i].pv
		if not essai.persos[i].vivant():
			_accessibles.erase(c)
	_choisir_case()


static func _typer(chemin: Array) -> Array[Vector2i]:
	var r: Array[Vector2i] = []
	r.assign(chemin)
	return r


## Étape 1 : où aller. Sa propre case veut dire rester.
func _choisir_case() -> void:
	phase = Phase.DEPLACEMENT
	var p := _base.persos[_choisi]
	_chemin = []
	_essai = _base
	_sens_essai = _sens_depart
	_visees.clear()
	_menu.hide()
	_annoncer_pertes(_base)
	_grille.effacer_surlignage()
	_grille.deplacements.assign(_accessibles.keys())
	_grille.case_choisie = p.pos
	_grille.curseur = p.pos
	_marquer_choisi()
	(_fiches.get_child(_choisi) as FicheCombattant).actualiser(p)
	_vues[_choisi].regarder(_sens_depart)
	if _vues[_choisi].position != _grille.point(p.pos):
		_vues[_choisi].aller_a(_grille.point(p.pos), false)
	_survoler()


## Étape 2 : montre le personnage au bout du chemin, sans rien jouer, et propose ses actions.
func _envisager(chemin: Array[Vector2i]) -> void:
	_chemin = chemin
	_essai = _base.cloner()
	var p := _essai.persos[_choisi]
	var x := p.pos.x
	for c: Vector2i in chemin:
		_vues[_choisi].regarder(signi(c.x - x))
		x = c.x
	_sens_essai = _vues[_choisi].sens
	_essai.agir(p, chemin, null)
	if not chemin.is_empty():
		_vues[_choisi].aller_a(_grille.point(p.pos))
	_choisir_action()
	_menu.montrer(_essai, p)


func _choisir_action() -> void:
	phase = Phase.ACTION
	_visees.clear()
	_visee = -1
	_grille.effacer_surlignage()
	_grille.case_choisie = _essai.persos[_choisi].pos
	_grille.curseur = _grille.case_choisie
	_vues[_choisi].regarder(_sens_essai)
	_annoncer_pertes(_essai)
	_survoler()


## PV que le début du tour (Cercle de couteaux) et le trajet envisagé feront perdre.
func _annoncer_pertes(m: MoteurCombat) -> void:
	_effacer_apercu()
	for p: PersoCombat in combat.persos:
		var perdu := p.pv - m.persos[p.indice].pv
		if perdu > 0:
			_vues[p.indice].montrer_apercu("−%d" % perdu if m.persos[p.indice].vivant() else "KO !", ROUGE)


## Étape 3 : viser.
func _sur_action(choix: MenuActions.Choix) -> void:
	if phase != Phase.ACTION and phase != Phase.VISEE:
		return
	var p := _essai.persos[_choisi]
	match choix.type:
		ActionCombat.Type.ATTAQUE:
			_visees = ViseePossible.pour_attaque(_essai, p, choix.variante)
		ActionCombat.Type.OBJET:
			_visees = ViseePossible.pour_objet(_essai, p, choix.objet)
		ActionCombat.Type.SORTIR:
			_visees = ViseePossible.pour_sortie(_essai, p)
		ActionCombat.Type.PREPARER:
			_attendre()
			return
		ActionCombat.Type.QUITTER:
			_jouer_action(ActionCombat.quitter_posture())
			return
	if _visees.is_empty():
		_choisir_action()
		_menu.actif = true
		_aide.text = "%s : aucune cible à portée d'ici." % choix.nom
		return
	phase = Phase.VISEE
	_menu.actif = false
	_grille.effacer_surlignage()
	_grille.case_choisie = p.pos
	_grille.curseur = p.pos
	for x: ViseePossible in _visees:
		for c: Vector2i in x.clic:
			if not c in _grille.cibles_possibles:
				_grille.cibles_possibles.append(c)
	_visee = -1
	_viser_sous_curseur()


## Garde la visée montrée si le curseur est toujours dessus, sinon prend la plus utile sous le curseur.
func _viser_sous_curseur() -> void:
	var possibles := _visees_sous_curseur()
	if possibles.is_empty():
		_montrer_visee(-1)
	elif not _visee in possibles:
		var mieux := possibles[0]
		for i: int in possibles:
			if _visees[i].interet(_essai, 0) > _visees[mieux].interet(_essai, 0):
				mieux = i
		_montrer_visee(mieux)


func _montrer_visee(i: int) -> void:
	_visee = i
	_grille.cibles.clear()
	_grille.fleches.clear()
	_grille.queue_redraw()
	_vues[_choisi].regarder(_sens_essai)
	_annoncer_pertes(_essai)
	if i < 0:
		_aide.text = "Choisis une case orange. Espace : revenir aux actions."
		return
	var x := _visees[i]
	_vues[_choisi].regarder(x.sens)
	_grille.cibles.assign(x.cases)
	for q: PersoCombat in x.apres.persos:
		var avant := _essai.persos[q.indice]
		var pv_avant := combat.persos[q.indice].pv     # les dégâts du trajet comptent aussi
		var textes: Array[String] = []
		var couleur := ROUGE
		if q.pv < pv_avant:
			textes.append("KO !" if q.pv <= 0 else "−%d" % (pv_avant - q.pv))
		elif q.pv > pv_avant:
			textes.append("+%d PV" % (q.pv - pv_avant))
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
	if not x.touche:
		_aide.text = "Cette attaque ne touche personne ici."
		return
	_aide.text = "Entrée : confirmer. Espace : revenir aux actions."
	if _visees_sous_curseur().size() > 1:
		_aide.text += " Tab ou molette : autre visée."


func _visees_sous_curseur() -> Array[int]:
	var r: Array[int] = []
	for i: int in _visees.size():
		if _grille.curseur in _visees[i].clic:
			r.append(i)
	return r


func _visee_suivante(pas: int) -> void:
	var possibles := _visees_sous_curseur()
	if not possibles.is_empty():
		_montrer_visee(possibles[posmod(possibles.find(_visee) + pas, possibles.size())])


## Se préparer, en un seul appui, là où le personnage se trouve.
func _attendre() -> void:
	_vues[_choisi].regarder(_sens_essai)
	_jouer_action(ActionCombat.preparer())


## Joue pour de bon le déplacement et l'action : fin du tour du personnage.
func _jouer_action(action: ActionCombat) -> void:
	phase = Phase.ANIMATION
	var p := combat.persos[_choisi]
	_menu.hide()
	_effacer_apercu()
	_grille.effacer_surlignage()
	_aide.text = ""
	combat.debuter(p)
	if not combat.fini:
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
			_choisir_action()
			_menu.actif = true
		Phase.ACTION:
			_choisir_case()
		Phase.DEPLACEMENT:
			if combat.a_jouer(0).size() > 1:
				_synchroniser()
				_attendre_joueur(_choisi)


## Tab : saute au prochain personnage du joueur qui n'a pas joué.
func _perso_suivant() -> void:
	var attente := combat.a_jouer(0)
	var actuel := combat.persos[_choisi] if phase == Phase.DEPLACEMENT else combat.occupant(_grille.curseur)
	var suivant := attente[(attente.find(actuel) + 1) % attente.size()]
	if phase != Phase.DEPLACEMENT:
		_deplacer_curseur(suivant.pos)
	elif suivant != actuel:
		_synchroniser()
		_choisir_perso(suivant.indice)


# --------------------------------------------------------------- entrées

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and phase != Phase.FIN:
		get_viewport().set_input_as_handled()
		_pause_combat.ouvrir()
		return
	if phase == Phase.ANIMATION or phase == Phase.FIN:
		return
	var souris := event as InputEventMouseMotion
	var bouton := event as InputEventMouseButton
	if souris != null:
		_deplacer_curseur(_grille.case_sous((make_input_local(event) as InputEventMouse).position))
	elif bouton != null and bouton.pressed:
		match bouton.button_index:
			MOUSE_BUTTON_LEFT when phase != Phase.ACTION:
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
	elif event.is_action_pressed("autre_visee"):
		if phase == Phase.VISEE:
			_visee_suivante(1)
		elif phase != Phase.ACTION:
			_perso_suivant()
	elif event.is_action_pressed("attendre"):
		if phase in [Phase.DEPLACEMENT, Phase.ACTION, Phase.VISEE]:
			_attendre()
	elif event.is_action_pressed("danger"):
		_danger_affiche = not _danger_affiche
		_survoler()
	else:
		for nom: String in DIRECTIONS:
			if event.is_action_pressed(nom, true):
				_diriger(DIRECTIONS[nom])


## Flèches et ZQSD, quand aucun bouton ne s'en est servi.
func _diriger(d: Vector2i) -> void:
	if phase == Phase.ACTION:
		if get_viewport().gui_get_focus_owner() == null:
			_menu.reprendre()
		return
	if _bouton_commencer.has_focus():
		if d == Vector2i.UP:
			_deplacer_curseur(Vector2i(combat.colonne_bord(0), combat.lignes - 1))
		return
	if not _grille.contient(_grille.curseur):
		# la souris est sortie de la grille : on repart du personnage
		_deplacer_curseur(combat.a_jouer(0)[0].pos if _choisi < 0 else _grille.case_choisie)
	elif phase == Phase.PLACEMENT and d == Vector2i.DOWN and _grille.curseur.y == combat.lignes - 1:
		_deplacer_curseur(NULLE_PART)
		_bouton_commencer.grab_focus()
	else:
		var c := _grille.curseur + d
		if _grille.contient(c):
			_deplacer_curseur(c)


func _deplacer_curseur(c: Vector2i) -> void:
	if c == _grille.curseur:
		return
	_grille.curseur = c
	_bouton_commencer.release_focus()
	_grille.queue_redraw()
	if phase == Phase.VISEE:
		_viser_sous_curseur()
	else:
		_survoler()


func _valider() -> void:
	var c := _grille.curseur
	if phase == Phase.ACTION:
		# le bouton sélectionné est grisé, sinon il aurait pris la touche
		_aide.text = "Impossible : il manque de l'énergie ou un objet."
		return
	if not _grille.contient(c):
		return
	match phase:
		Phase.PLACEMENT:
			_placer(c)
		Phase.PERSO:
			var p := combat.occupant(c)
			if p != null and p.camp == 0 and not p.a_joue:
				_choisir_perso(p.indice)
		Phase.DEPLACEMENT:
			var autre := combat.occupant(c)
			if _accessibles.has(c):
				_envisager(_typer(_accessibles[c][1]))
			elif autre != null and autre.camp == 0 and not autre.a_joue:
				_synchroniser()
				_choisir_perso(autre.indice)
			elif autre == null:
				_aide.text = "Impossible d'aller sur cette case."
		Phase.VISEE:
			if _visee < 0:
				_aide.text = "Hors de portée."
			elif not _visees[_visee].touche:
				_aide.text = "Cette attaque ne touche personne : choisis une autre cible."
			else:
				_jouer_action(_visees[_visee].action)


# --------------------------------------------------------------- consignes et zones ennemies

func _consigne() -> String:
	match phase:
		Phase.PLACEMENT:
			return "Choisis un personnage, puis sa case de départ. Commencer : descends sous la grille." \
				if _choisi < 0 else "Où placer %s ?" % combat.persos[_choisi].fiche.nom
		Phase.PERSO:
			return "Choisis un personnage. Tab : le suivant."
		Phase.DEPLACEMENT:
			return "%s : choisis une case bleue, ou sa propre case pour rester sur place." \
				% combat.persos[_choisi].fiche.nom
		Phase.ACTION:
			return "%s : choisis une action. Espace : revenir au déplacement." % combat.persos[_choisi].fiche.nom
	return ""


## Met à jour la consigne, et ce que l'ennemi sous le curseur (ou toute son équipe) peut atteindre.
func _survoler() -> void:
	_grille.zone_deplacement.clear()
	_grille.zone_danger.clear()
	_grille.queue_redraw()
	if phase == Phase.VISEE:
		return     # l'aperçu de l'attaque prend toute la place
	_aide.text = _consigne()
	var c := _grille.curseur
	if phase == Phase.DEPLACEMENT and _accessibles.has(c) and int(_accessibles[c][0]) > 0:
		_aide.text = "Ce chemin est dangereux (feu ou tir de couverture) : −%d PV." % int(_accessibles[c][0])
	var remplacant := combat.au_banc(c)
	if remplacant != null and _choisi < 0:
		_aide.text = "%s, sur le banc : %d PV, %d énergie. Entre si l'équipier au bord de cette ligne lui laisse sa place." % [
			remplacant.fiche.nom, remplacant.pv, remplacant.nrj]
		return
	var m := _au_tour_adverse()
	var survole := m.occupant(c)
	if survole != null and survole.camp == 1:
		_grille.zone_deplacement.assign(m.atteignables(survole).keys())
		_grille.zone_danger = _ia.zone_danger(m, survole)
		_aide.text = "%s : perd son prochain tour." % survole.fiche.nom if survole.fige > 0 else \
			"%s : en violet, ses déplacements possibles ; hachurées, les cases à sa portée." % survole.fiche.nom
	elif _danger_affiche:
		for e: PersoCombat in m.debout(1):
			for x: Vector2i in _ia.zone_danger(m, e):
				if not x in _grille.zone_danger:
					_grille.zone_danger.append(x)


## Copie du combat telle que l'ennemi la trouvera. Le personnage qui cherche encore sa case n'y est pas :
## il ne protège pas les cases derrière lui.
func _au_tour_adverse() -> MoteurCombat:
	var m := (_essai if phase == Phase.ACTION else combat).cloner()
	if phase == Phase.DEPLACEMENT:
		m.occupants.erase(m.persos[_choisi].pos)
	m.debut_camp(1)
	return m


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
		await get_tree().create_timer(duree, false).timeout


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
			vue.regarder(signi(e["vers"].x - e["de"].x))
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
		"sort":
			await vue.aller_a(_grille.point(e["vers"]))
		"soigne":
			vue.changer_pv(e["pv"])
			vue.flotter("+%d PV" % e["n"], VERT)
			await _pause(pause_coup)
		"annule":
			vue.flotter("%s annulé" % e["nom"], BLEU)
			await _pause(pause_coup)
		"declenche":
			_aide.text = "%s : %s" % [combat.persos[e["perso"]].fiche.nom, e["nom"]]
			vue.flotter(e["nom"], BLEU)
			_grille.cibles = _typer([e["case"]])
			_grille.queue_redraw()
			await _pause(pause_avant_coup)
			_grille.effacer_surlignage()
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
		"mur_fin":
			_retirer_mur(e["case"])
		"mur_degats":
			_vues_murs[e["case"]].encaisser(e["n"], e["pv"])
			await _pause(pause_coup)


func _montrer_action(vue: VuePerso, e: Dictionary) -> void:
	var action: ActionCombat = e["action"]
	var p := combat.persos[e["perso"]]
	var nom := "Se préparer" if action.type == ActionCombat.Type.PREPARER else "Quitter la posture"
	if action.type == ActionCombat.Type.SORTIR:
		nom = "laisse sa place à %s" % combat.persos[action.cible].fiche.nom
	if action.type == ActionCombat.Type.ATTAQUE:
		nom = action.variante.nom
	elif action.type == ActionCombat.Type.OBJET:
		nom = combat.donnees.objets[action.objet]["nom"]
	_aide.text = "%s : %s" % [p.fiche.nom, nom]
	_grille.cibles = e["cases"]
	_grille.queue_redraw()
	vue.regarder(action.sens(e["de"], e["cases"]))
	if p.camp == 1:
		await _pause(pause_avant_coup)
	if action.type == ActionCombat.Type.ATTAQUE:
		await vue.attaquer(action.variante.id)
	_grille.effacer_surlignage()


func _poser_mur(c: Vector2i) -> void:
	if _vues_murs.has(c):
		return
	var mur: VueMur = scene_mur.instantiate()
	mur.position = _grille.point(c)
	_acteurs.add_child(mur)
	_vues_murs[c] = mur
	if combat.murs.has(c):
		mur.actualiser(combat.murs[c])


func _retirer_mur(c: Vector2i) -> void:
	if _vues_murs.has(c):
		_vues_murs[c].queue_free()
		_vues_murs.erase(c)


func _synchroniser() -> void:
	for p: PersoCombat in combat.persos:
		if p.vivant():
			_vues[p.indice].position = _grille.point(p.pos)
			_vues[p.indice].actualiser(p, p.a_joue and p.camp == _camp and not p.au_banc)
		(_fiches.get_child(p.indice) as FicheCombattant).actualiser(p)
	_grille.effets.clear()
	for c: Vector2i in combat.effets:
		_grille.effets[c] = combat.effets[c].type
	for c: Vector2i in _vues_murs.keys():
		if not combat.murs.has(c):
			_retirer_mur(c)
	for c: Vector2i in combat.murs:
		_poser_mur(c)
		_vues_murs[c].actualiser(combat.murs[c])
	_grille.queue_redraw()
