class_name ListePlacement
extends PanelContainer
## Équipe du joueur pendant le placement : on y choisit qui poser, ou qui déplacer.

signal perso_choisi(indice: int)

## Vrai quand les flèches parcourent la liste ; faux quand elles déplacent le curseur sur la grille.
var actif: bool:
	set(valeur):
		actif = valeur
		for bouton: Button in _grille.get_children():
			bouton.focus_mode = Control.FOCUS_ALL if valeur else Control.FOCUS_NONE

## Dernier personnage parcouru.
var _rang: int

@onready var _grille: GridContainer = %GrillePlacement


func _ready() -> void:
	hide()


func preparer(equipe: Array[PersoCombat]) -> void:
	for p: PersoCombat in equipe:
		var bouton := Button.new()
		bouton.alignment = HORIZONTAL_ALIGNMENT_LEFT
		bouton.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
		bouton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bouton.clip_text = true
		bouton.pressed.connect(func() -> void:
			# sinon le même appui sur Entrée poserait aussi le personnage
			get_viewport().set_input_as_handled()
			perso_choisi.emit(p.indice))
		bouton.focus_entered.connect(func() -> void: _rang = bouton.get_index())
		bouton.mouse_entered.connect(func() -> void:
			if actif:
				bouton.grab_focus())
		_grille.add_child(bouton)


## `a_placer` : indices de ceux qui n'ont pas encore de case.
func actualiser(equipe: Array[PersoCombat], a_placer: Array[int]) -> void:
	for i: int in equipe.size():
		var p := equipe[i]
		var bouton := _grille.get_child(i) as Button
		var place := p.indice not in a_placer
		bouton.text = p.fiche.nom
		if place:
			bouton.text += "  (banc)" if p.au_banc else "  (terrain)"
		bouton.modulate.a = 0.6 if place else 1.0


## Sélectionne ce rang, ou le dernier parcouru.
func reprendre(rang: int = -1) -> void:
	(_grille.get_child(_rang if rang < 0 else rang) as Button).grab_focus()
