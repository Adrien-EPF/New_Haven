@tool
class_name DeepwellAttelage
extends Node3D
## Calèche qui suit un circuit en boucle et s'arrête si Maewa, un habitant ou un autre attelage
## est devant elle. Le cheval est provisoire : il sera remplacé par un sprite.

## Circuit (x, z), parcouru dans l'ordre puis repris au début.
@export var circuit: PackedVector2Array = PackedVector2Array([Vector2(0, 0), Vector2(10, 0), Vector2(10, 2), Vector2(0, 2)])
## Point du circuit d'où part l'attelage.
@export var depart: int = 0
@export var vitesse: float = 1.5
@export var couleur: Color = Color("7a2c2c")
## Impaire : cheval bai ; paire : cheval gris.
@export var graine: int = 1

const DEVANT := 2.9
const DEMI_LARGEUR := 0.62

var _but: int
var _allure: float
var _temps: float
var _joueur: Node3D
var _caisse: VilleAccessoire


func _ready() -> void:
	add_to_group("deepwell_attelage")
	_caisse = VilleAccessoire.new()
	_caisse.type = "caleche"
	_caisse.couleur = couleur
	_caisse.graine = graine
	_caisse.solide = false
	add_child(_caisse, false, Node.INTERNAL_MODE_BACK)
	if Engine.is_editor_hint() or circuit.size() < 2:
		return
	var p := circuit[depart % circuit.size()]
	position = Vector3(p.x, 0, p.y)
	_but = (depart + 1) % circuit.size()
	var d := circuit[_but] - p
	rotation.y = atan2(d.x, d.y)
	var corps := AnimatableBody3D.new()
	corps.sync_to_physics = false
	var forme := CollisionShape3D.new()
	var boite := BoxShape3D.new()
	boite.size = Vector3(0.8, 1.2, 2.5)
	forme.shape = boite
	forme.position = Vector3(0, 0.6, 0.3)
	corps.add_child(forme)
	add_child(corps, false, Node.INTERNAL_MODE_BACK)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or circuit.size() < 2:
		return
	var voulue := 0.0 if _gene() else vitesse
	_allure = move_toward(_allure, voulue, delta * (6.0 if voulue < _allure else 0.9))
	var reste := _allure * delta
	while reste > 0.0:
		var p := circuit[_but]
		var d := Vector3(p.x, 0, p.y) - position
		if d.length() > reste:
			position += d.normalized() * reste
			break
		reste -= d.length()
		position = Vector3(p.x, 0, p.y)
		_but = (_but + 1) % circuit.size()
	# l'avant se tourne vers un point un peu plus loin : virages arrondis
	var loin := _plus_loin(0.7) - Vector2(position.x, position.z)
	if _allure > 0.05 and loin.length() > 0.05:
		rotation.y = lerp_angle(rotation.y, atan2(loin.x, loin.y), 1.0 - exp(-5.0 * delta))
	_temps += _allure * delta
	_caisse.position.y = absf(sin(_temps * 5.0)) * 0.018


func _plus_loin(distance: float) -> Vector2:
	var ici := Vector2(position.x, position.z)
	var k := _but
	for i: int in circuit.size():
		var d := circuit[k] - ici
		if d.length() >= distance:
			return ici + d.normalized() * distance
		distance -= d.length()
		ici = circuit[k]
		k = (k + 1) % circuit.size()
	return ici


func _gene() -> bool:
	if _joueur == null:
		_joueur = get_tree().get_first_node_in_group("ville_joueur") as Node3D
	if _joueur != null and _devant(_joueur.global_position, DEVANT):
		return true
	for n: Node in get_tree().get_nodes_in_group("ville_interactif"):
		if n is VillePnj and _devant((n as Node3D).global_position, DEVANT - 0.4):
			return true
	for n: Node in get_tree().get_nodes_in_group("deepwell_attelage"):
		if n != self and _devant((n as Node3D).global_position, DEVANT + 1.4):
			return true
	return false


func _devant(ou: Vector3, portee: float) -> bool:
	var p := to_local(ou)
	return absf(p.x) < DEMI_LARGEUR and p.z > 0.2 and p.z < portee
