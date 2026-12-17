@tool
class_name VilleEscalier
extends Node3D
## Volée de marches qui peut partir en biais. L'origine est au milieu de la marche du bas ;
## l'escalier monte vers -Z.

@export var largeur: float = 10.0
@export var largeur_haut: float = 12.0
@export var longueur: float = 11.0
@export var hauteur: float = 2.0
## Décalage vers la droite entre le bas et le haut.
@export var biais: float = 0.0
@export var marches: int = 20
## Un palier toutes les n marches ; 0 : aucun.
@export var palier: int = 0
@export var garde_corps: bool = true


func _ready() -> void:
	construire()


func construire() -> void:
	VilleBatisseur.vider(self)
	var b := VilleBatisseur.new()
	var m := VilleMatieres.sol("floor_stone_sand_random")
	var paliers := 0 if palier <= 0 else (marches - 1) / palier
	var unites := marches + paliers * 4
	var pas := longueur / unites
	var u := 0
	var profil: Array[Vector2] = [Vector2(0, 0)]
	for i: int in marches:
		var long := 5 if palier > 0 and i > 0 and i % palier == 0 else 1
		var z0 := -u * pas
		var z1 := -(u + long) * pas
		var y := hauteur * (i + 1) / marches
		var t := (u + long * 0.5) / unites
		var x := biais * t
		var l := lerpf(largeur, largeur_haut, t)
		b.boite(m, x, 0, (z0 + z1) / 2, l, y, z0 - z1 + 0.01, Color(0.97, 0.95, 0.92))
		b.boite(VilleMatieres.uni_sol(), x, y - 0.03, z0 - 0.02, l + 0.02, 0.035, 0.08, Color("e6dccb"))
		u += long
		profil.append(Vector2(z1, y))
	if garde_corps:
		for s: int in [-1, 1]:
			var n := 9
			for i: int in n:
				var t := (i + 0.5) / n
				var l := lerpf(largeur, largeur_haut, t)
				var y := hauteur * t
				b.boite(VilleMatieres.texture("wall_stone"), biais * t + s * (l / 2 + 0.2), 0, -longueur * t, 0.4, y + 0.55, longueur / n + 0.02, Color(0.95, 0.92, 0.88))
				b.boite(VilleMatieres.uni(), biais * t + s * (l / 2 + 0.2), y + 0.55, -longueur * t, 0.52, 0.08, longueur / n + 0.02, Color("d8cebd"))
			# un seul mur invisible, en biais, pour ne laisser aucun passage entre les piliers
			var bas := Vector3(s * (largeur / 2 + 0.2), 1.0, 0.1)
			var haut := Vector3(biais + s * (largeur_haut / 2 + 0.2), 1.0, -longueur - 0.1)
			var mur := StaticBody3D.new()
			var plan := CollisionShape3D.new()
			var pave := BoxShape3D.new()
			pave.size = Vector3(0.4, hauteur + 4.0, bas.distance_to(haut))
			plan.shape = pave
			mur.add_child(plan)
			mur.transform = Transform3D(Basis.looking_at(haut - bas), (bas + haut) / 2)
			add_child(mur, false, Node.INTERNAL_MODE_BACK)
	b.poser_dans(self)
	if Engine.is_editor_hint():
		return
	# pente invisible sous les pieds
	var corps := StaticBody3D.new()
	corps.collision_layer = 2
	for i: int in profil.size() - 1:
		var a := profil[i]
		var c := profil[i + 1]
		var t := absf(a.x + c.x) / 2 / longueur
		var l := lerpf(largeur, largeur_haut, t) + 1.0
		var forme := CollisionShape3D.new()
		var boite := BoxShape3D.new()
		boite.size = Vector3(l, 0.3, a.x - c.x + 0.02)
		forme.shape = boite
		forme.position = Vector3(biais * t, c.y - 0.15, (a.x + c.x) / 2)
		corps.add_child(forme)
	add_child(corps, false, Node.INTERNAL_MODE_BACK)
