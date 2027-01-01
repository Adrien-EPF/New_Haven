@tool
class_name CadreInterface
extends StyleBox
## Cadre d'interface dessiné au pixel, sans image. S'emploie dans un thème comme tout StyleBox.

enum Genre {
	LAITON, LAITON_PLAQUE, LAITON_BOUTON,
	PAPIER, PAPIER_COUPURE, PAPIER_ENCRE,
	LUMERITE, LUMERITE_PLAQUE, LUMERITE_CHOIX,
	VIGNETTE, BULLE,
}

@export var genre: Genre = Genre.LAITON:
	set(v):
		genre = v
		emit_changed()
@export var fond: Color = Color("232c42"):
	set(v):
		fond = v
		emit_changed()
@export var bord: Color = Color("b98d48"):
	set(v):
		bord = v
		emit_changed()
@export var clair: Color = Color("f0d28c"):
	set(v):
		clair = v
		emit_changed()
@export var sombre: Color = Color("15171f"):
	set(v):
		sombre = v
		emit_changed()
## Lueur de la pierre : violet, seulement pour la Lumérite.
@export var pierre: Color = Color("9a5cf0"):
	set(v):
		pierre = v
		emit_changed()

var _ci: RID
var _alea := RandomNumberGenerator.new()


func _draw(ci: RID, rect: Rect2) -> void:
	_ci = ci
	var x := roundi(rect.position.x)
	var y := roundi(rect.position.y)
	var l := roundi(rect.size.x)
	var h := roundi(rect.size.y)
	if l < 4 or h < 4:
		return
	_alea.seed = l * 977 + h
	match genre:
		Genre.LAITON:
			_laiton(x, y, l, h)
		Genre.LAITON_PLAQUE:
			_laiton_plaque(x, y, l, h)
		Genre.LAITON_BOUTON:
			_pan(x, y, l, h, sombre, 2)
			_pan(x + 1, y + 1, l - 2, h - 2, bord, 1)
			_r(x + 2, y + 1, l - 4, 1, clair)
			_pan(x + 2, y + 2, l - 4, h - 4, fond, 1)
			_r(x + 3, y + 2, l - 6, 1, fond.darkened(0.35))
		Genre.PAPIER:
			_papier(x, y, l, h)
		Genre.PAPIER_COUPURE:
			_r(x + 2, y + 2, l, h, Color(0, 0, 0, 0.28))
			_dechire(x, y, l, h)
			_r(x + 2, y + h - 2, l - 4, 1, bord)
		Genre.PAPIER_ENCRE:
			_r(x + 1, y, l - 2, h, fond)
			_r(x, y + 1, l, h - 2, fond)
			_r(x + 2, y + h - 2, l - 4, 1, bord)
		Genre.LUMERITE:
			_lumerite(x, y, l, h)
		Genre.LUMERITE_PLAQUE:
			_pan(x, y, l, h, sombre, 3)
			_pan(x + 1, y + 1, l - 2, h - 2, bord, 3)
			_pan(x + 2, y + 2, l - 4, h - 4, fond, 2)
			_r(x + 5, y + h - 3, l - 10, 1, pierre)
		Genre.LUMERITE_CHOIX:
			# lueur qui s'éteint vers la droite
			for i: int in 16:
				var a := x + l * i / 16
				_r(a, y, x + l * (i + 1) / 16 - a, h, Color(pierre, 0.55 * (1.0 - i / 16.0) + 0.06))
			_r(x, y, 2, h, clair)
			_r(x + 2, y + h - 1, l / 2, 1, pierre)
		Genre.VIGNETTE:
			_r(x, y, l, h, sombre)
			_r(x + 1, y + 1, l - 2, h - 2, bord)
			_r(x + 1, y + 1, l - 2, 1, clair)
			_r(x + 1, y + 1, 1, h - 2, clair)
			_r(x + 3, y + 3, l - 6, h - 6, sombre)
			_bandes(x + 4, y + 4, l - 8, h - 8, fond.lightened(0.16), fond.darkened(0.12), 6)
		Genre.BULLE:
			_bulle(x, y, l, h)


