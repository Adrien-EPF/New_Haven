from .base import Base, D


class Trajectoires(Base):
    def test_direct_premier_ennemi_protege(self):
        c = self.combat({"tess": (1, 1)}, {"ezra": (1, 3), "lily": (1, 4)})
        self.attaque(c, c.terrain[0][0], "tir-tendu", 1)
        e, l = c.terrain[1]
        self.assertEqual(e.pvmax - e.pv, 9)
        self.assertEqual(l.pv, l.pvmax)

    def test_direct_ignore_les_allies(self):
        c = self.combat({"tess": (1, 1), "ezra": (1, 2)}, {"lily": (1, 4)})
        self.attaque(c, c.terrain[0][0], "tir-tendu", 1)
        self.assertEqual(c.terrain[1][0].pv, 40 - 27)
        self.assertEqual(c.terrain[0][1].pv, 90)

    def test_percant_touche_toute_la_ligne(self):
        c = self.combat({"maewa": (1, 1)}, {"jordan": (1, 2), "lily": (1, 4), "tess": (1, 5)})
        self.attaque(c, c.terrain[0][0], "decharge", 1)
        j, l, t = c.terrain[1]
        self.assertLess(j.pv, j.pvmax)
        self.assertLess(l.pv, l.pvmax)
        self.assertEqual(t.pv, t.pvmax, "hors de portée (4 cases)")

    def test_mur_arrete_percant_et_encaisse_meme_brise(self):
        c = self.combat({"maewa": (1, 1)}, {"lily": (1, 3)})
        self.mur(c, (1, 2), pv=5)
        self.attaque(c, c.terrain[0][0], "decharge", 1)
        self.assertNotIn((1, 2), c.murs, "15 × 7 / 5 = 21 : brisé")
        self.assertEqual(c.terrain[1][0].pv, 40, "un mur brisé arrête quand même")

    def test_mur_allie_arrete_aussi(self):
        c = self.combat({"maewa": (1, 1)}, {"lily": (1, 3)})
        self.mur(c, (1, 2), camp=0)
        self.attaque(c, c.terrain[0][0], "decharge", 1)
        self.assertEqual(c.murs[1, 2].pv, 30 - 21)
        self.assertEqual(c.terrain[1][0].pv, 40)

    def test_brise_mur_double(self):
        c = self.combat({"mark": (1, 1)}, {"lily": (1, 3)})
        self.mur(c, (1, 2), pv=100)
        self.attaque(c, c.terrain[0][0], "charge-du-griffon", 1)
        self.assertEqual(c.murs[1, 2].pv, 100 - 20 * 5 // 5 * 2)

    def test_ezra_en_pierre_arrete_le_percant(self):
        c = self.combat({"maewa": (1, 1)}, {"ezra": (1, 2), "lily": (1, 3)})
        e, l = c.terrain[1]
        self.attaque(c, c.terrain[0][0], "decharge", 1)
        self.assertLess(l.pv, 40)
        l.pv, e.pv, c.terrain[0][0].nrj = 40, 90, 10
        e.forme = self.v("forme-de-pierre")["posture"]
        self.attaque(c, c.terrain[0][0], "decharge", 1)
        self.assertEqual(l.pv, 40)
        self.assertEqual(e.pv, 90 - 6)          # 15 × 7/9 × 0,5 = 5,83

    def test_cloche_passe_au_dessus_et_pas_a_bout_portant(self):
        c = self.combat({"tess": (1, 1)}, {"jordan": (1, 2), "lily": (1, 4)})
        self.mur(c, (1, 3))
        t = c.terrain[0][0]
        self.assertEqual(set(c.visees(t, t.pos, self.v("tir-en-cloche"))), {(1, 4)})
        self.attaque(c, t, "tir-en-cloche", (1, 4))
        self.assertEqual(c.terrain[1][1].pv, 40 - 24)

    def test_boule_de_feu_explose_allies_compris(self):
        c = self.combat({"sixtine": (1, 1), "kaio": (0, 3)}, {"jordan": (1, 3), "lily": (1, 4)})
        self.attaque(c, c.terrain[0][0], "boule-de-feu", 1)
        self.assertEqual(c.terrain[0][1].pv, 50 - 10)
        self.assertEqual(c.terrain[1][1].pv, 40 - 27)
        self.assertEqual(list(c.effets), [(1, 3)])

    def test_fil_de_retour_touche_deux_fois(self):
        c = self.combat({"lily": (1, 1)}, {"ezra": (1, 2), "mark": (1, 4)})
        self.attaque(c, c.terrain[0][0], "fil-de-retour", 1)
        self.assertEqual([q.pv for q in c.terrain[1]], [90 - 14, 60 - 18])

    def test_rafale_laterale_realigne(self):
        c = self.combat({"kaio": (1, 1)}, {"maewa": (0, 2), "lily": (0, 4)})
        self.attaque(c, c.terrain[0][0], "rafale-laterale", (1, -1, 1))
        self.assertEqual([q.pos for q in c.terrain[1]], [(1, 2), (1, 4)])

    def test_poison_degats_sur_la_cible_seule(self):
        c = self.combat({"tess": (1, 1)}, {"ezra": (1, 4), "lily": (0, 4)})
        self.attaque(c, c.terrain[0][0], "fleche-empoisonnee", (1, 4))
        self.assertEqual(c.terrain[1][1].pv, 40)
        self.assertEqual(len(c.effets), 5)
        c.finir(c.terrain[1][1])
        self.assertEqual(c.terrain[1][1].pv, 37)

    def test_charge_de_pierre_avance_et_pousse(self):
        c = self.combat({"ezra": (1, 1)}, {"mark": (1, 4)})
        self.attaque(c, c.terrain[0][0], "charge-de-pierre", 1)
        self.assertEqual(c.terrain[0][0].pos, (1, 3))
        self.assertEqual(c.terrain[1][0].pos, (1, 6))

    def test_toutes_les_fiches_chargent(self):
        self.assertEqual(len(D.personnages), 8)
        for p in D.personnages.values():
            self.assertEqual(sum(p["stats"].values()), 30, p["id"])
