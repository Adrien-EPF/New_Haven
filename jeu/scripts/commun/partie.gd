extends Node
## État gardé entre les scènes (autoload « Partie »). Rien n'est sauvegardé sur le disque.

## "", "victoire", "defaite", "nul" ou "abandon".
var dernier_resultat: String = ""


func _unhandled_key_input(event: InputEvent) -> void:
	var touche := event as InputEventKey
	if touche.pressed and not touche.echo and touche.keycode == KEY_F11:
		var plein := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(
			DisplayServer.WINDOW_MODE_WINDOWED if plein else DisplayServer.WINDOW_MODE_FULLSCREEN)
