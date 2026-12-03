import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from simulateur.donnees import Donnees          # noqa: E402
from simulateur.moteur import Combat, Effet, Mur  # noqa: E402

D = Donnees()


class Base(unittest.TestCase):
    def combat(self, gauche, droite, format_="4-contre-4", bancs=((), ())):
        """gauche/droite : {id: case}."""
        c = Combat(D, format_, (list(gauche), list(droite)), bancs)
        for camp, d in enumerate((gauche, droite)):
            for p, pos in zip(c.terrain[camp], d.values()):
                c.poser(p, pos)
        return c

    def v(self, id_):
        return D.variantes[id_]

    def attaque(self, c, p, id_, visee=None, chemin=()):
        c.debuter(p)
        c.agir(p, chemin, ("attaque", self.v(id_), visee))
        c.finir(p)

    def degats(self, p, q, base):
        return int(base * 0.8 * (p.attaque / 5) ** 1.5 / (q.defense / 5) + 0.5)

    def effet(self, c, case, type_, camp=0, duree=2):
        c.effets[case] = Effet(type_, camp, "test", duree)

    def mur(self, c, case, camp=1, pv=30):
        c.murs[case] = Mur(case, pv, camp, None, "test", 2)
