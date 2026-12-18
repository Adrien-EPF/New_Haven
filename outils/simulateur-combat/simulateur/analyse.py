"""Agrégation des combats en tableaux (listes de dictionnaires)."""
from collections import Counter, defaultdict
from itertools import combinations
from statistics import median

from .ia import OFFENSIFS, nom_ia


def points(r, camp):
    """1 victoire, 0 défaite, 0,5 nul ou bloqué."""
    return 0.5 if r["gagnant"] is None else float(r["gagnant"] == camp)


def miroir(r):
    return sorted(r["equipes"][0]) == sorted(r["equipes"][1])


class Taux:
    def __init__(self):
        self.s = self.n = 0

    def ajouter(self, x):
        self.s += x
        self.n += 1

    @property
    def t(self):
        return self.s / self.n if self.n else None

    @property
    def marge(self):
        if not self.n:
            return None
        p = self.s / self.n
        return 1.96 * (p * (1 - p) / self.n) ** 0.5


def tableau_attaques(d, combats):
    cumul = defaultdict(Counter)
    avec, sans, totaux = defaultdict(Taux), defaultdict(Taux), Counter()
    for r in combats:
        for camp in (0, 1):
            s = r["stats"][camp]
            for (v, mesure), n in s.items():
                cumul[v][mesure] += n
            if miroir(r):
                continue
            x = points(r, camp)
            for i in r["equipes"][camp]:
                for v in d.personnages[i]["variantes"]:
                    (avec if s.get((v["id"], "usages")) else sans)[v["id"]].ajouter(x)
    for v in d.variantes.values():
        totaux[v["personnage"]] += cumul[v["id"]]["usages"]
    lignes = []
    for i, v in d.variantes.items():
        c = cumul[i]
        u = c["usages"]
        lignes.append({
            "personnage": d.personnages[v["personnage"]]["nom"], "attaque": v["nom"],
            "id": i, "cout": v["cout"], "usages": u,
            "part": u / totaux[v["personnage"]] if totaux[v["personnage"]] else 0,
            "degats_usage": c["degats"] / u if u else None,
            "degats_energie": c["degats"] / c["energie"] if c["energie"] > 0 else None,
            "ko_usage": c["ko"] / u if u else None,
            "allies_usage": c["degats_allies"] / u if u else None,
            "victoires_avec": avec[i].t, "victoires_sans": sans[i].t,
            "ecart": avec[i].t - sans[i].t if avec[i].n >= 50 and sans[i].n >= 50 else None,
            "n_avec": avec[i].n, "n_sans": sans[i].n,
            "divers": ", ".join(f"{k} {c[k]}" for k in (
                "figes", "cases_poussees", "soins", "esquives", "rembourses", "annules",
                "declenchements", "degats_murs", "ko_allies", "esquives_naturelles",
                "energie_remboursee") if c[k]),
        })
    return lignes


def tableau_personnages(d, combats):
    """Victoires selon la composition de départ, face à une équipe sans le personnage."""
    t, degats = defaultdict(Taux), Counter()
    for r in combats:
        a, b = map(set, r["equipes"])
        for camp, (moi, lui) in enumerate(((a, b), (b, a))):
            for i in moi - lui:
                t[i].ajouter(points(r, camp))
            for (v, mesure), n in r["stats"][camp].items():
                if mesure == "degats" and v in d.variantes:
                    degats[d.variantes[v]["personnage"]] += n
    tot = sum(degats.values()) or 1
    res = [{"personnage": d.personnages[i]["nom"], "victoires": t[i].t, "marge": t[i].marge,
            "combats": t[i].n, "part_degats": degats[i] / tot} for i in d.personnages]
    return sorted(res, key=lambda x: -(x["victoires"] or 0))


