"""Déplacements, poussées, glissades, effets de case, remplacement."""
from simulateur.ia import IA

from .base import Base


class Deplacement(Base):
    def test_diagonale_coute_deux(self):
        c = self.combat({"jordan": (1, 1)}, {"lily": (0, 7)})
        att = c.atteignables(c.terrain[0][0])
        self.assertIn((2, 2), att)
        self.assertNotIn((2, 3), att)
        self.assertTrue(c.chemin_valide(c.terrain[0][0], ((2, 2),)))
        self.assertFalse(c.chemin_valide(c.terrain[0][0], ((2, 2), (2, 3))))

    def test_case_gelee_coute_deux(self):
        c = self.combat({"jordan": (1, 1)}, {"lily": (0, 7)})
        self.effet(c, (1, 2), "gel")
        p = c.terrain[0][0]
        self.assertTrue(c.chemin_valide(p, ((1, 2),)))
        self.assertFalse(c.chemin_valide(p, ((1, 2), (1, 3))))

    def test_on_traverse_un_allie_pas_un_ennemi(self):
        c = self.combat({"lily": (0, 1), "ezra": (0, 2)}, {"mark": (1, 2)}, )
        p = c.terrain[0][0]
        self.assertTrue(c.chemin_valide(p, ((0, 2), (0, 3))))
        self.assertFalse(c.chemin_valide(p, ((0, 2),)))
        self.assertFalse(c.chemin_valide(p, ((1, 1), (1, 2), (1, 3))))
        c.agir(p, ((0, 2), (0, 3)), None)
        self.assertEqual(c.occ[0, 2].id, "ezra")
        self.assertEqual(c.occ[0, 3].id, "lily")

    def test_feu_a_l_entree_et_en_fin_de_tour(self):
        c = self.combat({"ezra": (1, 1)}, {"lily": (0, 7)})
        self.effet(c, (1, 2), "brulure", camp=0)
        p = c.terrain[0][0]
        c.agir(p, ((1, 2),), None)
        self.assertEqual(p.pv, 89)
        c.finir(p)
        self.assertEqual(p.pv, 85)

    def test_medicinale_soigne_les_allies_seulement(self):
        c = self.combat({"ezra": (1, 1)}, {"lily": (0, 7)})
        self.effet(c, (1, 1), "soin", camp=0)
        self.effet(c, (0, 7), "soin", camp=0)
        for p in (c.terrain[0][0], c.terrain[1][0]):
            p.pv = 20
            c.finir(p)
        self.assertEqual((c.terrain[0][0].pv, c.terrain[1][0].pv), (28, 20))


class Poussees(Base):
    def test_poussee_simple(self):
        c = self.combat({"kaio": (1, 1)}, {"lily": (1, 2)})
        self.attaque(c, c.terrain[0][0], "rastelha", (0, 1))
        self.assertEqual(c.terrain[1][0].pos, (1, 3))

    def test_bloquee_par_bord_perso_ou_ronces_sans_degats(self):
        for obstacle in ("bord", "perso", "ronces", "mur"):
            case = (1, 7) if obstacle == "bord" else (1, 2)
            c = self.combat({"kaio": (1, case[1] - 1)}, {"ezra": case, "mark": (1, 3)})
            if obstacle != "perso":
                c.poser(c.terrain[1][1], (0, 0))
            if obstacle == "ronces":
                self.effet(c, (1, 3), "ronces")
            if obstacle == "mur":
                self.mur(c, (1, 3))
            self.attaque(c, c.terrain[0][0], "rastelha", (0, 1))
            self.assertEqual(c.terrain[1][0].pos, case, obstacle)
            self.assertEqual(c.terrain[1][0].pv, 93 - 5, obstacle)

    def test_glissade_sur_la_glace(self):
        c = self.combat({"kaio": (1, 1)}, {"ezra": (1, 2)})
        self.effet(c, (1, 3), "gel")
        self.attaque(c, c.terrain[0][0], "rastelha", (0, 1))
        self.assertEqual(c.terrain[1][0].pos, (1, 4))

    def test_glissade_dans_le_feu(self):
        c = self.combat({"kaio": (1, 1)}, {"ezra": (1, 2)})
        self.effet(c, (1, 3), "gel")
        self.effet(c, (1, 4), "brulure")
        self.attaque(c, c.terrain[0][0], "rastelha", (0, 1))
        self.assertEqual(c.terrain[1][0].pv, 93 - 5 - 4)

    def test_glissade_enchainee(self):
        c = self.combat({"kaio": (1, 1)}, {"ezra": (1, 2)})
        self.effet(c, (1, 3), "gel")
        self.effet(c, (1, 4), "gel")
        self.attaque(c, c.terrain[0][0], "rastelha", (0, 1))
        self.assertEqual(c.terrain[1][0].pos, (1, 5))

    def test_glissade_arretee(self):
        c = self.combat({"kaio": (1, 1)}, {"ezra": (1, 2), "mark": (1, 4)})
        self.effet(c, (1, 3), "gel")
        self.attaque(c, c.terrain[0][0], "rastelha", (0, 1))
        self.assertEqual(c.terrain[1][0].pos, (1, 3))

    def test_ouragan_pousse_tout_le_monde(self):
        c = self.combat({"kaio": (1, 1), "jordan": (1, 2)}, {"ezra": (1, 3), "mark": (1, 5)})
        self.attaque(c, c.terrain[0][0], "ouragan", 1)
        self.assertEqual(c.terrain[0][1].pos, (1, 3))
        self.assertEqual([q.pos for q in c.terrain[1]], [(1, 4), (1, 6)])

    def test_harpon_tire_vers_lily(self):
        c = self.combat({"lily": (1, 1)}, {"ezra": (1, 5)})
        self.attaque(c, c.terrain[0][0], "harpon", 1)
        self.assertEqual(c.terrain[1][0].pos, (1, 3))

    def test_coup_et_repli(self):
        c = self.combat({"lily": (1, 3)}, {"ezra": (1, 4)})
        self.attaque(c, c.terrain[0][0], "coup-et-repli", (0, 1))
        self.assertEqual(c.terrain[0][0].pos, (1, 2))


