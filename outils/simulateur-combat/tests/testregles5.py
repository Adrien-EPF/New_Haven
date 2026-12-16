"""Règles du test 5 : exposant de Défense et arrondi de la réserve d'énergie."""
import unittest
from pathlib import Path

from simulateur.donnees import Donnees
from simulateur.moteur import Combat

D5 = Donnees(Path(__file__).resolve().parents[1] / "donnees-test-5")


class Regles5(unittest.TestCase):
    def test_exposant_de_defense(self):
        c = Combat(D5, "duel", (["lily"], ["ezra"]))
        lily, ezra = c.terrain[0][0], c.terrain[1][0]
        self.assertEqual(ezra.defense, 9)
        self.assertAlmostEqual(ezra.resistance, (9 / 5) ** 0.9)
        # une attaque fictive assez forte pour que l'arrondi ne compte pas
        self.assertAlmostEqual(c.degats(lily, ezra, {"degats": 1e6}) / (1e6 * lily.puissance),
                               1 / (9 / 5) ** 0.9, places=5)

    def test_reserves(self):
        attendu = {"ezra": 5, "kaio": 8, "maewa": 13, "lily": 15, "mark": 18, "tess": 20,
                   "jordan": 20, "sixtine": 23}
        c = Combat(D5, "4-contre-4", (list(attendu)[:4], list(attendu)[4:]))
        reserves = {p.id: p.nrjmax for t in c.terrain for p in t}
        self.assertEqual(reserves, attendu)
        self.assertTrue(all(isinstance(x, int) for x in reserves.values()))
