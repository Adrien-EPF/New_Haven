"""Règles du test 7 : esquive liée à la Vitesse, remboursement des magies esquivées."""
import json
import unittest
from pathlib import Path

from simulateur import analyse, campagne
from simulateur.donnees import Donnees, esquivable
from simulateur.ia import IA
from simulateur.moteur import Combat

ICI = Path(__file__).resolve().parents[1]
D6, D7 = Donnees(ICI / "donnees-test-6"), Donnees(ICI / "donnees-test-7")

# tableau de test-7.md
ESQUIVABLES = {
    "coup-de-poing", "bousculade", "poing-de-granit", "charge-d-epaule", "plaquage",
    "poing-de-glace", "rastelha", "martelim", "lame", "coup-et-repli", "surcharge", "baionnette",
    "frappe", "elan", "fire-kick", "coup-d-arc", "harpon", "coup-de-lance", "tir-de-fusil",
    "tir-tendu", "tir-de-couverture", "rafale-droite", "charge-de-pierre", "tir-en-cloche",
    "fleche-de-ronces", "cercle-de-couteaux", "fil-eclair"}
INESQUIVABLES = {
    "blizzard", "ouragan", "fil-de-retour", "decharge", "charge-du-griffon", "fournaise", "seisme",
    "eventail", "fauchage", "rafale-laterale", "ecrasement", "toupie", "volteira", "meia-lumba",
    "boule-de-feu", "fleche-empoisonnee"}


class Hasard:
    """Remplace le générateur du combat : 0 esquive toujours, 1 jamais."""
    def __init__(self, *valeurs):
        self.valeurs = list(valeurs)

    def random(self):
        return self.valeurs.pop(0) if len(self.valeurs) > 1 else self.valeurs[0]


