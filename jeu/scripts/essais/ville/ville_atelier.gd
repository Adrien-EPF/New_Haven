class_name VilleAtelier
extends RefCounted
## Atelier des objets détaillés : pièces de matière posées dans un VilleBatisseur, puis petits objets
## tout faits (pelle, roue, tonneau, sac…). Le bas des objets s'assombrit tout seul près du sol.
## « pousser » déplace tout ce qui suit, « tirer » revient en arrière.

enum { UNI, BOIS, PLANCHES, PEINT, METAL, ROUILLE, PIERRE, SABLE, TOILE, TERRE, FEUILLE, ROCHE, OSIER, CUIR, PAPIER, PAILLE }

const TUILE := 0.5
const C_BOIS := Color("7d5a3e")
const C_BOIS_CLAIR := Color("a98158")
const C_BOIS_SOMBRE := Color("553a29")
const C_FER := Color("3f4350")
const C_ACIER := Color("a9b0bc")
const C_LAITON := Color("d0a252")
const C_CORDE := Color("c4aa78")
const C_PAPIER := Color("ece3cd")
## Cristal violet translucide (bible, 5.1).
const C_LUMERITE := Color("a668ff")

var b: VilleBatisseur
var alea: RandomNumberGenerator
var _m: ShaderMaterial
var _lueur: ShaderMaterial
var _pile: Array[Transform3D] = []
var _decal: Vector2
## Assombrissement au ras du sol ; nul pour le sol lui-même.
var _pied: float = 0.32


func _init(batisseur: VilleBatisseur, hasard: RandomNumberGenerator, au_sol: bool = false) -> void:
	b = batisseur
	alea = hasard
	_m = VilleMatieres.atelier(au_sol)
	if au_sol:
		_pied = 0.0
	_lueur = VilleMatieres.lueur()


## Atelier avec son propre hasard, pour ajouter des détails sans changer les tirages d'un bâtiment.
static func neuf(batisseur: VilleBatisseur, graine: int) -> VilleAtelier:
	var hasard := RandomNumberGenerator.new()
	hasard.seed = graine * 7919 + 13
	return VilleAtelier.new(batisseur, hasard)


func pousser(ou: Vector3, angles: Vector3 = Vector3.ZERO, taille: float = 1.0) -> void:
	_pile.append(b.repere)
	b.repere = b.repere * Transform3D(Basis.from_euler(angles).scaled(Vector3.ONE * taille), ou)


func tirer() -> void:
	b.repere = _pile.pop_back()


## La même couleur, un peu plus claire ou plus sombre.
func varier(c: Color, q: float = 0.1) -> Color:
	var f := 1.0 + alea.randf_range(-q, q)
	return Color(minf(c.r * f, 1.0), minf(c.g * f, 1.0), minf(c.b * f, 1.0))


# --- formes ---

## Polygone convexe. axe : sens du fil de la matière ; vers : côté visible (ZERO : ordre des points).
func poly(g: int, points: Array[Vector3], c: Color, axe: Vector3 = Vector3.UP, vers: Vector3 = Vector3.ZERO) -> void:
	var pts := points
	var n := (pts[1] - pts[0]).cross(pts[2] - pts[0])
	if n.length_squared() < 1e-14 and pts.size() > 3:
		n = (pts[2] - pts[0]).cross(pts[3] - pts[0])
	if n.length_squared() < 1e-14:
		return
	if vers != Vector3.ZERO and n.dot(vers) < 0.0:
		pts = points.duplicate()
		pts.reverse()
		n = -n
	n = n.normalized()
	var v := axe - n * axe.dot(n)
	if v.length_squared() < 0.02:
		v = Vector3.FORWARD if absf(n.z) < 0.8 else Vector3.RIGHT
		v -= n * v.dot(n)
	v = v.normalized()
	var u := v.cross(n)
	var sommets := PackedVector3Array()
	var uvs := PackedVector2Array()
	var teintes := PackedColorArray()
	for p: Vector3 in pts:
		var s := b.repere * p
		var f := 1.0 - _pied * (1.0 - smoothstep(0.0, 0.2, s.y))
		sommets.append(s)
		uvs.append(Vector2(p.dot(u), -p.dot(v)) / TUILE + _decal)
		teintes.append(Color(c.r * f, c.g * f, c.b * f, g / 15.0))
	b.polygone(_m, sommets, (b.repere.basis * n).normalized(), uvs, teintes)


## Feuille mince visible des deux côtés.
func feuille(g: int, points: Array[Vector3], c: Color, axe: Vector3 = Vector3.UP) -> void:
	poly(g, points, c, axe)
	var dos := points.duplicate()
	dos.reverse()
	poly(g, dos, c.darkened(0.18), axe)


