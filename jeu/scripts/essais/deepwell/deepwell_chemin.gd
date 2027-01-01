@tool
class_name DeepwellChemin
extends VilleSol
## Tout le terrain où l'on marche, d'un seul tenant : sol clair, bord net, et un mur invisible
## le long du contour. Pour changer un chemin, déplacer les points de « contour ».

## Désactive les murs invisibles, pour se promener partout pendant un essai.
@export var ferme: bool = true


func construire() -> void:
	super()
	if not ferme or Engine.is_editor_hint() or contour.size() < 3:
		return
	var corps := StaticBody3D.new()
	for i: int in contour.size():
		var p := contour[i]
		var q := contour[(i + 1) % contour.size()]
		var d := q - p
		var boite := BoxShape3D.new()
		boite.size = Vector3(d.length() + 0.1, 3.0, 0.1)
		var forme := CollisionShape3D.new()
		forme.shape = boite
		forme.transform = Transform3D(Basis(Vector3.UP, -d.angle()), Vector3((p.x + q.x) / 2, 1.5, (p.y + q.y) / 2))
		corps.add_child(forme)
	add_child(corps, false, Node.INTERNAL_MODE_BACK)
