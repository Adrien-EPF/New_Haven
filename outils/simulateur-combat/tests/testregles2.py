"""Règles de la campagne 2 : PV, attaque accentuée, placement, IA protectrices."""
import copy
import json
from pathlib import Path

from simulateur.ia import IA
from simulateur.moteur import Combat, distance

from .base import Base, D

with open(Path(__file__).resolve().parents[1] / "reglages.json", encoding="utf8") as _f:
    R = json.load(_f)


def ia(profil="glouton", placement="resistant-devant"):
    return IA(profil, {**R["poids"], **R["profils"][profil]}, "test", None, R["roles"],
              R["placements"][placement])


class Conversion(Base):
    def test_pv(self):
        c = self.combat({"tess": (1, 1), "ezra": (0, 0)}, {"lily": (1, 4)})
        self.assertEqual([p.pvmax for p in c.terrain[0]], [58, 93])

    def test_ecarts_de_la_fiche(self):
        """Face à une Défense de 5 : +7 %, −5 %, −20 %, −38 % par rapport à l'ancienne formule."""
        c = self.combat({"lily": (1, 1), "maewa": (0, 0), "mark": (2, 2), "jordan": (0, 2)},
                        {"ezra": (1, 7)})
        ecarts = [round(100 * (p.puissance / (p.attaque / 5) - 1)) for p in c.terrain[0]]
        self.assertEqual(ecarts, [7, -5, -20, -38])

    def test_coefficients_reglables(self):
        d = copy.copy(D)
        d.regles = {**D.regles, "degats_coefficient": 1, "degats_exposant_attaque": 1,
                    "pv_base": 0, "pv_par_point": 10}
        c = Combat(d, "duel", (["lily"], ["ezra"]))
        l, e = c.terrain[0][0], c.terrain[1][0]
        self.assertEqual(e.pvmax, 90)
        self.assertEqual(c.degats(l, e, self.v("lame")), 14)       # 14 × 9 / 9


class Placement(Base):
    def combat4(self, **k):
        return Combat(D, "4-contre-4", (["tess", "ezra", "lily", "kaio"],
                                        ["sixtine", "jordan", "mark", "maewa"]), **k)

    def test_trois_au_bord_un_devant(self):
        for graine in range(20):
            c = self.combat4(graine=graine)
            c.deployer([ia(), ia()])
            for camp, bord, devant, qui in ((0, 0, 1, "ezra"), (1, 7, 6, "jordan")):
                self.assertEqual(sorted(p.pos[1] for p in c.terrain[camp]).count(bord), 3)
                avant, = (p for p in c.terrain[camp] if p.pos[1] == devant)
                self.assertEqual(avant.id, qui)
                fragile = min((p for p in c.terrain[camp] if p is not avant),
                              key=lambda p: (p.pvmax * p.defense, p.id))
                self.assertEqual(fragile.pos[0], avant.pos[0])

    def test_tous_les_placements_sont_valides(self):
        for nom, pl in R["placements"].items():
            f = pl.get("formation") or D.formats["4-contre-4"]["formation"]
            self.combat4(formations=[f, f]).deployer([ia(placement=nom), ia(placement=nom)])

    def test_placement_interdit(self):
        class Triche:
            def placer(self, c, camp):
                return {p: (i % 3, 3 + i // 3) for i, p in enumerate(c.terrain[camp])}
        with self.assertRaises(ValueError):
            self.combat4().deployer([Triche(), Triche()])

    def test_duel_inchange(self):
        c = Combat(D, "duel", (["lily"], ["ezra"]))
        c.deployer([ia(), ia()])
        self.assertEqual((c.terrain[0][0].pos, c.terrain[1][0].pos), ((1, 0), (1, 4)))

    def test_premier_impose(self):
        for x in (0, 1):
            self.assertEqual(self.combat4(premier=x).premier, x)


class Protectrice(Base):
    def test_carte_un_allie_arrete_le_tir_direct(self):
        c = self.combat({"tess": (1, 1), "ezra": (1, 3)}, {"mark": (1, 7)})
        t, m = c.terrain[0][0], c.terrain[1][0]
        m.nrj = 0                                  # tir de fusil et baïonnette seulement
        m.depl = 0
        carte, = ia("protectrice")._carte_menace(c, t)
        self.assertIn((1, 3), carte)
        self.assertNotIn((1, 1), carte)
        self.assertIs(c.occ[1, 1], t, "la grille est remise en état")
        c.poser(c.terrain[0][1], (0, 0))
        carte, = ia("protectrice")._carte_menace(c, t)
        self.assertIn((1, 1), carte)

    def test_carte_conforme_au_moteur(self):
        """Les cases annoncées sont bien celles que le moteur toucherait, coup par coup."""
        formes = ("voisine", "croix", "avant-arriere", "avant-cotes", "colonne", "ligne",
                  "ligne-voisine", "cloche", "charge")
        for f in D.personnages.values():
            for v in f["variantes"]:
                if v["genre"] != "frappe" or v.get("elan") or v["zone"]["forme"] not in formes:
                    continue
                cible = "tess" if f["id"] != "tess" else "lily"
                for pos in ((1, 4), (0, 2)):
                    vues, reelles = set(), set()
                    for l in range(3):
                        for col in range(8):
                            if (l, col) == pos:
                                continue
                            c = self.combat({cible: (l, col)}, {f["id"]: pos})
                            e, q = c.terrain[1][0], c.terrain[0][0]
                            if any(x is q for z in c.visees(e, pos, v)
                                   for x, _ in c.impacts(e, pos, v, z)):
                                reelles.add((l, col))
                            del c.occ[q.pos]
                            if (l, col) in IA._portee_exacte(c, e, pos, v):
                                vues.add((l, col))
                            c.occ[q.pos] = q
                    self.assertEqual(vues, reelles, (v["id"], pos))

    def test_escorte_devant_vaut_mieux_que_derriere(self):
        c = self.combat({"ezra": (0, 2), "tess": (1, 1)}, {"maewa": (1, 6)})
        e = c.terrain[0][0]
        f = lambda pos: ia("protectrice")._escorte(c, e, pos, c.terrain[1])
        self.assertGreater(f((1, 2)), f((0, 2)))
        self.assertGreater(f((1, 2)), f((1, 4)))
        self.assertEqual(f((1, 0)), 0)

    def test_le_fragile_evite_les_cases_atteignables(self):
        def choix(profil):
            c = self.combat({"tess": (1, 3)}, {"ezra": (1, 7)})
            t = c.terrain[0][0]
            t.nrj = 0
            _, (chemin, _) = ia(profil).choisir(c, [t])
            return distance(chemin[-1] if chemin else t.pos, (1, 7))
        self.assertGreaterEqual(choix("abri"), choix("glouton"))

    def test_cible_le_fragile_seulement(self):
        c = self.combat({"maewa": (1, 3)}, {"ezra": (1, 4), "lily": (0, 4), "tess": (2, 7)})
        c.terrain[0][0].depl = 0
        x = ia("cible")
        self.assertEqual(x._fragile_expose(c, 0).id, "lily")
        self.assertIsNone(ia("glouton")._fragile_expose(c, 0))