## Pièce droite posée à la hauteur y ; ch : arêtes cassées, qui accrochent la lumière.
func piece(g: int, x: float, y: float, z: float, l: float, h: float, p: float, c: Color, ch: float = 0.0) -> void:
	_decal = Vector2(alea.randf(), alea.randf())
	var o := Vector3(x, y + h / 2, z)
	var d := Vector3(l, h, p) / 2
	var axe := Vector3.RIGHT if l > h and l > p else (Vector3.UP if h >= p else Vector3.BACK)
	var k := d - Vector3.ONE * ch
	for i: int in 3:
		var j := (i + 1) % 3
		var m := (i + 2) % 3
		for s: int in [-1, 1]:
			if i == 1 and s == -1 and y < 0.01:
				continue
			var n := Vector3.ZERO
			n[i] = s
			var pts: Array[Vector3] = []
			for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var t := Vector3.ZERO
				t[i] = s * d[i]
				t[j] = q.x * k[j]
				t[m] = q.y * k[m]
				pts.append(o + t)
			poly(g, pts, c, axe, n)
	if ch <= 0.0:
		return
	var clair := c.lightened(0.1)
	for i: int in 3:
		var j := (i + 1) % 3
		var m := (i + 2) % 3
		for sj: int in [-1, 1]:
			for sm: int in [-1, 1]:
				var a := Vector3.ZERO
				a[j] = sj * d[j]
				a[m] = sm * k[m]
				var e := Vector3.ZERO
				e[j] = sj * k[j]
				e[m] = sm * d[m]
				var r := Vector3.ZERO
				r[i] = k[i]
				var n := Vector3.ZERO
				n[j] = sj
				n[m] = sm
				poly(g, [o + a - r, o + a + r, o + e + r, o + e - r], clair, axe, n)
	for coin: int in 8:
		var s := Vector3(1 if coin & 1 else -1, 1 if coin & 2 else -1, 1 if coin & 4 else -1)
		poly(g, [o + Vector3(d.x, k.y, k.z) * s, o + Vector3(k.x, d.y, k.z) * s, o + Vector3(k.x, k.y, d.z) * s], clair, axe, s)


## Poutre de section carrée entre deux points ; e2 : épaisseur dans l'autre sens.
func barre(g: int, de: Vector3, a: Vector3, e: float, c: Color, e2: float = 0.0, ch: float = 0.0) -> void:
	_viser(de, a)
	piece(g, 0, 0.0101, 0, e, maxf(de.distance_to(a) - 0.0101, 0.001), e if e2 <= 0.0 else e2, c, ch)
	tirer()


func tube(g: int, de: Vector3, a: Vector3, r0: float, r1: float, c: Color, n: int = 6, bouts: bool = true) -> void:
	_viser(de, a)
	var l := de.distance_to(a)
	var profil: Array[Vector2] = [Vector2(r0, 0), Vector2(r1, l)]
	if bouts:
		profil = [Vector2(0, 0), Vector2(r0, 0), Vector2(r1, l), Vector2(0, l)]
	tour(g, Vector3.ZERO, profil, c, n)
	tirer()


## Tube qui suit une suite de points : anses, cordes, becs.
func fil(g: int, points: Array[Vector3], r: float, c: Color, n: int = 4) -> void:
	for i: int in points.size() - 1:
		tube(g, points[i], points[i + 1], r, r, c, n, i == 0 or i == points.size() - 2)


## Corde tendue entre deux points, qui pend de « creux » au milieu.
func corde(de: Vector3, a: Vector3, creux: float, r: float = 0.01, c: Color = C_CORDE, pas: int = 8) -> void:
	var pts: Array[Vector3] = []
	for i: int in pas + 1:
		pts.append(sur_corde(de, a, creux, float(i) / pas))
	fil(TOILE, pts, r, c, 3)


static func sur_corde(de: Vector3, a: Vector3, creux: float, t: float) -> Vector3:
	return de.lerp(a, t) + Vector3.DOWN * creux * 4.0 * t * (1.0 - t)


## Arc de cercle en tube, dans le plan (x, y) local. Angles en radians, 0 à droite.
func anse(g: int, centre: Vector3, rayon: float, a0: float, a1: float, r: float, c: Color, pas: int = 7) -> void:
	var pts: Array[Vector3] = []
	for i: int in pas + 1:
		var a := lerpf(a0, a1, float(i) / pas)
		pts.append(centre + Vector3(cos(a) * rayon, sin(a) * rayon, 0))
	fil(g, pts, r, c)