class EffetsDeCase(Base):
    def test_le_dernier_remplace(self):
        c = self.combat({"tess": (1, 1)}, {"ezra": (1, 4)})
        self.effet(c, (1, 4), "brulure")
        self.attaque(c, c.terrain[0][0], "fleche-de-ronces", (1, 4))
        self.assertEqual(c.effets[1, 4].type, "ronces")
        self.assertTrue(c.retenu(c.terrain[1][0]))
        self.attaque(c, c.terrain[0][0], "fleche-empoisonnee", (1, 4))
        self.assertEqual(c.effets[1, 4].type, "poison")
        self.assertFalse(c.retenu(c.terrain[1][0]), "les ronces ont disparu")

    def test_duree_deux_tours(self):
        c = self.combat({"tess": (1, 1)}, {"ezra": (1, 4)})
        self.attaque(c, c.terrain[0][0], "fleche-de-ronces", (1, 4))
        c.debut_camp(1)
        self.assertEqual(c.effets[1, 4].restant, 2, "le tour adverse ne compte pas")
        c.debut_camp(0)
        self.assertIn((1, 4), c.effets)
        c.debut_camp(0)
        self.assertNotIn((1, 4), c.effets)

    def test_ronces_retiennent_un_tour_et_interdisent_l_entree(self):
        c = self.combat({"tess": (1, 1)}, {"lily": (1, 4), "mark": (1, 5)})
        self.attaque(c, c.terrain[0][0], "fleche-de-ronces", (1, 4))
        l, m = c.terrain[1]
        self.assertEqual(list(c.atteignables(l)), [(1, 4)])
        c.debuter(l)
        c.agir(l, (), ("preparer",))
        c.finir(l)
        self.assertGreater(len(c.atteignables(l)), 1)
        c.agir(l, ((0, 4),), None)
        self.assertNotIn((1, 4), c.atteignables(m))

    def test_une_poussee_sort_des_ronces(self):
        c = self.combat({"kaio": (1, 3)}, {"lily": (1, 4)})
        self.effet(c, (1, 4), "ronces")
        c.effets[1, 4].retenus.add(c.terrain[1][0])
        self.attaque(c, c.terrain[0][0], "rafale-droite", 1)
        self.assertEqual(c.terrain[1][0].pos, (1, 6))
        self.assertFalse(c.retenu(c.terrain[1][0]))

    def test_mur_et_effet_coexistent(self):
        c = self.combat({"jordan": (1, 1)}, {"lily": (1, 7)})
        self.effet(c, (1, 3), "brulure")
        self.attaque(c, c.terrain[0][0], "mur-de-glace", (1, 3))
        self.assertIn((1, 3), c.murs)
        self.assertIn((1, 3), c.effets)


