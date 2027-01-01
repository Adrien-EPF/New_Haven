@tool
class_name VilleTram
extends Node3D
## Tramway à Lumérite : fait l'aller-retour entre deux bornes et s'arrête si Maewa est devant.

@export var x_est: float = 54.0
@export var x_ouest: float = -27.0
@export var vitesse: float = 3.2
@export var arret: float = 6.0

var _sens: int = -1
var _attente: float = 2.0
var _allure: float
var _joueur: Node3D


func _ready() -> void:
	var b := VilleBatisseur.new()
	var uni := VilleMatieres.uni()
	var lueur := VilleMatieres.lueur()
	var bleu := Color("31557c")
	var creme := Color("e8dcc0")
	b.boite(uni, 0, 0.1, 0, 3.6, 0.14, 0.86, Color("2a2c36"))
	b.boite(uni, 0, 0.24, 0, 4.0, 0.42, 0.96, bleu)
	b.boite(uni, 0, 0.62, 0, 4.04, 0.05, 1.0, Color("c79a4b"))
	b.boite(uni, 0, 0.67, 0, 3.9, 0.5, 0.9, creme)
	b.boite(uni, 0, 1.17, 0, 4.1, 0.08, 1.04, bleu.darkened(0.2))
	b.boite(uni, 0, 1.25, 0, 2.9, 0.14, 0.6, creme.darkened(0.15))
	b.boite(uni, 0, 1.39, 0, 0.08, 0.34, 0.08, Color("2a2c36"))
	for s: int in [-1, 1]:
		for i: int in 6:
			b.boite(lueur, -1.5 + i * 0.6, 0.74, s * 0.452, 0.44, 0.34, 0.01, Color("ffe2a0"))
		b.boite(lueur, s * 1.955, 0.74, 0, 0.01, 0.34, 0.6, Color("ffe2a0"))
		b.boite(lueur, s * 2.01, 0.36, 0, 0.04, 0.14, 0.16, VilleAtelier.C_LUMERITE)
		for i: int in [-1, 1]:
			b.repere = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(i * 1.2, 0.15, s * 0.42))
			b.cylindre(uni, 0, -0.03, 0, 0.15, 0.15, 0.06, Color("5a5d6a"), 10)
			b.repere = Transform3D.IDENTITY
	b.poser_dans(self)
	for s: int in [-1, 1]:
		var t := Label3D.new()
		t.text = "PLACE  ·  OLD PARK"
		t.font_size = 32
		t.pixel_size = 0.005
		t.modulate = Color("f2cf6b")
		t.outline_size = 0
		t.position = Vector3(0, 0.44, s * 0.49)
		t.rotation.y = 0.0 if s > 0 else PI
		add_child(t, false, Node.INTERNAL_MODE_BACK)
	if Engine.is_editor_hint():
		return
	var corps := AnimatableBody3D.new()
	corps.sync_to_physics = false
	var forme := CollisionShape3D.new()
	var boite := BoxShape3D.new()
	boite.size = Vector3(4.0, 1.4, 0.9)
	forme.shape = boite
	forme.position.y = 0.7
	corps.add_child(forme)
	add_child(corps)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _joueur == null:
		_joueur = get_tree().get_first_node_in_group("ville_joueur") as Node3D
	var voulue := vitesse
	if _attente > 0.0:
		_attente -= delta
		voulue = 0.0
	if _joueur != null:
		var d := _joueur.global_position - global_position
		if absf(d.z) < 0.95 and d.x * _sens > -2.2 and d.x * _sens < 4.6:
			voulue = 0.0
	_allure = move_toward(_allure, voulue, delta * (9.0 if voulue < _allure else 1.6))
	position.x += _allure * _sens * delta
	if (_sens < 0 and position.x <= x_ouest) or (_sens > 0 and position.x >= x_est):
		_sens = -_sens
		_attente = arret
		_allure = 0.0