## Forme tournée. Profil (rayon, hauteur) de bas en haut, puis vers l'intérieur pour un creux.
## lattes : une teinte par côté (douves) ; bosse : irrégularité.
func tour(g: int, centre: Vector3, profil: Array[Vector2], c: Color, n: int = 10, lattes: bool = false, bosse: float = 0.0) -> void:
	_decal = Vector2(alea.randf(), alea.randf())
	var teintes: Array[Color] = []
	for i: int in n:
		teintes.append(varier(c, 0.13) if lattes else c)
	var rangs: Array[PackedVector3Array] = []
	for q: Vector2 in profil:
		var rang := PackedVector3Array()
		for i: int in n:
			var a := TAU * i / n
			var r := q.x * (1.0 + (alea.randf_range(-bosse, bosse) if bosse > 0.0 else 0.0))
			rang.append(centre + Vector3(sin(a) * r, q.y, cos(a) * r))
		rangs.append(rang)
	for j: int in profil.size() - 1:
		for i: int in n:
			var k := (i + 1) % n
			poly(g, [rangs[j][i], rangs[j][k], rangs[j + 1][k], rangs[j + 1][i]], teintes[i])


## Cerclage : bande épaisse autour d'une forme tournée.
func cercle(g: int, x: float, y: float, z: float, r: float, h: float, c: Color, n: int = 10, ep: float = 0.012) -> void:
	tour(g, Vector3(x, y, z), [Vector2(r, 0), Vector2(r + ep, 0), Vector2(r + ep, h), Vector2(r, h)], c, n)


func boule(g: int, x: float, y: float, z: float, r: float, c: Color, n: int = 7) -> void:
	tour(g, Vector3(x, y, z), [Vector2(0, -r), Vector2(r * 0.75, -r * 0.66), Vector2(r, 0), Vector2(r * 0.75, r * 0.66), Vector2(0, r)], c, n)


## Pierre irrégulière à facettes.
func caillou(g: int, ou: Vector3, r: float, c: Color) -> void:
	_decal = Vector2(alea.randf(), alea.randf())
	var n := 5
	var bas: Array[Vector3] = []
	var haut: Array[Vector3] = []
	var phase := alea.randf() * TAU
	for i: int in n:
		var a := phase + TAU * i / n
		var d := Vector3(cos(a), 0, sin(a))
		bas.append(ou + d * r * alea.randf_range(0.8, 1.15) + Vector3.DOWN * r * alea.randf_range(0.1, 0.4))
		haut.append(ou + d * r * alea.randf_range(0.5, 0.85) + Vector3.UP * r * alea.randf_range(0.3, 0.6))
	var cime := ou + Vector3(alea.randf_range(-0.2, 0.2), alea.randf_range(0.6, 0.85), alea.randf_range(-0.2, 0.2)) * r
	for i: int in n:
		var k := (i + 1) % n
		var dehors := bas[i] + bas[k] - ou * 2.0
		poly(g, [bas[i], bas[k], haut[k], haut[i]], varier(c, 0.1), Vector3.UP, dehors)
		poly(g, [haut[i], haut[k], cime], varier(c.lightened(0.06), 0.08), Vector3.UP, Vector3.UP + dehors * 0.2)
		poly(g, [bas[i], bas[k], ou + Vector3.DOWN * r * 0.5], c.darkened(0.2), Vector3.UP, Vector3.DOWN)


## Tas aux bords irréguliers, posé à la hauteur y. carre : épouse une caisse rectangulaire.
func tas(g: int, ou: Vector3, rx: float, rz: float, h: float, c: Color, carre: bool = false, n: int = 12) -> void:
	_decal = Vector2(alea.randf(), alea.randf())
	var niveaux: Array[float] = [1.0, 0.8, 0.55, 0.28]
	var rangs: Array[PackedVector3Array] = []
	for k: int in niveaux.size():
		var rang := PackedVector3Array()
		for i: int in n:
			var a := TAU * (i + 0.5 * (k % 2)) / n
			var d := Vector2(cos(a), sin(a))
			if carre:
				d /= lerpf(1.0, maxf(absf(d.x), absf(d.y)), niveaux[k])
			var j := 1.0 if carre and k == 0 else alea.randf_range(0.9, 1.1)
			var y := h * (1.0 - pow(niveaux[k], 1.5)) * (1.0 if k == 0 else alea.randf_range(0.85, 1.15))
			rang.append(ou + Vector3(d.x * rx * niveaux[k] * j, y, d.y * rz * niveaux[k] * j))
		rangs.append(rang)
	var cime := ou + Vector3(alea.randf_range(-0.06, 0.06) * rx, h, alea.randf_range(-0.06, 0.06) * rz)
	for k: int in niveaux.size():
		for i: int in n:
			var i1 := (i + 1) % n
			if k == niveaux.size() - 1:
				poly(g, [rangs[k][i], rangs[k][i1], cime], varier(c, 0.07), Vector3.UP, Vector3.UP)
				continue
			var t0 := i if k % 2 == 0 else i1
			poly(g, [rangs[k][i], rangs[k][i1], rangs[k + 1][t0]], varier(c, 0.07), Vector3.UP, Vector3.UP)
			if k % 2 == 0:
				poly(g, [rangs[k][i1], rangs[k + 1][i1], rangs[k + 1][i]], varier(c, 0.07), Vector3.UP, Vector3.UP)
			else:
				poly(g, [rangs[k][i], rangs[k + 1][i], rangs[k + 1][i1]], varier(c, 0.07), Vector3.UP, Vector3.UP)