def tableau_esquive(d, combats):
    """Esquive naturelle par personnage (coups reçus, postures d'esquive exclues)."""
    c = Counter()
    for r in combats:
        for s in r["stats"]:
            c.update({k: n for k, n in s.items() if k[0].startswith("_esquive-")})
    res = []
    for i, fiche in d.personnages.items():
        subis, esquives, autres = (c["_esquive-" + i, k] for k in (
            "esquivables", "esquives", "inesquivables"))
        res.append({"personnage": fiche["nom"], "vitesse": fiche["stats"]["vitesse"],
                    "theorique": d.regles.get("esquive_par_point_vitesse", 0)
                    * fiche["stats"]["vitesse"],
                    "taux": esquives / subis if subis else None, "coups_esquivables": subis,
                    "esquives": esquives, "coups_inesquivables": autres,
                    "taux_tous_coups": esquives / (subis + autres) if subis + autres else None})
    return sorted(res, key=lambda x: -x["theorique"])


def tableau_esquive_attaques(d, combats):
    """Toutes les attaques à dégâts : classement, coups esquivés, énergie remboursée."""
    c = Counter()
    for r in combats:
        for s in r["stats"]:
            c.update({k: n for k, n in s.items() if k[0] in d.variantes})
    res = []
    for i, v in d.variantes.items():
        if "degats" in v:
            n, e = c[i, "coups_esquivables"], c[i, "esquives_naturelles"]
            res.append({"personnage": d.personnages[v["personnage"]]["nom"], "attaque": v["nom"],
                        "esquivable": "oui" if v["esquivable"] else "non",
                        "usages": c[i, "usages"], "coups_esquivables": n, "esquives": e,
                        "taux": e / n if n else None,
                        "energie_remboursee": c[i, "energie_remboursee"]})
    return sorted(res, key=lambda x: (x["esquivable"] == "non", -x["esquives"]))


def tableau_par_ia(d, combats):
    """Victoires de chaque personnage selon l'IA de son camp, face à une équipe sans lui."""
    t = defaultdict(Taux)
    for r in combats:
        a, b = map(set, r["equipes"])
        for camp, moi in enumerate((a - b, b - a)):
            for i in moi:
                t[i, r["profils"][camp]].ajouter(points(r, camp))
    ias = sorted({ia for _, ia in t})
    return [{"personnage": d.personnages[i]["nom"], "ia": ia, "victoires": t[i, ia].t,
             "marge": t[i, ia].marge, "combats": t[i, ia].n}
            for i in d.personnages for ia in ias if (i, ia) in t]


def tableau_duos(d, combats):
    """Victoires d'un duo, face à une équipe qui n'a pas ce duo complet."""
    t = defaultdict(Taux)
    for r in combats:
        a, b = map(set, r["equipes"])
        for camp, (moi, lui) in enumerate(((a, b), (b, a))):
            for x, y in combinations(sorted(moi), 2):
                if not (x in lui and y in lui):
                    t[x, y].ajouter(points(r, camp))
    res = [{"duo": f"{d.personnages[x]['nom']} + {d.personnages[y]['nom']}", "victoires": v.t,
            "marge": v.marge, "combats": v.n} for (x, y), v in t.items()]
    return sorted(res, key=lambda x: -x["victoires"])


def tableau_compositions(d, combats):
    t = defaultdict(Taux)
    for r in combats:
        if not miroir(r):
            for camp in (0, 1):
                t[tuple(sorted(r["equipes"][camp]))].ajouter(points(r, camp))
    res = [{"composition": ", ".join(d.personnages[x]["nom"] for x in e), "victoires": v.t,
            "marge": v.marge, "combats": v.n} for e, v in t.items()]
    return sorted(res, key=lambda x: -x["victoires"])


def _duels(combats):
    t = defaultdict(Taux)
    for r in combats:
        a, b = r["equipes"][0][0], r["equipes"][1][0]
        t[a, b].ajouter(points(r, 0))
        if a != b:
            t[b, a].ajouter(points(r, 1))
    return t


