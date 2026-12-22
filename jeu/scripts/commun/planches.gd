class_name Planches
extends RefCounted
## Chargement des sprites de assets/. Ce dossier n'est pas publié : chaque fonction rend null si
## l'image manque, et l'appelant affiche alors une silhouette.

const DOSSIER := "res://assets/"
const COULEURS: Dictionary[String, Color] = {
	"maewa": Color("3b5fa8"), "kaio": Color("00d99c"),
	"sixtine": Color("e2793f"), "jordan": Color("6fb4dc"),
	"tess": Color("4f9a4a"), "lily": Color("a98bd0"),
	"ezra": Color("a98a63"), "mark": Color("d9b23c"),
}


static func texture(chemin: String) -> Texture2D:
	var complet := DOSSIER + chemin
	return load(complet) if ResourceLoader.exists(complet) else null


static func couleur(id: String) -> Color:
	return COULEURS.get(id, Color.GRAY)


## Découpe chaque planche (une ligne de frames) en une animation du même nom. Frames de `cote` × `cote`,
## ou carrées de la hauteur de la planche si elle est plus haute (attaques qui débordent de 96 px :
## pieds 16 px au-dessus du bas, pour rester calés sur ceux des frames de 96).
static func animations(dossier: String, noms: Array[String], cote: int, images_par_seconde: float) -> SpriteFrames:
	var frames := SpriteFrames.new()
	for nom: String in noms:
		var planche := texture("%s/%s.png" % [dossier, nom])
		if planche == null or frames.has_animation(nom):
			continue
		frames.add_animation(nom)
		frames.set_animation_speed(nom, images_par_seconde)
		frames.set_animation_loop(nom, nom in ["repos", "marche", "fixe"])
		var pas: int = maxi(cote, planche.get_height())
		for i: int in floori(planche.get_width() / float(pas)):
			var morceau := AtlasTexture.new()
			morceau.atlas = planche
			morceau.region = Rect2(i * pas, 0, pas, planche.get_height())
			frames.add_frame(nom, morceau)
	frames.remove_animation("default")
	return null if frames.get_animation_names().is_empty() else frames