## Tissu : surface souple donnée par forme(u, v), u et v de 0 à 1 ; teinte(u) change les rayures.
func toile(forme: Callable, nu: int, nv: int, teinte: Callable, g: int = TOILE) -> void:
	_decal = Vector2(alea.randf(), alea.randf())
	for i: int in nu:
		var c: Color = teinte.call((i + 0.5) / nu)
		for j: int in nv:
			var u0 := float(i) / nu
			var u1 := float(i + 1) / nu
			var v0 := float(j) / nv
			var v1 := float(j + 1) / nv
			feuille(g, [forme.call(u0, v0), forme.call(u1, v0), forme.call(u1, v1), forme.call(u0, v1)], c)


## Bac évasé et creux : fond l0 × p0, bord l1 × p1, épaisseur ep.
func bac(g: int, y0: float, y1: float, l0: float, p0: float, l1: float, p1: float, ep: float, c: Color) -> void:
	_decal = Vector2(alea.randf(), alea.randf())
	for k: int in 4:
		var long := k % 2 == 0
		var a := (l0 if long else p0) / 2
		var d := (l1 if long else p1) / 2
		var za := (p0 if long else l0) / 2
		var zb := (p1 if long else l1) / 2
		var r := Basis(Vector3.UP, k * PI / 2)
		var axe := r * Vector3.RIGHT
		poly(g, [r * Vector3(-a, y0, za), r * Vector3(a, y0, za), r * Vector3(d, y1, zb), r * Vector3(-d, y1, zb)], c, axe)
		poly(g, [r * Vector3(-d, y1, zb), r * Vector3(d, y1, zb), r * Vector3(d - ep, y1, zb - ep), r * Vector3(-d + ep, y1, zb - ep)], c.lightened(0.15), axe)
		poly(g, [r * Vector3(a - ep, y0 + ep, za - ep), r * Vector3(-a + ep, y0 + ep, za - ep), r * Vector3(-d + ep, y1, zb - ep), r * Vector3(d - ep, y1, zb - ep)], c.darkened(0.3), axe)
	poly(g, [Vector3(-l0 / 2, y0 + ep, p0 / 2), Vector3(l0 / 2, y0 + ep, p0 / 2), Vector3(l0 / 2, y0 + ep, -p0 / 2), Vector3(-l0 / 2, y0 + ep, -p0 / 2)], c.darkened(0.35), Vector3.RIGHT)
	if y0 > 0.02:
		poly(g, [Vector3(-l0 / 2, y0, p0 / 2), Vector3(l0 / 2, y0, p0 / 2), Vector3(l0 / 2, y0, -p0 / 2), Vector3(-l0 / 2, y0, -p0 / 2)], c.darkened(0.4), Vector3.RIGHT, Vector3.DOWN)


func _viser(de: Vector3, a: Vector3) -> void:
	var d := (a - de).normalized()
	var x := d.cross(Vector3.UP)
	x = x.normalized() if x.length_squared() > 0.0001 else Vector3.RIGHT
	_pile.append(b.repere)
	b.repere = b.repere * Transform3D(Basis(x, d, x.cross(d)), de)


# --- petits objets, origine au pied ---