def matrice_duels(combats):
    return {(a, b): v.t for (a, b), v in _duels(combats).items() if a != b}


def tableau_duels(d, combats):
    t, tours = defaultdict(Taux), defaultdict(list)
    for r in combats:
        a, b = r["equipes"][0][0], r["equipes"][1][0]
        if a != b:
            for camp, i in enumerate((a, b)):
                t[i].ajouter(points(r, camp))
                tours[i].append(r["tours"])
    res = [{"personnage": d.personnages[i]["nom"], "victoires": v.t, "combats": v.n,
            "tours_medians": median(tours[i])} for i, v in t.items()]
    return sorted(res, key=lambda x: -x["victoires"])


def tableau_profils(combats):
    """Le camp du profil scripté est « teste » : son IA peut aussi être une IA de référence."""
    t, tours, bloques = defaultdict(Taux), defaultdict(list), Counter()
    for r in combats:
        camp = r["teste"]
        p = r["profils"][camp]
        t[p].ajouter(points(r, camp))
        tours[p].append(r["tours"])
        bloques[p] += r["bloque"]
    return sorted(({"profil": p, "victoires": v.t, "marge": v.marge, "combats": v.n,
                    "tours_medians": median(tours[p]), "bloques": bloques[p]}
                   for p, v in t.items()), key=lambda x: -x["victoires"])


def tableau_spam(d, spam, duels):
    """Spammer une attaque, comparé à l'IA de référence du même personnage (mêmes adversaires)."""
    ref, t = _duels(duels), defaultdict(Taux)
    for r in spam:
        v, = r["spam"][0].values()
        t[v].ajouter(points(r, 0))
    res = []
    for v, x in t.items():
        i = d.variantes[v]["personnage"]
        # miroir : 50 % par définition (le camp 0 n'y a pas d'avantage)
        base = [0.5 if a == b else y.t for (a, b), y in ref.items() if a == i]
        base = sum(base) / len(base)
        res.append({"personnage": d.personnages[i]["nom"], "attaque": d.variantes[v]["nom"],
                    "id": v, "victoires": x.t, "marge": x.marge, "reference": base,
                    "ecart": x.t - base, "combats": x.n})
    return sorted(res, key=lambda x: -x["ecart"])


def durees(combats):
    def q(l, p):
        return l[min(len(l) - 1, int(p * len(l)))]
    res = []
    for serie, nom in (("equipes", "4 contre 4"), ("equipes-bis", "4 contre 4 (IA bis)"),
                       ("duels", "Duels 3 × 5")):
        ens = [r for r in combats if r["serie"] == serie]
        l = sorted(r["tours"] for r in ens)
        prem, mir = Taux(), Taux()
        for r in ens:
            x = points(r, r["premier"])
            (mir if miroir(r) else prem).ajouter(x)
        rempl = sum(s.get(("_remplacement", "usages"), 0) for r in ens for s in r["stats"])
        res.append({"format": nom, "combats": len(l), "mediane": q(l, .5), "p10": q(l, .1),
                    "p90": q(l, .9), "max": l[-1], "bloques": sum(r["bloque"] for r in ens),
                    "nuls": sum(r["gagnant"] is None and not r["bloque"] for r in ens),
                    "premier": prem.t, "premier_miroir": mir.t, "marge_miroir": mir.marge,
                    "n_miroir": mir.n, "remplacements": rempl / len(l)})
    return res


