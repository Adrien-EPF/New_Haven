"""Campagnes de combats, en parallèle et reproductibles (une graine par combat)."""
import os
import random
from itertools import combinations, combinations_with_replacement
from multiprocessing import Pool

from .donnees import Donnees
from .ia import IA, OFFENSIFS
from .moteur import Combat

_ctx = {}


def _initialiser(dossier, debut, reglages):
    _ctx["d"] = Donnees(dossier, debut)
    _ctx["r"] = reglages


def jouer_un(tache, journal=False):
    d, r = _ctx["d"], _ctx["r"]
    g = tache["graine"]
    ias = []
    for camp in (0, 1):
        nom = tache["profils"][camp]
        alea = random.Random(f"{g}-{camp}-spam")
        spam = dict(tache.get("spam", ({}, {}))[camp])
        if nom == "spammeur" and not spam:
            for i in tache["equipes"][camp] + tache["bancs"][camp]:
                choix = [v["id"] for v in d.personnages[i]["variantes"] if v["genre"] in OFFENSIFS]
                spam[i] = alea.choice(choix)
        ias.append(IA(nom, {**r["poids"], **r["profils"][nom]}, f"{g}-{camp}", spam))
    c = Combat(d, tache["format"], tache["equipes"], tache["bancs"], f"{g}-combat",
               r["max_tours"], journal)
    c.jouer(ias)
    res = {k: tache[k] for k in ("serie", "format", "profils", "equipes", "graine")}
    res["spam"] = tache.get("spam")
    res.update(premier=c.premier, gagnant=c.gagnant, bloque=c.bloque, tours=c.tour,
               stats=[dict(s) for s in c.stats])
    if journal:
        res["journal"] = c.journal
    return res


def taches(d, reglages, graine, echelle=1.0):
    """Liste de tous les combats de la campagne."""
    k = {n: max(1, round(v * echelle)) for n, v in reglages["campagne"].items()}
    multiplicateur = reglages["miroirs_multiplicateur"]
    tous = list(d.personnages)
    alea = random.Random(graine)
    liste = []

    def ajouter(serie, format_, equipes, profils, spam=None):
        bancs = [[x for x in tous if x not in e] for e in equipes] \
            if d.formats[format_]["banc"] else [[], []]
        t = dict(serie=serie, format=format_, equipes=[list(e) for e in equipes], bancs=bancs,
                 profils=list(profils), graine=f"{graine}-{len(liste)}")
        if spam:
            t["spam"] = spam
        liste.append(t)

    # 4 contre 4 : toutes les compositions les unes contre les autres
    n = d.formats["4-contre-4"]["combattants"]
    for a, b in combinations_with_replacement(list(combinations(tous, n)), 2):
        for i in range(k["equipes_repetitions"] * (multiplicateur if a == b else 1)):
            ajouter("equipes", "4-contre-4", (a, b) if i % 2 else (b, a), ("glouton", "glouton"))
    autres = [p for p in reglages["profils"] if p != "glouton"]
    for p in autres:
        for i in range(k["profils_combats"]):
            e = [alea.sample(tous, n) for _ in (0, 1)]
            ajouter("profils", "4-contre-4", e, (p, "glouton") if i % 2 else ("glouton", p))
    # duels
    for a, b in combinations_with_replacement(tous, 2):
        for i in range(k["duels_repetitions"]):
            ajouter("duels", "duel", ([a], [b]) if i % 2 else ([b], [a]), ("glouton", "glouton"))
    for p in autres:
        for a in tous:
            for b in tous:
                for _ in range(k["duels_profils_repetitions"]):
                    ajouter("duels-profils", "duel", ([a], [b]), (p, "glouton"))
    for v in d.variantes.values():
        if v["genre"] in OFFENSIFS:
            a = v["personnage"]
            for b in tous:
                for _ in range(k["duels_spam_repetitions"]):
                    ajouter("duels-spam", "duel", ([a], [b]), ("spammeur", "glouton"),
                            ({a: v["id"]}, {}))
    return liste


def lancer(liste, dossier, debut, reglages, processus=None, suivi=print):
    resultats = []
    with Pool(processus or os.cpu_count() or 1, _initialiser, (dossier, debut, reglages)) as pool:
        for r in pool.imap(jouer_un, liste, chunksize=50):
            resultats.append(r)
            if len(resultats) % 5000 == 0:
                suivi(f"  {len(resultats)} / {len(liste)} combats")
    return resultats


def journaux(liste, dossier, debut, reglages):
    _initialiser(dossier, debut, reglages)
    return [jouer_un(t, journal=True) for t in liste]
