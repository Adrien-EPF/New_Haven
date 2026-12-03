"""Défenses, remboursement, Couverture, Cercle de couteaux, Tir de couverture, fils."""
from .base import Base


class Defenses(Base):
    def test_remboursee_si_non_visee(self):
        for qui, quoi in (("maewa", "parade-chargee"), ("kaio", "voile-de-vent"),
                          ("sixtine", "bouclier-de-flammes")):
            c = self.combat({qui: (1, 1)}, {"mark": (1, 2)})
            p, m = c.terrain[0][0], c.terrain[1][0]
            self.attaque(c, p, quoi)
            self.assertEqual(p.nrj, p.nrjmax - self.v(quoi)["cout"])
            c.debuter(p)
            self.assertEqual(p.nrj, p.nrjmax, quoi)
            c.agir(p, (), ("attaque", self.v(quoi), None))
            self.attaque(c, m, "baionnette", (0, -1))
            c.debuter(p)
            self.assertEqual(p.nrj, p.nrjmax - self.v(quoi)["cout"], quoi)

    def test_brulure_n_est_pas_une_visee(self):
        c = self.combat({"maewa": (1, 1)}, {"mark": (1, 7)})
        p = c.terrain[0][0]
        self.effet(c, (1, 1), "brulure")
        self.attaque(c, p, "parade-chargee")
        c.debuter(p)
        self.assertEqual(p.nrj, 10)

    def test_non_remboursables(self):
        for qui, quoi, visee in (("jordan", "mur-de-glace", (1, 3)),
                                 ("ezra", "forme-de-pierre", None),
                                 ("mark", "ailes-protectrices", (1, 3))):
            c = self.combat({qui: (1, 1)}, {"mark": (1, 7)})
            p = c.terrain[0][0]
            self.attaque(c, p, quoi, visee)
            c.debuter(p)
            self.assertEqual(p.nrj, p.nrjmax - self.v(quoi)["cout"], quoi)

    def test_voile_esquive_la_premiere_seulement(self):
        c = self.combat({"kaio": (1, 1)}, {"mark": (1, 2)})
        k, m = c.terrain[0][0], c.terrain[1][0]
        self.attaque(c, k, "voile-de-vent")
        self.attaque(c, m, "baionnette", (0, -1))
        self.assertEqual(k.pv, 65)
        self.attaque(c, m, "baionnette", (0, -1))
        self.assertEqual(k.pv, 65 - self.degats(m, k, 14))

    def test_voile_evite_aussi_la_poussee_et_les_deux_coups(self):
        c = self.combat({"kaio": (1, 1)}, {"lily": (1, 3)})
        k = c.terrain[0][0]
        self.attaque(c, k, "voile-de-vent")
        self.attaque(c, c.terrain[1][0], "fil-de-retour", -1)
        self.assertEqual(k.pv, 65)

    def test_parade_chargee_renvoie_au_contact_seulement(self):
        c = self.combat({"maewa": (1, 1)}, {"mark": (1, 2)})
        p, m = c.terrain[0][0], c.terrain[1][0]
        self.attaque(c, p, "parade-chargee")
        self.attaque(c, m, "baionnette", (0, -1))
        self.assertEqual((p.pv, m.pv), (72 - 6, 72 - 6))      # 14 × 0,8 × 0,5
        self.attaque(c, m, "tir-de-fusil", -1)
        self.assertEqual(m.pv, 66)

    def test_preparer(self):
        c = self.combat({"maewa": (1, 1)}, {"sixtine": (1, 2)})
        p = c.terrain[0][0]
        c.debuter(p)
        c.agir(p, (), ("preparer",))
        self.attaque(c, c.terrain[1][0], "poings-ardents", (0, -1))
        self.assertEqual(p.pv, 72 - 37)                       # 25 × 1,62 × 0,925
        c.debuter(p)
        self.assertFalse(p.prepare)

    def test_couverture(self):
        c = self.combat({"jordan": (1, 1), "lily": (0, 1)}, {"tess": (0, 4), "mark": (0, 7)})
        j, l = c.terrain[0]
        self.attaque(c, j, "couverture")
        self.attaque(c, c.terrain[1][0], "tir-tendu", -1)
        self.assertEqual((l.pv, j.pv), (58, 79 - 10))
        c.debuter(j)
        self.attaque(c, c.terrain[1][0], "tir-tendu", -1)
        self.assertEqual(l.pv, 58 - 29)

    def test_forme_de_pierre(self):
        c = self.combat({"ezra": (1, 1)}, {"mark": (1, 7)})
        e = c.terrain[0][0]
        self.attaque(c, e, "forme-de-pierre")
        c.debuter(e)
        self.assertEqual(c.budget(e), 1)
        self.assertTrue(e.est_mur, "durable")
        c.agir(e, (), ("quitter-posture",))
        self.assertFalse(e.est_mur)

    def test_ailes_tombent_au_tour_de_mark(self):
        c = self.combat({"mark": (1, 1)}, {"ezra": (1, 7)})
        m = c.terrain[0][0]
        self.attaque(c, m, "ailes-protectrices", (1, 3))
        c.debut_camp(1)
        self.assertIn((1, 3), c.murs)
        c.debut_camp(0)
        self.assertIn((1, 3), c.murs)
        c.debuter(m)
        self.assertNotIn((1, 3), c.murs)


