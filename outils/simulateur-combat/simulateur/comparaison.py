"""Comparaison des campagnes rangées dans resultats/campagne-*."""
import csv
import re

from .rapport import ecrire_csv

# (fichier, colonne qui nomme le sujet, [(colonne, mesure)])
MESURES = (
    ("personnages", "personnage", (("victoires", "victoires 4c4"),
                                   ("part_degats", "part des dégâts 4c4"))),
    ("personnages-bis", "personnage", (("victoires", "victoires 4c4, IA bis"),
                                       ("part_degats", "part des dégâts 4c4, IA bis"))),
    ("duels", "personnage", (("victoires", "victoires en duel"),)),
    ("durees", "format", (("premier", "premier gagne (équipe la plus rapide)"),
                          ("premier_miroir", "premier gagne (miroir)"),
                          ("mediane", "durée médiane (tours)"),
                          ("bloques", "combats bloqués"))),
)


def _lire(chemin):
    if not chemin.exists():
        return []
    with open(chemin, encoding="utf-8-sig", newline="") as f:
        return list(csv.DictReader(f, delimiter=";"))


def _numero(dossier):
    m = re.search(r"(\d+)$", dossier.name)
    return int(m[1]) if m else 0


def ecrire(resultats):
    """Une ligne par mesure et par sujet, une colonne par campagne, l'écart des deux dernières."""
    noms, valeurs = [], {}
    for dossier in sorted(resultats.glob("campagne-*"), key=_numero):
        noms.append(dossier.name)
        for fichier, sujet, mesures in MESURES:
            for l in _lire(dossier / f"{fichier}.csv"):
                for colonne, mesure in mesures:
                    if l.get(colonne):
                        valeurs.setdefault((mesure, l[sujet]), {})[dossier.name] = float(l[colonne])
    ordre = [m for _, _, ms in MESURES for _, m in ms]
    lignes = []
    for (mesure, sujet), v in sorted(valeurs.items(), key=lambda x: ordre.index(x[0][0])):
        ligne = {"mesure": mesure, "sujet": sujet}
        ligne.update((n, round(v[n], 4) if n in v else "") for n in noms)
        deux = [v.get(n) for n in noms[-2:]]
        ligne["ecart"] = round(deux[1] - deux[0], 4) if len(deux) == 2 and None not in deux else ""
        lignes.append(ligne)
    chemin = resultats / "comparaison.csv"
    ecrire_csv(chemin, lignes)
    return chemin