## Roue à rayons. L'axe suit X ; centre au moyeu.
func roue(ou: Vector3, r: float, c: Color = C_BOIS_CLAIR, rayons: int = 8, ep: float = 0.045) -> void:
	pousser(ou, Vector3(0, 0, PI / 2))
	var n := 14
	tour(BOIS, Vector3.ZERO, [Vector2(r - 0.055, -ep / 2), Vector2(r - 0.014, -ep / 2), Vector2(r - 0.014, ep / 2), Vector2(r - 0.055, ep / 2), Vector2(r - 0.055, -ep / 2)], c, n, true)
	tour(METAL, Vector3.ZERO, [Vector2(r - 0.016, -ep / 2 - 0.003), Vector2(r, -ep / 2 - 0.003), Vector2(r, ep / 2 + 0.003), Vector2(r - 0.016, ep / 2 + 0.003)], C_FER, n)
	for i: int in rayons:
		var a := TAU * i / rayons
		var d := Vector3(cos(a), 0, sin(a))
		barre(BOIS, d * 0.03, d * (r - 0.045), 0.024, c.darkened(0.08), 0.022)
	tour(BOIS, Vector3.ZERO, [Vector2(0, -0.05), Vector2(0.035, -0.05), Vector2(0.05, -0.02), Vector2(0.05, 0.02), Vector2(0.035, 0.05), Vector2(0, 0.05)], c.darkened(0.25), 8)
	for s: int in [-1, 1]:
		tour(METAL, Vector3(0, s * 0.05 - 0.008, 0), [Vector2(0, 0), Vector2(0.022, 0), Vector2(0.022, 0.016), Vector2(0, 0.016)], C_LAITON, 6)
	tirer()


## Roue de fer à boudin, pour les voies. L'axe suit Z ; centre au moyeu ; « dehors » : 1 ou -1.
func roue_fer(ou: Vector3, r: float, dehors: int = 1, c: Color = C_FER, rayons: int = 8) -> void:
	pousser(ou, Vector3(PI / 2 * dehors, 0, 0))
	var n := 12 if r < 0.16 else 16
	tour(METAL, Vector3.ZERO, [Vector2(r * 0.78, -0.02), Vector2(r * 1.12, -0.02), Vector2(r * 1.12, -0.008), Vector2(r, -0.004), Vector2(r, 0.025), Vector2(r * 0.78, 0.025), Vector2(r * 0.78, -0.02)], c, n)
	tour(METAL, Vector3.ZERO, [Vector2(r * 1.005, 0.0), Vector2(r * 1.005, 0.018)], c.lerp(C_ACIER, 0.45), n)
	for i: int in rayons:
		var a := TAU * i / rayons
		var d := Vector3(cos(a), 0, sin(a))
		barre(METAL, d * r * 0.15, d * r * 0.82, r * 0.11, c.lightened(0.1), 0.02)
	tour(METAL, Vector3.ZERO, [Vector2(0, -0.02), Vector2(r * 0.25, -0.02), Vector2(r * 0.25, 0.03), Vector2(r * 0.12, 0.045), Vector2(0, 0.045)], c.lightened(0.15), 8)
	tirer()


## Pelle de mineur, fer en bas.
func pelle(c_manche: Color = C_BOIS_CLAIR, c_fer: Color = C_ACIER) -> void:
	var bord: Array[Vector2] = [Vector2(-0.04, 0.0), Vector2(0.04, 0.0), Vector2(0.078, 0.06), Vector2(0.082, 0.19), Vector2(0.03, 0.215), Vector2(-0.03, 0.215), Vector2(-0.082, 0.19), Vector2(-0.078, 0.06)]
	# fer creusé : deux moitiés en léger V, tranchant poli
	for s: int in [-1, 1]:
		var demi: Array[Vector3] = [Vector3(0, 0, -0.018)]
		for q: Vector2 in ([bord[1], bord[2], bord[3], bord[4]] if s > 0 else [bord[0], bord[7], bord[6], bord[5]]):
			demi.append(Vector3(q.x, q.y, -0.018 + absf(q.x) * 0.35))
		demi.append(Vector3(0, 0.215, -0.018))
		if s < 0:
			demi.reverse()
		feuille(METAL, demi, c_fer)
	feuille(METAL, [Vector3(-0.04, 0.001, -0.002), Vector3(0.04, 0.001, -0.002), Vector3(0.05, 0.02, 0.002), Vector3(-0.05, 0.02, 0.002)], c_fer.lightened(0.35))
	tube(METAL, Vector3(0, 0.14, -0.008), Vector3(0, 0.3, 0), 0.014, 0.019, c_fer.darkened(0.3), 6)
	tube(BOIS, Vector3(0, 0.26, 0), Vector3(0, 0.72, 0), 0.015, 0.013, c_manche, 6)
	for s: int in [-1, 1]:
		barre(BOIS, Vector3(0, 0.71, 0), Vector3(s * 0.045, 0.77, 0), 0.016, c_manche)
	barre(BOIS, Vector3(-0.055, 0.775, 0), Vector3(0.055, 0.775, 0), 0.022, c_manche.darkened(0.15))


