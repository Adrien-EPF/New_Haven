class_name Suite
extends RefCounted
## Base des suites de tests : chaque méthode test_* est lancée par lancer_tests.gd.

var echecs: Array[String] = []
var controles: int


func verifier(condition: bool, message: String) -> void:
	controles += 1
	if not condition:
		echecs.append(message)


func egal(obtenu: Variant, attendu: Variant, message: String) -> void:
	verifier(obtenu == attendu, "%s : %s au lieu de %s" % [message, obtenu, attendu])
