class_name FicheCombattant
extends PanelContainer
## État chiffré d'un combattant, en haut de l'écran.

## Nombres seuls, sans maximum ni état : pour les combats à beaucoup de personnages.
@export var compacte: bool

var choisie: bool:
	set(valeur):
		choisie = valeur
		var cadre := "Serre" if compacte else "Ligne"
		theme_type_variation = cadre + "Choisie" if valeur else cadre

@onready var _nom: Label = %Nom
@onready var _etat: Label = %Etat
@onready var _pv: JaugeInterface = %Pv
@onready var _texte_pv: Label = %TextePv
@onready var _nrj: JaugeInterface = %Energie
## Fiche compacte seulement : ailleurs, les cristaux se comptent.
@onready var _texte_nrj: Label = get_node_or_null("%TexteEnergie")


func preparer(p: PersoCombat) -> void:
	_nom.text = p.fiche.nom
	_nom.add_theme_color_override("font_color", get_theme_color("allie" if p.camp == 0 else "adverse", "Camp"))
	_pv.maximum = p.pvmax
	_nrj.maximum = p.nrjmax
	actualiser(p)


func actualiser(p: PersoCombat) -> void:
	_pv.valeur = p.pv
	_texte_pv.text = str(p.pv) if compacte else "%d / %d" % [p.pv, p.pvmax]
	_nrj.valeur = p.nrj
	if _texte_nrj != null:
		_texte_nrj.text = str(p.nrj)
	_etat.text = VuePerso.etat_de(p) if p.vivant() else "KO"
	modulate.a = 0.4 if not p.vivant() else (0.7 if p.au_banc else 1.0)