class Fige(Base):
    class _Passe:
        def choisir(self, combat, attente):
            return attente[0], ((), ("preparer",))

    def test_passe_un_seul_tour(self):
        c = self.combat({"jordan": (1, 1)}, {"mark": (1, 2)})
        m = c.terrain[1][0]
        self.attaque(c, c.terrain[0][0], "poing-de-glace", (0, 1))
        self.assertTrue(m.fige)
        self.assertEqual(c.effets[1, 2].type, "gel")
        c.jouer_camp(1, self._Passe())
        self.assertFalse(m.fige)
        self.assertFalse(m.prepare, "tour perdu")
        c.jouer_camp(1, self._Passe())
        self.assertTrue(m.prepare)

    def test_fige_plusieurs_tours(self):
        """"fige": 2 (Blizzard du test 3) : deux tours perdus, puis l'ennemi rejoue."""
        c = self.combat({"jordan": (1, 1)}, {"mark": (1, 2)})
        m = c.terrain[1][0]
        v = dict(self.v("blizzard"), fige=2)
        c.debuter(c.terrain[0][0])
        c.agir(c.terrain[0][0], (), ("attaque", v, 1))
        c.finir(c.terrain[0][0])
        self.assertEqual(m.fige, 2)
        for reste in (1, 0):
            c.jouer_camp(1, self._Passe())
            self.assertEqual(m.fige, reste)
            self.assertFalse(m.prepare, "tour perdu")
        c.jouer_camp(1, self._Passe())
        self.assertTrue(m.prepare)

    def test_fige_ne_raccourcit_pas(self):
        c = self.combat({"jordan": (1, 1)}, {"mark": (1, 2)})
        m = c.terrain[1][0]
        m.fige = 2
        self.attaque(c, c.terrain[0][0], "poing-de-glace", (0, 1))
        self.assertEqual(m.fige, 2)

    def test_fige_subit_la_fin_de_tour(self):
        c = self.combat({"jordan": (1, 1)}, {"mark": (1, 2)})
        m = c.terrain[1][0]
        m.fige = True
        self.effet(c, (1, 2), "poison")
        c.jouer_camp(1, self._Passe())
        self.assertEqual(m.pv, 69)


class Remplacement(Base):
    def test_sortie_au_bord_et_entree_meme_case(self):
        c = self.combat({"lily": (1, 2)}, {"ezra": (1, 7)}, bancs=(["tess"], []))
        l = c.terrain[0][0]
        l.pv = 12
        c.debuter(l)
        c.agir(l, ((1, 1), (1, 0)), ("sortir", c.bancs[0][0]))
        c.finir(l)
        t = c.terrain[0][0]
        self.assertEqual((t.id, t.pos, t.a_joue), ("tess", (1, 0), True))
        self.assertEqual((c.bancs[0][0].id, c.bancs[0][0].pv), ("lily", 12))

    def test_pas_de_sortie_hors_du_bord(self):
        c = self.combat({"lily": (1, 2)}, {"ezra": (1, 7)}, bancs=(["tess"], []))
        with self.assertRaises(ValueError):
            c.agir(c.terrain[0][0], (), ("sortir", c.bancs[0][0]))

    def test_defaite_quand_le_banc_est_vide_aussi(self):
        c = self.combat({"lily": (1, 2)}, {"ezra": (1, 7)}, bancs=(["tess"], []))
        c.blesser(c.terrain[0][0], 99, 1, "test")
        c.verifier_fin()
        self.assertFalse(c.fini, "Tess peut encore entrer")
        c.debut_camp(0)
        c.renforcer(0, IA())
        t = c.persos(0)[0]
        self.assertEqual((t.id, t.pos[1], t.a_joue, c.banc(0)), ("tess", 0, False, []))
        c.blesser(t, 99, 1, "test")
        c.verifier_fin()
        self.assertEqual((c.fini, c.gagnant), (True, 1))

    def test_renfort_sous_3_combattants_seulement(self):
        depart = {"lily": (1, 2), "jordan": (0, 2), "kaio": (2, 2), "maewa": (1, 1)}
        c = self.combat(depart, {"ezra": (1, 7)}, bancs=(["tess", "sixtine"], []))
        for ko, debout, banc in ((1, 3, 2), (2, 3, 1)):
            c.blesser(c.terrain[0][ko - 1], 99, 1, "test")
            c.renforcer(0, IA())
            self.assertEqual((len(c.persos(0)), len(c.banc(0))), (debout, banc))

    def test_bord_occupe_personne_n_entre(self):
        c = self.combat({"lily": (1, 2)}, {"ezra": (0, 0), "jordan": (1, 0), "kaio": (2, 0)},
                        bancs=(["tess"], []))
        c.renforcer(0, IA())
        self.assertEqual((len(c.persos(0)), c.fini), (1, False))
        c.blesser(c.terrain[0][0], 99, 1, "test")
        c.renforcer(0, IA())
        self.assertEqual((c.fini, c.gagnant), (True, 1))
