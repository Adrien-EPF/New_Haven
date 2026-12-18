"""Règles du test 6 : cases de déplacement arrondies à l'inférieur, stats lissées."""
import unittest
from pathlib import Path

from simulateur.donnees import Donnees
from simulateur.moteur import Combat, Perso

D6 = Donnees(Path(__file__).resolve().parents[1] / "donnees-test-6")


class Regles6(unittest.TestCase):
    def cases(self, vitesse, regles):
        fiche = D6.personnages["maewa"]
        return Perso({**fiche, "stats": {**fiche["stats"], "vitesse": vitesse}}, 0, regles).depl

    def test_arrondi_inferieur(self):
        self.assertEqual([self.cases(v, D6.regles) for v in (9, 8, 7, 4)], [4, 4, 3, 2])

    def test_arrondi_superieur_sans_la_cle(self):
        regles = {k: v for k, v in D6.regles.items() if k != "deplacement_arrondi"}
        self.assertEqual([self.cases(v, regles) for v in (9, 8, 7, 4)], [5, 4, 4, 2])

    def test_fiches(self):
        self.assertEqual(len(D6.personnages), 8)
        for id_, fiche in D6.personnages.items():
            self.assertEqual(sum(fiche["stats"].values()), 30, id_)

    def test_cases_reserves_et_pv(self):
        attendu = {"maewa": (3, 15, 72), "kaio": (4, 10, 65), "sixtine": (2, 23, 65),
                   "jordan": (2, 18, 79), "tess": (2, 23, 65), "lily": (4, 13, 65),
                   "ezra": (2, 8, 86), "mark": (3, 18, 65)}
        c = Combat(D6, "4-contre-4", (list(attendu)[:4], list(attendu)[4:]))
        self.assertEqual({p.id: (p.depl, p.nrjmax, p.pvmax) for t in c.terrain for p in t},
                         attendu)
