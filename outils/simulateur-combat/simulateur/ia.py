"""IA gloutonne et profils scriptés.

La gloutonne note chaque couple (case d'arrivée, action) sans regarder plus loin que
son propre coup. Unité des notes : environ 1 point = 1 % des PV d'une cible × 0,6.
Les profils sont la même IA avec d'autres poids (reglages.json) ou d'autres contraintes.
"""
import random

from .moteur import ORTHO, Mur, distance

OFFENSIFS = ("frappe", "differee", "fil")


class IA:
    def __init__(self, profil="glouton", poids=None, graine=0, spam=None):
        self.profil = profil
        self.w = poids or {}
        self.alea = random.Random(graine)
        self.spam = spam or {}       # {id personnage: id variante}

    # ------------------------------------------------------------ interface
    def choisir(self, combat, attente):
        """Rend (perso, (chemin, action)) parmi les personnages qui n'ont pas joué."""
        if self.profil == "hasard":
            p = self.alea.choice(attente)
            return p, self._hasard(combat, p)
        meilleur = None
        for p in attente:
            note, plan = self.evaluer(combat, p)
            if meilleur is None or note > meilleur[0]:
                meilleur = (note, p, plan)
        return meilleur[1], meilleur[2]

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
            options.append(("sortir", self.alea.choice(combat.bancs[p.camp])))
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
        """Pour chaque ennemi : (pos, [meilleure base × attaque à distance d])."""
        res = []
        for e in combat.persos(1 - camp):
            if e.fige:
                continue
            table = [0.0] * (combat.lignes + combat.colonnes)
            bouge = combat.budget(e)
            for v in e.variantes:
                if "degats" not in v or v["cout"] > e.nrj or v["genre"] == "attente":
                    continue
                z = v.get("zone", {"forme": "cloche", "portee": 99})
                portee = z.get("portee") or {"ligne": combat.colonnes}.get(
                    z["forme"], z.get("distance", 1) + (1 if z["forme"] == "colonne" else 0))
                if v["genre"] == "fil" and not e.fils:
                    continue
                f = v["degats"] * v.get("coups", 1) * e.attaque
                if v["genre"] == "differee":
                    f *= 0.6
                for d in range(min(len(table), portee + bouge + v.get("elan", 0) + 1)):
                    if f > table[d]:
                        table[d] = f
            res.append((e.pos, table))
        return res

    @staticmethod
    def _menace(menaces, p, pos):
        """(somme, maximum) des PV que l'ennemi pourrait enlever à p sur cette case."""
        somme = maxi = 0.0
        for q, table in menaces:
            f = table[abs(q[0] - pos[0]) + abs(q[1] - pos[1])] / p.defense
            somme += f
            if f > maxi:
                maxi = f
        if p.forme:
            r = 1 - p.forme.get("reduction", 0)
            somme, maxi = somme * r, maxi * r
        return min(somme, p.pv), min(maxi, p.pv)

    # ------------------------------------------------------------ évaluation
    def evaluer(self, combat, p):
        w = dict(self.w)
        # lassitude : plus il attend sans attaquer, moins la défense et le danger pèsent
        lasse = w["lassitude"] ** max(0, p.passif - 1)
        w["danger"] *= lasse
        w["defense"] *= lasse
        menaces = self._menaces(combat, p.camp)
        ennemis = combat.persos(1 - p.camp)
        par_pv = 60 / p.pvmax
        couvertes = {e.attente[0]: combat.degats(e, p, e.attente[1])
                     for e in ennemis if e.attente}

        def risque(c):
            r = combat.regle_effet(c).get("degats_entree", 0)
            return r + couvertes.get(c[0], 0)

        att = combat.atteignables(p, risque)
        permises = self._permises(combat, p)
        offensives = [v for v in permises if v["genre"] == "frappe"]
        portee = self._portee_preferee(combat, p)
        ratio = p.pv / p.pvmax
        banc = combat.bancs[p.camp] if not w.get("sans_remplacement") else []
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
                        proposer(base + note - cout, pos, ("attaque", v, visee))
            self._actions_de_case(combat, p, pos, base, somme, maxi, permises, proposer, par_pv,
                                  ennemis, menaces, w)
            # remplacement
            if combat.bancs[p.camp] and combat.peut_sortir(p, pos):
                if self.profil == "change-trop":
                    if self.alea.random() < 0.4:
                        proposer(1000, pos, ("sortir", self.alea.choice(combat.bancs[p.camp])))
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
        """Valeur estimée d'une frappe, ou None si elle ne touche rien d'utile."""
        note, utile = 0.0, False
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
                continue
            q = combat.cible_effective(p, cible)
            ennemi = q.camp != p.camp
            signe = 1 if ennemi else -self.w["tir_ami"]
            utile = utile or ennemi
            if q.posture and q.posture.get("esquive"):
                note += signe * 6
                continue
            n = min(q.pv, combat.degats(p, q, v) * v.get("coups", 1))
            x = n * 60 / q.pvmax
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
        return note if utile else None

    def _actions_de_case(self, combat, p, pos, base, somme, maxi, permises, proposer, par_pv,
                         ennemis, menaces, w):
        partage = somme * w["part_visee"]          # dégâts attendus sur ce personnage
        red = combat.regles["preparer_reduction"]
        proposer(base + partage * red * par_pv * w["defense"], pos, ("preparer",))
        if p.forme and p.forme.get("durable"):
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
                    note = partage * q["reduction"] * 1.8 + 0.5 * min(8, partage)
                elif q.get("esquive"):
                    note = min(partage, maxi)
                else:
                    note = partage * (q["reduction"] + 0.3 * q.get("renvoi", 0))
                if v.get("rembourse_si_non_cible"):
                    cout *= 0.6
                proposer(base + note * par_pv * w["defense"] - cout, pos, ("attaque", v, None))
            elif g == "couverture":
                note = 0
                for q in combat.persos(p.camp):
                    if q is not p and distance(q.pos, pos) == 1:
                        s, _ = self._menace(menaces, q, q.pos)
                        s *= w["part_visee"]
                        note += s * 60 / q.pvmax - s * q.defense / p.defense * par_pv
                proposer(base + note * 0.7 * w["defense"], pos, ("attaque", v, None))
            elif g == "differee":
                for q in self._cibles_differee(combat, p, pos, v):
                    n = min(q.pv, combat.degats(p, q, v))
                    note = (n * 60 / q.pvmax + (w["prime_ko"] if n >= q.pv else 0)) * 0.6
                    note -= somme * par_pv * 0.1
                    proposer(base + note - cout, pos, ("attaque", v, q))
            elif g == "fil":
                for q in sorted(p.fils, key=lambda x: x.id):
                    if q.vivant and q.pos and self._fil_possible(combat, p, pos, q):
                        q2 = combat.cible_effective(p, q)
                        n = min(q2.pv, combat.degats(p, q2, v))
                        note = n * 60 / q2.pvmax + (w["prime_ko"] if n >= q2.pv else 0)
                        if q2.posture and q2.posture.get("esquive"):
                            note = 6
                        elif q2.posture and q2.posture.get("renvoi"):
                            note -= min(p.pv, n * q2.posture["renvoi"]) * par_pv
                        proposer(base + note - cout, pos, ("attaque", v, q))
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
                    note = max((combat.degats(p, q, v) * 60 / q.pvmax *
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
        options = [b for b in combat.bancs[p.camp] if b.pv / b.pvmax > ratio + 0.25]
        if mal_place and not options:
            options = [b for b in combat.bancs[p.camp] if b.depl > p.depl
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
                banc = combat.bancs[p.camp] and not w.get("sans_remplacement")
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
                    note += (4 if ecart == 0 else 1.5) * min(1, 60 / q.pvmax * 0.7)
                    if ecart == 0 and self._portee_preferee(combat, q) > 1 and not q.a_joue \
                            and not any(v.get("trajectoire") == "cloche" for v in q.variantes):
                        note -= 2
        return note
