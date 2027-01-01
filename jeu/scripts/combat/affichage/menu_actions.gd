class_name MenuActions
extends PanelContainer
## Actions du personnage qui joue : ses attaques, se préparer, les objets.

signal action_choisie(choix: Choix)
signal action_survolee(choix: Choix)

## Une entrée du menu.
class Choix:
	extends RefCounted
	var type: ActionCombat.Type
	var variante: VarianteAttaque
	var objet: String
	var nom: String
	var description: String
	var possible: bool


const TOUCHES: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0,
	KEY_MINUS, KEY_EQUAL]
const FORMES: Dictionary[String, String] = {
	"voisine": "case voisine", "croix": "les 4 cases autour", "colonne": "toute la colonne",
	"avant-arriere": "devant et derrière", "avant-cotes": "devant, au-dessus et en dessous",
	"ligne-voisine": "ligne voisine", "ligne": "en ligne",
	"charge": "fonce en ligne jusqu'au premier ennemi", "cloche": "en cloche"}

## Vrai quand les flèches parcourent le menu ; faux pendant la visée, où elles déplacent le curseur.
var actif: bool:
	set(valeur):
		actif = valeur
		for bouton: Button in _grille.get_children():
			bouton.focus_mode = Control.FOCUS_ALL if valeur else Control.FOCUS_NONE
		if valeur:
			reprendre()

var _choix: Array[Choix] = []
## Dernière entrée parcourue.
var _rang: int

const BOUTON := preload("res://scenes/combat/bouton_action.tscn")

@onready var _grille: GridContainer = %GrilleActions


func _ready() -> void:
	hide()


func montrer(m: MoteurCombat, p: PersoCombat) -> void:
	_choix.clear()
	for v: VarianteAttaque in p.fiche.variantes:
		var x := _ajouter(ActionCombat.Type.ATTAQUE, v.nom, _decrire(m, v),
			v.cout <= p.nrj and not (v.durable and p.forme != null))
		x.variante = v
	_ajouter(ActionCombat.Type.PREPARER, "Attendre",
		"R : se prépare et finit le tour tout de suite. Réduit un peu les dégâts reçus jusqu'à son prochain tour.", true)
	if p.forme != null:
		_ajouter(ActionCombat.Type.QUITTER, "Quitter la posture",
			"Finit le tour et met fin à : %s." % p.forme.nom, true)
	var q := m.remplacant(p, p.pos)
	if q != null:
		_ajouter(ActionCombat.Type.SORTIR, "Remplacer : " + q.fiche.nom,
			"%s (%d PV, %d énergie) entre ici et jouera au tour suivant." % [q.fiche.nom, q.pv, q.nrj], true)
	for id: String in m.donnees.objets:
		var o: Dictionary = m.donnees.objets[id]
		var effet := "+%d PV" % int(o["pv"]) if o.has("pv") else "+%d énergie" % int(o["energie"])
		var x := _ajouter(ActionCombat.Type.OBJET, o["nom"],
			"%s, sur soi ou un allié voisin. Objets restants pour l'équipe : %d." % [effet, m.objets[p.camp]],
			m.objets[p.camp] > 0)
		x.objet = id
	_remplir()
	_rang = 0
	show()
	actif = true


## Remet la sélection sur la dernière entrée parcourue.
func reprendre() -> void:
	(_grille.get_child(_rang) as Button).grab_focus()


func _ajouter(type: ActionCombat.Type, nom: String, description: String, possible: bool) -> Choix:
	var x := Choix.new()
	x.type = type
	x.nom = nom
	x.description = description
	x.possible = possible
	_choix.append(x)
	return x


func _remplir() -> void:
	for ancien: Node in _grille.get_children():
		ancien.free()
	for i: int in _choix.size():
		var x := _choix[i]
		var bouton := BOUTON.instantiate() as BoutonAction
		bouton.text = x.nom
		bouton.disabled = not x.possible
		if x.variante != null and x.variante.magique():
			bouton.cout = x.variante.cout
		bouton.pressed.connect(func() -> void:
			# sinon le même appui sur Entrée confirmerait aussi la visée qui s'ouvre
			get_viewport().set_input_as_handled()
			action_choisie.emit(x))
		bouton.focus_entered.connect(func() -> void:
			_rang = i
			action_survolee.emit(x))
		bouton.mouse_entered.connect(func() -> void:
			if actif:
				bouton.grab_focus()
			action_survolee.emit(x))
		_grille.add_child(bouton)
	_ajuster()


