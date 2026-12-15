class_name VuePerso
extends Node2D
## Un combattant à l'écran, les pieds sur l'origine du nœud. Ne connaît aucune règle.
## Une planche assets/combat/<id>/<attaque>.png est jouée si elle existe, sinon attaque.png, sinon rien :
## plusieurs personnages n'ont qu'une image fixe pour l'instant. Avec `icone`, un simple pion.

const COTE := 96

@export var images_par_seconde: float = 10.0
@export var duree_pas: float = 0.18
## Moment où le coup porte, en fraction de l'animation d'attaque.
@export_range(0.0, 1.0) var moment_impact: float = 0.5

## Côté regardé : 1 à droite, -1 à gauche.
var sens: int = 1

var _ko: bool
## Planche gardée au repos tant que dure une posture (Forme de pierre), vide sinon.
var _pose: String
var _trajet: Tween

@onready var _sprite: AnimatedSprite2D = $Sprite
@onready var _silhouette: Silhouette = $Silhouette
@onready var _icone: IconePerso = $Icone
@onready var _barres: BarresPerso = $Barres
@onready var _apercu: Label = $Apercu
@onready var _etat: Label = $Etat


func preparer(p: PersoCombat, icone: bool = false) -> void:
	var noms: Array[String] = ["repos", "marche", "attaque", "coup_recu", "ko", "fixe"]
	for v: VarianteAttaque in p.fiche.variantes:
		noms.append(_nom_planche(v.id))
	if not icone:
		_sprite.sprite_frames = Planches.animations("combat/" + p.fiche.id, noms, COTE, images_par_seconde)
	regarder(1 if p.camp == 0 else -1)
	_sprite.visible = _sprite.sprite_frames != null
	_silhouette.visible = not _sprite.visible and not icone
	_silhouette.couleur = Planches.couleur(p.fiche.id)
	_icone.visible = icone
	_icone.id = p.fiche.id
	_icone.couleur = Planches.couleur(p.fiche.id)
	_barres.couleur = Color("6fb1ff") if p.camp == 0 else Color("ff8a6a")
	_sprite.animation_finished.connect(_au_repos)
	actualiser(p)
	_au_repos()


## Recopie l'état exact du moteur. `attend` : il a déjà joué pendant le tour en cours de son camp.
func actualiser(p: PersoCombat, attend: bool = false) -> void:
	_barres.actualiser(p.pv, p.pvmax, p.nrj, p.nrjmax)
	_etat.text = etat_de(p)
	var nommer := _icone.visible and _etat.text == ""     # un pion sans état affiche son nom
	if nommer:
		_etat.text = p.fiche.nom
	_etat.add_theme_color_override("font_color", Color("ffb59e") if nommer else Color(0.75, 1, 0.75))
	_sprite.modulate.a = 0.6 if attend else 1.0
	_silhouette.modulate.a = _sprite.modulate.a
	_icone.modulate.a = _sprite.modulate.a
	var pose := "" if p.forme == null else _nom_planche(p.forme.id)
	if pose != _pose:
		_pose = pose
		_au_repos()


static func etat_de(p: PersoCombat) -> String:
	if p.fige > 0:
		return "Figé"
	if p.posture != null:
		return p.posture.nom
	if p.couvre:
		return "Couverture"
	if p.attente != null:
		return "Vise la ligne %d" % (p.attente_ligne + 1)
	if p.differee != null:
		return "Cercle lancé"
	if p.forme != null:
		return p.forme.nom
	return "Prêt" if p.prepare else ""


func changer_pv(pv: int) -> void:
	_barres.pv = pv


## Se tourne vers la droite (1) ou la gauche (-1) ; 0 ne change rien.
func regarder(un_sens: int) -> void:
	if un_sens != 0:
		sens = un_sens
		_sprite.flip_h = sens < 0
		_icone.sens = sens


func aller_a(destination: Vector2, marche: bool = true) -> void:
	if marche:
		_jouer("marche")
	elif _sprite.animation == &"marche":
		_au_repos()
	if _trajet != null:
		_trajet.kill()
	_trajet = create_tween()
	_trajet.tween_property(self, "position", destination, duree_pas)
	await _trajet.finished
	if marche and _sprite.animation == &"marche":
		_au_repos()


## Lance l'animation d'une attaque et rend la main quand le coup porte.
func attaquer(id_attaque: String) -> void:
	var nom := _nom_planche(id_attaque)
	if not _jouer(nom) and not _jouer("attaque"):
		return
	var duree := _sprite.sprite_frames.get_frame_count(_sprite.animation) / images_par_seconde
	await get_tree().create_timer(duree * moment_impact, false).timeout


func encaisser() -> void:
	_jouer("coup_recu")
	var tween := create_tween()
	_teinter(Color(1.0, 0.45, 0.4))
	tween.tween_callback(_teinter.bind(Color.WHITE)).set_delay(0.18)


func _teinter(couleur: Color) -> void:
	_sprite.self_modulate = couleur
	_silhouette.self_modulate = couleur
	_icone.self_modulate = couleur


func tomber() -> void:
	_ko = true
	z_index = -1     # sous les combattants debout qui passent sur sa case
	_barres.hide()
	_etat.text = ""
	if _jouer("ko"):
		create_tween().tween_property(self, "modulate", Color(0.7, 0.7, 0.75, 0.6), 0.4).set_delay(0.8)
	else:
		create_tween().tween_property(self, "modulate", Color(0.5, 0.5, 0.55, 0.35), 0.4)


## Conséquence prévue de l'action visée, au-dessus de la tête. Texte vide : rien.
func montrer_apercu(texte: String, couleur: Color = Color.WHITE) -> void:
	_apercu.text = texte
	_apercu.add_theme_color_override("font_color", couleur)


## Nombre ou mot qui s'envole et disparaît.
func flotter(texte: String, couleur: Color) -> void:
	var label: Label = _apercu.duplicate()
	label.text = texte
	label.add_theme_color_override("font_color", couleur)
	add_child(label)
	var tween := create_tween()
	tween.tween_property(label, "position:y", label.position.y - 16, 0.7)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.3).set_delay(0.4)
	tween.tween_callback(label.queue_free)


func _au_repos() -> void:
	if _ko or (_pose != "" and (_sprite.animation == _pose or _jouer(_pose))):
		return
	if not _jouer("repos"):
		_jouer("fixe")


func _jouer(nom: String) -> bool:
	if _sprite.sprite_frames == null or not _sprite.sprite_frames.has_animation(nom):
		return false
	_sprite.play(nom)
	return true


static func _nom_planche(id_attaque: String) -> String:
	return id_attaque.replace("-", "_")
