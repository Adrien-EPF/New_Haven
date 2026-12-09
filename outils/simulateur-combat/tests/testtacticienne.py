"""Test 4 : IA tacticienne (murs, Forme de pierre, Couverture, Ailes) et IA de référence."""
import csv
import json
import unittest
from pathlib import Path

from simulateur import campagne
from simulateur.donnees import Donnees

from .base import Base
from .testregles2 import ia

CAMPAGNE_3 = Path(__file__).resolve().parents[1] / "resultats" / "campagne-3"


def choix(c, p, profil="tacticienne"):
    """(case d'arrivée, id de l'action, visée) choisis pour p."""
    _, (chemin, action) = ia(profil).evaluer(c, p)
    quoi = action[1]["id"] if action[0] == "attaque" else action[0]
    return (chemin[-1] if chemin else p.pos), quoi, (action[2] if len(action) > 2 else None)


class Tacticienne(Base):
    def test_mur_devant_tess(self):
        """Tess derrière Jordan sur sa ligne, Mark tire en ligne droite : Mur de glace devant elle."""
        c = self.combat({"tess": (1, 0), "jordan": (1, 2)}, {"mark": (1, 6)})
        _, quoi, case = choix(c, c.terrain[0][1])
        self.assertEqual(quoi, "mur-de-glace")
        self.assertEqual(case[0], 1)
        self.assertGreater(case[1], 0)

    def test_forme_de_pierre_devant_sixtine(self):
        """Ezra devant Sixtine, Maewa à portée de Décharge (perçante) : Ezra passe en pierre et y reste."""
        c = self.combat({"sixtine": (1, 0), "ezra": (1, 1)}, {"maewa": (1, 7)})
        e = c.terrain[0][1]
        pos, quoi, _ = choix(c, e)
        self.assertEqual(quoi, "forme-de-pierre")
        c.tour = 1
        c.debuter(e)
        c.agir(e, (), ("attaque", self.v("forme-de-pierre"), None))
        c.finir(e)
        c.tour = 2                     # tour suivant : Maewa est toujours là
        _, quoi, _ = choix(c, e)
        self.assertNotEqual(quoi, "quitter-posture")
        self.assertEqual(e.calme, 0)

    def test_sort_de_pierre_apres_deux_tours_calmes(self):
        c = self.combat({"ezra": (1, 1)}, {"tess": (1, 7)})
        e = c.terrain[0][0]
        e.forme = self.v("forme-de-pierre")["posture"]
        c.terrain[1][0].fige = 5      # personne ne peut l'atteindre
        x = ia("tacticienne")
        for tour in (1, 2):
            c.tour = tour
            x.evaluer(c, e)
        self.assertEqual(e.calme, 2)
        x.evaluer(c, e)               # même tour : pas compté deux fois
        self.assertEqual(e.calme, 2)

    def test_couverture_de_tess(self):
        """Tess menacée au corps à corps à côté de Jordan : Couverture."""
        c = self.combat({"tess": (1, 1), "jordan": (0, 1)}, {"lily": (1, 3)})
        _, quoi, _ = choix(c, c.terrain[0][1])
        self.assertEqual(quoi, "couverture")

    def test_ailes_devant_lily(self):
        """Mark à 3 cases de Lily, Sixtine peut lui tirer dessus : Ailes protectrices devant elle."""
        c = self.combat({"lily": (1, 0), "mark": (1, 3)}, {"sixtine": (0, 6)})
        _, quoi, case = choix(c, c.terrain[0][1])
        self.assertEqual(quoi, "ailes-protectrices")
        self.assertEqual(case[0], 1)
        self.assertGreater(case[1], 0)

    def test_glouton_inchange(self):
        """La gloutonne ne lit aucun poids de la tacticienne."""
        c = self.combat({"tess": (1, 0), "jordan": (1, 2)}, {"mark": (1, 6)})
        self.assertFalse(ia("glouton").tactique)
        self.assertNotEqual(choix(c, c.terrain[0][1], "glouton")[1], "mur-de-glace")


@unittest.skipUnless((CAMPAGNE_3 / "combats.csv").exists(), "campagne 3 absente (resultats/)")
class ReferenceGloutonne(unittest.TestCase):
    def test_campagne_3_rejouee(self):
        """--ia-reference glouton, données et réglages de la campagne 3 : mêmes combats."""
        with open(CAMPAGNE_3 / "reglages.json", encoding="utf8") as f:
            reglages = json.load(f)
        reglages["ia_reference"] = "glouton"
        dossier = CAMPAGNE_3 / "donnees"
        liste = campagne.taches(Donnees(dossier), reglages, 20261203)
        with open(CAMPAGNE_3 / "combats.csv", encoding="utf-8-sig") as f:
            avant = {r["graine"]: r for r in csv.DictReader(f, delimiter=";")}
        self.assertEqual(len(liste), len(avant))
        for t in liste:
            r = avant[t["graine"]]
            self.assertEqual((r["serie"], r["profil_0"], r["profil_1"], r["equipe_0"]),
                             (t["serie"], *t["profils"], " ".join(t["equipes"][0])))
        campagne._initialiser(dossier, False, reglages)
        series = {}
        for t in liste:
            series.setdefault(t["serie"], []).append(t)
        for serie, ts in series.items():
            for t in ts[::max(1, len(ts) // 3)][:3]:
                r, a = campagne.jouer_un(t), avant[t["graine"]]
                self.assertEqual((str(r["gagnant"]), str(r["tours"])),
                                 (a["gagnant"], a["tours"]), t["graine"])
