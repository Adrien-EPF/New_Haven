extends Node
## Photographie une carte depuis plusieurs endroits, pour la vérifier sans y jouer.
## godot --path jeu res://tests/captures_carte.tscn -- <scène> <dossier> x,z[,lacet°] x,z …
## Chaque point donne une image ; « plan » à la place d'un point ouvre le plan (touche M).


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 3:
		push_error("Usage : -- <scène> <dossier> x,z[,lacet] …")
		get_tree().quit(1)
		return
	var lieu := (load(args[0]) as PackedScene).instantiate() as VilleLieu
	add_child(lieu)
	DirAccess.make_dir_recursive_absolute(args[1])
	await _attendre(0.5)
	var n := 0
	for point: String in args.slice(2):
		n += 1
		if point == "plan":
			lieu.interface.ouvrir_plan(lieu.maewa, get_tree())
			await _attendre(0.4)
			_photo(args[1], n, "plan")
			continue
		var v := point.split(",")
		var ou := Vector3(v[0].to_float(), 0, v[1].to_float())
		lieu.maewa.global_position = ou
		lieu.set("_cible", ou)
		if v.size() > 2:
			lieu.set("_lacet_voulu", deg_to_rad(v[2].to_float()))
			lieu.set("_lacet", deg_to_rad(v[2].to_float()))
		await _attendre(0.8)
		_photo(args[1], n, point.replace(",", "_"))
	get_tree().quit()


func _attendre(secondes: float) -> void:
	await get_tree().create_timer(secondes).timeout


func _photo(dossier: String, n: int, nom: String) -> void:
	var image := get_viewport().get_texture().get_image()
	image.save_png("%s/%02d_%s.png" % [dossier, n, nom])
