"""IA gloutonne et profils scriptés.

La gloutonne note chaque couple (case d'arrivée, action) sans regarder plus loin que
son propre coup. Unité des notes : environ 1 point = 1 % des PV d'une cible × 0,6.
Les profils sont la même IA avec d'autres poids (reglages.json) ou d'autres contraintes.
"""
import random

from .moteur import ORTHO, Mur, distance

OFFENSIFS = ("frappe", "differee", "fil")


def nom_ia(profil):
    """Nom d'une IA dans les textes du rapport : « IA gloutonne », « IA tacticienne »."""
    if not isinstance(profil, str):      # plusieurs IA de référence
        return "de référence (tirée au hasard)"
    return {"glouton": "gloutonne"}.get(profil, profil)


class IA:
    def __init__(self, profil="glouton", poids=None, graine=0, spam=None, roles=None,
                 placement=None):
        self.profil = profil
        self.w = poids or {}
        self.alea = random.Random(graine)
        self.spam = spam or {}       # {id personnage: id variante}
        self.roles = roles or {}     # bloqueurs et fragiles (reglages.json)
        self.placement = placement or {}
        self.cible = None            # fragile adverse à concentrer
        # tacticienne : défenses notées sur les dégâts qu'elles arrêtent (test 4)
        self.tactique = bool(self.w.get("tactique"))
        self._rayons_p = None        # (perso, rayons) du personnage en cours d'évaluation
        self._rate = 0               # chance que la dernière frappe notée soit remboursée
        self._chemins = {}

    # ------------------------------------------------------------ interface
    def choisir(self, combat, attente):
        """Rend (perso, (chemin, action)) parmi les personnages qui n'ont pas joué."""
        if self.profil == "hasard":
            p = self.alea.choice(attente)
            return p, self._hasard(combat, p)
        meilleur = None
        self.cible = self._fragile_expose(combat, attente[0].camp)
        for p in attente:
            note, plan = self.evaluer(combat, p)
            if meilleur is None or note > meilleur[0]:
                meilleur = (note, p, plan)
        return meilleur[1], meilleur[2]

    def choisir_entrant(self, combat, options):
        """Renfort : le plus résistant dans son état actuel, loin des ennemis à égalité."""
        if self.profil == "hasard":
            return self.alea.choice(options)

        def valeur(o):
            p, c = o
            loin = min((distance(c, e.pos) for e in combat.persos(1 - p.camp)), default=0)
            return p.pv * p.defense, loin, p.id
        return max(options, key=valeur)

    def placer(self, combat, camp):
        """Placement de départ : {perso: case}, dans la formation du format.

        `critere` choisit qui va devant, `ligne` où (hasard, milieu, bord), et `derriere`
        si le plus fragile se met juste derrière lui (sinon : au hasard).
        """
        critere = {
            "resistance": lambda p: -p.pvmax * p.defense,
            "fragilite": lambda p: p.pvmax * p.defense,
            "vitesse": lambda p: -p.vitesse,
            "attaque": lambda p: -p.attaque,
            "hasard": lambda p: 0,
        }[self.placement.get("critere", "resistance")]
        equipe = list(combat.terrain[camp])
        if self.placement.get("critere") == "hasard":
            combat.alea.shuffle(equipe)
        else:
            equipe.sort(key=lambda p: (critere(p), p.id))
        cases, occupees = {}, []
        for g in sorted(combat.formations[camp], key=lambda g: -g["colonne"]):
            groupe, equipe = equipe[:g["nombre"]], equipe[g["nombre"]:]
            lignes = list(range(combat.lignes))
            if len(combat.terrain[camp]) == 1:
                lignes = [combat.lignes // 2]
            else:
                combat.alea.shuffle(lignes)
            milieu = combat.lignes // 2
            if not occupees and self.placement.get("ligne") == "milieu":
                lignes.sort(key=lambda l: l != milieu)
            elif not occupees and self.placement.get("ligne") == "bord":
                lignes.sort(key=lambda l: l == milieu)
            if occupees and self.placement.get("derriere") == "fragile":
                groupe.sort(key=lambda p: p.pvmax * p.defense)
                lignes.sort(key=lambda l: l not in occupees)
            for p, l in zip(groupe, lignes):
                cases[p] = (l, combat.profondeur(camp, g["colonne"]))
            occupees += lignes[:len(groupe)]
        return cases

    # ------------------------------------------------------------ rôles (IA protectrices)
    def _est(self, p, role):
        return p.id in self.roles.get(role, ())

    def _insistance(self, q):
        return 1 + self.w.get("cible_fragile", 0) if q is self.cible else 1

    def _devant(self, combat, p, pos):
        """Un allié se tient devant cette case, sur la même ligne, sans ennemi entre les deux."""
        sens = 1 if p.camp == 0 else -1
        c = pos[1] + sens
        while 0 <= c < combat.colonnes:
            o = combat.occ.get((pos[0], c))
            if o and o is not p:
                return o.camp == p.camp
            c += sens
        return False

    def _escorte(self, combat, p, pos, ennemis):
        """À quel point un bloqueur sur cette case se tient entre l'ennemi et les fragiles."""
        sens = 1 if p.camp == 0 else -1
        total = 0
        for q in combat.persos(p.camp):
            avance = (pos[1] - q.pos[1]) * sens
            if q is p or avance <= 0 or not self._est(q, "fragiles"):
                continue
            if not any((e.pos[1] - pos[1]) * sens > 0 for e in ennemis):
                continue
            ecart = abs(pos[0] - q.pos[0])
            x = (1 if ecart == 0 else 0.5 if ecart == 1 else 0.2) / (1 + 0.5 * (avance - 1))
            if ecart == 0 and any(
                    b is not p and b.pos[0] == q.pos[0] and (b.pos[1] - q.pos[1]) * sens > 0
                    for b in combat.persos(p.camp) if self._est(b, "bloqueurs")):
                x *= 0.3            # cette ligne est déjà gardée
            total += x
        return total

    def _fragile_expose(self, combat, camp):
        """Fragile adverse le plus exposé : dégâts possibles rapportés à ses PV."""
        if not self.w.get("cible_fragile"):
            return None
        cibles = [q for q in combat.persos(1 - camp) if self._est(q, "fragiles")]
        if not cibles:
            return None
        menaces = self._menaces(combat, 1 - camp)

        def exposition(q):
            brut = sum(self._force(m, q, distance(m[0], q.pos)) for m in menaces) / q.resistance
            return brut / q.pv * (0.6 if self._devant(combat, q, q.pos) else 1)
        return max(cibles, key=lambda q: (exposition(q), q.id))

    def _carte_menace(self, combat, p):
        """Pour chaque ennemi : {case: plus gros coup possible à son prochain tour}.

        Déplacements et trajectoires exacts ; p est retiré de la grille, puisqu'il cherche
        une case. Les murs et les alliés de p bloquent l'ennemi comme dans le moteur.
        """
        ou = p.pos
        present = combat.occ.get(ou) is p
        if present:
            del combat.occ[ou]
        cartes = []
        for e in combat.persos(1 - p.camp):
            if e.fige:
                continue
            carte = {}
            coups = []
            for v in e.variantes:
                if "degats" not in v or v["cout"] > e.nrj or v["genre"] == "attente":
                    continue
                f = v["degats"] * v.get("coups", 1) * e.puissance * (1 - p.esquive(v))
                coups.append((f * (0.6 if v["genre"] == "differee" else 1), v))
            coups.sort(key=lambda x: -x[0])
            for pos in combat.atteignables(e):
                for f, v in coups:
                    if v["genre"] == "fil":
                        if p not in e.fils:
                            continue
                        cases = [(l, c) for l in range(combat.lignes)
                                 for c in range(combat.colonnes)]
                    else:
                        cases = self._portee_exacte(combat, e, pos, v)
                    for c in cases:
                        if carte.get(c, 0) < f:
                            carte[c] = f
            cartes.append(carte)
        if present:
            combat.occ[ou] = p
        return cartes

    @staticmethod
    def _portee_exacte(combat, e, pos, v):
        """Cases que l'attaque v de e peut toucher depuis pos."""
        z = v["zone"]
        forme = z["forme"]
        l, col = pos
        sens = (1, -1) if combat.regles["orientation_libre"] else ((1, -1)[e.camp],)
        if forme in ("ligne", "charge", "ligne-voisine"):
            res = []
            lignes = (l - 1, l + 1) if forme == "ligne-voisine" else (l,)
            direct = v.get("trajectoire") == "direct" or forme == "charge"
            for ligne in lignes:
                for s in sens:
                    for i in range(1, (z["portee"] or combat.colonnes) + 1):
                        c = (ligne, col + s * i)
                        if not combat.dans(c) or c in combat.murs:
                            break
                        res.append(c)
                        o = combat.occ.get(c)
                        if o is None or o is e:
                            if forme == "charge" and not combat.entrable(c, sauf=e):
                                break
                            continue
                        if o.camp == e.camp:
                            if o.est_mur or forme == "charge" or (
                                    direct and combat.regles["allies_bloquent_tirs_directs"]):
                                break
                            continue
                        if v.get("explosion"):
                            res += [(c[0] + a, c[1] + b) for a, b in ORTHO]
                        if direct or o.est_mur:
                            break
            return res
        if forme == "colonne":
            return [(a, col + s * z["distance"]) for s in sens for a in range(combat.lignes)]
        if forme in ("voisine", "croix"):
            n = 1 + v.get("elan", 0)
            return [(l + a, col + b) for a in range(-n, n + 1) for b in range(-n, n + 1)
                    if 0 < abs(a) + abs(b) <= n]
        if forme == "avant-arriere":
            return [(l, col + 1), (l, col - 1)]
        if forme == "avant-cotes":
            return [(l, col + s) for s in sens] + [(l - 1, col), (l + 1, col)]
        return [(a, b) for a in range(combat.lignes) for b in range(combat.colonnes)
                if z["portee_min"] <= distance(pos, (a, b)) <= z["portee"]]

    # ------------------------------------------------------------ actions possibles
    def _permises(self, combat, p):
        vs = [v for v in p.variantes if v["cout"] <= p.nrj]
        if self.profil == "spammeur":
            voulue = self.spam.get(p.id)
            choix = [v for v in vs if v["id"] == voulue]
            if choix and choix[0]["genre"] == "fil" and not any(
                    q.vivant and q.pos for q in p.fils):
                choix = []
            # faute d'énergie (ou de fil), il se rabat sur ses attaques classiques
            return choix or [v for v in vs if v["categorie"] == "classique"
                             and v["genre"] == "frappe"]
        if self.profil == "varie" and p.derniere:
            vs = [v for v in vs if v["id"] != p.derniere]
        if self.w.get("sans_defense"):
            vs = [v for v in vs if v["genre"] not in ("posture", "couverture", "murs")]
        return vs

    def _hasard(self, combat, p):
        att = combat.atteignables(p)
        pos = self.alea.choice(sorted(att))
        chemin = att[pos][1]
        options = [("preparer",)]
        for v in p.variantes:
            if v["cout"] > p.nrj:
                continue
            g, choix = v["genre"], []
            if g == "frappe":
                if v.get("elan"):
                    choix = [(pos, d) for d in ORTHO]
                else:
                    choix = combat.visees(p, pos, v)
            elif g in ("posture", "couverture"):
                choix = [None] if not (p.forme and v.get("posture", {}).get("durable")) else []
            elif g == "murs":
                choix = self._visees_murs(combat, p, pos, v)
            elif g == "attente":
                choix = range(combat.lignes)
            elif g == "differee":
                choix = self._cibles_differee(combat, p, pos, v)
            elif g == "fil":
                choix = [q for q in p.fils if q.vivant and q.pos and
                         self._fil_possible(combat, p, pos, q)]
                choix.sort(key=lambda q: q.id)
            elif g == "case":
                choix = self._cases_cloche(combat, pos, v)
            elif g == "deplacement":
                choix = [(q, ch) for q in combat.persos(p.camp) if q is not p
                         for c, ch in sorted(combat.destinations(q, v).items())
                         if pos not in ch]
                choix += [(p, ch) for c, ch in sorted(combat.destinations(p, v, pos).items())]
            choix = list(choix)
            if choix:
                options.append(("attaque", v, self.alea.choice(choix)))
        if combat.objets[p.camp] > 0:
            for o in combat.d.objets:
                options.append(("objet", o, p))
        if p.forme:
            options.append(("quitter-posture",))
        if combat.peut_sortir(p, pos):
            options.append(("sortir", self.alea.choice(combat.remplacants(p.camp, pos[0]))))
        return chemin, self.alea.choice(options)

    def _visees_murs(self, combat, p, pos, v):
        z, res = v["zone"], []
        if z["forme"] == "case":
            for l in range(combat.lignes):
                for c in range(combat.colonnes):
                    x = (l, c)
                    if x != pos and distance(pos, x) <= z["portee"] and x not in combat.murs \
                            and combat.occ.get(x, p) is p:
                        res.append(x)
        else:
            for c in range(combat.colonnes):
                if 0 < abs(c - pos[1]) <= z["portee"] and combat.cases_murs(v, c):
                    res.append(c)
        return res

    def _cibles_differee(self, combat, p, pos, v):
        z = v["zone"]
        return [q for q in combat.persos(1 - p.camp)
                if z["portee_min"] <= distance(pos, q.pos) <= z["portee"]]

    def _cases_cloche(self, combat, pos, v):
        z = v["zone"]
        return [(l, c) for l in range(combat.lignes) for c in range(combat.colonnes)
                if z["portee_min"] <= distance(pos, (l, c)) <= z["portee"]
                and (l, c) not in combat.murs]

    @staticmethod
    def _fil_possible(combat, p, pos, q):
        for a, b in ORTHO:
            c = (q.pos[0] + a, q.pos[1] + b)
            if c == pos or combat.entrable(c, sauf=p):
                return True
        return False

    # ------------------------------------------------------------ menaces
    def _menaces(self, combat, camp):
        """Pour chaque ennemi : (pos, [meilleure base × attaque à distance d], [la même,
        attaques impossibles à esquiver seulement])."""
        res = []
        for e in combat.persos(1 - camp):
            if e.fige:
                continue
            table = [0.0] * (combat.lignes + combat.colonnes)
            sure = [0.0] * len(table)
            bouge = combat.budget(e)
            for v in e.variantes:
                if "degats" not in v or v["cout"] > e.nrj or v["genre"] == "attente":
                    continue
                z = v.get("zone", {"forme": "cloche", "portee": 99})
                portee = z.get("portee") or {"ligne": combat.colonnes}.get(
                    z["forme"], z.get("distance", 1) + (1 if z["forme"] == "colonne" else 0))
                if v["genre"] == "fil" and not e.fils:
                    continue
                f = v["degats"] * v.get("coups", 1) * e.puissance
                if v["genre"] == "differee":
                    f *= 0.6
                for d in range(min(len(table), portee + bouge + v.get("elan", 0) + 1)):
                    if f > table[d]:
                        table[d] = f
                    if f > sure[d] and not v.get("esquivable"):
                        sure[d] = f
            res.append((e.pos, table, sure))
        return res

    @staticmethod
    def _force(menace, p, d):
        """Plus gros coup d'un ennemi sur p à distance d, en tenant compte de son esquive."""
        _, table, sure = menace
        if p.fige or p.est_mur or not p.esquive_base:
            return table[d]
        return max(table[d] * (1 - p.esquive_base), sure[d])

    @staticmethod
    def _menace(menaces, p, pos):
        """(somme, maximum) des PV que l'ennemi pourrait enlever à p sur cette case."""
        somme = maxi = 0.0
        for m in menaces:
            f = IA._force(m, p, distance(m[0], pos)) / p.resistance
            somme += f
            if f > maxi:
                maxi = f
        if p.forme:
            r = 1 - p.forme.get("reduction", 0)
            somme, maxi = somme * r, maxi * r
        return min(somme, p.pv), min(maxi, p.pv)

    @staticmethod
    def _transfert(combat, q, p):
        """Facteur sur les dégâts prévus pour q quand p les prend à sa place."""
        return (q.defense / p.defense) ** combat.regles.get("degats_exposant_defense", 1)

    # ------------------------------------------------------------ évaluation
    def evaluer(self, combat, p):
        if not combat.persos(1 - p.camp):     # tous KO, leurs renforts entreront à leur tour
            return 0.0, ((), ("preparer",))
        w = dict(self.w)
        menaces = self._menaces(combat, p.camp)
        self._rayons_p, self._chemins = None, {}
        # lassitude : plus il attend sans attaquer, moins la défense et le danger pèsent
        lasse = w["lassitude"] ** max(0, p.passif - 1)
        w["danger"] *= lasse
        if not (self.tactique and not w.get("lassitude_defense", True)
                and self._fragile_menace(combat, p.camp, menaces)):
            w["defense"] *= lasse
        for k in ("abri", "derriere", "escorte", "recul"):
            w[k] = w.get(k, 0) * lasse
        if self.tactique:
            self._compter_calme(combat, p, menaces)
        fragile, bloqueur = self._est(p, "fragiles"), self._est(p, "bloqueurs")
        carte = self._carte_menace(combat, p) if fragile and w["abri"] else None
        ennemis = combat.persos(1 - p.camp)
        par_pv = 60 / p.pvmax
        couvertes = {e.attente[0]: combat.degats(e, p, e.attente[1]) * (1 - p.esquive(e.attente[1]))
                     for e in ennemis if e.attente}

        def risque(c):
            r = combat.regle_effet(c).get("degats_entree", 0)
            return r + couvertes.get(c[0], 0)

        att = combat.atteignables(p, risque)
        permises = self._permises(combat, p)
        offensives = [v for v in permises if v["genre"] == "frappe"]
        portee = self._portee_preferee(combat, p)
        ratio = p.pv / p.pvmax
        banc = combat.banc(p.camp) if not w.get("sans_remplacement") else []
        repli = bool(banc) and ratio < w["seuil_sortie"] and any(
            b.pv / b.pvmax > ratio + 0.25 for b in banc)
        col_banc = combat.colonne_banc(p.camp)

        positions, meilleur = {}, None
        for pos, (r, chemin) in att.items():
            somme, maxi = self._menace(menaces, p, pos)
            note = -w["risque"] * r * par_pv
            note -= w["danger"] * somme * par_pv * (1.5 if ratio < 0.35 else 1)
            e = combat.effets.get(pos)
            if e:
                regle = combat.d.effets[e.type]
                note -= regle.get("degats_fin_tour", 0) * par_pv
                if regle.get("soin_fin_tour") and e.camp == p.camp:
                    note += min(regle["soin_fin_tour"], p.pvmax - p.pv) * par_pv
            proche = min(distance(pos, q.pos) for q in ennemis)
            if repli:
                note -= 2.0 * abs(pos[1] - col_banc)
            else:
                note -= w["approche"] * max(0, proche - portee)
                if proche > portee + p.depl:
                    note -= w["approche"] * (proche - portee - p.depl) * 0.5
                if w["recul"] and portee >= 2:
                    note += w["recul"] * min(proche, portee)
                if self.cible and self.cible in ennemis:
                    note -= w.get("approche_cible", 0) * max(
                        0, distance(pos, self.cible.pos) - portee)
                if carte is not None:
                    note -= w["abri"] * min(p.pv, sum(
                        m.get(pos, 0) for m in carte) / p.resistance) * par_pv
                if fragile and w["derriere"] and self._devant(combat, p, pos):
                    note += w["derriere"]
                if bloqueur and w["escorte"]:
                    note += w["escorte"] * self._escorte(combat, p, pos, ennemis)
            positions[pos] = (note, somme, maxi)

        def proposer(note, pos, action):
            nonlocal meilleur
            # départage stable mais non biaisé par l'ordre des cases
            note += self.alea.random() * 0.05
            if meilleur is None or note > meilleur[0]:
                meilleur = (note, pos, action)

        for pos, (base, somme, maxi) in positions.items():
            for v in offensives:
                if v.get("elan"):
                    visees = self._visees_elan(combat, p, pos, v, ennemis)
                else:
                    visees = combat.visees(p, pos, v)
                cout = v["cout"] * w["prix_energie"]
                for visee in visees:
                    note = self.noter_frappe(combat, p, pos, v, visee)
                    if note is not None:
                        proposer(base + note - cout * (1 - self._rate), pos,
                                 ("attaque", v, visee))
            self._actions_de_case(combat, p, pos, base, somme, maxi, permises, proposer, par_pv,
                                  ennemis, menaces, w)
            # remplacement
            if combat.banc(p.camp) and combat.peut_sortir(p, pos):
                if self.profil == "change-trop":
                    if self.alea.random() < 0.4:
                        proposer(1000, pos, ("sortir", self.alea.choice(combat.remplacants(p.camp, pos[0]))))
                elif banc:
                    self._remplacement(combat, p, pos, base, ratio, portee, proposer, ennemis)
        self._actions_libres(combat, p, positions, permises, menaces, proposer, w)
        note, pos, action = meilleur
        return note, (att[pos][1], action)

    def _portee_preferee(self, combat, p):
        """Plus longue portée offensive utilisable : sert à décider de s'approcher."""
        m = 1
        for v in self._permises(combat, p):
            if v["genre"] in ("frappe", "differee"):
                z = v["zone"]
                m = max(m, 4 if z["forme"] == "ligne" and not z["portee"] else z.get("portee") or
                        z.get("distance", 1))
        return m if m <= 2 else m - 1

    def _visees_elan(self, combat, p, pos, v, ennemis):
        res = []
        departs = [pos]
        if not combat.retenu(p):
            for a, b in ORTHO:
                c = (pos[0] + a, pos[1] + b)
                if combat.cout_pas(pos, c) <= v["elan"] and combat.entrable(c, sauf=p):
                    departs.append(c)
        cases = [q.pos for q in ennemis] + [m.pos for m in combat.murs.values()
                                            if m.camp != p.camp]
        for d in departs:
            for c in cases:
                if distance(c, d) == 1:
                    res.append((d, (c[0] - d[0], c[1] - d[1])))
        return res

    def noter_frappe(self, combat, p, pos, v, visee):
        """Valeur estimée d'une frappe, ou None si elle ne touche rien d'utile.

        Note aussi dans self._rate la chance qu'elle soit remboursée (tout esquivé).
        """
        note, utile, rate = 0.0, False, 1
        if v.get("elan"):
            avance, visee = visee
            if avance != pos:
                note -= combat.regle_effet(avance).get("degats_entree", 0) * 60 / p.pvmax
            pos = avance
        impacts = combat.impacts(p, pos, v, visee)
        if not impacts:
            return None
        regles_effets = combat.d.effets
        for i, (cible, d) in enumerate(impacts):
            if isinstance(cible, Mur):
                if cible.camp != p.camp:
                    utile = True
                    n = min(cible.pv, combat.degats(p, cible, v) * v.get("coups", 1))
                    note += 0.12 * n
                rate = 0
                continue
            q = combat.cible_effective(p, cible)
            ennemi = q.camp != p.camp
            signe = 1 if ennemi else -self.w["tir_ami"]
            utile = utile or ennemi
            if q.posture and q.posture.get("esquive"):
                note += signe * 6
                rate = 0
                continue
            # esquivée, l'attaque n'a aucun effet : toute sa valeur sur cette cible baisse
            avant, esquive = note, q.esquive(v)
            rate *= esquive ** v.get("coups", 1)
            n = min(q.pv, combat.degats(p, q, v) * v.get("coups", 1))
            x = n * 60 / q.pvmax * self._insistance(q)
            if n >= q.pv:
                x += self.w["prime_ko"]
            elif v.get("fige") and not q.fige:
                x += self.w["prime_fige"]
            note += signe * x
            if ennemi:
                if q.differee:
                    note += 10
                if v.get("corps_a_corps") and q.posture and q.posture.get("renvoi"):
                    r = n * q.posture["renvoi"]
                    note -= min(r, p.pv) * 60 / p.pvmax + (40 if r >= p.pv else 0)
                if p.fiche.get("laisse_un_fil") and q not in p.fils:
                    note += 2
            if n >= q.pv:
                if esquive:
                    note = avant + (note - avant) * (1 - esquive)
                continue
            ou = pos if cible is p else cible.pos
            pousse = v.get("poussee")
            if pousse:
                s = -1 if pousse["sens"] == "attire" else 1
                c = (ou[0] + s * d[0], ou[1] + s * d[1])
                if c != pos and combat.entrable(c):
                    feu = combat.regle_effet(c).get("degats_entree", 0) + \
                        combat.regle_effet(c).get("degats_fin_tour", 0)
                    note += signe * (1.5 * pousse["cases"] + feu * 0.7 * 60 / q.pvmax)
                    if combat.regle_effet(ou).get("retient") and q in combat.effets[ou].retenus:
                        note -= signe * 3
            for e in v.get("effets", []):
                if e["ou"] == "centre" and i:
                    continue
                r = regles_effets[e["type"]]
                x = r.get("degats_fin_tour", 0) * 1.3 * 60 / q.pvmax
                x += 5 if r.get("retient") and q.depl else 0
                x += 1.5 if r.get("cout_entree") else 0
                note += signe * x
                if e["ou"] == "croix":
                    for a, b in ORTHO:
                        o = combat.occ.get((ou[0] + a, ou[1] + b))
                        if o and o is not p:
                            y = r.get("degats_fin_tour", 0) * 1.3 * 60 / o.pvmax
                            note += y if o.camp != p.camp else -y * self.w["tir_ami"]
            if esquive:
                note = avant + (note - avant) * (1 - esquive)
        self._rate = self._remboursable(combat, v) * rate
        return note if utile else None

    @staticmethod
    def _remboursable(combat, v):
        return int(bool(combat.regles.get("esquive_rembourse_magie"))
                   and v["categorie"] == "magique")

    def _actions_de_case(self, combat, p, pos, base, somme, maxi, permises, proposer, par_pv,
                         ennemis, menaces, w):
        partage = somme * w["part_visee"]          # dégâts attendus sur ce personnage
        red = combat.regles["preparer_reduction"]
        proposer(base + partage * red * par_pv * w["defense"], pos, ("preparer",))
        if p.forme and p.forme.get("durable"):
            if self.tactique:
                # ne sort qu'après 2 tours sans menace sur lui ni sur ceux qu'il cache
                if p.calme >= 2:
                    proposer(base + 4, pos, ("quitter-posture",))
            else:
                proche = min(distance(pos, q.pos) for q in ennemis)
                proposer(base + (4 if proche > 4 else -4), pos, ("quitter-posture",))
        for v in permises:
            g = v["genre"]
            cout = v["cout"] * w["prix_energie"]
            if g == "posture":
                q = v["posture"]
                if q.get("durable"):
                    if p.forme:
                        continue
                    if self.tactique:
                        # toute sa durée : sa propre réduction, et le mur qu'il fait
                        mur = self._arret(combat, p, [pos], perce_seul=True) if q.get("mur") else 0
                        note = (partage * q["reduction"] * par_pv + mur) * w.get("duree_forme", 1)
                        proposer(base + note * w["defense"] - cout, pos, ("attaque", v, None))
                        continue
                    note = partage * q["reduction"] * 1.8 + 0.5 * min(8, partage)
                elif q.get("esquive"):
                    note = min(partage, maxi)
                else:
                    note = partage * (q["reduction"] + 0.3 * q.get("renvoi", 0))
                if v.get("rembourse_si_non_cible"):
                    cout *= 0.6
                proposer(base + note * par_pv * w["defense"] - cout, pos, ("attaque", v, None))
            elif g == "couverture" and self.tactique:
                # l'allié voisin le plus menacé, avec la menace maximale
                best = None
                for q in combat.persos(p.camp):
                    if q is not p and distance(q.pos, pos) == 1:
                        _, m = self._menace(menaces, q, q.pos)
                        x = m * 60 / q.pvmax
                        if self._est(q, "fragiles"):
                            x *= 1 + w.get("mur_fragile", 0)
                        if best is None or x > best[0]:
                            best = (x, m, q)
                if best:
                    x, m, q = best
                    pris = min(p.pv, m * self._transfert(combat, q, p))
                    proposer(base + (x - pris * par_pv) * w["defense"], pos,
                             ("attaque", v, None))
            elif g == "couverture":
                note = 0
                for q in combat.persos(p.camp):
                    if q is not p and distance(q.pos, pos) == 1:
                        s, _ = self._menace(menaces, q, q.pos)
                        s *= w["part_visee"]
                        x = s * 60 / q.pvmax
                        if self._est(q, "fragiles"):
                            x *= 1 + w.get("mur_fragile", 0)
                        note += x - s * self._transfert(combat, q, p) * par_pv
                proposer(base + note * 0.7 * w["defense"], pos, ("attaque", v, None))
            elif g == "differee":
                for q in self._cibles_differee(combat, p, pos, v):
                    n = min(q.pv, combat.degats(p, q, v))
                    note = (n * 60 / q.pvmax * self._insistance(q) + (w["prime_ko"] if n >= q.pv else 0)) * 0.6
                    esquive = q.esquive(v)
                    note *= 1 - esquive
                    note -= somme * par_pv * 0.1
                    proposer(base + note - cout * (1 - esquive * self._remboursable(combat, v)), pos, ("attaque", v, q))
            elif g == "fil":
                for q in sorted(p.fils, key=lambda x: x.id):
                    if q.vivant and q.pos and self._fil_possible(combat, p, pos, q):
                        q2 = combat.cible_effective(p, q)
                        n = min(q2.pv, combat.degats(p, q2, v))
                        note = n * 60 / q2.pvmax * self._insistance(q2) + (w["prime_ko"] if n >= q2.pv else 0)
                        esquive = q2.esquive(v)
                        if q2.posture and q2.posture.get("esquive"):
                            note, esquive = 6, 0
                        elif q2.posture and q2.posture.get("renvoi"):
                            note -= min(p.pv, n * q2.posture["renvoi"]) * par_pv
                        note *= 1 - esquive
                        proposer(base + note - cout * (1 - esquive * self._remboursable(combat, v)), pos, ("attaque", v, q))
            elif g == "case":
                for q in combat.persos(p.camp):
                    ou = pos if q is p else q.pos
                    d = distance(pos, ou)
                    z = v["zone"]
                    if z["portee_min"] <= d <= z["portee"] and q.pv < q.pvmax:
                        soin = combat.d.effets[v["effets"][0]["type"]].get("soin_fin_tour", 0)
                        manque = q.pvmax - q.pv
                        tours = 1.6 if not q.a_joue else 0.8
                        if combat.regle_effet(ou).get("soin_fin_tour"):
                            continue
                        note = min(manque, soin * tours) * 60 / q.pvmax
                        proposer(base + note * 0.8 * w["defense"] - cout, pos, ("attaque", v, ou))
            elif g == "attente":
                for l in range(combat.lignes):
                    note = max((combat.degats(p, q, v) * (1 - q.esquive(v)) * 60 / q.pvmax *
                                max(0, 0.6 - 0.2 * abs(q.pos[0] - l)) for q in ennemis
                                if not q.fige), default=0)
                    proposer(base + note, pos, ("attaque", v, l))
        if combat.objets[p.camp] > 0:
            for ido, o in combat.d.objets.items():
                for q in combat.persos(p.camp):
                    ou = pos if q is p else q.pos
                    if distance(pos, ou) > 1:
                        continue
                    note = 0
                    if o.get("pv") and q.pv < 0.6 * q.pvmax:
                        note += min(o["pv"], q.pvmax - q.pv) * 60 / q.pvmax * 0.7
                    if o.get("energie") and q.nrjmax >= 8 and q.nrj < 0.25 * q.nrjmax:
                        note += min(o["energie"], q.nrjmax - q.nrj) * 2
                    if note:
                        proposer(base + note, pos, ("objet", ido, q))

    def _remplacement(self, combat, p, pos, base, ratio, portee, proposer, ennemis):
        """Remplacement logique : à bout de forces ou mal placé, par un profil proche."""
        w = self.w
        proche = min(distance(pos, q.pos) for q in ennemis)
        epuise = p.nrj / p.nrjmax < 0.15 and p.nrjmax >= 12
        mal_place = proche > portee + 2 * max(1, combat.budget(p))
        besoin = ratio < w["seuil_sortie"] or (epuise and ratio < 0.6) or mal_place
        if not besoin:
            return

        def ecart(b):
            s, t = p.fiche["stats"], b.fiche["stats"]
            return sum((s[k] - t[k]) ** 2 for k in s) ** 0.5
        banc = combat.remplacants(p.camp, pos[0])
        options = [b for b in banc if b.pv / b.pvmax > ratio + 0.25]
        if mal_place and not options:
            options = [b for b in banc if b.depl > p.depl
                       and b.pv / b.pvmax >= ratio]
        if options:
            b = min(options, key=lambda b: ecart(b) - 6 * b.pv / b.pvmax)
            gain = 14 + 20 * (b.pv / b.pvmax - ratio)
            proposer(base + gain, pos, ("sortir", b))

    def _actions_libres(self, combat, p, positions, permises, menaces, proposer, w):
        """Actions dont la valeur dépend peu de la case : murs, transports d'alliés."""
        meilleures = sorted(positions, key=lambda c: -positions[c][0])
        for v in permises:
            cout = v["cout"] * w["prix_energie"]
            if v["genre"] == "deplacement":
                pos = meilleures[0]
                base = positions[pos][0]
                ens = combat.persos(1 - p.camp)
                banc = combat.banc(p.camp) and not w.get("sans_remplacement")
                for q in combat.persos(p.camp):
                    ou = pos if q is p else q.pos
                    avant = self._menace(menaces, q, ou)[0]
                    par_pv = 60 / q.pvmax
                    blesse = q.pv < 0.45 * q.pvmax
                    port = self._portee_preferee(combat, q)
                    d0 = min(distance(ou, e.pos) for e in ens) - port - q.depl
                    for c, ch in combat.destinations(q, v, ou).items():
                        if q is not p and pos in ch:
                            continue
                        apres = self._menace(menaces, q, c)[0]
                        note = (avant - apres) * par_pv * 0.45
                        if q is not p and not q.a_joue and not blesse:
                            # amener au contact un allié lent qui n'a pas encore joué
                            d1 = min(distance(c, e.pos) for e in ens) - port - q.depl
                            note = 3 * (max(0, d0) - max(0, d1)) - 2
                        elif blesse and banc and c[1] == combat.colonne_banc(p.camp) != ou[1]:
                            note += 4       # au bord, il pourra sortir
                        note -= sum(combat.regle_effet(x).get("degats_entree", 0)
                                    for x in ch) * par_pv
                        proposer(base + note - cout, pos, ("attaque", v, (q, ch)))
            elif v["genre"] == "murs":
                for pos in meilleures[:4]:
                    base = positions[pos][0]
                    for visee in self._visees_murs(combat, p, pos, v):
                        if self.tactique:
                            cases = [c for c in combat.cases_murs(v, visee) if c != pos]
                            note = self._valeur_murs(combat, p, cases, v) if cases else 0
                        else:
                            note = sum(self._valeur_mur(combat, p, pos, c, menaces)
                                       for c in combat.cases_murs(v, visee) if c != pos)
                        if note > 0:
                            proposer(base + note * w["defense"] - cout, pos,
                                     ("attaque", v, visee))

    def _valeur_mur(self, combat, p, pos, c, menaces):
        """Un mur vaut ce qu'il cache : alliés derrière, ennemis devant, sur la même ligne."""
        sens = 1 if p.camp == 0 else -1
        note = 0
        for q in combat.persos(p.camp):
            ou = pos if q is p else q.pos
            if ou[0] != c[0] or not 0 < (c[1] - ou[1]) * sens <= 2:
                continue
            for e in combat.persos(1 - p.camp):
                if e.fige or (e.pos[1] - c[1]) * sens <= 0:
                    continue
                ecart = abs(e.pos[0] - c[0])
                if ecart <= 1 and distance(e.pos, ou) <= 6:
                    x = (4 if ecart == 0 else 1.5) * min(1, 60 / q.pvmax * 0.7)
                    if self._est(q, "fragiles"):
                        x *= 1 + self.w.get("mur_fragile", 0)
                    note += x
                    if ecart == 0 and self._portee_preferee(combat, q) > 1 and not q.a_joue \
                            and not any(v.get("trajectoire") == "cloche" for v in q.variantes):
                        note -= 2
        return note

    # ------------------------------------------------------------ IA tacticienne (test 4)
    def _fragile_menace(self, combat, camp, menaces):
        """Un fragile de ce camp peut être touché au prochain tour adverse."""
        return any(self._menace(menaces, q, q.pos)[1] > 0
                   for q in combat.persos(camp) if self._est(q, "fragiles"))

    def _compter_calme(self, combat, p, menaces):
        """Tours de suite où personne n'a pu atteindre p en posture, ni un allié derrière lui."""
        if not p.forme:
            p.calme, p.calme_tour = 0, None
            return
        if p.calme_tour == combat.tour:
            return                      # déjà compté ce tour-ci
        p.calme_tour = combat.tour
        sens = 1 if p.camp == 0 else -1
        caches = [p] + [q for q in combat.persos(p.camp) if q is not p
                        and q.pos[0] == p.pos[0] and (p.pos[1] - q.pos[1]) * sens > 0]
        menace = any(self._menace(menaces, q, q.pos)[1] > 0 for q in caches)
        p.calme = 0 if menace else p.calme + 1

    def _rayons(self, combat, p):
        """Coups possibles de chaque ennemi sur chaque allié de p, au prochain tour adverse.

        {(ennemi, allié): [{(cases traversées avant l'allié, perçant): dégâts bruts}, plus gros
        coup qu'aucun mur ne peut arrêter]}. Seuls les tirs en ligne (directs ou perçants)
        peuvent être arrêtés par un mur. p est retiré de la grille : il ne se protège pas
        lui-même avec un mur, et il peut quitter sa case.
        """
        if self._rayons_p and self._rayons_p[0] is p:
            return self._rayons_p[1]
        ou = p.pos
        present = combat.occ.get(ou) is p
        if present:
            del combat.occ[ou]
        res = {}

        def entree(e, q):
            return res.setdefault((e, q), [{}, 0.0])
        try:
            for e in combat.persos(1 - p.camp):
                if e.fige:
                    continue
                coups = []
                for v in e.variantes:
                    if "degats" not in v or v["cout"] > e.nrj or v["genre"] == "attente":
                        continue
                    f = v["degats"] * v.get("coups", 1) * e.puissance
                    f *= 0.6 if v["genre"] == "differee" else 1
                    if v["genre"] == "fil":
                        for q in e.fils:
                            if q.camp == p.camp and q is not p and q.vivant and q.pos:
                                x = entree(e, q)
                                x[1] = max(x[1], f * (1 - q.esquive(v)))
                        continue
                    coups.append((f, v))
                for pos in combat.atteignables(e):
                    for f, v in coups:
                        if v["zone"]["forme"] in ("ligne", "charge", "ligne-voisine"):
                            for q, cases, perce in self._rayon(combat, e, pos, v):
                                x = entree(e, q)[0]
                                g = f * (1 - q.esquive(v))
                                if x.get((cases, perce), 0) < g:
                                    x[(cases, perce)] = g
                        else:
                            for c in self._portee_exacte(combat, e, pos, v):
                                q = combat.occ.get(c)
                                if q is not None and q.camp == p.camp:
                                    x = entree(e, q)
                                    x[1] = max(x[1], f * (1 - q.esquive(v)))
        finally:
            if present:
                combat.occ[ou] = p
        self._rayons_p = (p, res)
        return res

    @staticmethod
    def _rayon(combat, e, pos, v):
        """[(allié touché, cases vides ou traversées avant lui, tir perçant)] depuis pos."""
        z = v["zone"]
        forme = z["forme"]
        l, col = pos
        sens = (1, -1) if combat.regles["orientation_libre"] else ((1, -1)[e.camp],)
        lignes = (l - 1, l + 1) if forme == "ligne-voisine" else (l,)
        direct = v.get("trajectoire") == "direct" or forme == "charge"
        res = []
        for ligne in lignes:
            for s in sens:
                avant = []
                for i in range(1, (z["portee"] or combat.colonnes) + 1):
                    c = (ligne, col + s * i)
                    if not combat.dans(c) or c in combat.murs:
                        break
                    o = combat.occ.get(c)
                    if o is None or o is e:
                        if forme == "charge" and not combat.entrable(c, sauf=e):
                            break
                        avant.append(c)
                        continue
                    if o.camp == e.camp:
                        if o.est_mur or forme == "charge" or (
                                direct and combat.regles["allies_bloquent_tirs_directs"]):
                            break
                        avant.append(c)
                        continue
                    cases = frozenset(avant)
                    res.append((o, cases, not direct))
                    if v.get("explosion"):
                        for a, b in ORTHO:
                            x = combat.occ.get((c[0] + a, c[1] + b))
                            if x is not None and x.camp != e.camp:
                                res.append((x, cases, not direct))
                    if direct or o.est_mur:
                        break
                    avant.append(c)
        return res

    def _arret(self, combat, p, cases, perce_seul=False, plafond=None):
        """Note des dégâts qu'un mur sur `cases` arrêterait au prochain tour adverse.

        Pour chaque allié, la meilleure menace arrêtée (un ennemi ne frappe qu'une fois).
        perce_seul : un corps arrête déjà les tirs directs, seul compte ce qui le traverse
        (Forme de pierre). plafond : PV du mur, en dégâts bruts.
        """
        cases = set(cases)
        mf = self.w.get("mur_fragile", 0)
        par_allie = {}
        for (e, q), (options, libre) in self._rayons(combat, p).items():
            tout = max(libre, max(options.values(), default=0))
            reste = max([libre] + [f for (traverse, perce), f in options.items()
                                   if not (cases & traverse and (perce or not perce_seul))])
            arrete = tout - reste
            if arrete > par_allie.get(q, 0):
                par_allie[q] = arrete
        note = brut = 0.0
        for q, f in par_allie.items():
            x = f / q.resistance
            if q.forme:
                x *= 1 - q.forme.get("reduction", 0)
            x = min(x, q.pv) * 60 / q.pvmax
            if self._est(q, "fragiles"):
                x *= 1 + mf
            note += x
            brut += f
        if plafond and brut > plafond:
            note *= plafond / brut
        return note

    def _valeur_murs(self, combat, p, cases, v):
        """Murs (et Ailes) : dégâts arrêtés, chemin coupé vers un fragile, durée."""
        note = self._arret(combat, p, cases, plafond=v["mur"]["pv"] * len(cases))
        note += self._coupe_chemin(combat, p, cases)
        duree = v["mur"]["duree"]
        return note * (1.5 if isinstance(duree, int) and duree >= 2 else 1)

    def _coupe_chemin(self, combat, p, cases):
        """Petit bonus si le mur allonge le plus court chemin d'un ennemi au contact d'un fragile."""
        bonus = 0
        for e in combat.persos(1 - p.camp):
            if e.fige or not any(v.get("corps_a_corps") and v["cout"] <= e.nrj
                                 for v in e.variantes):
                continue
            for q in combat.persos(p.camp):
                if q is p or not self._est(q, "fragiles"):
                    continue
                d0 = self._chemins.get((e, q))
                if d0 is None:
                    d0 = self._chemins[(e, q)] = self._pas_jusqua(combat, e, q, ())
                if d0 > combat.budget(e) + 1:
                    continue
                if self._pas_jusqua(combat, e, q, cases) > d0:
                    bonus += 2
        return bonus

    @staticmethod
    def _pas_jusqua(combat, e, q, bloquees):
        """Nombre de pas de e jusqu'à une case voisine de q (99 : impossible)."""
        bloquees = set(bloquees)
        cibles = {(q.pos[0] + a, q.pos[1] + b) for a, b in ORTHO}
        vus, front, n = {e.pos}, [e.pos], 0
        while front:
            if any(c in cibles for c in front):
                return n
            n += 1
            suivant = []
            for x in front:
                for a, b in ORTHO:
                    c = (x[0] + a, x[1] + b)
                    if c in vus or not combat.dans(c) or c in combat.murs or c in bloquees:
                        continue
                    o = combat.occ.get(c)
                    if o is not None and o.camp != e.camp:
                        continue
                    vus.add(c)
                    suivant.append(c)
            front = suivant
        return 99
