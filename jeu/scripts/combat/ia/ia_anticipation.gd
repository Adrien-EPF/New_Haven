class_name IaAnticipation
extends IaCombat
## Protectrice mixte qui regarde plus loin : elle joue en pensée son tour d'équipe complet, fait
## répondre l'adversaire au mieux, et garde le premier coup de la suite la plus favorable.
## L'adversaire imaginé joue comme IaCombat. Réglages : « anticipation » dans donnees/combat/ia.json.

var _adverse: IaCombat
var _reglages: Dictionary


func _init(donnees: DonneesCombat, graine: int = 0) -> void:
	super(donnees, graine)
	_reglages = donnees.ia["anticipation"]
	_adverse = IaCombat.new(donnees, graine)
	_adverse.bruit = 0.0


func choisir(m: MoteurCombat, camp: int) -> Plan:
	var meilleur: Plan = null
	var maximum := -INF
	for p: PersoCombat in m.a_jouer(camp):
		for plan: Plan in meilleurs_plans(m, p, int(_reglages["largeur_premier"])):
			var suite := m.cloner()
			suite.jouer(suite.persos[p.indice], plan.chemin, plan.action)
			var valeur := _meilleure_suite(suite, camp) + plan.note * float(_reglages["part_note"])
			if valeur > maximum:
				maximum = valeur
				meilleur = plan
	return meilleur


## Valeur de la position une fois que le reste de l'équipe, puis l'adversaire, ont joué.
func _meilleure_suite(m: MoteurCombat, camp: int) -> float:
	if m.fini or m.a_jouer(camp).is_empty():
		return _apres_riposte(m, camp)
	var maximum := -INF
	for p: PersoCombat in m.a_jouer(camp):
		for plan: Plan in meilleurs_plans(m, p, int(_reglages["largeur_second"])):
			var suite := m.cloner()
			suite.jouer(suite.persos[p.indice], plan.chemin, plan.action)
			maximum = maxf(maximum,
				_meilleure_suite(suite, camp) + plan.note * float(_reglages["part_note"]))
	return maximum


func _apres_riposte(m: MoteurCombat, camp: int) -> float:
	if not m.fini:
		m.debut_camp(1 - camp)
		m.passer_les_figes(1 - camp)
		while not m.fini and not m.a_jouer(1 - camp).is_empty():
			var plan := _adverse.choisir(m, 1 - camp)
			m.jouer(m.persos[plan.perso], plan.chemin, plan.action)
	return _valeur(m, camp)


## Forces restantes : PV (en % × 0,6, comme les notes), personnages debout, énergie.
func _valeur(m: MoteurCombat, camp: int) -> float:
	var total := 0.0
	for p: PersoCombat in m.persos:
		if not p.vivant():
			continue
		var x := 60.0 * p.pv / p.pvmax + float(_reglages["valeur_vivant"])
		x += p.nrj * float(_reglages["valeur_energie"])
		if p.fige > 0:
			x -= _w("prime_fige")
		total += x if p.camp == camp else -x
	return total