def _tournoi(combats, cle):
    """cle : "profils" ou "placements". Rend (confrontations, classement)."""
    t, tours, bloques = defaultdict(Taux), defaultdict(list), Counter()
    for r in combats:
        for camp in (0, 1):
            k = r[cle][camp], r[cle][1 - camp]
            t[k].ajouter(points(r, camp))
            tours[k].append(r["tours"])
            bloques[k] += r["bloque"]
    nom = {"profils": "ia", "placements": "placement"}[cle]
    paires = [{nom: a, "adversaire": b, "victoires": v.t, "marge": v.marge, "combats": v.n,
               "tours_medians": median(tours[a, b]), "bloques": bloques[a, b]}
              for (a, b), v in t.items()]
    res = []
    for x in dict.fromkeys(a for a, _ in t):
        moi = [k for k in t if k[0] == x]
        s = Taux()
        s.s, s.n = sum(t[k].s for k in moi), sum(t[k].n for k in moi)
        pire = min(moi, key=lambda k: t[k].t)
        res.append({nom: x, "victoires": s.t, "marge": s.marge, "combats": s.n,
                    "pire_adversaire": pire[1], "victoires_contre_lui": t[pire].t,
                    "tours_medians": median(n for k in moi for n in tours[k]),
                    "bloques": sum(bloques[k] for k in moi)})
    return paires, sorted(res, key=lambda x: -x["victoires"])


def tournoi_ia(combats):
    return _tournoi(combats, "profils")


def tournoi_placements(combats):
    """Un tournoi par IA."""
    paires, classement = [], []
    for ia in dict.fromkeys(r["profils"][0] for r in combats):
        a, b = _tournoi([r for r in combats if r["profils"][0] == ia], "placements")
        paires += [{"ia": ia, **x} for x in a]
        classement += [{"ia": ia, **x} for x in b]
    return paires, classement


def initiative(combats):
    """Victoires de l'équipe qui commence, par IA et par placement (premier imposé)."""
    t, tours, bloques = defaultdict(Taux), defaultdict(list), Counter()
    for r in combats:
        k = r["profils"][0], r["placements"][0]
        for genre in (r["serie"].removeprefix("initiative-"), "total"):
            t[k, genre].ajouter(points(r, r["premier"]))
        tours[k].append(r["tours"])
        bloques[k] += r["bloque"]
    return [{"ia": k[0], "placement": k[1], "premier_miroir": t[k, "miroir"].t,
             "marge_miroir": t[k, "miroir"].marge, "premier_divers": t[k, "divers"].t,
             "marge_divers": t[k, "divers"].marge, "premier": t[k, "total"].t,
             "marge": t[k, "total"].marge, "combats": t[k, "total"].n,
             "tours_medians": median(tours[k]), "bloques": bloques[k]} for k in tours]


def a_ajuster(d, attaques, spam, seuils, ref="glouton"):
    """Attaques à surveiller, d'après les seuils de reglages.json."""
    res = []
    rend = [a["degats_energie"] for a in attaques
            if a["degats_energie"] and d.variantes[a["id"]]["genre"] in OFFENSIFS]
    med = median(rend) if rend else None
    par_spam = {s["id"]: s for s in spam}
    for a in attaques:
        raisons = []
        if a["part"] < seuils["usage_rare"]:
            raisons.append(("rare", f"{a['part']:.1%} des attaques du personnage"))
        if a["part"] > seuils["usage_dominant"]:
            raisons.append(("dominante", f"{a['part']:.0%} des attaques du personnage"))
        if med and a["degats_energie"] and d.variantes[a["id"]]["genre"] in OFFENSIFS:
            k = a["degats_energie"] / med
            texte = f"{a['degats_energie']:.1f} dégâts par point d'énergie, médiane {med:.1f}"
            if k > seuils["rendement_energie"]:
                raisons.append(("trop rentable", texte))
            elif k < 1 / seuils["rendement_energie"]:
                raisons.append(("peu rentable", texte))
        s = par_spam.get(a["id"])
        if s and s["ecart"] > max(seuils["ecart_spam"], s["marge"]):
            raisons.append(("abus possible", f"la spammer en duel fait {s['ecart']:+.0%} de "
                            f"victoires par rapport à l'IA {nom_ia(ref)}"))
        for type_, texte in raisons:
            res.append({"personnage": a["personnage"], "attaque": a["attaque"],
                        "alerte": type_, "detail": texte})
    return res
