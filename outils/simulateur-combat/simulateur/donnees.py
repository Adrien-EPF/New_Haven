"""Lecture des données de combat (jeu/donnees/combat)."""
import json
from pathlib import Path

RACINE = Path(__file__).resolve().parents[3]
DOSSIER = RACINE / "jeu" / "donnees" / "combat"


def _lire(chemin):
    with open(chemin, encoding="utf8") as f:
        return json.load(f)


class Donnees:
    def __init__(self, dossier=DOSSIER, debut_de_jeu=False):
        dossier = Path(dossier)
        self.regles = _lire(dossier / "regles.json")
        self.effets = {k: v for k, v in _lire(dossier / "effets.json").items()
                       if isinstance(v, dict)}
        self.formats = _lire(dossier / "formats.json")
        self.objets = {k: v for k, v in _lire(dossier / "objets.json").items()
                       if isinstance(v, dict)}
        self.personnages = {}
        for chemin in sorted((dossier / "personnages").glob("*.json")):
            fiche = _lire(chemin)
            fiche["variantes"] = self._variantes(fiche, debut_de_jeu)
            self.personnages[fiche["id"]] = fiche
        self.variantes = {v["id"]: v for p in self.personnages.values()
                          for v in p["variantes"]}

    @staticmethod
    def _variantes(fiche, debut_de_jeu):
        """Une attaque à plusieurs visées donne une variante par visée."""
        resultat = []
        for attaque in fiche["attaques"]:
            if debut_de_jeu and not attaque["depart"]:
                continue
            commun = {k: v for k, v in attaque.items() if k != "visees"}
            for visee in attaque.get("visees", [{}]):
                v = {**commun, **visee, "attaque": attaque["id"],
                     "personnage": fiche["id"]}
                for e in v.get("effets", []):
                    if e["ou"] not in ("cible", "centre", "croix"):
                        raise ValueError(f"{v['id']} : effet mal placé {e}")
                resultat.append(v)
        return resultat
