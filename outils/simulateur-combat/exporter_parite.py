"""Écrit jeu/tests/donnees/parite.json : des combats joués par le simulateur, que le jeu Godot
rejoue coup par coup (jeu/tests/) pour vérifier que ses règles et son IA donnent les mêmes résultats.

    python exporter_parite.py

À relancer après tout changement des règles, des données ou de l'IA. Limité aux personnages et aux
mécaniques déjà portés dans le jeu. Cases écrites [colonne, ligne], comme dans Godot.
"""
import json
import random
from pathlib import Path

from simulateur.donnees import RACINE, Donnees
from simulateur.ia import IA
from simulateur.moteur import Combat, Effet, distance

PORTES = ["maewa", "kaio", "sixtine", "jordan", "tess", "lily", "ezra", "mark"]
# (format, nombre de combats, tours au plus)  ; en 8 contre 8 : 5 sur le terrain, 3 sur le banc
SERIES = [("2-contre-2", 100, 25), ("8-contre-8", 12, 30)]
PROFIL = "protectrice-mixte"
SORTIE = RACINE / "jeu" / "tests" / "donnees" / "parite.json"


class SansHasard:
    """Remplace le départage au hasard de l'IA, pour des notes reproductibles."""
    def random(self):
        return 0.0


def case(c):
    return [c[1], c[0]]


class Exporteur:
    def __init__(self, d, reglages):
        self.d = d
        self.reglages = reglages
        self.poids = {**reglages["poids"], **reglages["profils"][PROFIL]}

    def ia(self):
        ia = IA(PROFIL, dict(self.poids), roles=self.reglages["roles"])
        ia.alea = SansHasard()
        return ia

    @staticmethod
    def place(c, p):
        """[colonne, ligne] ; le banc est juste hors de la grille, face à sa ligne."""
        if p.pos is not None:
            return case(p.pos)
        return [-1 if p.camp == 0 else c.colonnes, c.bancs[p.camp].index(p)]

    def etat(self, c, tous):
        return {
            "persos": [[p.pv, p.nrj, *self.place(c, p), int(p.fige), int(p.prepare), int(p.couvre),
                        p.posture_v["id"] if p.posture_v else "", int(bool(p.posture)),
                        int(p.vise), p.passif, int(bool(p.forme)),
                        p.attente[0] if p.attente else -1,
                        tous.index(p.differee[0]) if p.differee else -1,
                        sorted(tous.index(q) for q in p.fils)] for p in tous],
            "murs": sorted([*case(k), m.pv, m.camp, -1 if m.restant is None else m.restant] for k, m in c.murs.items()),
            "effets": sorted([*case(k), e.type, e.camp, e.restant,
                               sorted(tous.index(q) for q in e.retenus)] for k, e in c.effets.items()),
            "objets": list(c.objets),
        }

    def visee(self, v, visee, tous):
        g, forme = v["genre"], v.get("zone", {}).get("forme")
        if g == "deplacement":
            return [tous.index(visee[0]), [case(x) for x in visee[1]]]
        if g == "murs":
            return case(visee) if forme == "case" else visee
        if g in ("differee", "fil"):
            return tous.index(visee)
        if g == "case" or forme == "cloche":
            return case(visee)
        if v.get("elan"):
            return [case(visee[0]), case(visee[1])]
        if forme == "voisine":
            return case(visee)
        return list(visee) if isinstance(visee, tuple) else visee

    def action(self, a, tous):
        if a[0] == "attaque":
            return {"type": "attaque", "id": a[1]["id"], "visee": self.visee(a[1], a[2], tous)}
        if a[0] == "objet":
            return {"type": "objet", "id": a[1], "cible": tous.index(a[2])}
        if a[0] == "sortir":
            return {"type": "sortir", "cible": tous.index(a[1])}
        return {"type": a[0]}

    def combat(self, graine, format_, max_tours):
        alea = random.Random(graine)
        n = self.d.formats[format_]["combattants"]
        total = 8 if self.d.formats[format_]["banc"] else n
        equipes = (alea.sample(PORTES, total), alea.sample(PORTES, total))
        if n == 2 and graine % 4 == 0:
            equipes = (["maewa", "kaio"], ["sixtine", "jordan"])
        c = Combat(self.d, format_, [e[:n] for e in equipes], [e[n:] for e in equipes], graine=graine)
        tous = c.terrain[0] + c.bancs[0] + c.terrain[1] + c.bancs[1]
        for camp in (0, 1):
            places = [(l, c.profondeur(camp, g["colonne"])) for g in c.f["formation"]
                      for l in alea.sample(range(c.lignes), g["nombre"])]
            for p, ou in zip(c.terrain[camp], places):
                c.poser(p, ou)
        # cases gelées et brûlées dès le départ : glissades et détours sont rares sinon
        for k in alea.sample([(l, x) for l in range(c.lignes) for x in range(c.colonnes)], 6):
            c.effets[k] = Effet(alea.choice(["gel", "gel", "brulure"]), alea.randrange(2),
                                "depart", alea.randint(3, 12))
        initial = self.etat(c, tous)["effets"]
        hasard = IA("hasard", dict(self.poids), graine=graine)
        depart, etapes = [self.place(c, p) for p in tous], []
        camp = c.premier
        while not c.fini and c.tour < max_tours:
            c.tour += 1
            for qui in (camp, 1 - camp):
                if c.fini:
                    break
                c.debut_camp(qui)
                etapes.append({"debut": qui, "etat": self.etat(c, tous)})
                while c.doit_renforcer(qui) and c.entrees(qui):
                    p, ou = alea.choice(c.entrees(qui))
                    c.entrer(p, ou)
                    etapes.append({"entre": tous.index(p), "etat": self.etat(c, tous)})
                c.finir_renforts(qui)
                self.jouer_camp(c, qui, tous, alea, hasard, etapes)
        return {"graine": graine, "format": format_, "equipes": list(equipes), "depart": depart,
                "effets": initial,
                "premier": c.premier, "etapes": etapes, "fini": c.fini, "gagnant": c.gagnant}

    def jouer_camp(self, c, camp, tous, alea, hasard, etapes):
        while not c.fini:
            attente = [p for p in c.persos(camp) if not p.a_joue]
            if not attente:
                return
            p = next((q for q in attente if q.fige), None)
            if p:
                c.debuter(p)
                p.fige -= 1
                if not c.fini:
                    c.finir(p)
                etapes.append({"fige": tous.index(p), "etat": self.etat(c, tous)})
                continue
            # note de l'IA avant le coup, pour chaque personnage en attente
            notes, ia = {}, self.ia()
            ia.cible = ia._fragile_expose(c, camp)
            plans = {}
            for q in attente:
                note, plan = ia.evaluer(c, q)
                notes[tous.index(q)] = note
                plans[q] = plan
            p = alea.choice(attente)
            # un coup sur trois est celui de l'IA, les autres au hasard : variété et vraisemblance
            de_l_ia = alea.random() < 0.34
            change = p.differee or any(m.proprio is p and m.restant is None
                                       for m in c.murs.values())
            c.debuter(p)
            if c.fini:                       # son Cercle de couteaux a fini le combat
                chemin, action = (), ("preparer",)
            else:
                if not de_l_ia:
                    chemin, action = self.au_hasard(c, p, alea, hasard)
                elif change:
                    chemin, action = ia.evaluer(c, p)[1]
                else:
                    chemin, action = plans[p]
                c.agir(p, chemin, action)
                c.finir(p)
            etapes.append({"perso": tous.index(p), "chemin": [case(x) for x in chemin],
                           "action": self.action(action, tous), "notes": notes,
                           "etat": self.etat(c, tous)})

    @staticmethod
    def au_hasard(c, p, alea, hasard):
        chemin, action = hasard._hasard(c, p)
        if action[0] == "objet":         # _hasard ne vise que soi : on varie aussi la cible
            arrivee = chemin[-1] if chemin else p.pos
            proches = [q for q in c.persos(p.camp) if q is p or distance(q.pos, arrivee) <= 1]
            action = ("objet", action[1], alea.choice(proches))
        return chemin, action