## Pioche, fer en haut.
func pioche(c_manche: Color = C_BOIS_CLAIR, c_fer: Color = C_ACIER) -> void:
	tube(BOIS, Vector3.ZERO, Vector3(0, 0.7, 0), 0.014, 0.018, c_manche, 6)
	piece(METAL, 0, 0.62, 0, 0.05, 0.065, 0.045, c_fer.darkened(0.35), 0.006)
	for s: int in [-1, 1]:
		tube(METAL, Vector3(s * 0.02, 0.655, 0), Vector3(s * 0.11, 0.645, 0), 0.02, 0.017, c_fer.darkened(0.15), 4)
		tube(METAL, Vector3(s * 0.105, 0.646, 0), Vector3(s * 0.19, 0.59, 0), 0.017, 0.004, c_fer.lightened(0.1), 4)


## Masse de carrier, tête en haut.
func masse(c_manche: Color = C_BOIS_CLAIR, c_fer: Color = C_FER) -> void:
	tube(BOIS, Vector3.ZERO, Vector3(0, 0.62, 0), 0.014, 0.016, c_manche, 6)
	piece(METAL, 0, 0.56, 0, 0.17, 0.075, 0.075, c_fer, 0.014)
	for s: int in [-1, 1]:
		piece(METAL, s * 0.084, 0.57, 0, 0.006, 0.055, 0.055, C_ACIER)


## Lampe de mineur à Lumérite, avec son anneau.
func lampe(c: Color = C_LUMERITE) -> void:
	tour(METAL, Vector3.ZERO, [Vector2(0.055, 0), Vector2(0.058, 0.03), Vector2(0.042, 0.05), Vector2(0, 0.05)], C_LAITON, 8)
	b.cylindre(_lueur, 0, 0.05, 0, 0.032, 0.032, 0.08, c, 6)
	for i: int in 4:
		var a := TAU * (i + 0.5) / 4
		var p := Vector3(cos(a) * 0.042, 0.045, sin(a) * 0.042)
		barre(METAL, p, p + Vector3.UP * 0.09, 0.008, C_FER)
	tour(METAL, Vector3(0, 0.13, 0), [Vector2(0.055, 0), Vector2(0.05, 0.02), Vector2(0.02, 0.05), Vector2(0, 0.052)], C_LAITON.darkened(0.15), 8)
	anse(METAL, Vector3(0, 0.175, 0), 0.03, 0.0, PI, 0.005, C_FER, 5)


## Seau. contenu : couleur de ce qu'il porte ; transparent : vide.
func seau(c: Color = Color("8b9099"), dedans: Color = Color.TRANSPARENT, r: float = 0.14, g: int = METAL) -> void:
	var h := r * 1.75
	tour(g, Vector3.ZERO, [Vector2(r * 0.74, 0), Vector2(r, h), Vector2(r * 0.92, h), Vector2(r * 0.7, 0.02), Vector2(0, 0.02)], c, 10, g == BOIS)
	for y: float in [0.12, 0.72]:
		cercle(METAL, 0, h * y, 0, r * lerpf(0.75, 1.0, y), 0.018, c.darkened(0.3) if g == METAL else C_FER, 10, 0.006)
	for s: int in [-1, 1]:
		piece(METAL, s * r * 0.98, h - 0.035, 0, 0.012, 0.045, 0.03, C_FER)
	# anse rabattue sur le côté
	pousser(Vector3(0, h - 0.015, 0), Vector3(1.15, 0, 0))
	anse(METAL, Vector3.ZERO, r, 0.0, PI, 0.006, C_FER, 7)
	tirer()
	if dedans.a > 0.0:
		tour(SABLE, Vector3(0, h * 0.8, 0), [Vector2(r * 0.88, 0), Vector2(r * 0.4, 0.03), Vector2(0, 0.045)], dedans, 10)


## Sac de toile debout, noué d'une ficelle.
func sac(c: Color = Color("b79c6e"), h: float = 0.34) -> void:
	var r := h * 0.42
	tour(TOILE, Vector3.ZERO, [Vector2(r * 0.85, 0), Vector2(r * 1.08, h * 0.2), Vector2(r, h * 0.5), Vector2(r * 0.66, h * 0.74), Vector2(r * 0.26, h * 0.84), Vector2(r * 0.44, h), Vector2(0, h * 0.95)], c, 9, false, 0.06)
	cercle(TOILE, 0, h * 0.81, 0, r * 0.27, 0.022, C_CORDE.darkened(0.35), 7, 0.01)


