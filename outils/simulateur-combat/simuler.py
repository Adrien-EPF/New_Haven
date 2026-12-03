"""Lance une campagne de combats simulés. Voir README.md."""
import argparse
import json
import sys
import time
from pathlib import Path

from simulateur import analyse, campagne, rapport
from simulateur.donnees import DOSSIER, Donnees

ICI = Path(__file__).resolve().parent


def main():
    sys.stdout.reconfigure(encoding="utf8")
    a = argparse.ArgumentParser(description=__doc__)
    a.add_argument("--graine", type=int, default=20261203)
    a.add_argument("--echelle", type=float, default=1.0,
                   help="multiplie le nombre de répétitions (0.25 = campagne rapide)")
    a.add_argument("--debut", action="store_true", help="attaques de début de jeu seulement")
    a.add_argument("--donnees", default=str(DOSSIER), help="autre dossier de données de combat")
    a.add_argument("--sortie", default=str(ICI / "resultats"))
    a.add_argument("--processus", type=int)
    o = a.parse_args()
    with open(ICI / "reglages.json", encoding="utf8") as f:
        reglages = json.load(f)
    d = Donnees(o.donnees, o.debut)
    sortie = Path(o.sortie)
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
    t["a_ajuster"] = analyse.a_ajuster(d, t["attaques"], t["spam"], reglages["seuils"])
    for nom, lignes in t.items():
        if isinstance(lignes, dict):
            lignes = [{"personnage": a, "adversaire": b, "victoires": x}
                      for (a, b), x in lignes.items()]
        rapport.ecrire_csv(sortie / f"{nom.replace('_', '-')}.csv", lignes)
    rapport.ecrire_csv(sortie / "combats.csv", [
        {"serie": r["serie"], "graine": r["graine"], "profil_0": r["profils"][0],
         "profil_1": r["profils"][1], "equipe_0": " ".join(r["equipes"][0]),
         "equipe_1": " ".join(r["equipes"][1]), "premier": r["premier"], "gagnant": r["gagnant"],
         "tours": r["tours"], "bloque": r["bloque"]} for r in res])
    rapport.ecrire_html(sortie / "rapport.html", d, t,
                        f"Graine {o.graine} · {len(res)} combats · attaques "
                        f"{'de début de jeu' if o.debut else 'toutes débloquées'}.")
    # quelques journaux lisibles : 3 combats de chaque format, plus les premiers bloqués
    bloques = {r["graine"] for r in res if r["bloque"]}
    choisis = [z for z in liste if z["graine"] in bloques][:5]
    for serie in ("equipes", "duels"):
        choisis += [z for z in liste if z["serie"] == serie and z["graine"] not in bloques][::97][:3]
    dossier = sortie / "journaux"
    dossier.mkdir(exist_ok=True)
    for ancien in dossier.glob("*.txt"):
        ancien.unlink()
    for r in campagne.journaux(choisis, o.donnees, o.debut, reglages):
        nom = f"{r['serie']}-{r['graine']}{'-bloque' if r['bloque'] else ''}.txt"
        tete = f"{r['equipes']} profils {r['profils']} gagnant {r['gagnant']} en {r['tours']} tours"
        (dossier / nom).write_text(tete + "\n" + "\n".join(r["journal"]), encoding="utf8")
    print(f"Rapport : {sortie / 'rapport.html'}")


if __name__ == "__main__":
    main()