func _laiton(x: int, y: int, l: int, h: int) -> void:
	_pan(x + 2, y + 3, l, h, Color(0, 0, 0, 0.3), 4)
	_pan(x, y, l, h, sombre, 4)
	_pan(x + 1, y + 1, l - 2, h - 2, bord, 4)
	_r(x + 5, y + 1, l - 10, 1, clair)
	_r(x + 1, y + 5, 1, h - 10, clair)
	_r(x + 5, y + h - 2, l - 10, 1, bord.darkened(0.4))
	_r(x + l - 2, y + 5, 1, h - 10, bord.darkened(0.4))
	_pan(x + 4, y + 4, l - 8, h - 8, sombre, 2)
	_bandes(x + 5, y + 5, l - 10, h - 10, fond.lightened(0.07), fond.darkened(0.2), 8)
	# acier brossé
	for i: int in l * h / 420:
		var ou := _alea.randi_range(6, maxi(6, l - 40))
		_r(x + ou, y + _alea.randi_range(7, maxi(7, h - 8)), mini(_alea.randi_range(8, 30), l - ou - 6), 1, Color(1, 1, 1, 0.025))
	# équerres rivetées
	var cote := mini(13, mini(l, h) / 3)
	for sx: int in 2:
		for sy: int in 2:
			for i: int in cote:
				var large := cote - i
				var px := x + 3 if sx == 0 else x + l - 3 - large
				var py := y + 3 + i if sy == 0 else y + h - 4 - i
				_r(px, py, large, 1, bord if i > 0 else bord.lightened(0.15))
				_r(px + large if sx == 0 else px - 1, py, 1, 1, sombre)
			_rivet(x + 6 if sx == 0 else x + l - 9, y + 6 if sy == 0 else y + h - 9)


func _laiton_plaque(x: int, y: int, l: int, h: int) -> void:
	_pan(x + 1, y + 2, l, h, Color(0, 0, 0, 0.3), 3)
	_pan(x, y, l, h, sombre, 3)
	_bandes(x + 2, y + 1, l - 4, h - 2, bord.lightened(0.28), bord.darkened(0.06), 5)
	_r(x + 1, y + 3, 1, h - 6, clair)
	_r(x + l - 2, y + 3, 1, h - 6, bord.darkened(0.4))
	_r(x + 3, y + 1, l - 6, 1, clair)
	_r(x + 3, y + h - 2, l - 6, 1, bord.darkened(0.4))
	_rivet(x + 4, y + h / 2 - 1)
	_rivet(x + l - 7, y + h / 2 - 1)


func _papier(x: int, y: int, l: int, h: int) -> void:
	_r(x + 3, y + 4, l, h, Color(0, 0, 0, 0.3))
	_dechire(x, y, l, h)
	# fibres et taches d'encre
	for i: int in l * h / 260:
		_r(x + _alea.randi_range(3, l - 6), y + _alea.randi_range(3, h - 4), _alea.randi_range(1, 3), 1, Color(bord, 0.09))
	# trame d'imprimerie dans deux coins
	var t := mini(20, h / 3)
	for i: int in t:
		for j: int in t - i:
			if (i + j) % 2 == 0 and i % 2 == 0:
				_r(x + l - 10 - j, y + h - 10 - i, 1, 1, Color(bord, 0.45))
				_r(x + 9 + j, y + 9 + i, 1, 1, Color(bord, 0.45))
	# double filet de journal
	_contour(x + 4, y + 4, l - 8, h - 8, bord, 2)
	_contour(x + 7, y + 7, l - 14, h - 14, bord, 1)
	for sx: int in 2:
		for sy: int in 2:
			var px := x + 3 if sx == 0 else x + l - 9
			var py := y + 3 if sy == 0 else y + h - 9
			_r(px, py, 6, 6, bord)
			_r(px + 1, py + 1, 4, 4, fond)
			_r(px + 2, py + 2, 2, 2, bord)


## Feuille au bord irrégulier, avec une tranche plus sombre.
func _dechire(x: int, y: int, l: int, h: int) -> void:
	_r(x + 1, y + 1, l - 2, h - 2, fond)
	for i: int in range(0, l - 2, 5):
		if _alea.randf() < 0.6:
			_r(x + 1 + i, y, mini(5, l - 2 - i), 1, fond)
		if _alea.randf() < 0.6:
			_r(x + 1 + i, y + h - 1, mini(5, l - 2 - i), 1, sombre)
	for i: int in range(0, h - 2, 4):
		if _alea.randf() < 0.6:
			_r(x, y + 1 + i, 1, mini(4, h - 2 - i), fond)
		if _alea.randf() < 0.6:
			_r(x + l - 1, y + 1 + i, 1, mini(4, h - 2 - i), sombre)


