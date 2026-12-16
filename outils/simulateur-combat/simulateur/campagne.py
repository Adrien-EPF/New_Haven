"""Campagnes de combats, en parallèle et reproductibles (une graine par combat)."""
import os
import random
from itertools import combinations, combinations_with_replacement
from multiprocessing import Pool

from .donnees import Donnees
from .ia import IA, OFFENSIFS
from .moteur import Combat

_ctx = {}
# les autres séries ne gardent que le résultat de chaque combat (mémoire)
SERIES_DETAILLEES = ("equipes", "equipes-bis", "duels")


def _initialiser(dossier, debut, reglages):
    _ctx["d"] = Donnees(dossier, debut)
    _ctx["r"] = reglages


def jouer_un(tache, journal=False):
    d, r = _ctx["d"], _ctx["r"]
    g = tache["graine"]
    ias, formations = [], []
    for nom in tache.get("placements") or [r["placement_defaut"]] * 2:
        formations.append(r["placements"][nom].get("formation")
                          or d.formats[tache["format"]]["formation"])
    if not d.formats[tache["format"]]["banc"]:
        formations = None            # duel : départ fixe
    for camp in (0, 1):
        nom = tache["profils"][camp]
        alea = random.Random(f"{g}-{camp}-spam")
        spam = dict(tache.get("spam", ({}, {}))[camp])
        if nom == "spammeur" and not spam:
            for i in tache["equipes"][camp] + tache["bancs"][camp]:
                choix = [v["id"] for v in d.personnages[i]["variantes"] if v["genre"] in OFFENSIFS]
                spam[i] = alea.choice(choix)
        ias.append(IA(nom, {**r["poids"], **r["profils"][nom]}, f"{g}-{camp}", spam, r["roles"],
                      r["placements"][(tache.get("placements")
                                       or [r["placement_defaut"]] * 2)[camp]]))
    c = Combat(d, tache["format"], tache["equipes"], tache["bancs"], f"{g}-combat",
               r["max_tours"], journal, tache.get("premier"), formations)
    c.jouer(ias)
    res = {k: tache[k] for k in ("serie", "format", "profils", "equipes", "graine")}
    res["spam"] = tache.get("spam")
    res["teste"] = tache.get("teste")
    res["placements"] = tache.get("placements") or [r["placement_defaut"]] * 2
    res.update(premier=c.premier, gagnant=c.gagnant, bloque=c.bloque, tours=c.tour,
               stats=[dict(s) for s in c.stats] if tache["serie"] in SERIES_DETAILLEES
               else [{}, {}])
    if journal:
        res["journal"] = c.journal
    return res


