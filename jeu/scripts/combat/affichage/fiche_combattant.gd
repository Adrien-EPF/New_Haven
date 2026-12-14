class_name FicheCombattant
extends PanelContainer
## État chiffré d'un combattant, en haut de l'écran.

var choisie: bool:
	set(valeur):
		choisie = valeur
		self_modulate = Color(1.6, 1.5, 1.0) if valeur else Color.WHITE

@onready var _nom: Label = %Nom
@onready var _etat: Label = %Etat
@onready var _pv: ProgressBar = %Pv
@onready var _texte_pv: Label = %TextePv
@onready var _nrj: ProgressBar = %Energie
@onready var _texte_nrj: Label = %TexteEnergie


func preparer(p: PersoCombat) -> void:
	_nom.text = p.fiche.nom
	_nom.add_theme_color_override("font_color", Color("a9ceff") if p.camp == 0 else Color("ffb59e"))
	_pv.max_value = p.pvmax
	_nrj.max_value = p.nrjmax
	actualiser(p)


func actualiser(p: PersoCombat) -> void:
	_pv.value = p.pv
	_texte_pv.text = "%d / %d PV" % [p.pv, p.pvmax]
	_nrj.value = p.nrj
	_texte_nrj.text = "%d / %d én." % [p.nrj, p.nrjmax]
	_etat.text = VuePerso.etat_de(p) if p.vivant() else "KO"
	modulate.a = 1.0 if p.vivant() else 0.5