class CercleDeCouteaux(Base):
    def prepare(self):
        c = self.combat({"lily": (1, 1), "jordan": (0, 0)}, {"mark": (1, 4), "ezra": (2, 7)})
        l, m = c.terrain[0][0], c.terrain[1][0]
        self.attaque(c, l, "cercle-de-couteaux", m)
        return c, l, m

    def test_s_abat_au_tour_suivant(self):
        c, l, m = self.prepare()
        self.assertEqual(m.pv, 72)
        c.poser(m, (2, 6))                     # la cible est suivie
        c.debuter(l)
        self.assertEqual(m.pv, 72 - self.degats(l, m, 40))

    def test_tombe_si_un_ennemi_touche_lily(self):
        c, l, m = self.prepare()
        self.attaque(c, m, "tir-de-fusil", -1)
        c.debuter(l)
        self.assertEqual(m.pv, 72)
        self.assertEqual(l.nrj, 12 - 5, "énergie perdue")

    def test_couverture_protege_le_cercle(self):
        c, l, m = self.prepare()
        j = c.terrain[0][1]
        c.poser(j, (0, 1))
        j.couvre = True
        self.attaque(c, m, "tir-de-fusil", -1)
        c.debuter(l)
        self.assertLess(m.pv, 72)

    def test_degats_de_case_ne_l_annulent_pas(self):
        c, l, m = self.prepare()
        self.effet(c, (1, 1), "poison", camp=1)
        c.finir(l)
        c.debuter(l)
        self.assertLess(m.pv, 72)

    def test_fige_n_empeche_pas_le_cercle(self):
        c, l, m = self.prepare()
        l.fige = True
        c.debuter(l)
        self.assertLess(m.pv, 72)


class TirDeCouverture(Base):
    def prepare(self, ligne=1):
        c = self.combat({"mark": (1, 0)}, {"maewa": (0, 5), "ezra": (2, 5)})
        self.attaque(c, c.terrain[0][0], "tir-de-couverture", ligne)
        return c, c.terrain[0][0], c.terrain[1][0], c.terrain[1][1]

    def test_premier_qui_entre_seulement(self):
        c, m, a, e = self.prepare()
        c.agir(a, ((1, 5),), None)
        self.assertEqual(a.pv, 72 - 8)
        c.agir(e, ((2, 4), (1, 4)), None)
        self.assertEqual(e.pv, 93)

    def test_se_deplacer_dans_la_ligne(self):
        c, m, a, e = self.prepare(0)
        c.agir(a, ((0, 4),), None)
        self.assertEqual(a.pv, 72 - 8)

    def test_immobile_ne_declenche_pas(self):
        c, m, a, e = self.prepare(0)
        c.agir(a, (), ("preparer",))
        self.assertEqual(a.pv, 72)

    def test_mur_arrete_le_tir(self):
        c, m, a, e = self.prepare()
        self.mur(c, (1, 3))
        c.agir(a, ((1, 5),), None)
        self.assertEqual(a.pv, 72)
        self.assertEqual(c.murs[1, 3].pv, 30 - 8)

    def test_expire_au_tour_de_mark(self):
        c, m, a, e = self.prepare()
        c.debuter(m)
        c.agir(a, ((1, 5),), None)
        self.assertEqual(a.pv, 72)

    def test_ko_en_chemin_arrete_le_deplacement(self):
        c, m, a, e = self.prepare()
        a.pv = 5
        c.agir(a, ((1, 5), (1, 4)), ("preparer",))
        self.assertFalse(a.vivant)
        self.assertFalse(a.prepare)
        self.assertNotIn((1, 5), c.occ)


class FilEclair(Base):
    def test_frappe_et_revient(self):
        c = self.combat({"lily": (1, 0)}, {"ezra": (1, 7)})
        l, e = c.terrain[0][0], c.terrain[1][0]
        with self.assertRaises(ValueError):
            c.executer(l, self.v("fil-eclair"), e)
        l.nrj = 12
        l.fils.add(e)
        self.attaque(c, l, "fil-eclair", e)
        self.assertEqual(l.pos, (1, 0))
        self.assertEqual(e.pv, 93 - 24)

    def test_toucher_attache_le_fil_sauf_esquive(self):
        c = self.combat({"lily": (1, 3)}, {"kaio": (1, 4)})
        l, k = c.terrain[0][0], c.terrain[1][0]
        self.attaque(c, k, "voile-de-vent")
        self.attaque(c, l, "lame", (0, 1))
        self.assertFalse(l.fils)
        self.attaque(c, l, "lame", (0, 1))
        self.assertIn(k, l.fils)
