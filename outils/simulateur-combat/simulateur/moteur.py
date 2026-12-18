"""Moteur de règles. Aucune valeur d'équilibrage ici : tout vient des JSON.

Cases : (ligne, colonne). Le camp 0 part à gauche, le camp 1 à droite.
Un tour de personnage = debuter(p), agir(p, chemin, action), finir(p).
Action = None ou tuple :
  ("attaque", variante, visee)  ("preparer",)  ("sortir", remplacant)
  ("objet", id_objet, cible)    ("quitter-posture",)
"""
import math
import random
from collections import Counter

ORTHO = ((0, 1), (0, -1), (1, 0), (-1, 0))
DIAGO = ((1, 1), (1, -1), (-1, 1), (-1, -1))


def distance(a, b):
    return abs(a[0] - b[0]) + abs(a[1] - b[1])


def arrondi(x):
    # la marge absorbe les erreurs de flottants sur les demis exacts
    return int(x + 0.5 + 1e-9)


class Perso:
    def __init__(self, fiche, camp, regles):
        s = fiche["stats"]
        self.fiche, self.id, self.camp = fiche, fiche["id"], camp
        self.attaque, self.defense, self.vitesse = s["attaque"], s["defense"], s["vitesse"]
        # facteurs de la formule de dégâts : base × puissance ÷ resistance
        ref = regles["degats_reference"]
        self.puissance = (regles["degats_coefficient"]
                          * (s["attaque"] / ref) ** regles["degats_exposant_attaque"])
        self.resistance = (s["defense"] / ref) ** regles.get("degats_exposant_defense", 1)
        self.pvmax = self.pv = regles["pv_base"] + s["pv"] * regles["pv_par_point"]
        nrj = s["energie"] * regles["energie_par_point"]
        sens = {"haut": math.ceil, "bas": math.floor}.get(regles.get("energie_arrondi"))
        self.nrjmax = self.nrj = sens(nrj) if sens else nrj
        diviseur = regles["deplacement_diviseur"]
        self.depl = (s["vitesse"] // diviseur if regles.get("deplacement_arrondi") == "bas"
                     else -(-s["vitesse"] // diviseur))
        # chance de faire rater une attaque à cible unique (test 7) ; 0 sans la règle
        self.esquive_base = regles.get("esquive_par_point_vitesse", 0) * s["vitesse"]
        self.variantes = fiche["variantes"]
        self.pos = None
        self.fige = 0            # nombre de tours encore perdus
        self.prepare = self.couvre = self.a_joue = False
        self.posture = None      # défense jusqu'au prochain tour
        self.posture_v = None
        self.vise = False        # visé depuis la prise de posture
        self.forme = None        # posture durable (Forme de pierre)
        self.attente = None      # (ligne, variante) : Tir de couverture
        self.differee = None     # (cible, variante) : Cercle de couteaux
        self.fils = set()        # ennemis liés (Fil-éclair)
        self.derniere = None     # dernière action (pour les profils)
        self.passif = 0          # tours de suite sans attaque offensive (pour l'IA)
        self.calme = 0           # tours de suite sans menace en posture (IA tacticienne)
        self.calme_tour = None

    @property
    def vivant(self):
        return self.pv > 0

    @property
    def est_mur(self):
        return bool(self.forme and self.forme.get("mur"))

    def esquive(self, v):
        """Chance d'esquiver un coup de v : jamais figé, ni en Forme de pierre."""
        if not v.get("esquivable") or self.fige or self.est_mur:
            return 0
        return self.esquive_base

    def __repr__(self):
        return f"{self.id}/{self.camp}@{self.pos}"


class Mur:
    def __init__(self, pos, pv, camp, proprio, source, restant):
        self.pos, self.pv, self.camp = pos, pv, camp
        self.proprio, self.source = proprio, source
        self.restant = restant   # tours d'équipe ; None : prochain tour du propriétaire


class Effet:
    def __init__(self, type_, camp, source, restant):
        self.type, self.camp, self.source, self.restant = type_, camp, source, restant
        self.retenus = set()


class Combat:
    def __init__(self, donnees, format_, equipes, bancs=((), ()), graine=0, max_tours=200,
                 journal=False, premier=None, formations=None):
        self.d, self.regles = donnees, donnees.regles
        self.f = donnees.formats[format_]
        self.lignes, self.colonnes = self.f["lignes"], self.f["colonnes"]
        self.alea = random.Random(graine)
        self.max_tours = max_tours
        self.occ, self.murs, self.effets = {}, {}, {}

        def creer(i, c):
            return Perso(donnees.personnages[i], c, self.regles)
        self.terrain = [[creer(i, c) for i in equipes[c]] for c in (0, 1)]
        self.bancs = [[creer(i, c) for i in bancs[c]] if self.f["banc"] else [] for c in (0, 1)]
        self.objets = [self.f["objets"]] * 2
        self.stats = [Counter(), Counter()]   # (variante ou type, mesure) -> total
        self.tour, self.fini, self.gagnant, self.bloque = 0, False, None, False
        self.journal = [] if journal else None
        # premier imposé (équipe qui surprend l'autre) ; sinon, la meilleure Vitesse globale
        self.premier = self._premier_camp() if premier is None else premier
        self.formations = formations or [self.f["formation"]] * 2

    # ------------------------------------------------------------ mise en place
    def _premier_camp(self):
        v = [sum(p.vitesse for p in t) for t in self.terrain]
        return self.alea.randrange(2) if v[0] == v[1] else int(v[1] > v[0])

    def deployer(self, ias):
        """Chaque joueur place ses personnages librement dans la formation du format."""
        for camp in (0, 1):
            cases = ias[camp].placer(self, camp)
            voulu = Counter({g["colonne"]: g["nombre"] for g in self.formations[camp]})
            if (set(cases) != set(self.terrain[camp]) or len(set(cases.values())) != len(cases)
                    or Counter(self.profondeur(camp, c[1]) for c in cases.values()) != voulu
                    or not all(map(self.dans, cases.values()))):
                raise ValueError(f"placement interdit : {cases}")
            for p, c in cases.items():
                self.poser(p, c)

    def profondeur(self, camp, col):
        """Colonne comptée depuis le bord de l'équipe (et inversement)."""
        return col if camp == 0 else self.colonnes - 1 - col

    def poser(self, p, pos):
        """Pose sans déclencher d'effet (déploiement et tests)."""
        if p.pos is not None:
            del self.occ[p.pos]
        p.pos = pos
        self.occ[pos] = p

    # ------------------------------------------------------------ outils
    def dans(self, c):
        return 0 <= c[0] < self.lignes and 0 <= c[1] < self.colonnes

    def regle_effet(self, c):
        e = self.effets.get(c)
        return self.d.effets[e.type] if e else {}

    def entrable(self, c, sauf=None):
        """Case où l'on peut s'arrêter : dans la grille, vide, sans ronces."""
        return (self.dans(c) and self.occ.get(c, sauf) is sauf and c not in self.murs
                and not self.regle_effet(c).get("interdit_entree"))

    def retenu(self, p):
        e = self.effets.get(p.pos)
        return bool(e and p in e.retenus)

    def persos(self, camp):
        return [p for p in self.terrain[camp] if p.pv > 0]

    def colonne_banc(self, camp):
        return 0 if camp == 0 else self.colonnes - 1

    def noter(self, camp, qui, mesure, n=1):
        self.stats[camp][qui, mesure] += n

    def log(self, texte):
        if self.journal is not None:
            self.journal.append(texte)

    # ------------------------------------------------------------ déplacement
    def budget(self, p):
        if self.retenu(p) or p.fige:
            return 0
        if p.forme and "deplacement_max" in p.forme:
            return min(p.depl, p.forme["deplacement_max"])
        return p.depl

    def cout_pas(self, de, vers):
        """Coût d'un pas à pied : 1 tout droit, 2 en diagonale ; gelée : +1 (donc 2 tout droit)."""
        cout = 1 if de[0] == vers[0] or de[1] == vers[1] else self.regles["cout_diagonale"]
        return cout + self.regle_effet(vers).get("cout_entree", 1) - 1

    def atteignables(self, p, risque=None):
        """{case: (risque, chemin)} : le chemin le moins risqué tenant dans le budget."""
        budget = self.budget(p)
        risque = risque or (lambda c: 0)
        etats = {p.pos: {0: (0, ())}}        # case -> {cout: (risque, chemin)}
        files = [[] for _ in range(budget + 1)]
        files[0].append(p.pos)
        for cout in range(budget + 1):
            for c in files[cout]:
                r0, chemin = etats[c][cout]
                for dl, dc in ORTHO + DIAGO:
                    n = (c[0] + dl, c[1] + dc)
                    if not self._traversable(p, n):
                        continue
                    nc = cout + self.cout_pas(c, n)
                    if nc > budget:
                        continue
                    r = r0 + risque(n)
                    ens = etats.setdefault(n, {})
                    if any(k <= nc and v[0] <= r for k, v in ens.items()):
                        continue
                    if nc not in ens:
                        files[nc].append(n)
                    ens[nc] = (r, chemin + (n,))
        res = {}
        for c, ens in etats.items():
            o = self.occ.get(c)
            if o is None or o is p:
                res[c] = ens[min(ens, key=lambda k: (ens[k][0], k))]
        return res

    def _traversable(self, p, c):
        """On traverse ses alliés, jamais un ennemi, un mur ou des ronces."""
        if not self.dans(c) or c in self.murs or self.regle_effet(c).get("interdit_entree"):
            return False
        o = self.occ.get(c)
        return o is None or o.camp == p.camp

    def chemin_valide(self, p, chemin):
        c, cout = p.pos, 0
        for n in chemin:
            if max(abs(c[0] - n[0]), abs(c[1] - n[1])) != 1 or not self._traversable(p, n):
                return False
            cout += self.cout_pas(c, n)
            c = n
        o = self.occ.get(c)
        return cout <= self.budget(p) and (o is None or o is p)

    def arriver(self, p, c):
        """Entrée sur une case : effets d'entrée et tirs de couverture. False si KO."""
        if self.occ.get(p.pos) is p:
            e = self.effets.get(p.pos)
            if e:
                e.retenus.discard(p)
            del self.occ[p.pos]
        p.pos = c
        if c not in self.occ:            # sinon : simple passage sur un allié
            self.occ[c] = p
        deg = self.regle_effet(c).get("degats_entree", 0)
        if deg:
            self.degats_fixes(p, deg, self.effets[c])
        if p.vivant:
            self._tirs_en_attente(p)
        return p.vivant

    def _tirs_en_attente(self, p):
        for tireur in self.persos(1 - p.camp):
            if not p.vivant or not tireur.attente or tireur.attente[0] != p.pos[0]:
                continue
            ligne, v = tireur.attente
            tireur.attente = None
            self.noter(tireur.camp, v["id"], "declenchements")
            # tir direct le long de la ligne visée, depuis la colonne du tireur
            sens = 1 if p.pos[1] >= tireur.pos[1] else -1
            cible = p
            for col in range(tireur.pos[1], p.pos[1] + sens, sens):
                c = (ligne, col)
                if c in self.murs:
                    cible = self.murs[c]
                    break
                o = p if c == p.pos else self.occ.get(c)
                if o is None or o is tireur:
                    continue
                if o.camp != tireur.camp:
                    cible = o
                    break
                if o.est_mur:
                    cible = None
                    break
            if cible is not None:
                self.log(f"  {tireur} tire en couverture")
                self.toucher(tireur, cible, v)

    # ------------------------------------------------------------ zones d'attaque
    def visees(self, p, pos, v):
        """Toutes les visées possibles depuis pos (p.pos peut être ailleurs)."""
        sens = (1, -1) if self.regles["orientation_libre"] else ((1, -1)[p.camp],)
        forme = v["zone"]["forme"]
        if forme in ("ligne", "colonne", "avant-cotes", "charge"):
            return sens
        if forme == "voisine":
            return ORTHO
        if forme in ("croix", "avant-arriere"):
            return (None,)
        if forme == "ligne-voisine":
            return [(s, dl, pousse) for s in sens for dl in (1, -1)
                    if 0 <= pos[0] + dl < self.lignes for pousse in (1, -1)]
        if forme == "cloche":
            z = v["zone"]
            return [q.pos for q in self.persos(1 - p.camp)
                    if z["portee_min"] <= distance(pos, q.pos) <= z["portee"]]
        raise ValueError(forme)

    def impacts(self, p, pos, v, visee):
        """[(cible, direction de poussée)] dans l'ordre de la trajectoire, sans rien modifier."""
        z = v["zone"]
        forme = z["forme"]
        amis = v.get("touche_allies", False)
        sortie = []

        def lire(c):
            m = self.murs.get(c)
            if m:
                return m
            if c == pos:
                return p
            o = self.occ.get(c)
            return None if o is p else o

        def zone(cases):
            for c, d in cases:
                x = lire(c)
                if x is not None and (x.camp != p.camp or amis):
                    sortie.append((x, d))

        l, col = pos
        if forme == "voisine":
            zone([((l + visee[0], col + visee[1]), visee)])
        elif forme == "croix":
            zone([((l + a, col + b), (a, b)) for a, b in ORTHO])
        elif forme == "avant-arriere":
            zone([((l, col + s), (0, s)) for s in (1, -1)])
        elif forme == "avant-cotes":
            zone([((l, col + visee), (0, visee)), ((l - 1, col), (-1, 0)), ((l + 1, col), (1, 0))])
        elif forme == "colonne":
            k = col + visee * z["distance"]
            zone([((a, k), (0, visee)) for a in range(self.lignes)])
        elif forme in ("ligne", "ligne-voisine", "charge"):
            if forme == "ligne-voisine":
                s, dl, pousse = visee
                ligne, d = l + dl, (pousse, 0)
            else:
                s, ligne, d = visee, l, (0, visee)
            direct = v.get("trajectoire") == "direct"
            for i in range(1, (z["portee"] or self.colonnes) + 1):
                c = (ligne, col + s * i)
                if not self.dans(c):
                    break
                x = lire(c)
                if x is None:
                    if forme == "charge" and c != p.pos and not self.entrable(c):
                        break           # des ronces arrêtent la charge
                    continue
                if isinstance(x, Mur):
                    sortie.append((x, d))
                    break
                if x.camp != p.camp or amis:
                    sortie.append((x, d))
                    if x.est_mur or direct or forme == "charge":
                        break
                elif x.est_mur or forme == "charge" or (
                        direct and self.regles["allies_bloquent_tirs_directs"]):
                    break
            if v.get("explosion") and sortie and isinstance(sortie[0][0], Perso):
                a, b = sortie[0][0].pos
                zone([((a + x, b + y), (x, y)) for x, y in ORTHO])
        elif forme == "cloche":
            x = lire(visee)
            if isinstance(x, Perso) and x.camp != p.camp:
                sortie.append((x, (0, 1 if visee[1] > col else -1)))
        return sortie

    # ------------------------------------------------------------ dégâts
    def cible_effective(self, p, cible):
        """Couverture : un voisin qui couvre prend le coup d'un ennemi à la place."""
        if cible.camp != p.camp and cible.pos is not None:
            for dl, dc in ORTHO:
                q = self.occ.get((cible.pos[0] + dl, cible.pos[1] + dc))
                if q and q.couvre and q.camp == cible.camp:
                    return q
        return cible

    def degats(self, p, cible, v):
        """Dégâts d'un coup, défenses comprises (esquive exclue)."""
        x = v["degats"] * p.puissance
        if isinstance(cible, Mur):
            x /= ((self.regles["mur_defense"] / self.regles["degats_reference"])
                  ** self.regles.get("degats_exposant_defense", 1))
            if v.get("brise_mur"):
                x *= self.regles["mur_brise_multiplicateur"]
        else:
            x /= cible.resistance
            if cible.forme:
                x *= 1 - cible.forme.get("reduction", 0)
                if cible.est_mur and v.get("brise_mur"):
                    x *= self.regles["mur_brise_multiplicateur"]
            if cible.posture:
                x *= 1 - cible.posture.get("reduction", 0)
            if cible.prepare:
                x *= 1 - self.regles["preparer_reduction"]
        return max(self.regles["degats_minimum"], arrondi(x))

    def degats_mur(self, p, mur, v):
        n = min(mur.pv, self.degats(p, mur, v) * v.get("coups", 1))
        mur.pv -= n
        if p.camp != mur.camp:
            self.noter(p.camp, v["id"], "degats_murs", n)
        if mur.pv <= 0 and self.murs.get(mur.pos) is mur:
            del self.murs[mur.pos]

    def toucher(self, p, cible, v, bilan=None):
        """Applique une attaque. Rend le personnage réellement touché, ou None.

        bilan : Counter des coups « portes » et « esquives », pour le remboursement.
        """
        bilan = Counter() if bilan is None else bilan
        if isinstance(cible, Mur):
            bilan["portes"] += 1
            self.degats_mur(p, cible, v)
            return None
        if not cible.vivant:
            return None
        cible = self.cible_effective(p, cible)
        cible.vise = True
        if cible.posture and cible.posture.get("esquive"):
            self.noter(cible.camp, cible.posture_v["id"], "esquives")
            self.log(f"  {cible} esquive")
            cible.posture = None
            bilan["portes"] += 1         # esquive de posture : pas de remboursement
            return None
        coups = v.get("coups", 1)
        rates = self._esquiver(p, cible, v, coups)
        bilan["esquives"] += rates
        bilan["portes"] += coups - rates
        if rates == coups:
            return None
        if cible.camp != p.camp:
            if cible.differee:
                self.noter(cible.camp, cible.differee[1]["id"], "annules")
                cible.differee = None
            if p.fiche.get("laisse_un_fil"):
                p.fils.add(cible)
        for _ in range(coups - rates):
            if not cible.vivant:
                break
            inflige = min(cible.pv, self.degats(p, cible, v))
            renvoi = (cible.posture or {}).get("renvoi", 0)
            source_renvoi = cible.posture_v["id"] if renvoi else None
            self.blesser(cible, inflige, p.camp, v["id"])
            if renvoi and v.get("corps_a_corps") and p.vivant:
                self.blesser(p, arrondi(inflige * renvoi), cible.camp, source_renvoi)
        if v.get("fige") and cible.vivant:
            if not cible.fige:
                self.noter(p.camp, v["id"], "figes")
            # "fige": true vaut 1 tour, "fige": n vaut n tours
            cible.fige = max(int(cible.fige), int(v["fige"]))
        return cible

    def _esquiver(self, p, cible, v, coups):
        """Nombre de coups ratés grâce à la Vitesse de la cible."""
        if not cible.esquive_base:
            return 0
        qui = "_esquive-" + cible.id
        if not v.get("esquivable"):
            self.noter(cible.camp, qui, "inesquivables", coups)
            return 0
        chance = cible.esquive(v)
        rates = sum(self.alea.random() < chance for _ in range(coups)) if chance else 0
        self.noter(cible.camp, qui, "esquivables", coups)
        self.noter(p.camp, v["id"], "coups_esquivables", coups)
        if rates:
            self.noter(cible.camp, qui, "esquives", rates)
            self.noter(p.camp, v["id"], "esquives_naturelles", rates)
            self.log(f"  {cible} esquive {v['nom']}")
        return rates

    def _rembourser(self, p, v, bilan):
        """Une magie dont tous les coups ont été esquivés ne coûte rien."""
        if (not self.regles.get("esquive_rembourse_magie") or v["categorie"] != "magique"
                or bilan["portes"] or not bilan["esquives"]):
            return
        n = min(v["cout"], p.nrjmax - p.nrj)
        p.nrj += n
        self.noter(p.camp, v["id"], "energie", -n)
        self.noter(p.camp, v["id"], "energie_remboursee", n)

    def blesser(self, cible, n, camp, source):
        n = min(n, cible.pv)
        if n <= 0:
            return
        cible.pv -= n
        self.noter(camp, source, "degats" if cible.camp != camp else "degats_allies", n)
        self.log(f"  {cible} perd {n} PV ({source}), reste {cible.pv}")
        if cible.pv <= 0:
            self.noter(camp, source, "ko" if cible.camp != camp else "ko_allies")
            self.ko(cible)

    def degats_fixes(self, p, n, effet):
        self.blesser(p, n, effet.camp, effet.source)

    def ko(self, p):
        if self.occ.get(p.pos) is p:
            del self.occ[p.pos]
        e = self.effets.get(p.pos)
        if e:
            e.retenus.discard(p)
        p.posture = p.posture_v = p.forme = p.attente = p.differee = None
        p.fige = 0
        p.couvre = p.prepare = False
        self.log(f"  {p} est KO")

    # ------------------------------------------------------------ effets, poussées
    def poser_effet(self, c, e, camp, source):
        if not self.dans(c):
            return
        eff = Effet(e["type"], camp, source, e["duree"])
        if self.d.effets[e["type"]].get("retient") and c in self.occ:
            eff.retenus.add(self.occ[c])
        self.effets[c] = eff

    def pousser(self, p, d, n, glisse=True):
        """Déplace p de n cases dans la direction d. Rend le nombre de cases parcourues."""
        fait = 0
        while n > 0 and p.vivant:
            c = (p.pos[0] + d[0], p.pos[1] + d[1])
            if not self.entrable(c):
                break
            n -= 1
            fait += 1
            self.arriver(p, c)
            if glisse:
                n += self.regle_effet(c).get("glisse", 0)
        return fait

    # ------------------------------------------------------------ actions
    def executer(self, p, v, visee):
        if v["cout"] > p.nrj:
            raise ValueError("énergie insuffisante")
        p.nrj -= v["cout"]
        camp = p.camp
        self.noter(camp, v["id"], "usages")
        self.noter(camp, v["id"], "energie", v["cout"])
        self.log(f"  {p} : {v['nom']} {visee if visee is not None else ''}")
        genre = v["genre"]
        if genre == "frappe":
            self._frappe(p, v, visee)
        elif genre == "posture":
            if v["posture"].get("durable"):
                p.forme = v["posture"]
            else:
                p.posture, p.posture_v, p.vise = v["posture"], v, False
        elif genre == "couverture":
            p.couvre = True
        elif genre == "murs":
            duree = v["mur"]["duree"]
            for c in self.cases_murs(v, visee):
                self.murs[c] = Mur(c, v["mur"]["pv"], camp, p, v["id"],
                                   duree if isinstance(duree, int) else None)
        elif genre == "deplacement":
            allie, chemin = visee
            for c in chemin:
                if not self.arriver(allie, c):
                    break
        elif genre == "case":
            for e in v["effets"]:
                self.poser_effet(visee, e, camp, v["id"])
        elif genre == "attente":
            p.attente = (visee, v)
        elif genre == "differee":
            p.differee = (visee, v)
        elif genre == "fil":
            self._fil(p, v, visee)
        else:
            raise ValueError(genre)

    def _fil(self, p, v, cible):
        depart, arrivee = p.pos, self.case_fil(p, cible)
        if cible not in p.fils or arrivee is None:
            raise ValueError("Fil-éclair impossible")
        bilan = Counter()
        if arrivee == depart:
            self.toucher(p, cible, v, bilan)
            self._rembourser(p, v, bilan)
        elif self.arriver(p, arrivee):
            self.toucher(p, cible, v, bilan)
            self._rembourser(p, v, bilan)
            if p.vivant and depart not in self.occ:
                self.arriver(p, depart)

    def _frappe(self, p, v, visee):
        if v.get("elan"):
            avance, visee = visee
            if avance != p.pos and not self.arriver(p, avance):
                return
        impacts = self.impacts(p, p.pos, v, visee)
        if v["zone"]["forme"] == "charge" and impacts:
            cible, d = impacts[0]
            while True:
                c = (p.pos[0] + d[0], p.pos[1] + d[1])
                if c == cible.pos:
                    break
                if not self.arriver(p, c):
                    return
        touches, zones, bilan = [], [], Counter()
        for i, (cible, d) in enumerate(impacts):
            reel = self.toucher(p, cible, v, bilan)
            if reel:
                zones.append((i, reel.pos))
                touches.append((reel, d))
        self._rembourser(p, v, bilan)
        for e in v.get("effets", []):
            for i, c in zones:
                if e["ou"] == "centre" and i:
                    continue
                cases = [c]
                if e["ou"] == "croix":
                    cases += [(c[0] + a, c[1] + b) for a, b in ORTHO]
                for k in cases:
                    self.poser_effet(k, e, p.camp, v["id"])
        pousse = v.get("poussee")
        if pousse:
            if pousse["sens"] == "attire":
                touches = [(q, (-d[0], -d[1])) for q, d in touches]
            # les plus avancés dans le sens de la poussée bougent d'abord
            touches.sort(key=lambda t: -(t[0].pos[0] * t[1][0] + t[0].pos[1] * t[1][1]))
            vus = set()
            for q, d in touches:
                if q.vivant and q not in vus:
                    vus.add(q)
                    n = self.pousser(q, d, pousse["cases"])
                    self.noter(p.camp, v["id"], "cases_poussees", n)
        if v.get("repli") and p.vivant and not self.retenu(p):
            # recul volontaire : pas de glissade
            self.pousser(p, (-visee[0], -visee[1]), v["repli"], glisse=False)

    def cases_murs(self, v, visee):
        if v["zone"]["forme"] == "case":
            cases = [visee]
        else:
            cases = [(l, visee) for l in range(self.lignes)]
        return [c for c in cases if self.dans(c) and c not in self.occ and c not in self.murs]

    def case_fil(self, p, cible):
        """Case libre voisine de la cible ; de préférence sans feu."""
        if cible.pos is None:
            return None
        choix = []
        for dl, dc in ORTHO:
            c = (cible.pos[0] + dl, cible.pos[1] + dc)
            if c == p.pos:
                return c
            if self.entrable(c):
                choix.append((self.regle_effet(c).get("degats_entree", 0), c))
        return min(choix)[1] if choix else None

    def destinations(self, allie, v, depuis=None):
        """{case d'arrivée: chemin} pour Vent porteur (ligne) et Envol (vol)."""
        n = v["deplacement"]["cases"]
        depuis = depuis or allie.pos
        res = {}
        if v["deplacement"]["mode"] == "vol":
            for l in range(self.lignes):
                for c in range(self.colonnes):
                    if distance(depuis, (l, c)) <= n and self.entrable((l, c)):
                        res[l, c] = ((l, c),)
        else:
            for dl, dc in ORTHO:
                chemin = ()
                for i in range(1, n + 1):
                    c = (depuis[0] + dl * i, depuis[1] + dc * i)
                    if not self.entrable(c):
                        break
                    chemin += (c,)
                    res[c] = chemin
        return res

    def remplacants(self, camp, ligne):
        """Membres du banc qui peuvent entrer sur cette ligne."""
        banc = self.bancs[camp]
        if self.f.get("banc_par_ligne"):     # None : le remplaçant de cette ligne est déjà entré
            return [p for p in banc[ligne:ligne + 1] if p]
        return banc

    def banc(self, camp):
        return [p for p in self.bancs[camp] if p]

    def peut_sortir(self, p, pos):
        return (pos[1] == self.colonne_banc(p.camp) and bool(self.remplacants(p.camp, pos[0]))
                and not self.regle_effet(pos).get("interdit_entree"))

    def _sortir(self, p, remplacant):
        camp, c = p.camp, p.pos
        if not self.peut_sortir(p, c) or remplacant not in self.remplacants(camp, c[0]):
            raise ValueError("sortie impossible")
        del self.occ[c]
        p.pos = None
        p.posture = p.posture_v = p.forme = p.attente = None
        p.couvre = p.prepare = False
        if self.f.get("banc_par_ligne"):     # il prend la place de son remplaçant
            self.bancs[camp][c[0]] = p
        else:
            self.bancs[camp].remove(remplacant)
            self.bancs[camp].append(p)
        self.terrain[camp][self.terrain[camp].index(p)] = remplacant
        remplacant.a_joue = True
        self.noter(camp, "_remplacement", "usages")
        self.log(f"  {p} sort, {remplacant} entre en {c}")
        self.arriver(remplacant, c)

    # ------------------------------------------------------------ renforts
    def doit_renforcer(self, camp):
        """Trop peu de combattants debout, et encore quelqu'un au banc."""
        return (not self.fini and len(self.persos(camp)) < self.f.get("combattants_minimum", 0)
                and bool(self.banc(camp)))

    def entrees(self, camp):
        """(remplaçant, case) possibles : la case du bord de sa ligne, si elle est libre."""
        return [(p, (l, self.colonne_banc(camp))) for l in range(self.lignes)
                if self.entrable((l, self.colonne_banc(camp))) for p in self.remplacants(camp, l)]

    def entrer(self, p, c):
        """Renfort au début du tour de son camp : il peut jouer tout de suite."""
        camp = p.camp
        if (p, c) not in self.entrees(camp):
            raise ValueError("entrée impossible")
        if self.f.get("banc_par_ligne"):
            self.bancs[camp][c[0]] = None
        else:
            self.bancs[camp].remove(p)
        self.terrain[camp].append(p)
        p.a_joue = False
        self.noter(camp, "_renfort", "usages")
        self.log(f"  {p} entre en renfort en {c}")
        self.arriver(p, c)

    def finir_renforts(self, camp):
        """Personne debout et aucune entrée libre : le camp est battu."""
        self.verifier_fin()
        if not self.fini and not self.persos(camp):
            self.fini, self.gagnant = True, 1 - camp

    def renforcer(self, camp, ia):
        while self.doit_renforcer(camp):
            options = self.entrees(camp)
            if not options:
                break
            self.entrer(*ia.choisir_entrant(self, options))
        self.finir_renforts(camp)

    # ------------------------------------------------------------ tours
    def debut_camp(self, camp):
        for c, e in list(self.effets.items()):
            if e.camp == camp:
                e.restant -= 1
                if e.restant <= 0:
                    del self.effets[c]
        for c, m in list(self.murs.items()):
            if m.camp != camp:
                continue
            if m.restant is None:
                if not m.proprio.vivant or m.proprio.pos is None:
                    del self.murs[c]
            else:
                m.restant -= 1
                if m.restant <= 0:
                    del self.murs[c]
        for p in self.terrain[camp]:
            p.a_joue = False

    def debuter(self, p):
        """Début du tour d'un personnage : ses défenses tombent, son attaque différée part."""
        if p.posture_v:
            v = p.posture_v
            if v.get("rembourse_si_non_cible") and not p.vise:
                p.nrj = min(p.nrjmax, p.nrj + v["cout"])
                self.noter(p.camp, v["id"], "energie", -v["cout"])
                self.noter(p.camp, v["id"], "rembourses")
        p.posture = p.posture_v = p.attente = None
        p.couvre = p.prepare = p.vise = False
        for c, m in list(self.murs.items()):
            if m.proprio is p and m.restant is None:
                del self.murs[c]
        if p.differee:
            cible, v = p.differee
            p.differee = None
            if cible.vivant and cible.pos is not None:
                self.noter(p.camp, v["id"], "declenchements")
                bilan = Counter()
                self.toucher(p, cible, v, bilan)
                self._rembourser(p, v, bilan)
        self.verifier_fin()

    def agir(self, p, chemin, action):
        """Déplacement puis action. À appeler après debuter(p)."""
        if not self.chemin_valide(p, chemin):
            raise ValueError(f"chemin invalide {p} {chemin}")
        self.log(f"T{self.tour} {p} -> {chemin[-1] if chemin else 'sur place'}")
        for c in chemin:
            if not self.arriver(p, c):
                return
        if action is None:
            return
        p.derniere = action[1]["id"] if action[0] == "attaque" else action[0]
        offensif = action[0] == "attaque" and "degats" in action[1]
        p.passif = 0 if offensif else p.passif + 1
        if action[0] != "attaque":
            self.log(f"  {p} : {action}")
        if action[0] == "attaque":
            self.executer(p, action[1], action[2])
        elif action[0] == "preparer":
            p.prepare = True
            self.noter(p.camp, "_preparer", "usages")
        elif action[0] == "quitter-posture":
            p.forme = None
            self.noter(p.camp, "_quitter-posture", "usages")
        elif action[0] == "objet":
            _, idobj, cible = action
            if self.objets[p.camp] <= 0 or distance(p.pos, cible.pos) > 1:
                raise ValueError("objet impossible")
            o = self.d.objets[idobj]
            self.objets[p.camp] -= 1
            cible.pv = min(cible.pvmax, cible.pv + o.get("pv", 0))
            cible.nrj = min(cible.nrjmax, cible.nrj + o.get("energie", 0))
            self.noter(p.camp, "_" + idobj, "usages")
        elif action[0] == "sortir":
            self._sortir(p, action[1])
        else:
            raise ValueError(action[0])

    def finir(self, p):
        p.a_joue = True
        if p.vivant and p.pos is not None:
            e = self.effets.get(p.pos)
            if e:
                e.retenus.discard(p)
                r = self.d.effets[e.type]
                if r.get("degats_fin_tour"):
                    self.degats_fixes(p, r["degats_fin_tour"], e)
                if r.get("soin_fin_tour") and p.camp == e.camp:
                    soin = min(r["soin_fin_tour"], p.pvmax - p.pv)
                    p.pv += soin
                    self.noter(e.camp, e.source, "soins", soin)
        self.verifier_fin()

    def verifier_fin(self):
        renforts = self.f.get("combattants_minimum", 0) > 0
        restants = [bool(self.persos(c) or (renforts and self.banc(c))) for c in (0, 1)]
        if not all(restants):
            self.fini = True
            self.gagnant = restants.index(True) if any(restants) else None

    def jouer_camp(self, camp, ia):
        self.debut_camp(camp)
        self.renforcer(camp, ia)
        while not self.fini:
            attente = [p for p in self.persos(camp) if not p.a_joue]
            if not attente:
                break
            p = next((q for q in attente if q.fige), None)
            if p:
                # le tour est perdu, mais il commence et finit (défenses, effets de case)
                self.debuter(p)
                p.fige -= 1
                if not self.fini:
                    self.finir(p)
                continue
            p, plan = ia.choisir(self, attente)
            change = p.posture_v or p.differee or any(
                m.proprio is p and m.restant is None for m in self.murs.values())
            self.debuter(p)
            if self.fini:
                break
            if p.vivant:
                if change:
                    p, plan = ia.choisir(self, [p])
                self.agir(p, *plan)
            self.finir(p)

    def jouer(self, ias, deployer=True):
        if deployer:
            self.deployer(ias)
        camp = self.premier
        while not self.fini:
            if self.tour >= self.max_tours:
                self.bloque = True
                break
            self.tour += 1
            for c in (camp, 1 - camp):
                if not self.fini:
                    self.jouer_camp(c, ias[c])
        return self