## Sac couché, à moitié tassé (le long de X).
func sac_couche(c: Color = Color("b79c6e"), l: float = 0.36) -> void:
	pousser(Vector3(-l / 2, l * 0.24, 0), Vector3(0, 0, -PI / 2))
	var r := l * 0.27
	tour(TOILE, Vector3.ZERO, [Vector2(0, 0), Vector2(r * 0.8, 0.02), Vector2(r * 1.05, l * 0.3), Vector2(r, l * 0.65), Vector2(r * 0.55, l * 0.88), Vector2(r * 0.3, l * 0.94), Vector2(r * 0.5, l * 1.05), Vector2(0, l)], c, 8, false, 0.07)
	tirer()


## Tonneau de douves cerclées, couvercle en retrait.
func tonneau(h: float = 0.38, c: Color = C_BOIS, r: float = 0.18) -> void:
	tour(BOIS, Vector3.ZERO, [Vector2(0, 0.012), Vector2(r * 0.7, 0.012), Vector2(r * 0.7, 0), Vector2(r * 0.76, 0), Vector2(r * 0.93, h * 0.24), Vector2(r, h * 0.5), Vector2(r * 0.93, h * 0.76), Vector2(r * 0.77, h), Vector2(r * 0.68, h), Vector2(r * 0.68, h * 0.94), Vector2(0, h * 0.94)], c, 12, true)
	for i: int in 4:
		# fond du dessus : quatre planches arrondies
		var x0 := r * 0.66 * (i - 2) / 2.0
		var x1 := x0 + r * 0.32
		var z0 := sqrt(maxf(0.0, pow(r * 0.67, 2) - x0 * x0))
		var z1 := sqrt(maxf(0.0, pow(r * 0.67, 2) - x1 * x1))
		poly(BOIS, [Vector3(x0, h * 0.95, z0), Vector3(x1, h * 0.95, z1), Vector3(x1, h * 0.95, -z1), Vector3(x0, h * 0.95, -z0)], varier(c.lightened(0.1)), Vector3.BACK, Vector3.UP)
	# cercles plaqués sur le galbe
	for q: Array in [[0.02, 0.1, 0.776, 0.831], [0.24, 0.31, 0.93, 0.949], [0.69, 0.76, 0.949, 0.93], [0.9, 0.98, 0.837, 0.783]]:
		tour(METAL, Vector3.ZERO, [Vector2(r * q[2], h * q[0]), Vector2(r * q[2] + 0.007, h * q[0]), Vector2(r * q[3] + 0.007, h * q[1]), Vector2(r * q[3], h * q[1])], C_FER, 12)
	tube(BOIS, Vector3(0, h * 0.5, r * 0.97), Vector3(0, h * 0.5, r * 1.1), 0.022, 0.017, C_BOIS_CLAIR, 6)


## Caisse clouée : panneaux de planches, montants et écharpe sur chaque côté.
func caisse(t: float, c: Color = C_BOIS, ouverte: bool = false) -> void:
	var e := t * 0.11
	if ouverte:
		bac(PLANCHES, 0.01, t * 0.96, t * 0.94, t * 0.94, t * 0.94, t * 0.94, e * 0.5, c)
	else:
		piece(PLANCHES, 0, 0.01, 0, t * 0.94, t * 0.94, t * 0.94, c.darkened(0.1))
		for i: int in 4:
			piece(BOIS, (i - 1.5) * t * 0.235, t * 0.95, 0, t * 0.22, t * 0.05, t * 0.98, varier(c.lightened(0.12)))
	for k: int in 4:
		pousser(Vector3.ZERO, Vector3(0, k * PI / 2, 0))
		for s: int in [-1, 1]:
			piece(BOIS, s * (t / 2 - e / 2), 0, t * 0.485, e, t * 0.95, e * 0.45, varier(c.lightened(0.18)))
		for y: float in [0.0, t * 0.95 - e]:
			piece(BOIS, 0, y, t * 0.483, t - e * 2, e, e * 0.4, varier(c.lightened(0.14)))
		barre(BOIS, Vector3(-t / 2 + e, e * 0.9, t * 0.481), Vector3(t / 2 - e, t * 0.95 - e * 0.9, t * 0.481), e * 0.95, varier(c.lightened(0.1)), e * 0.34)
		for s: int in [-1, 1]:
			for y: float in [e * 0.5, t * 0.95 - e * 0.5]:
				piece(METAL, s * (t / 2 - e / 2), y - 0.005, t * 0.51, 0.011, 0.011, 0.008, C_FER)
		tirer()


