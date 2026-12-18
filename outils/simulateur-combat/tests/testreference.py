"""IA de référence et anciennes campagnes rejouées à l'identique."""
import csv
import json
import unittest
from pathlib import Path

from simulateur import analyse, campagne
from simulateur.donnees import Donnees

ICI = Path(__file__).resolve().parents[1]
RESULTATS = ICI / "resultats"
PAR_SERIE = 3           # combats rejoués par série


class AnciennesCampagnes(unittest.TestCase):
    def rejouer(self, nom, ia, donnees=None):
        ancienne = RESULTATS / nom
        if not (ancienne / "combats.csv").exists():
            self.skipTest(f"{nom} absente (resultats/)")
        with open(ancienne / "reglages.json", encoding="utf8") as f:
            reglages = {**json.load(f), "ia_reference": ia}
        dossier = donnees or ancienne / "donnees"
        liste = campagne.taches(Donnees(dossier), reglages, 20261203)
        with open(ancienne / "combats.csv", encoding="utf-8-sig") as f:
            avant = {r["graine"]: r for r in csv.DictReader(f, delimiter=";")}
        self.assertEqual(len(liste), len(avant))
        series = {}
        for t in liste:
            r = avant[t["graine"]]
            self.assertEqual((r["serie"], r["profil_0"], r["profil_1"], r["equipe_0"]),
                             (t["serie"], *t["profils"], " ".join(t["equipes"][0])))
            series.setdefault(t["serie"], []).append(t)
        campagne._initialiser(dossier, False, reglages)
        for ts in series.values():
            for t in ts[::max(1, len(ts) // PAR_SERIE)][:PAR_SERIE]:
                r, a = campagne.jouer_un(t), avant[t["graine"]]
                self.assertEqual((str(r["gagnant"] if r["gagnant"] is not None else ""),
                                  str(r["tours"])), (a["gagnant"], a["tours"]), t["graine"])

    def test_campagne_3(self):
        self.rejouer("campagne-3", "glouton")

    def test_campagne_5(self):
        self.rejouer("campagne-5", "tacticienne", ICI / "donnees-test-4")

    def test_campagne_7(self):
        """Sans les clés d'esquive (test 7), les mêmes combats."""
        self.rejouer("campagne-7", [
            "protectrice-mixte", "protectrice-legere", "prudent", "abri", "recul",
            "protectrice-recul", "protectrice-cible", "protectrice", "escorte"])


class PlusieursReferences(unittest.TestCase):
    REFS = ["prudent", "abri", "recul"]

    def setUp(self):
        self.dossier = ICI / "donnees-test-5"
        self.d = Donnees(self.dossier)
        with open(ICI / "reglages.json", encoding="utf8") as f:
            self.reglages = {**json.load(f), "ia_reference": self.REFS}
        self.liste = campagne.taches(self.d, self.reglages, 7, 0.02)

    def serie(self, nom):
        return [t for t in self.liste if t["serie"] == nom]

    def test_chaque_camp_tire_dans_la_liste(self):
        for serie in ("equipes", "duels"):
            paires = {tuple(t["profils"]) for t in self.serie(serie)}
            self.assertEqual(paires, {(a, b) for a in self.REFS for b in self.REFS})

    def test_adversaire_des_profils_et_du_spam(self):
        for serie in ("profils", "duels-profils", "duels-spam"):
            scriptes, adversaires = set(), set()
            for t in self.serie(serie):
                scriptes.add(t["profils"][t["teste"]])
                adversaires.add(t["profils"][1 - t["teste"]])
            self.assertEqual(adversaires, set(self.REFS))
            self.assertEqual(scriptes, {"spammeur"} if serie == "duels-spam"
                             else set(self.reglages["profils_scriptes"]))

    def test_memes_equipes_qu_avec_une_seule_ia(self):
        seule = campagne.taches(self.d, {**self.reglages, "ia_reference": "glouton"}, 7, 0.02)
        self.assertEqual([t["equipes"] for t in seule], [t["equipes"] for t in self.liste])

    def test_reproductible(self):
        autre = campagne.taches(self.d, self.reglages, 7, 0.02)
        self.assertEqual(autre, self.liste)
        campagne._initialiser(self.dossier, False, self.reglages)
        for t in self.serie("duels")[:3]:
            self.assertEqual(campagne.jouer_un(t), campagne.jouer_un(t))

    def test_prudent_contre_prudent(self):
        """Le profil testé se reconnaît à son camp, pas à son nom."""
        r = {"profils": ["prudent", "prudent"], "teste": 1, "gagnant": 1, "tours": 9, "bloque": False}
        ligne, = analyse.tableau_profils([r])
        self.assertEqual((ligne["profil"], ligne["victoires"]), ("prudent", 1))

    def test_victoires_par_ia(self):
        r = {"equipes": [["ezra", "tess"], ["ezra", "mark"]], "profils": ["abri", "recul"],
             "gagnant": 0}
        self.assertEqual([(x["personnage"], x["ia"], x["victoires"], x["combats"])
                          for x in analyse.tableau_par_ia(self.d, [r])],
                         [("Mark", "recul", 0, 1), ("Tess", "abri", 1, 1)])
