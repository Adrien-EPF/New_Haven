class_name VilleBoite
extends BoiteDialogue
## Boîte de dialogue de l'essai. Une ligne « texte » est dite par l'habitant, « > texte » par Maewa,
## « Nom| texte » par quelqu'un d'autre. Voir aussi _lecture dans essai-ville.json.

## Reçoit chaque effet de discussion.
var agir: Callable

var _nom_pnj: String
var _portrait_pnj: Texture2D


func discuter(lignes: Array, nom: String, portrait: Texture2D) -> String:
	_nom_pnj = nom
	_portrait_pnj = portrait
	show()
	var suite := await _suivre(lignes)
	hide()
	return suite


func _suivre(lignes: Array) -> String:
	for ligne: Variant in lignes:
		if ligne is String:
			await _repliquer(ligne as String)
			continue
		var d := ligne as Dictionary
		var suite := ""
		if d.has("si"):
			suite = await _suivre(d.get("alors" if VilleEtat.verifie(d["si"]) else "sinon", []))
		elif d.has("choix"):
			suite = await _suivre(await _choisir(d["choix"]))
		elif d.has("action"):
			agir.call(d["action"])
		elif d.has("lancer"):
			suite = d["lancer"]
		if suite != "":
			return suite
	return ""


func _repliquer(texte: String) -> void:
	if texte.begins_with("> "):
		await _dire("maewa", texte.substr(2))
	elif texte.contains("| "):
		await _dire(texte.get_slice("| ", 0), texte.get_slice("| ", 1))
	else:
		await _dire(_nom_pnj, texte)


func _dire(qui: String, texte: String) -> void:
	_nom.text = NOMS.get(qui, qui)
	_cadre.color = Planches.couleur(qui).darkened(0.45) if NOMS.has(qui) else Color("3a3340")
	_cadre.visible = true
	if qui == _nom_pnj and _portrait_pnj != null:
		_portrait.texture = _portrait_pnj
	else:
		_portrait.texture = Planches.texture("portraits/%s.png" % qui) if NOMS.has(qui) else null
		_cadre.visible = _portrait.texture != null or NOMS.has(qui)
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_texte.text = texte
	_texte.visible_ratio = 0.0
	await suite_demandee


## Rend les lignes de la réponse choisie.
func _choisir(options: Array) -> Array:
	var possibles := options.filter(func(o: Dictionary) -> bool: return not o.has("si") or VilleEtat.verifie(o["si"]))
	_choix_ouvert = true
	for i: int in possibles.size():
		var bouton := Button.new()
		bouton.text = possibles[i]["texte"]
		bouton.alignment = HORIZONTAL_ALIGNMENT_LEFT
		bouton.pressed.connect(func() -> void: choix_fait.emit(i))
		_choix.add_child(bouton)
		if i == 0:
			bouton.grab_focus()
	var choisi: int = await choix_fait
	for enfant: Node in _choix.get_children():
		_choix.remove_child(enfant)
		enfant.queue_free()
	_choix_ouvert = false
	return possibles[choisi].get("reponse", [])