class Esquive(unittest.TestCase):
    def duel(self, a, b, pa, pb, tirage=0, donnees=D7):
        c = Combat(donnees, "4-contre-4", ([a], [b]), graine=1)
        p, q = c.terrain[0][0], c.terrain[1][0]
        c.poser(p, pa)
        c.poser(q, pb)
        if tirage is not None:
            c.alea = tirage if isinstance(tirage, Hasard) else Hasard(tirage)
        return c, p, q

    def attaque(self, c, p, id_, visee):
        c.debuter(p)
        c.agir(p, (), ("attaque", c.d.variantes[id_], visee))

    def test_classement(self):
        degats = {i for i, v in D7.variantes.items() if "degats" in v}
        self.assertEqual({i for i in degats if D7.variantes[i]["esquivable"]}, ESQUIVABLES)
        self.assertEqual({i for i in degats if not D7.variantes[i]["esquivable"]}, INESQUIVABLES)
        self.assertFalse(D7.variantes["mur-de-glace"]["esquivable"])

    def test_classement_force(self):
        v = {k: x for k, x in D7.variantes["lame"].items() if k != "esquivable"}
        self.assertTrue(esquivable(v))
        self.assertFalse(esquivable({**v, "esquivable": False}))

    def test_fiches(self):
        self.assertTrue(all(sum(f["stats"].values()) == 30 for f in D7.personnages.values()))
        c = Combat(D7, "4-contre-4", (["jordan", "ezra"], ["kaio", "maewa"]))
        self.assertEqual([(p.pvmax, p.nrjmax) for p in c.terrain[0]], [(72, 20), (79, 10)])
        self.assertAlmostEqual(c.terrain[1][0].esquive_base, 0.16)
        self.assertAlmostEqual(c.terrain[1][1].esquive_base, 0.12)

    def test_taux_sur_kaio(self):
        c, p, q = self.duel("lily", "kaio", (1, 3), (1, 4), tirage=None)
        rates, n = 0, 20000
        for _ in range(n):
            q.pv = q.pvmax
            rates += c.toucher(p, q, D7.variantes["lame"]) is None
        self.assertAlmostEqual(rates / n, 0.16, delta=0.012)

    def test_fournaise_jamais_esquivee(self):
        c, p, q = self.duel("sixtine", "kaio", (1, 3), (1, 4))
        self.attaque(c, p, "fournaise", 1)
        self.assertLess(q.pv, q.pvmax)
        self.assertEqual(p.nrj, p.nrjmax - 8)

    def test_fleche_de_ronces_esquivee(self):
        c, p, q = self.duel("tess", "kaio", (1, 1), (1, 4))
        self.attaque(c, p, "fleche-de-ronces", (1, 4))
        self.assertEqual((q.pv, p.nrj, c.effets), (q.pvmax, p.nrjmax, {}))

    def test_fleche_de_ronces_touche(self):
        c, p, q = self.duel("tess", "kaio", (1, 1), (1, 4), tirage=1)
        self.attaque(c, p, "fleche-de-ronces", (1, 4))
        self.assertLess(q.pv, q.pvmax)
        self.assertEqual(p.nrj, p.nrjmax - 1)
        self.assertIn((1, 4), c.effets)

    def test_aucun_effet(self):
        c, p, q = self.duel("jordan", "kaio", (1, 3), (1, 4))
        self.attaque(c, p, "poing-de-glace", (0, 1))
        self.assertEqual((q.fige, c.effets, p.nrj), (0, {}, p.nrjmax))
        self.attaque(c, p, "charge-d-epaule", (0, 1))
        self.assertEqual(q.pos, (1, 4))
        self.assertEqual(c.stats[0]["poing-de-glace", "energie_remboursee"], 5)
        self.assertEqual(c.stats[0]["poing-de-glace", "energie"], 0)

    def test_pas_de_fil(self):
        c, p, q = self.duel("lily", "kaio", (1, 3), (1, 4))
        self.attaque(c, p, "lame", (0, 1))
        self.assertEqual(p.fils, set())

    def test_cercle_de_couteaux(self):
        c, p, q = self.duel("lily", "kaio", (1, 2), (1, 4))
        self.attaque(c, p, "cercle-de-couteaux", q)
        self.assertEqual(p.nrj, p.nrjmax - 3)       # l'esquive se tire quand ils tombent
        c.debuter(p)
        self.assertEqual((q.pv, p.nrj), (q.pvmax, p.nrjmax))

    def test_fil_eclair(self):
        c, p, q = self.duel("lily", "kaio", (1, 1), (1, 4))
        p.fils.add(q)
        self.attaque(c, p, "fil-eclair", q)
        self.assertEqual((q.pv, p.nrj, p.pos), (q.pvmax, p.nrjmax, (1, 1)))

    def test_fige_et_pierre(self):
        c, p, q = self.duel("lily", "kaio", (1, 3), (1, 4))
        q.fige = 1
        self.attaque(c, p, "lame", (0, 1))
        self.assertLess(q.pv, q.pvmax)
        c, p, q = self.duel("lily", "ezra", (1, 3), (1, 4))
        q.forme = D7.variantes["forme-de-pierre"]["posture"]
        self.attaque(c, p, "lame", (0, 1))
        self.assertLess(q.pv, q.pvmax)

    def test_retenu_par_des_ronces_peut_esquiver(self):
        c, p, q = self.duel("lily", "kaio", (1, 3), (1, 4))
        c.poser_effet(q.pos, {"type": "ronces", "duree": 2}, 0, "test")
        self.assertTrue(c.retenu(q))
        self.attaque(c, p, "lame", (0, 1))
        self.assertEqual(q.pv, q.pvmax)

    def test_voile_de_vent(self):
        """Esquive sûre : pas de tirage ni de remboursement en plus."""
        c, p, q = self.duel("jordan", "kaio", (1, 3), (1, 4), tirage=1)
        v = D7.variantes["voile-de-vent"]
        q.posture, q.posture_v = v["posture"], v
        self.attaque(c, p, "poing-de-glace", (0, 1))
        self.assertEqual((q.pv, q.posture, p.nrj), (q.pvmax, None, p.nrjmax - 5))

    def test_plusieurs_coups(self):
        v = {**D7.variantes["fil-de-retour"], "esquivable": True}
        for tirages, energie in (((0, 0), 0), ((0, 1), 3)):
            c, p, q = self.duel("lily", "kaio", (1, 2), (1, 4), tirage=Hasard(*tirages, 1))
            c.agir(p, (), ("attaque", v, 1))
            self.assertEqual(p.nrj, p.nrjmax - energie)
            self.assertEqual(q.pv < q.pvmax, bool(energie))

    def test_sans_les_cles(self):
        c, p, q = self.duel("lily", "kaio", (1, 3), (1, 4), donnees=D6)
        self.attaque(c, p, "lame", (0, 1))
        self.assertLess(q.pv, q.pvmax)
        self.assertFalse(any("esquiv" in k or "_esquive" in i for s in c.stats for i, k in s))

    def test_ia_valeur_et_cout(self):
        with open(ICI / "reglages.json", encoding="utf8") as f:
            poids = json.load(f)["poids"]
        ia, notes = IA("glouton", poids), []
        v = D7.variantes["surcharge"]
        for base in (0, 0.5):
            c, p, q = self.duel("maewa", "ezra", (1, 3), (1, 4))
            q.esquive_base = base
            notes.append(ia.noter_frappe(c, p, p.pos, v, (0, 1)))
            self.assertEqual(ia._rate, base)
        self.assertAlmostEqual(notes[1], notes[0] / 2)

    def test_ia_menaces(self):
        """Surcharge (esquivable) pèse moins sur Kaïo ; une menace inesquivable ne baisse pas."""
        c, p, q = self.duel("maewa", "kaio", (1, 3), (1, 4))
        ia = IA("glouton", {})
        (pos, table, sure), = ia._menaces(c, 1)
        self.assertAlmostEqual(ia._force((pos, table, sure), q, 1), table[1] * 0.84)
        self.assertEqual(ia._force((pos, table, table), q, 1), table[1])
        carte = ia._carte_menace(c, q)[0][q.pos]
        self.assertAlmostEqual(carte, 50 * p.puissance * 0.84)

    def test_rapport(self):
        stats = [{("lame", "usages"): 4, ("lame", "coups_esquivables"): 4,
                  ("lame", "esquives_naturelles"): 1},
                 {("_esquive-kaio", "esquivables"): 4, ("_esquive-kaio", "esquives"): 1}]
        kaio = next(x for x in analyse.tableau_esquive(D7, [{"stats": stats}])
                    if x["personnage"] == D7.personnages["kaio"]["nom"])
        self.assertEqual((kaio["taux"], kaio["esquives"]), (0.25, 1))
        lignes = analyse.tableau_esquive_attaques(D7, [{"stats": stats}])
        self.assertEqual(len(lignes), len(ESQUIVABLES | INESQUIVABLES))
        self.assertEqual((lignes[0]["attaque"], lignes[0]["taux"]), ("Lame", 0.25))

    def test_reproductible(self):
        with open(ICI / "reglages.json", encoding="utf8") as f:
            reglages = {**json.load(f), "ia_reference": ["prudent", "abri"]}
        campagne._initialiser(ICI / "donnees-test-7", False, reglages)
        t = next(x for x in campagne.taches(D7, reglages, 7, 0.02) if x["serie"] == "equipes")
        self.assertEqual(campagne.jouer_un(t), campagne.jouer_un(t))
