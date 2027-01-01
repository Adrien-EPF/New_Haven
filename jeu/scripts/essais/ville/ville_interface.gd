class_name VilleInterface
extends CanvasLayer
## Tout ce qui s'affiche par-dessus la ville : nom du quartier, bourse, invite, discussions,
## boutique, sac, plan et aide.

signal _ferme

var agir: Callable:
	set(v):
		agir = v
		_boite.agir = v

var _articles: Array
var _tween_lieu: Tween
var _tween_avis: Tween

@onready var _boite: VilleBoite = %BoiteDialogue
@onready var _lieu: Label = %Lieu
@onready var _cadre_lieu: Control = %CadreLieu
@onready var _bourse: Label = %Bourse
@onready var _invite: Label = %Invite
@onready var _cadre_invite: Control = %CadreInvite
@onready var _avis: Label = %Avis
@onready var _cadre_avis: Control = %CadreAvis
@onready var _voile: ColorRect = %Voile
@onready var _aide: Control = %Aide
@onready var _plan: Control = %Plan
@onready var _dessin: VillePlan = %Dessin
@onready var _panneau: Control = %Panneau
@onready var _titre: Label = %Titre
@onready var _liste: VBoxContainer = %Liste
@onready var _detail: Label = %Detail


func _ready() -> void:
	for c: Control in [_aide, _plan, _panneau, _cadre_invite]:
		c.hide()
	_cadre_lieu.modulate.a = 0.0
	_cadre_avis.modulate.a = 0.0
	_voile.show()
	actualiser()


func _unhandled_input(event: InputEvent) -> void:
	if not (_aide.visible or _plan.visible or _panneau.visible):
		return
	var clic := event as InputEventMouseButton
	var clique := clic != null and clic.pressed and not _panneau.visible
	var touche := event as InputEventKey
	var raccourci := touche != null and touche.pressed and not touche.echo and touche.keycode in [KEY_M, KEY_I]
	if clique or raccourci or event.is_action_pressed("annuler") or event.is_action_pressed("pause") or event.is_action_pressed("valider"):
		get_viewport().set_input_as_handled()
		_ferme.emit()


func actualiser() -> void:
	_bourse.text = "%d c." % VilleEtat.argent


func annoncer(nom: String) -> void:
	if nom == "":
		return
	if _tween_lieu != null:
		_tween_lieu.kill()
	_lieu.text = nom
	_recadrer(_cadre_lieu)
	_tween_lieu = create_tween()
	_tween_lieu.tween_property(_cadre_lieu, "modulate:a", 1.0, 0.35)
	_tween_lieu.tween_interval(2.2)
	_tween_lieu.tween_property(_cadre_lieu, "modulate:a", 0.0, 0.7)


func prevenir(texte: String) -> void:
	if _tween_avis != null:
		_tween_avis.kill()
	_avis.text = texte
	_recadrer(_cadre_avis)
	_cadre_avis.modulate.a = 1.0
	_tween_avis = create_tween()
	_tween_avis.tween_interval(1.8)
	_tween_avis.tween_property(_cadre_avis, "modulate:a", 0.0, 0.5)


## Remet un cadre à la taille de son texte, autour de son point d'attache.
func _recadrer(cadre: Control) -> void:
	var l := cadre.get_combined_minimum_size().x
	var milieu := cadre.grow_horizontal == Control.GROW_DIRECTION_BOTH
	var attache := 320.0 if milieu else 634.0
	cadre.reset_size()
	cadre.position.x = roundf(attache - (l / 2 if milieu else l))


## Geste possible, affiché sous le point donné (les pieds de Maewa).
func inviter(texte: String, ou: Vector2) -> void:
	_cadre_invite.visible = texte != ""
	if texte == "":
		return
	_invite.text = "Entrée  ·  " + texte
	_cadre_invite.reset_size()
	var t := _cadre_invite.size
	_cadre_invite.position = Vector2(clampf(ou.x - t.x / 2, 4, 636 - t.x), clampf(ou.y + 10, 24, 356 - t.y)).round()


func eclairer() -> void:
	_voile.color.a = 1.0
	create_tween().tween_property(_voile, "color:a", 0.0, 0.45)


func obscurcir() -> void:
	var t := create_tween()
	t.tween_property(_voile, "color:a", 1.0, 0.25)
	await t.finished


func discuter(lignes: Array, nom: String, portrait: Texture2D) -> String:
	_cadre_invite.hide()
	return await _boite.discuter(lignes, nom, portrait)


func ouvrir_aide() -> void:
	await _montrer(_aide)


func ouvrir_plan(joueur: Node3D, _arbre: SceneTree) -> void:
	_dessin.joueur = joueur
	await _montrer(_plan)


func _montrer(quoi: Control) -> void:
	_cadre_invite.hide()
	quoi.show()
	await _ferme
	quoi.hide()


func ouvrir_sac() -> void:
	_titre.text = "Sac de Maewa"
	var contenu: Array = []
	for objet: String in VilleEtat.sac:
		contenu.append({"nom": objet, "quantite": VilleEtat.sac[objet], "texte": ""})
	_remplir(contenu, false)
	_detail.text = "Le sac est vide." if contenu.is_empty() else "%d couronnes en poche." % VilleEtat.argent
	await _montrer(_panneau)


func ouvrir_boutique(boutique: Dictionary) -> void:
	_titre.text = boutique["titre"]
	_remplir(boutique["articles"], true)
	await _montrer(_panneau)


func _remplir(articles: Array, vente: bool) -> void:
	_articles = articles
	for enfant: Node in _liste.get_children():
		_liste.remove_child(enfant)
		enfant.queue_free()
	for i: int in articles.size():
		var a: Dictionary = articles[i]
		var bouton := Button.new()
		bouton.alignment = HORIZONTAL_ALIGNMENT_LEFT
		bouton.text = "%s   %d c." % [a["nom"], a["prix"]] if vente else "%s   × %d" % [a["nom"], a["quantite"]]
		bouton.focus_entered.connect(_decrire.bind(i, vente))
		bouton.mouse_entered.connect(bouton.grab_focus)
		bouton.pressed.connect(_acheter.bind(i) if vente else _ferme.emit)
		_liste.add_child(bouton)
	var quitter := Button.new()
	quitter.text = "Fermer"
	quitter.alignment = HORIZONTAL_ALIGNMENT_LEFT
	quitter.pressed.connect(_ferme.emit)
	_liste.add_child(quitter)
	(_liste.get_child(0) as Button).grab_focus.call_deferred()


func _decrire(i: int, vente: bool) -> void:
	var a: Dictionary = _articles[i]
	_detail.text = a["texte"]
	if vente:
		_detail.text += "\n\nEn poche : %d c.   Dans le sac : %d" % [VilleEtat.argent, VilleEtat.sac.get(a["nom"], 0)]


func _acheter(i: int) -> void:
	var a: Dictionary = _articles[i]
	var prix := int(a["prix"])
	if VilleEtat.argent < prix:
		_detail.text = "Il manque %d couronnes." % (prix - VilleEtat.argent)
		return
	VilleEtat.argent -= prix
	if not a.get("sur_place", false):
		VilleEtat.ajouter(a["nom"])
	prevenir("%s : − %d c." % [a["nom"], prix])
	actualiser()
	_decrire(i, true)
