extends SceneTree
## Fait jouer IaAnticipation contre IaCombat en 2 contre 2, pour vérifier qu'anticiper sert à quelque chose.
## godot --headless --path jeu --script res://tests/tournoi_ia.gd -- <première graine> <nombre de séries>
## [réglages d'anticipation à essayer, en JSON]
## Une série = 4 combats : chaque IA joue chaque équipe, en commençant ou non.

const PORTES: Array[String] = ["maewa", "kaio", "sixtine", "jordan"]
const MAX_TOURS := 60

var _temps_max: int
var _temps_total: int
var _coups: int


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var donnees := DonneesCombat.new(PORTES)
	if args.size() > 2:
		donnees.ia["anticipation"].merge(JSON.parse_string(args[2]), true)
	var bilan := {"anticipation": 0, "simple": 0, "nul": 0}
	# victoires de l'anticipation selon l'équipe qu'elle joue et qui commence (sur <nombre de séries>)
	var detail := {}
	var par_equipe := {"maewa-kaio": 0, "sixtine-jordan": 0}
	var tours := 0
	var combats := 0
	for graine: int in range(int(args[0]), int(args[0]) + int(args[1])):
		for camp_malin: int in 2:
			for premier: int in 2:
				var r := _combat(donnees, graine, camp_malin, premier)
				combats += 1
				tours += r[1]
				var cle := "%s, %s" % [par_equipe.keys()[camp_malin], "commence" if premier == camp_malin else "seconde"]
				detail[cle] = detail.get(cle, 0) + int(r[0] == camp_malin)
				if r[0] < 0:
					bilan["nul"] += 1
				else:
					bilan["anticipation" if r[0] == camp_malin else "simple"] += 1
					par_equipe[par_equipe.keys()[r[0]]] += 1
	print("RESULTAT ", JSON.stringify({"combats": combats, "bilan": bilan, "equipes": par_equipe, "detail": detail,
		"tours_moyens": tours / float(combats), "ms_moyen": _temps_total / float(_coups) / 1000.0,
		"ms_max": _temps_max / 1000.0}))
	quit()


## [gagnant, tours]
func _combat(donnees: DonneesCombat, graine: int, camp_malin: int, premier: int) -> Array[int]:
	var m := MoteurCombat.new(donnees, "2-contre-2", ["maewa", "kaio"], ["sixtine", "jordan"])
	var ias: Array[IaCombat] = [IaCombat.new(donnees, graine), IaCombat.new(donnees, graine + 1000)]
	if not donnees.ia["anticipation"].has("temoin"):     # témoin : deux IA simples
		ias[camp_malin] = IaAnticipation.new(donnees, graine)
	for camp: int in 2:
		var cases := ias[camp].placer(m, camp)
		for i: int in cases:
			m.poser(m.persos[i], cases[i])
	var tour := 0
	while not m.fini and tour < MAX_TOURS:
		tour += 1
		for camp: int in [premier, 1 - premier]:
			if m.fini:
				break
			m.debut_camp(camp)
			m.passer_les_figes(camp)
			while not m.fini and not m.a_jouer(camp).is_empty():
				var debut := Time.get_ticks_usec()
				var plan := ias[camp].choisir(m, camp)
				if camp == camp_malin:
					var duree := Time.get_ticks_usec() - debut
					_temps_max = maxi(_temps_max, duree)
					_temps_total += duree
					_coups += 1
				m.jouer(m.persos[plan.perso], plan.chemin, plan.action)
	return [m.gagnant if m.fini else -1, tour]
