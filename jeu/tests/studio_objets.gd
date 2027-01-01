extends Node
## Photographie des objets du décor un par un, à côté de Maewa, et les assemble par neuf.
## godot --path jeu res://tests/studio_objets.tscn -- <dossier> <v|d>:<type>[:longueur[:contenu[:graine[:cadrage]]]] …
## v : ville_accessoire.gd ; d : deepwell_decor.gd. Affiche les triangles et le temps de fabrication.
## Maewa est sur les photos : dossier temporaire, jamais dans le dépôt.

const CASE := Vector2i(520, 440)


func _ready() -> void:
	var lieu := (load("res://scenes/essais/deepwell/rue_principale.tscn") as PackedScene).instantiate() as VilleLieu
	add_child(lieu)
	lieu.set_physics_process(false)
	lieu.interface.hide()
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		push_error("Usage : -- <dossier> <v|d>:<type> …")
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(args[0])
	var planche: Image
	var cam := get_viewport().get_camera_3d()
	var o := Vector3(0, 30, 200)
	var sol := MeshInstance3D.new()
	var b := VilleBatisseur.new()
	b.dalle(VilleMatieres.sol("floor_stone_pattern"), 0, 0, 0, 30, 30, Color.WHITE, Vector2(30, 30))
	sol.mesh = b.finir()
	sol.position = o
	add_child(sol)
	for i: int in range(1, args.size()):
		var p := args[i].split(":")
		var n: Node3D = VilleAccessoire.new() if p[0] == "v" else DeepwellDecor.new()
		n.set("type", p[1])
		if p.size() > 2 and p[2] != "":
			n.set("longueur", float(p[2]))
		if p.size() > 3:
			n.set("contenu", p[3])
		if p.size() > 4:
			n.set("graine", int(p[4]))
		n.position = o
		n.rotation.y = 0.45
		var t := Time.get_ticks_usec()
		add_child(n)
		t = Time.get_ticks_usec() - t
		var boite := AABB()
		var tris := 0
		for e: Node in n.get_children(true):
			if e is MeshInstance3D and (e as MeshInstance3D).mesh:
				boite = boite.merge((e as MeshInstance3D).get_aabb())
				for s: int in (e as MeshInstance3D).mesh.get_surface_count():
					tris += (e as MeshInstance3D).mesh.surface_get_array_index_len(s) / 3
		var taille := maxf(maxf(boite.size.x, boite.size.z), boite.size.y)
		if p.size() > 5:
			taille = float(p[5])
		lieu.maewa.global_position = o + n.basis * Vector3(boite.position.x - 0.3, 0, boite.end.z * 0.5)
		var base := Basis.from_euler(Vector3(-deg_to_rad(33), 0, 0))
		cam.global_transform = Transform3D(base, o + Vector3(boite.get_center().x * 0.8 - 0.1, boite.size.y * 0.45, 0) + base.z * (taille * 1.35 + 0.75))
		for k: int in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		var large := mini(im.get_width(), im.get_height() * CASE.x / CASE.y)
		im = im.get_region(Rect2i((im.get_width() - large) / 2, 0, large, im.get_height()))
		im.resize(CASE.x, CASE.y)
		var k := (i - 1) % 9
		if k == 0:
			planche = Image.create_empty(CASE.x * 3, CASE.y * 3, false, Image.FORMAT_RGB8)
		planche.blit_rect(im, Rect2i(Vector2i.ZERO, CASE), Vector2i(k % 3, k / 3) * CASE)
		if k == 8 or i == args.size() - 1:
			planche.save_png("%s/planche_%d.png" % [args[0], (i - 1) / 9])
		print("%d. %s %s : %d triangles, %.1f ms" % [i, p[1], p[3] if p.size() > 3 else "", tris, t / 1000.0])
		n.free()
	get_tree().quit()