func _lumerite(x: int, y: int, l: int, h: int) -> void:
	_pan(x - 1, y - 1, l + 2, h + 2, Color(pierre, 0.16), 7)
	_pan(x, y, l, h, sombre, 6)
	_pan(x + 1, y + 1, l - 2, h - 2, bord, 6)
	_pan(x + 2, y + 2, l - 4, h - 4, sombre, 5)
	_pan(x + 3, y + 3, l - 6, h - 6, fond, 5)
	_r(x + 8, y + 3, l - 16, 1, fond.lightened(0.12))
	# veines de la pierre, qui partent de deux coins opposés
	for depart: int in 2:
		for k: int in 3:
			var px := x + 9 if depart == 0 else x + l - 10
			var py := y + h - 9 if depart == 0 else y + 9
			var sens := 1 if depart == 0 else -1
			var pas := mini(l / 4, 74) / (k + 1)
			for i: int in pas:
				var force := 0.5 * (1.0 - i / float(pas))
				_r(px, py, 1, 1, Color(pierre, force))
				px += sens
				if _alea.randf() < 0.16 + 0.22 * k:
					py = clampi(py - sens, y + 5, y + h - 6)
	_cristaux(x, y + h, 1)
	_cristaux(x + l, y, -1)


## Grappe de cristaux à cheval sur un coin.
func _cristaux(x: int, y: int, sens: int) -> void:
	var tailles: Array[Vector3i] = [Vector3i(2, 0, 13), Vector3i(7, 1, 9), Vector3i(12, 1, 6)]
	for t: Vector3i in tailles:
		for i: int in t.z:
			var large := mini(mini(i + 1, 4), (t.z - i) * 2)
			var py := y + sens * (1 - t.y - t.z + i) + (-1 if sens < 0 else 0)
			var px := x + sens * (t.x - large / 2)
			_r(px - (large if sens < 0 else 0) - 1, py, large + 2, 1, sombre)
		for i: int in t.z:
			var large := mini(mini(i + 1, 4), (t.z - i) * 2)
			var py := y + sens * (1 - t.y - t.z + i) + (-1 if sens < 0 else 0)
			var px := x + sens * (t.x - large / 2) - (large if sens < 0 else 0)
			_r(px, py, large, 1, pierre)
			_r(px, py, maxi(1, large / 2), 1, clair)


func _bulle(x: int, y: int, l: int, h: int) -> void:
	_pan(x, y, l, h, bord, 3)
	_pan(x + 1, y + 1, l - 2, h - 2, fond, 2)
	var m := x + l / 2
	for i: int in 5:
		_r(m - 5 + i, y + h - 1 + i, 10 - 2 * i, 1, bord)
		if i < 4:
			_r(m - 4 + i, y + h - 1 + i, 8 - 2 * i, 1, fond)


func _rivet(x: int, y: int) -> void:
	_r(x, y, 3, 3, bord.darkened(0.45))
	_r(x, y, 2, 2, clair)


## Rectangle aux coins coupés.
func _pan(x: int, y: int, l: int, h: int, c: Color, coupe: int) -> void:
	var n := mini(coupe, h / 2)
	for i: int in n:
		_r(x + n - i, y + i, l - 2 * (n - i), 1, c)
		_r(x + n - i, y + h - 1 - i, l - 2 * (n - i), 1, c)
	_r(x, y + n, l, h - 2 * n, c)


func _bandes(x: int, y: int, l: int, h: int, haut: Color, bas: Color, n: int) -> void:
	for i: int in n:
		var a := y + h * i / n
		_r(x, a, l, y + h * (i + 1) / n - a, haut.lerp(bas, i / float(n - 1)))


func _contour(x: int, y: int, l: int, h: int, c: Color, e: int) -> void:
	_r(x, y, l, e, c)
	_r(x, y + h - e, l, e, c)
	_r(x, y + e, e, h - 2 * e, c)
	_r(x + l - e, y + e, e, h - 2 * e, c)


func _r(x: int, y: int, l: int, h: int, c: Color) -> void:
	if l > 0 and h > 0:
		RenderingServer.canvas_item_add_rect(_ci, Rect2(x, y, l, h), c)