def taches(d, reglages, graine, echelle=1.0):
    """Liste de tous les combats de la campagne."""
    k = {n: max(1, round(v * echelle)) for n, v in reglages["campagne"].items()}
    multiplicateur = reglages["miroirs_multiplicateur"]
    # IA de référence des séries de base ; une liste : chaque camp tire la sienne à chaque combat
    refs = reglages.get("ia_reference", "glouton")
    refs = [refs] if isinstance(refs, str) else list(refs)
    ref = None                  # remplacé dans ajouter()
    tous = list(d.personnages)
    alea = random.Random(graine)
    liste = []

    def ajouter(serie, format_, equipes, profils, spam=None, placements=None,
                premier=None, teste=None):
        """teste : camp du profil scripté, face à l'IA de référence."""
        g = f"{graine}-{len(liste)}"
        tirage = random.Random(f"{g}-ia")    # à part : les équipes ne dépendent pas de la liste
        profils = [tirage.choice(refs) if x is ref else x for x in profils]
        bancs = [[x for x in tous if x not in e] for e in equipes] \
            if d.formats[format_]["banc"] else [[], []]
        t = dict(serie=serie, format=format_, equipes=[list(e) for e in equipes], bancs=bancs,
                 profils=profils, graine=g)
        if teste is not None:
            t["teste"] = teste
        if spam:
            t["spam"] = spam
        if placements:
            t["placements"] = list(placements)
        if premier is not None:
            t["premier"] = premier
        liste.append(t)

    # 4 contre 4 : toutes les compositions les unes contre les autres
    n = d.formats["4-contre-4"]["combattants"]
    for a, b in combinations_with_replacement(list(combinations(tous, n)), 2):
        for i in range(k["equipes_repetitions"] * (multiplicateur if a == b else 1)):
            ajouter("equipes", "4-contre-4", (a, b) if i % 2 else (b, a), (ref, ref))
    autres = reglages["profils_scriptes"]
    for p in autres:
        for i in range(k["profils_combats"]):
            e = [alea.sample(tous, n) for _ in (0, 1)]
            ajouter("profils", "4-contre-4", e, (p, ref) if i % 2 else (ref, p),
                    teste=0 if i % 2 else 1)
    # duels
    for a, b in combinations_with_replacement(tous, 2):
        for i in range(k["duels_repetitions"]):
            ajouter("duels", "duel", ([a], [b]) if i % 2 else ([b], [a]), (ref, ref))
    for p in autres:
        for a in tous:
            for b in tous:
                for _ in range(k["duels_profils_repetitions"]):
                    ajouter("duels-profils", "duel", ([a], [b]), (p, ref), teste=0)
    for v in d.variantes.values():
        if v["genre"] in OFFENSIFS:
            a = v["personnage"]
            for b in tous:
                for _ in range(k["duels_spam_repetitions"]):
                    ajouter("duels-spam", "duel", ([a], [b]), ("spammeur", ref),
                            ({a: v["id"]}, {}), teste=0)

    # 4 contre 4 : mêmes équipes qu'en série « equipes », avec une autre IA des deux côtés
    ia = reglages["ia_equipes_bis"]
    for a, b in combinations_with_replacement(list(combinations(tous, n)), 2):
        for i in range(k["equipes_bis_repetitions"]):
            ajouter("equipes-bis", "4-contre-4", (a, b) if i % 2 else (b, a), (ia, ia))
    # tournois : équipes au hasard, rejouées en échangeant les IA (ou les placements)
    for x, y in combinations(reglages["ia_tournoi"], 2):
        for _ in range(max(1, k["tournoi_ia_combats"] // 2)):
            e = [alea.sample(tous, n) for _ in (0, 1)]
            ajouter("tournoi-ia", "4-contre-4", e, (x, y))
            ajouter("tournoi-ia", "4-contre-4", e, (y, x))
    for ia in reglages["ia_placements"]:
        for x, y in combinations(reglages["placements"], 2):
            for _ in range(max(1, k["tournoi_placements_combats"] // 2)):
                e = [alea.sample(tous, n) for _ in (0, 1)]
                ajouter("tournoi-placements", "4-contre-4", e, (ia, ia), placements=(x, y))
                ajouter("tournoi-placements", "4-contre-4", e, (ia, ia), placements=(y, x))
    # initiative : premier imposé (chaque camp à tour de rôle), même IA et même placement
    defaut = reglages["placement_defaut"]
    cellules = [(ia, defaut) for ia in reglages["ia_tournoi"]]
    cellules += [(ia, pl) for ia in reglages["ia_placements"] for pl in reglages["placements"]
                 if (ia, pl) not in cellules]
    for ia, pl in cellules:
        for genre in ("miroir", "divers"):
            for _ in range(max(1, k["initiative_" + genre] // 2)):
                a = alea.sample(tous, n)
                b = a if genre == "miroir" else alea.sample(tous, n)
                while genre == "divers" and set(a) == set(b):
                    b = alea.sample(tous, n)
                for premier in (0, 1):
                    ajouter("initiative-" + genre, "4-contre-4", (a, b), (ia, ia),
                            placements=(pl, pl), premier=premier)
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
