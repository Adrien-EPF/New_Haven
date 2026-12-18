"""Lance une campagne de combats simulés. Voir README.md."""
import argparse
import json
import sys
import re
import shutil
import time
from pathlib import Path

from simulateur import analyse, campagne, comparaison, rapport
from simulateur.donnees import DOSSIER, Donnees

ICI = Path(__file__).resolve().parent
RESULTATS = ICI / "resultats"


def dossier_sortie(o):
    if o.sortie:
        return Path(o.sortie)
    if o.campagne:
        nom = o.campagne
    elif o.echelle < 1 or o.debut:
        nom = "essai"
    else:
        nums = [int(m[1]) for x in RESULTATS.glob("campagne-*")
                if (m := re.fullmatch(r"campagne-(\d+)", x.name))]
        nom = f"campagne-{max(nums, default=0) + 1}"
    sortie = RESULTATS / nom
    if nom != "essai" and sortie.exists() and not o.ecraser:
        sys.exit(f"{sortie} existe déjà : choisis un autre nom, ou ajoute --ecraser.")
    return sortie


def main():
    sys.stdout.reconfigure(encoding="utf8")
    a = argparse.ArgumentParser(description=__doc__)
    a.add_argument("--graine", type=int, default=20261203)
    a.add_argument("--echelle", type=float, default=1.0,
                   help="multiplie le nombre de répétitions (0.25 = campagne rapide)")
    a.add_argument("--debut", action="store_true", help="attaques de début de jeu seulement")
    a.add_argument("--donnees", default=str(DOSSIER), help="autre dossier de données de combat")
    a.add_argument("--campagne", help="nom du dossier sous resultats/ (défaut : campagne-N suivante, "
                   "ou « essai » si --echelle < 1 ou --debut)")
    a.add_argument("--ecraser", action="store_true", help="remplace une campagne existante")
    a.add_argument("--sortie", help="autre dossier, hors de resultats/")
    a.add_argument("--comparer", action="store_true",
                   help="refait seulement resultats/comparaison.csv")
    a.add_argument("--processus", type=int)
    a.add_argument("--ia-reference", default="glouton",
                   help="IA des séries de base (equipes, profils, duels) et des comparaisons ; "
                   "plusieurs, séparées par des virgules : chaque camp en tire une à chaque combat")
    o = a.parse_args()
    if o.comparer:
        print(f"Comparaison : {comparaison.ecrire(RESULTATS)}")
        return
    with open(ICI / "reglages.json", encoding="utf8") as f:
        reglages = json.load(f)
    refs = o.ia_reference.split(",")
    if inconnues := [x for x in refs if x not in reglages["profils"]]:
        sys.exit(f"IA inconnue : {', '.join(inconnues)} (voir reglages.json, profils)")
    reglages["ia_reference"] = ref = refs if len(refs) > 1 else refs[0]
    d = Donnees(o.donnees, o.debut)
    sortie = dossier_sortie(o)
    sortie.mkdir(parents=True, exist_ok=True)
    liste = campagne.taches(d, reglages, o.graine, o.echelle)
    print(f"{len(liste)} combats, graine {o.graine}")
    t0 = time.time()
    res = campagne.lancer(liste, o.donnees, o.debut, reglages, o.processus)
    print(f"Terminé en {time.time() - t0:.0f} s")

    s = {}
    for r in res:
        s.setdefault(r["serie"], []).append(r)
    t = {
        "durees": analyse.durees(res),
        "personnages": analyse.tableau_personnages(d, s["equipes"]),
        "duos": analyse.tableau_duos(d, s["equipes"]),
        "compositions": analyse.tableau_compositions(d, s["equipes"]),
        "attaques": analyse.tableau_attaques(d, s["equipes"]),
        "attaques_duels": analyse.tableau_attaques(d, s["duels"]),
        "duels": analyse.tableau_duels(d, s["duels"]),
        "matrice": analyse.matrice_duels(s["duels"]),
        "profils": analyse.tableau_profils(s["profils"]),
        "profils_duels": analyse.tableau_profils(s["duels-profils"]),
        "spam": analyse.tableau_spam(d, s["duels-spam"], s["duels"]),
    }
    t["personnages_bis"] = analyse.tableau_personnages(d, s["equipes-bis"])
    if len(refs) > 1:
        t["personnages_par_ia"] = analyse.tableau_par_ia(d, s["equipes"])
        t["personnages_par_ia_duels"] = analyse.tableau_par_ia(d, s["duels"])
    if d.regles.get("esquive_par_point_vitesse"):
        t["esquive"] = analyse.tableau_esquive(d, s["equipes"])
        t["esquive_attaques"] = analyse.tableau_esquive_attaques(d, s["equipes"])
    t["initiative"] = analyse.initiative(s["initiative-miroir"] + s["initiative-divers"])
    t["tournoi_ia_paires"], t["tournoi_ia"] = analyse.tournoi_ia(s["tournoi-ia"])
    t["tournoi_placements_paires"], t["tournoi_placements"] = analyse.tournoi_placements(
        s["tournoi-placements"])
    t["a_ajuster"] = analyse.a_ajuster(d, t["attaques"], t["spam"], reglages["seuils"], ref)
    for nom, lignes in t.items():
        if isinstance(lignes, dict):
            lignes = [{"personnage": a, "adversaire": b, "victoires": x}
                      for (a, b), x in lignes.items()]
        rapport.ecrire_csv(sortie / f"{nom.replace('_', '-')}.csv", lignes)
    rapport.ecrire_csv(sortie / "combats.csv", [
        {"serie": r["serie"], "graine": r["graine"], "profil_0": r["profils"][0],
         "profil_1": r["profils"][1], "equipe_0": " ".join(r["equipes"][0]),
         "equipe_1": " ".join(r["equipes"][1]), "premier": r["premier"], "gagnant": r["gagnant"],
         "placement_0": r["placements"][0], "placement_1": r["placements"][1],
         "tours": r["tours"], "bloque": r["bloque"],
         "camp_teste": r["teste"]} for r in res])
    rapport.ecrire_html(sortie / "rapport.html", d, t,
                        f"Graine {o.graine} · {len(res)} combats · attaques "
                        f"{'de début de jeu' if o.debut else 'toutes débloquées'} · IA de référence : "
                        f"{', '.join(map(rapport.nom_ia, refs))}"
                        f"{' (chaque camp en tire une à chaque combat)' if len(refs) > 1 else ''}.", ref)
    # quelques journaux lisibles : 3 combats de chaque format, plus les premiers bloqués
    bloques = {r["graine"] for r in res if r["bloque"]}
    choisis = [z for z in liste if z["graine"] in bloques][:5]
    for serie in ("equipes", "equipes-bis", "duels"):
        choisis += [z for z in liste if z["serie"] == serie and z["graine"] not in bloques][::97][:3]
    dossier = sortie / "journaux"
    dossier.mkdir(exist_ok=True)
    for ancien in dossier.glob("*.txt"):
        ancien.unlink()
    for r in campagne.journaux(choisis, o.donnees, o.debut, reglages):
        nom = f"{r['serie']}-{r['graine']}{'-bloque' if r['bloque'] else ''}.txt"
        tete = f"{r['equipes']} profils {r['profils']} gagnant {r['gagnant']} en {r['tours']} tours"
        (dossier / nom).write_text(tete + "\n" + "\n".join(r["journal"]), encoding="utf8")
    # les données exactes de cette campagne, pour pouvoir la rejouer plus tard
    copie = sortie / "donnees"
    shutil.rmtree(copie, ignore_errors=True)
    shutil.copytree(o.donnees, copie)
    # réglages utilisés, IA de référence comprise
    (sortie / "reglages.json").write_text(json.dumps(reglages, ensure_ascii=False, indent=2),
                                          encoding="utf8")
    print(f"Rapport : {sortie / 'rapport.html'}")
    if not o.sortie:
        print(f"Comparaison : {comparaison.ecrire(RESULTATS)}")


if __name__ == "__main__":
    main()
