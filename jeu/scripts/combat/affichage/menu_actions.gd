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
	"voisine": "case voisine", "croix": "les 4 cases autour", "colonne": "les 3 cases de la colonne",
	"avant-arriere": "devant et derrière", "avant-cotes": "devant, au-dessus et en dessous",
	"ligne-voisine": "ligne voisine", "ligne": "en ligne"}

var _choix: Array[Choix] = []

@onready var _grille: GridContainer = %GrilleActions


func _ready() -> void:
	hide()


func montrer(m: MoteurCombat, p: PersoCombat) -> void:
	_choix.clear()
	for v: VarianteAttaque in p.fiche.variantes:
		var x := _ajouter(ActionCombat.Type.ATTAQUE, v.nom, _decrire(m, v), v.cout <= p.nrj)
		x.variante = v
	_ajouter(ActionCombat.Type.PREPARER, "Se préparer",
		"Réduit un peu les dégâts reçus jusqu'à son prochain tour.", true)
	for id: String in m.donnees.objets:
		var o: Dictionary = m.donnees.objets[id]
		var effet := "+%d PV" % int(o["pv"]) if o.has("pv") else "+%d énergie" % int(o["energie"])
		var x := _ajouter(ActionCombat.Type.OBJET, o["nom"],
			"%s, sur soi ou un allié voisin. Objets restants pour l'équipe : %d." % [effet, m.objets[p.camp]],
			m.objets[p.camp] > 0)
		x.objet = id
	_remplir()
	show()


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
	for x: Choix in _choix:
		var bouton := Button.new()
		bouton.text = x.nom
		bouton.alignment = HORIZONTAL_ALIGNMENT_LEFT
		bouton.focus_mode = Control.FOCUS_NONE
		bouton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bouton.clip_text = true
		bouton.disabled = not x.possible
		if x.variante != null and x.variante.magique():
			bouton.text += "  [%d]" % x.variante.cout
			bouton.add_theme_color_override("font_color", Color("cdb3ff"))
		bouton.pressed.connect(func() -> void: action_choisie.emit(x))
		bouton.mouse_entered.connect(func() -> void: action_survolee.emit(x))
		_grille.add_child(bouton)


func _unhandled_key_input(event: InputEvent) -> void:
	var touche := event as InputEventKey
	if not visible or not touche.pressed or touche.echo:
		return
	var rang := TOUCHES.find(touche.physical_keycode)
	if rang >= 0 and rang < _choix.size() and _choix[rang].possible:
		get_viewport().set_input_as_handled()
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
			parties.append("%d de base, %s" % [v.degats, forme])
			if v.poussee_cases > 0:
				parties.append("pousse de %d" % v.poussee_cases)
			if v.explosion:
				parties.append("explose autour")
			if v.fige > 0:
				parties.append("fige")
			for e: Dictionary in v.effets:
				parties.append("laisse : " + str(m.donnees.effets[e["type"]]["nom"]).to_lower())
			if v.touche_allies:
				parties.append("touche aussi les alliés")
		"posture":
			if v.esquive:
				parties.append("esquive la prochaine attaque")
			if v.reduction > 0.0:
				parties.append("−%d %% de dégâts reçus" % roundi(v.reduction * 100))
			if v.renvoi > 0.0:
				parties.append("renvoie %d %% au corps à corps" % roundi(v.renvoi * 100))
			if v.rembourse_si_non_cible:
				parties.append("remboursé si personne ne le vise")
		"couverture":
			parties.append("prend les coups à la place de ses voisins")
		"murs":
			parties.append("bloc de %d PV pendant %d tours" % [v.mur_pv, v.mur_duree])
		"deplacement":
			parties.append("déplace un allié ou soi-même de %d cases au plus" % v.deplacement_cases)
	return "%s : %s." % [v.nom, " ; ".join(parties)]