## Petits caractères si la grille ne tient pas dans le cadre.
func _ajuster() -> void:
	var voulu := _grille.get_combined_minimum_size()
	if voulu.x > size.x - 8.0 or _choix.size() > 3 * _grille.columns:
		for b: BoutonAction in _grille.get_children():
			b.serrer(true)


func _unhandled_key_input(event: InputEvent) -> void:
	var touche := event as InputEventKey
	if not visible or not touche.pressed or touche.echo:
		return
	var rang := TOUCHES.find(touche.physical_keycode)
	if rang >= 0 and rang < _choix.size() and _choix[rang].possible:
		get_viewport().set_input_as_handled()
		_rang = rang
		action_choisie.emit(_choix[rang])


func _decrire(m: MoteurCombat, v: VarianteAttaque) -> String:
	var parties: Array[String] = []
	match v.genre:
		"frappe":
			var forme := FORMES[v.forme]
			if v.forme.begins_with("ligne"):
				forme += ", toute la ligne" if v.portee == 0 else ", %d cases" % v.portee
				forme += ", s'arrête au premier touché" if v.direct else ", traverse"
			if v.elan > 0:
				forme = "avance d'une case si besoin, puis " + forme
			elif v.forme == "cloche":
				forme += ", de %d à %d cases" % [v.portee_min, v.portee]
			elif v.forme == "charge":
				forme += ", %d cases au plus" % v.portee
			if v.coups > 1:
				forme += ", %d coups" % v.coups
			parties.append("%d de base, %s" % [v.degats, forme])
			if v.poussee_cases > 0:
				parties.append("%s de %d" % ["attire" if v.poussee_sens == "attire" else "pousse", v.poussee_cases])
			if v.repli > 0:
				parties.append("recule de %d" % v.repli)
			if v.brise_mur:
				parties.append("brise les murs")
			if v.explosion:
				parties.append("explose autour")
			if v.fige > 0:
				parties.append("fige")
			for e: Dictionary in v.effets:
				parties.append("laisse : " + str(m.donnees.effets[e["type"]]["nom"]).to_lower()
					+ (", autour aussi" if e["ou"] == "croix" else ""))
			if v.touche_allies:
				parties.append("alliés compris")
		"posture":
			if v.esquive:
				parties.append("esquive la prochaine attaque")
			if v.reduction > 0.0:
				parties.append("−%d %% de dégâts reçus" % roundi(v.reduction * 100))
			if v.renvoi > 0.0:
				parties.append("renvoie %d %% au corps à corps" % roundi(v.renvoi * 100))
			if v.durable:
				parties.append("dure jusqu'à ce qu'on la quitte")
			if v.fait_mur:
				parties.append("arrête les tirs")
			if v.deplacement_max >= 0:
				parties.append("déplacement limité à %d" % v.deplacement_max)
			if v.rembourse_si_non_cible:
				parties.append("remboursé si personne ne le vise")
		"couverture":
			parties.append("prend les coups à la place de ses voisins")
		"murs":
			parties.append("mur de %d PV %s" % [v.mur_pv, "jusqu'à son prochain tour" \
				if v.mur_duree == MurCombat.JUSQU_AU_TOUR else "pendant %d tours" % v.mur_duree])
		"deplacement":
			parties.append("%s un allié ou soi-même de %d cases au plus" % [
				"transporte par les airs" if v.vol else "déplace", v.deplacement_cases])
		"case":
			for e: Dictionary in v.effets:
				var regle: Dictionary = m.donnees.effets[e["type"]]
				parties.append("%s sur une case, de %d à %d cases ; rend %d PV à l'allié qui y finit son tour" % [
					str(regle["nom"]).to_lower(), v.portee_min, v.portee, int(regle.get("soin_fin_tour", 0))])
		"attente":
			parties.append("%d de base sur le premier ennemi qui entre dans la ligne choisie" % v.degats)
		"differee":
			parties.append("%d de base au début de son prochain tour, annulé si elle est touchée avant" % v.degats)
			parties.append("de %d à %d cases" % [v.portee_min, v.portee])
		"fil":
			parties.append("%d de base, rejoint un ennemi déjà touché par elle, puis revient" % v.degats)
	return "%s : %s." % [v.nom, " ; ".join(parties)]