## Bûche couchée le long de Z, bois clair au bout.
func buche(ou: Vector3, l: float, r: float, c: Color = C_BOIS) -> void:
	pousser(ou, Vector3(PI / 2, 0, 0))
	tour(BOIS, Vector3(0, -l / 2, 0), [Vector2(r, 0), Vector2(r * alea.randf_range(0.9, 1.0), l)], c, 7, true, 0.06)
	for s: int in [-1, 1]:
		var y := s * l / 2
		var bout: Array[Vector2] = [Vector2(r * 0.96, 0), Vector2(r * 0.55, 0.002), Vector2(r * 0.5, 0.002), Vector2(0, 0.003)]
		if s < 0:
			bout = [Vector2(0, -0.003), Vector2(r * 0.55, -0.002), Vector2(r * 0.96, 0)]
		tour(BOIS, Vector3(0, y, 0), bout, Color("cfa673"), 7)
	tirer()


## Touffe de feuilles pointues.
func touffe(ou: Vector3, r: float, c: Color, n: int = 7) -> void:
	_decal = Vector2(alea.randf(), alea.randf())
	var phase := alea.randf() * TAU
	for i: int in n:
		var a := phase + TAU * i / n
		var d := Vector3(cos(a), 0, sin(a))
		var cote := Vector3(-d.z, 0, d.x) * r * 0.3
		var k := alea.randf_range(0.8, 1.2)
		var milieu := ou + d * r * 0.55 * k + Vector3.UP * r * 0.75
		var t := varier(c, 0.16)
		feuille(FEUILLE, [ou, milieu - cote, milieu + cote], t)
		feuille(FEUILLE, [milieu + cote, milieu - cote, ou + d * r * 1.15 * k + Vector3.UP * r * alea.randf_range(0.35, 0.8)], t.lightened(0.07))


## Fleur à cinq pétales sur sa tige.
func fleur(ou: Vector3, h: float, r: float, c: Color, coeur: Color = Color("e9bf4d")) -> void:
	_decal = Vector2(alea.randf(), alea.randf())
	var haut := ou + Vector3(alea.randf_range(-0.02, 0.02), h, alea.randf_range(-0.02, 0.02))
	tube(FEUILLE, ou, haut, 0.006, 0.005, Color("5f8a48"), 3, false)
	var penche := Basis.from_euler(Vector3(alea.randf_range(0.1, 0.6), alea.randf() * TAU, 0))
	for i: int in 5:
		var a := TAU * i / 5
		var d := penche * Vector3(cos(a), 0.18, sin(a))
		var q := penche * Vector3(-sin(a), 0, cos(a)) * r * 0.5
		feuille(UNI, [haut, haut + d * r * 0.65 + q, haut + d * r * 1.1, haut + d * r * 0.65 - q], varier(c, 0.08))
	piece(UNI, haut.x, haut.y, haut.z, r * 0.5, r * 0.3, r * 0.5, coeur)


## Chope d'étain ou de grès pleine de bière.
func chope() -> void:
	tour(BOIS, Vector3.ZERO, [Vector2(0.036, 0), Vector2(0.04, 0.09), Vector2(0.033, 0.09), Vector2(0.03, 0.075)], C_BOIS_CLAIR, 8, true)
	for y: float in [0.012, 0.062]:
		cercle(METAL, 0, y, 0, 0.037, 0.012, C_ACIER.darkened(0.2), 8, 0.004)
	tour(UNI, Vector3(0, 0.078, 0), [Vector2(0.036, 0), Vector2(0.03, 0.022), Vector2(0, 0.026)], Color("f6ecd4"), 7)
	anse(METAL, Vector3(0.038, 0.045, 0), 0.026, -PI / 2, PI / 2, 0.006, C_ACIER.darkened(0.2), 5)


func bouteille(c: Color, h: float = 0.2) -> void:
	tour(METAL, Vector3.ZERO, [Vector2(h * 0.17, 0), Vector2(h * 0.17, h * 0.55), Vector2(h * 0.07, h * 0.74), Vector2(h * 0.07, h * 0.94), Vector2(0, h * 0.94)], c, 7)
	tour(BOIS, Vector3(0, h * 0.93, 0), [Vector2(h * 0.055, 0), Vector2(h * 0.055, h * 0.07), Vector2(0, h * 0.07)], C_BOIS_CLAIR, 5)
	cercle(PAPIER, 0, h * 0.18, 0, h * 0.165, h * 0.24, C_PAPIER, 7, 0.003)


func assiette(c: Color = C_PAPIER) -> void:
	tour(UNI, Vector3.ZERO, [Vector2(0.05, 0), Vector2(0.095, 0.016), Vector2(0.085, 0.018), Vector2(0.055, 0.007), Vector2(0, 0.007)], c, 10)
