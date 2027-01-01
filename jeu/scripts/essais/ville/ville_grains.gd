class_name VilleGrains
## Petites textures en pixels (32 × 32, une par matière), calculées au lancement et rangées dans un
## seul tableau : un objet fait de bois, de fer et de toile reste un seul maillage à dessiner.
## Claires et presque neutres : la couleur vient des sommets. L'ordre est celui de VilleAtelier.

const COTE := 32
const NOMBRE := 16

static var _tableau: Texture2DArray


static func tableau() -> Texture2DArray:
	if _tableau == null:
		var images: Array[Image] = []
		for g: int in NOMBRE:
			images.append(_image(g))
		_tableau = Texture2DArray.new()
		_tableau.create_from_images(images)
	return _tableau


## Bruit doux qui se répète sans couture ; cases larges de COTE / px et hautes de COTE / py.
static func _bruit(alea: RandomNumberGenerator, px: int, py: int) -> PackedFloat32Array:
	var g := PackedFloat32Array()
	for i: int in px * py:
		g.append(alea.randf())
	var r := PackedFloat32Array()
	for y: int in COTE:
		for x: int in COTE:
			var fx := float(x) * px / COTE
			var fy := float(y) * py / COTE
			var x0 := int(fx)
			var y0 := int(fy)
			var x1 := (x0 + 1) % px
			var y1 := (y0 + 1) % py
			var haut := lerpf(g[y0 * px + x0], g[y0 * px + x1], fx - x0)
			var bas := lerpf(g[y1 * px + x0], g[y1 * px + x1], fx - x0)
			r.append(lerpf(haut, bas, fy - y0))
	return r


static func _image(g: int) -> Image:
	var image := Image.create_empty(COTE, COTE, false, Image.FORMAT_RGBA8)
	var alea := RandomNumberGenerator.new()
	alea.seed = 7177 + g * 31
	var large := _bruit(alea, 4, 4)
	var fin := _bruit(alea, 10, 10)
	var veine := _bruit(alea, 16, 3)
	for y: int in COTE:
		for x: int in COTE:
			var i := y * COTE + x
			var hasard := alea.randf()
			var v := 1.0
			var teinte := Color.WHITE
			match g:
				VilleAtelier.BOIS:
					v = 0.74 + 0.26 * veine[i] + 0.06 * (hasard - 0.5)
					if veine[i] < 0.24:
						v -= 0.1
				VilleAtelier.PLANCHES, VilleAtelier.PEINT:
					v = 0.8 + 0.18 * veine[i] + 0.04 * (hasard - 0.5)
					if x % 8 == 0:
						v = 0.5
					elif x % 8 == 1:
						v += 0.06
					if g == VilleAtelier.PEINT and fin[i] * 0.6 + veine[i] * 0.4 > 0.68:
						teinte = Color(0.78, 0.66, 0.54)
				VilleAtelier.METAL:
					v = 0.84 + 0.12 * large[i] + 0.05 * (hasard - 0.5)
					if hasard > 0.975:
						v += 0.12
				VilleAtelier.ROUILLE:
					v = 0.82 + 0.12 * fin[i] + 0.06 * (hasard - 0.5)
					var r := large[i] * 0.6 + fin[i] * 0.4
					if r > 0.56:
						teinte = Color(0.96, 0.72, 0.54)
					elif r > 0.49:
						teinte = Color(0.92, 0.82, 0.7)
				VilleAtelier.PIERRE:
					v = 0.78 + 0.14 * large[i] + 0.1 * fin[i]
					if fin[i] < 0.2:
						v -= 0.05
				VilleAtelier.SABLE:
					v = 0.82 + 0.1 * large[i] + 0.14 * (hasard - 0.5)
					if hasard > 0.96:
						v = 1.0
				VilleAtelier.TOILE:
					v = 0.86 + 0.08 * large[i] + (0.04 if (x + y) % 2 == 0 else 0.0) - (0.05 if fin[i] < 0.25 else 0.0)
				VilleAtelier.TERRE:
					v = 0.7 + 0.2 * fin[i] + 0.14 * (hasard - 0.5)
				VilleAtelier.FEUILLE:
					v = 0.72 + 0.28 * fin[i]
					if fin[i] > 0.7:
						teinte = Color(1.0, 1.0, 0.84)
				VilleAtelier.ROCHE:
					v = 0.66 + 0.2 * large[(y * COTE + (x + y) % COTE)] + 0.16 * fin[i]
					if hasard > 0.97:
						v = 1.0
				VilleAtelier.OSIER:
					var tresse := (x / 4 + y / 4) % 2 == 0
					v = 0.94 if (y if tresse else x) % 4 in [1, 2] else 0.74
					if (x if tresse else y) % 4 == 0:
						v -= 0.16
				VilleAtelier.CUIR:
					v = 0.82 + 0.14 * fin[i] + 0.04 * (hasard - 0.5)
				VilleAtelier.PAPIER:
					v = 0.96 + 0.04 * large[i]
					if y % 3 == 1 and x % 11 != 0 and veine[i] > 0.28:
						v = 0.66
				VilleAtelier.PAILLE:
					v = 0.66 + 0.34 * veine[i] + 0.16 * (hasard - 0.5)
			v = clampf(snappedf(v, 0.04), 0.0, 1.0)
			image.set_pixel(x, y, Color(v * teinte.r, v * teinte.g, v * teinte.b))
	return image
