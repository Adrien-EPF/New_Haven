extends SceneTree
## Lance toutes les suites : godot --headless --path jeu --script res://tests/lancer_tests.gd
## Code de sortie 1 au moindre échec.

const SUITES: Array[String] = ["res://tests/test_regles.gd", "res://tests/test_parite.gd"]


func _init() -> void:
	var total := 0
	var rates := 0
	for chemin: String in SUITES:
		var modele: GDScript = load(chemin)
		if modele == null or not modele.can_instantiate():
			print("ERREUR  %s ne se charge pas" % chemin)
			rates += 1
			continue
		for methode: Dictionary in modele.get_script_method_list():
			var nom: String = methode["name"]
			if not nom.begins_with("test_"):
				continue
			var suite: Suite = modele.new()
			suite.call(nom)
			total += 1
			if suite.controles == 0:
				suite.echecs.append("aucun contrôle exécuté")
			if suite.echecs.is_empty():
				print("ok      %s (%d contrôles)" % [nom, suite.controles])
			else:
				rates += 1
				print("ECHEC   %s : %d erreurs" % [nom, suite.echecs.size()])
				for e: String in suite.echecs.slice(0, 8):
					print("        " + e)
	print("%d tests, %d en échec" % [total, rates])
	quit(1 if rates > 0 else 0)
