"""Lecture des données de combat (jeu/donnees/combat)."""
import json
from pathlib import Path

RACINE = Path(__file__).resolve().parents[3]
DOSSIER = RACINE / "jeu" / "donnees" / "combat"


def _lire(chemin):
    with open(chemin, encoding="utf8") as f:
        return json.load(f)


def esquivable(v):
    """Une attaque qui vise une seule cible peut être esquivée, pas une ligne ni une zone.

    Un champ "esquivable" dans les données l'emporte sur ce classement.
    """
    if "esquivable" in v:
        return v["esquivable"]
    if "degats" not in v:
        return False
    if v["genre"] in ("differee", "fil", "attente"):
        return True
    forme = v["zone"]["forme"]
    if forme == "ligne":
        return v.get("trajectoire") == "direct" and not v.get("explosion")
    if forme == "cloche":
        return not any(e["ou"] == "croix" for e in v.get("effets", []))
    return forme in ("voisine", "charge")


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
                v["esquivable"] = esquivable(v)
                resultat.append(v)
        return resultat