def main():
    d = Donnees()
    reglages = json.loads((Path(__file__).parent / "reglages.json").read_text(encoding="utf8"))
    e = Exporteur(d, reglages)
    combats = [e.combat(g, f, tours) for f, nombre, tours in SERIES for g in range(nombre)]
    ia = {"poids": e.poids, "roles": reglages["roles"]}
    SORTIE.parent.mkdir(parents=True, exist_ok=True)
    lignes = ",\n".join(json.dumps(c, ensure_ascii=False, separators=(",", ":")) for c in combats)
    SORTIE.write_text('{"ia":%s,\n"combats":[\n%s\n]}\n' % (json.dumps(ia), lignes),
                      encoding="utf8", newline="\n")
    usages = {}
    for c in combats:
        for s in c["etapes"]:
            if "action" in s:
                k = s["action"].get("id", s["action"]["type"])
                usages[k] = usages.get(k, 0) + 1
    print(f"{len(combats)} combats, {sum(len(c['etapes']) for c in combats)} étapes, "
          f"{sum(c['fini'] for c in combats)} finis, {SORTIE.stat().st_size // 1024} Ko")
    print("Usages :", ", ".join(f"{k} {n}" for k, n in sorted(usages.items(), key=lambda x: x[1])))
    absentes = [v["id"] for i in PORTES for v in d.personnages[i]["variantes"]
                if v["id"] not in usages]
    print("Jamais jouées :", absentes or "aucune")


if __name__ == "__main__":
    main()
