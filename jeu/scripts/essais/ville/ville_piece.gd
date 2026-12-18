@tool
class_name VillePiece
extends Node3D
## Pièce vue de haut : sol, trois murs, porte au sud. Origine au centre du sol.

@export var taille: Vector2 = Vector2(8, 6)
@export var hauteur: float = 2.2
@export var mur: String = "wall_timber"
@export var teinte_mur: Color = Color.WHITE
@export var sol: String = "floor_wood_planks_wide"
@export var teinte_sol: Color = Color.WHITE
@export var couleur_lambris: Color = Color("5d4031")
@export var fenetres: int = 2
@export var fenetre: String = "window_square_divided"
@export var porte_x: float = 0.0


func _ready() -> void:
	VilleBatisseur.vider(self)
	var b := VilleBatisseur.new()
	var m := VilleMatieres.texture(mur)
	var uni := VilleMatieres.uni()
	var l := taille.x
	var p := taille.y
	b.dalle(VilleMatieres.sol(sol), 0, 0, 0, l, p, teinte_sol, taille)
	for cote: int in 3:
		var long := l if cote == 1 else p
		var d := p / 2 if cote == 1 else l / 2
		var r := Basis(Vector3.UP, PI / 2 - cote * PI / 2)
		b.repere = Transform3D(r, r * Vector3(0, 0, -d))
		b.panneau(m, 0, 0, 0, long, hauteur, teinte_mur, Vector2(long, hauteur))
		b.boite(uni, 0, 0, 0.02, long, 0.5, 0.05, couleur_lambris)
		b.boite(uni, 0, 0.5, 0.03, long, 0.05, 0.08, couleur_lambris.lightened(0.15))
		b.boite(uni, 0, hauteur, -0.1, long + 0.4, 0.12, 0.34, couleur_lambris.darkened(0.2))
		var n := int(long / 1.6)
		for i: int in n + 1:
			b.boite(uni, -long / 2 + long * i / n, 0, 0.02, 0.12, hauteur, 0.08, couleur_lambris.darkened(0.1))
		if cote == 1:
			for i: int in fenetres:
				var x := -l / 2 + l * (i + 0.5) / fenetres
				b.panneau(VilleMatieres.texture(fenetre), x, 0.95, 0.04, 0.7, 0.8)
				b.boite(uni, x, 0.88, 0.08, 0.84, 0.06, 0.16, couleur_lambris.lightened(0.2))
	b.repere = Transform3D.IDENTITY
	# seuil et murets au sud
	for s: int in [-1, 1]:
		var bout := s * l / 2
		var debut := porte_x + s * 0.5
		b.boite(uni, (bout + debut) / 2, 0, p / 2 + 0.06, absf(bout - debut), 0.22, 0.12, couleur_lambris.darkened(0.2))
	b.dalle(VilleMatieres.uni_sol(), porte_x, 0.015, p / 2 - 0.28, 0.9, 0.5, Color("7a3b35"))
	b.dalle(VilleMatieres.uni_sol(), porte_x, 0.0, p / 2 + 0.25, 1.0, 0.5, Color("e8c98a"))
	b.poser_dans(self, false)
	if Engine.is_editor_hint():
		return
	for s: int in [-1, 1]:
		VilleBatisseur.obstacle(self, Vector3(s * (l / 2 + 0.25), 1, 0), Vector3(0.5, 2, p + 1))
		VilleBatisseur.obstacle(self, Vector3(0, 1, s * (p / 2 + 0.25)), Vector3(l + 1, 2, 0.5))
